import Foundation
import SwiftUI
import AppKit
import QuickLookThumbnailing

@MainActor
final class HwaekViewModel: ObservableObject {
    @Published var mood: BotMood = .scanning
    @Published var itemsByCategory: [CleanupCategory: [CleanableItem]] = [:]
    @Published var heavyApps: [RunningAppInfo] = []
    @Published var startupAgents: [StartupAgentInfo] = []
    @Published var memoryStats: SystemMemoryStats = MemoryMonitor.shared.readSystemMemoryStats()
    @Published var disk: DiskOverview = DiskOverview(totalBytes: 0, availableBytes: 0)
    @Published var battery: BatteryStatus = BatteryStatus(
        hasBattery: true, percentage: 100, isPluggedIn: false, isCharging: false,
        cycleCount: nil, healthPercent: nil, thermalState: .nominal
    )
    @Published var streak: StreakStats = StreakTracker.shared.currentStats()
    @Published var routineConfig: HwaekRoutineConfig = HwaekRoutineConfig.load()
    @Published var looseDesktopCount: Int = 0
    @Published var ignoredItemsCount: Int = FileScanner.ignoredPathsCount()

    // Unified Drawer & Preview State
    @Published var isDrawerOpen: Bool = false
    @Published var language: AppLanguage = AppLanguage.load()
    @Published var expandedPreviewItemID: UUID? = nil
    @Published var showSafeJunkPreview: Bool = false
    @Published var greetingPose: BotMood = .clean
    @Published var activeTab: DrawerTab = .files
    @Published var showAllInTab: Bool = false
    @Published var appsSubSegment: Int = 0 // 0 = Running Now, 1 = Startup Agents, 2 = Unused 30d+
    @Published var showSettings: Bool = false
    @Published var isPinned: Bool = false

    @Published var statusHeadline: String = "스캔 중..."
    @Published var hasPermissionWarning: Bool = false
    @Published var isBusy: Bool = false

    // Drag-and-Drop Swallow, Undo Safety Net & Micro Feedback
    @Published var isDropTargeted: Bool = false
    @Published var latestUndo: UndoBatch? = nil
    @Published var isHoveringBot: Bool = false
    @Published var floatingPopBadge: String? = nil
    @Published var actionMoodOverride: BotMood? = nil

    @Published var skippedItemIDs: Set<UUID> = []
    @Published var largeThumbCache: [URL: NSImage] = [:]

    @Published var morningEnabled: Bool = MorningScheduler.shared.isEnabled
    @Published var morningHour: Int = MorningScheduler.shared.hour
    @Published var morningMinute: Int = MorningScheduler.shared.minute
    @Published var launchAtLogin: Bool = MorningScheduler.shared.isLaunchAtLoginEnabled

    private var undoClearTask: Task<Void, Never>? = nil
    private var pokeResetTask: Task<Void, Never>? = nil
    private var lastPokeMood: BotMood? = nil

    var onDismissRequested: (() -> Void)?
    var onLayoutChange: (() -> Void)?
    var onNeedsAttentionChanged: ((Bool) -> Void)?

    init() {
        refreshAll()
        MorningScheduler.shared.startInAppMonitor { [weak self] in
            self?.refreshAll(isMorningWake: true)
        }
    }

    // MARK: - Effective Mood (Live Context-Aware Apple Buddy)

    var effectiveMood: BotMood {
        if isDropTargeted { return .hungry }
        if let override = actionMoodOverride { return override }
        if mood == .blasting || mood == .scanning || mood == .overloaded || mood == .hot { return mood }

        if isDrawerOpen {
            switch activeTab {
            case .files:
                return greetingPose
            case .apps:
                let heavyTop = heavyApps.first?.memoryBytes ?? 0
                return (heavyTop >= 700 * 1024 * 1024 || battery.isWarmOrOvercharged) ? .hot : greetingPose
            }
        }
        return greetingPose
    }

    func randomizeGreetingPose() {
        let pool: [BotMood] = [.idle, .airpods, .iphone, .sleepy, .clean, .scanning]
        let candidates = pool.filter { $0 != greetingPose }
        greetingPose = candidates.randomElement() ?? .airpods
    }

    func playGumPeekTease() {
        // Handled natively at 120Hz inside SunGumSliderNSView.startIdleGumTease()
    }

    // MARK: - Aggregations & CleanMyMac Safe-Junk Selection

    func items(for category: CleanupCategory) -> [CleanableItem] {
        itemsByCategory[category] ?? []
    }

    func items(for tab: DrawerTab) -> [CleanableItem] {
        switch tab {
        case .files:
            let merged = items(for: .screenshots) + items(for: .downloads) + items(for: .documents)
            return merged.sorted { $0.sizeBytes > $1.sizeBytes }
        case .apps:
            return items(for: CleanupCategory.apps)
        }
    }

    var safeJunkItems: [CleanableItem] {
        items(for: .safeJunk)
    }

    var selectedSafeJunkItems: [CleanableItem] {
        safeJunkItems.filter(\.isSelected)
    }

    var safeJunkBytes: Int64 {
        selectedSafeJunkItems.reduce(0) { $0 + $1.sizeBytes }
    }

    var oneTapActionCount: Int {
        selectedSafeJunkItems.count + (routineConfig.autoTidyDesktop ? looseDesktopCount : 0)
    }

    func deckItems(for tab: DrawerTab) -> [CleanableItem] {
        items(for: tab).filter { !skippedItemIDs.contains($0.id) }
    }

    func badgeCount(for tab: DrawerTab) -> Int {
        switch tab {
        case .files: return deckItems(for: .files).count
        case .apps: return heavyApps.count + items(for: CleanupCategory.apps).count
        }
    }

    // MARK: - Language, Preview & Item Toggles

    func toggleLanguage() {
        language = (language == .ko) ? .en : .ko
        language.save()
        triggerHaptic(.alignment)
        updateMoodAndHeadline()
    }

    func toggleSafeJunkPreview() {
        triggerHaptic(.alignment)
        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
            showSafeJunkPreview.toggle()
        }
        onLayoutChange?()
    }

    func toggleItem(_ item: CleanableItem) {
        guard var list = itemsByCategory[item.category],
              let idx = list.firstIndex(where: { $0.id == item.id }) else { return }
        list[idx].isSelected.toggle()
        itemsByCategory[item.category] = list
        triggerHaptic(.alignment)
    }

    func togglePreview(for item: CleanableItem) {
        triggerHaptic(.alignment)
        withAnimation(.spring(response: 0.28, dampingFraction: 0.80)) {
            if expandedPreviewItemID == item.id {
                expandedPreviewItemID = nil
            } else {
                expandedPreviewItemID = item.id
                loadLargePreviewIfNeeded(for: item)
            }
        }
        onLayoutChange?()
    }

    func loadLargePreviewIfNeeded(for item: CleanableItem) {
        let url = item.url
        guard largeThumbCache[url] == nil else { return }
        let ext = url.pathExtension.lowercased()
        let previewable: Set<String> = [
            "png", "jpg", "jpeg", "heic", "webp", "gif", "pdf",
            "mov", "mp4", "webm", "m4v", "mkv", "key", "pages",
            "numbers", "psd", "svg", "docx", "pptx", "xlsx", "txt", "md"
        ]
        guard item.category == .screenshots || previewable.contains(ext) else { return }
        Task {
            let req = QLThumbnailGenerator.Request(
                fileAt: url,
                size: CGSize(width: 320, height: 180),
                scale: 2.0,
                representationTypes: .thumbnail
            )
            if let rep = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: req) {
                self.largeThumbCache[url] = rep.nsImage
            }
        }
    }

    // MARK: - Non-Blocking Async Refresh (Zero Main-Thread Hitch!)

    func refreshAll(isMorningWake: Bool = false) {
        guard !isBusy else { return }
        isBusy = true
        mood = .scanning
        statusHeadline = language.t("훑어보는 중...", "Scanning...")

        let cfg = routineConfig
        Task {
            async let bundleTask = Task.detached(priority: .userInitiated) {
                FileScanner.shared.scanAll(config: cfg)
            }.value
            async let diskTask = Task.detached(priority: .userInitiated) {
                CleanerService.shared.diskOverview()
            }.value
            async let batTask = Task.detached(priority: .utility) {
                BatteryMonitor.shared.currentStatus()
            }.value
            async let memTask = Task.detached(priority: .utility) {
                MemoryMonitor.shared.readSystemMemoryStats()
            }.value
            async let agentsTask = Task.detached(priority: .utility) {
                StartupAgentService.shared.scanUserLaunchAgents()
            }.value
            async let heavyTask = MemoryMonitor.shared.fetchHeavyAppsAsync()

            let (bundle, diskInfo, batInfo, memInfo, agents, heavy) = await (bundleTask, diskTask, batTask, memTask, agentsTask, heavyTask)

            self.itemsByCategory = bundle.itemsByCategory
            self.hasPermissionWarning = bundle.hasPermissionWarning
            self.looseDesktopCount = bundle.looseDesktopCount
            self.ignoredItemsCount = FileScanner.ignoredPathsCount()
            self.disk = diskInfo
            self.battery = batInfo
            self.memoryStats = memInfo
            self.startupAgents = agents
            self.heavyApps = heavy
            self.streak = StreakTracker.shared.currentStats()
            self.isBusy = false

            self.updateMoodAndHeadline()

            if isMorningWake {
                let text: String
                if self.safeJunkBytes > 0 {
                    let sizeStr = ByteCountFormatter.hwaekString(self.safeJunkBytes)
                    text = self.language.t(
                        "오늘 \(sizeStr) 한 번에 홱! 정리할 수 있어요",
                        "\(sizeStr) ready to peel away today"
                    )
                } else {
                    text = self.language.t(
                        "오늘 아침 맥북 컨디션이 아주 깔끔해요",
                        "Your Mac is fresh and spotless this morning"
                    )
                }
                MorningScheduler.shared.sendMorningNotification(reclaimableText: text, language: self.language)
            }
        }
    }

    func refreshHeavyAndBatteryAsync() {
        Task {
            async let heavyTask = MemoryMonitor.shared.fetchHeavyAppsAsync()
            async let batTask = Task.detached(priority: .utility) {
                BatteryMonitor.shared.currentStatus()
            }.value
            async let memTask = Task.detached(priority: .utility) {
                MemoryMonitor.shared.readSystemMemoryStats()
            }.value
            async let agentsTask = Task.detached(priority: .utility) {
                StartupAgentService.shared.scanUserLaunchAgents()
            }.value
            let (heavy, bat, mem, agents) = await (heavyTask, batTask, memTask, agentsTask)
            self.heavyApps = heavy
            self.battery = bat
            self.memoryStats = mem
            self.startupAgents = agents
        }
    }

    private func pick(_ options: [String]) -> String {
        options.randomElement() ?? options[0]
    }

    private func updateMoodAndHeadline() {
        let l = language
        let safe = safeJunkBytes
        let heavyTop = heavyApps.first?.memoryBytes ?? 0

        if battery.isWarmOrOvercharged || heavyTop >= 1_500 * 1024 * 1024 {
            mood = .hot
            if let advice = battery.adviceText(for: l) {
                statusHeadline = advice
            } else if let top = heavyApps.first {
                statusHeadline = l.t("\(top.name) 메모리 사용 높음", "\(top.name) using high RAM")
            } else {
                statusHeadline = l.t("맥북이 뜨거워요", "Mac is running warm")
            }
            onNeedsAttentionChanged?(true)
        } else if safe >= 100 * 1024 * 1024 || oneTapActionCount >= 8 {
            mood = .overloaded
            statusHeadline = l.t(
                pick(["지금 홱! 당길 타이밍", "한 번에 싹 비워요"]),
                pick(["Ready for one smooth pull", "Peel clutter in 1 pull"])
            )
            onNeedsAttentionChanged?(true)
        } else if safe > 0 || (routineConfig.autoTidyDesktop && looseDesktopCount > 0) {
            mood = .idle
            if looseDesktopCount > 0 && routineConfig.autoTidyDesktop {
                statusHeadline = l.t(
                    "바탕화면 \(looseDesktopCount)개 + 찌꺼기 대기",
                    "\(looseDesktopCount) Desktop + junk ready"
                )
            } else {
                statusHeadline = l.t(
                    pick(["가볍게 홱! 털어볼까요?", "원클릭 모닝 부스트"]),
                    pick(["Pull sun right to clean", "Ready for a quick peel"])
                )
            }
            onNeedsAttentionChanged?(false)
        } else {
            mood = .clean
            let fileCount = deckItems(for: .files).count
            if fileCount > 0 {
                statusHeadline = l.t("내 파일 \(fileCount)개 확인 가능", "\(fileCount) files to review")
            } else {
                let cleanLine = l.t(
                    pick(["속이 뻥 뚫렸어요", "무중력 쾌적 상태", "컨디션 100점"]),
                    pick(["Spotless & snappy", "Zero clutter · Fresh", "Mac condition 100%"])
                )
                statusHeadline = streak.streakDays > 0
                    ? l.t("\(cleanLine) · \(streak.streakDays)일", "\(cleanLine) · \(streak.streakDays)d")
                    : cleanLine
            }
            onNeedsAttentionChanged?(false)
        }
    }

    // MARK: - Drawer Navigation

    func toggleDrawer() {
        withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
            showAllInTab = false
            if isDrawerOpen || showSettings {
                isDrawerOpen = false
                showSettings = false
                showSafeJunkPreview = false
            } else {
                isDrawerOpen = true
                if badgeCount(for: activeTab) == 0,
                   let firstNonEmpty = DrawerTab.allCases.first(where: { badgeCount(for: $0) > 0 }) {
                    activeTab = firstNonEmpty
                }
            }
        }
        if isDrawerOpen && activeTab == .apps {
            refreshHeavyAndBatteryAsync()
        }
        onLayoutChange?()
    }

    func selectTab(_ tab: DrawerTab) {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.80)) {
            showSettings = false
            showAllInTab = false
            activeTab = tab
            if !isDrawerOpen { isDrawerOpen = true }
        }
        if tab == .apps {
            refreshHeavyAndBatteryAsync()
        }
        onLayoutChange?()
    }

    func toggleSettings() {
        withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
            if showSettings {
                showSettings = false
                isDrawerOpen = true
            } else {
                showSettings = true
                isDrawerOpen = true
                streak = StreakTracker.shared.currentStats()
                launchAtLogin = MorningScheduler.shared.isLaunchAtLoginEnabled
                ignoredItemsCount = FileScanner.ignoredPathsCount()
            }
        }
        if showSettings {
            refreshHeavyAndBatteryAsync()
        }
        onLayoutChange?()
    }

    func collapseDrawer() {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.80)) {
            isDrawerOpen = false
            showSettings = false
            showAllInTab = false
            showSafeJunkPreview = false
        }
        onLayoutChange?()
    }

    // MARK: - Interactive 햇님이 Poke (Random Apple-Buddy Expressions)

    func pokeForRandomAntic() {
        guard !isBusy else { return }
        pokeResetTask?.cancel()

        let pool: [(mood: BotMood, ko: String, en: String)] = [
            (.airpods, "에어팟 맥스 끼고 모닝 리듬", "Grooving with AirPods Max"),
            (.iphone, "아이폰 체크! 오늘도 깔끔하게", "Winking with iPhone Pro"),
            (.scanning, "비전 프로로 숨은 캐시 스캔", "Scanning caches with Vision Pro"),
            (.sleepy, "하암... 아이패드 베고 3초만", "Yawning with iPad & Pencil"),
            (.blasting, "오늘 컨디션 완전 최고예요", "Feeling super fresh today"),
            (.clean, "달님 위에서 쾌적하게 대기 중", "Chilling on a clean Mac")
        ]
        let filtered = pool.filter { $0.mood != lastPokeMood }
        let picked = filtered.randomElement() ?? pool[0]
        lastPokeMood = picked.mood

        withAnimation(.spring(response: 0.26, dampingFraction: 0.72)) {
            actionMoodOverride = picked.mood
            greetingPose = picked.mood
            statusHeadline = language.t(picked.ko, picked.en)
        }

        pokeResetTask = Task {
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.24)) {
                self.actionMoodOverride = nil
            }
        }
    }

    // MARK: - Smooth Row Actions (Files, Apps & Ignore)

    func swipeDiscardCard(_ item: CleanableItem) {
        guard !isBusy else { return }
        triggerHaptic(.alignment)
        NSSound(named: "Pop")?.play()

        withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
            if expandedPreviewItemID == item.id {
                expandedPreviewItemID = nil
            }
            if var list = itemsByCategory[item.category] {
                list.removeAll { $0.id == item.id }
                itemsByCategory[item.category] = list
            }
            let sizeStr = ByteCountFormatter.hwaekString(item.sizeBytes)
            statusHeadline = language.t("\(sizeStr) 휴지통으로 비웠어요", "Moved \(sizeStr) to Trash")
        }

        let cfg = routineConfig
        Task {
            let result = await Task.detached(priority: .userInitiated) {
                CleanerService.shared.clean(items: [item])
            }.value

            if result.cleanedCount > 0 {
                self.streak = StreakTracker.shared.recordCleanup(freedBytes: result.freedBytes)
                self.registerUndo(result.undoBatch)
                let diskInfo = await Task.detached(priority: .utility) {
                    CleanerService.shared.diskOverview()
                }.value
                self.disk = diskInfo
            } else {
                let bundle = await Task.detached(priority: .utility) {
                    FileScanner.shared.scanAll(config: cfg)
                }.value
                withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) {
                    self.itemsByCategory = bundle.itemsByCategory
                    self.statusHeadline = self.language.t("권한이 필요해 옮기지 못했어요", "Permission needed to move")
                }
            }
        }
    }

    func swipeKeepCard(_ item: CleanableItem) {
        guard !isBusy else { return }
        triggerHaptic(.alignment)
        NSSound(named: "Tink")?.play()
        withAnimation(.spring(response: 0.30, dampingFraction: 0.84)) {
            skippedItemIDs.insert(item.id)
            statusHeadline = language.t("소중히 남겨뒀어요", "Kept safe for now")
        }
    }

    func ignoreItem(_ item: CleanableItem) {
        FileScanner.addIgnoredPath(item.url)
        ignoredItemsCount = FileScanner.ignoredPathsCount()
        triggerHaptic(.alignment)
        NSSound(named: "Tink")?.play()
        withAnimation(.spring(response: 0.24, dampingFraction: 0.80)) {
            if expandedPreviewItemID == item.id { expandedPreviewItemID = nil }
            if var list = itemsByCategory[item.category] {
                list.removeAll { $0.id == item.id }
                itemsByCategory[item.category] = list
            }
            statusHeadline = language.t("앞으로 이 파일은 숨겨둘게요", "Hidden from future scans")
        }
    }

    func resetIgnoredItems() {
        FileScanner.clearIgnoredPaths()
        ignoredItemsCount = 0
        triggerHaptic(.alignment)
        NSSound(named: "Tink")?.play()
        refreshAll()
    }

    // MARK: - 1-Pull All-in-One Clean (Instant Background Execution, Zero Double Sound!)

    func blastSafeJunk() {
        guard !isBusy else { return }
        let safeTargets = selectedSafeJunkItems
        let shouldTidyDesktop = routineConfig.autoTidyDesktop && looseDesktopCount > 0
        let shouldQuitHidden = routineConfig.autoQuitHiddenHeavyApps

        isBusy = true
        mood = .blasting
        statusHeadline = (!safeTargets.isEmpty || shouldTidyDesktop)
            ? language.t("안전하게 싹 정리하는 중...", "Peeling away clutter...")
            : language.t("깔끔하게 새로고침 중...", "Refreshing Mac status...")

        let cfg = routineConfig
        Task {
            var totalFreed: Int64 = 0
            var totalCleaned = 0
            var combinedUndoMoves: [UndoMove] = []
            var tidyFolderURLs: [URL] = []
            var parts: [String] = []

            if !safeTargets.isEmpty {
                let res = await Task.detached(priority: .userInitiated) {
                    CleanerService.shared.clean(items: safeTargets)
                }.value
                totalFreed += res.freedBytes
                totalCleaned += res.cleanedCount
                if let batch = res.undoBatch {
                    combinedUndoMoves.append(contentsOf: batch.moves)
                }
                if res.freedBytes > 0 {
                    parts.append("-\(ByteCountFormatter.hwaekString(res.freedBytes))")
                } else if res.cleanedCount > 0 {
                    parts.append(self.language.t("\(res.cleanedCount)개 정리", "\(res.cleanedCount) cleaned"))
                }
            }

            if shouldTidyDesktop {
                let tidyRes = await Task.detached(priority: .userInitiated) {
                    CleanerService.shared.tidyDesktopIntoFolder()
                }.value
                if tidyRes.cleanedCount > 0 {
                    totalCleaned += tidyRes.cleanedCount
                    parts.append(self.language.t("바탕화면 \(tidyRes.cleanedCount)개", "\(tidyRes.cleanedCount) Desktop"))
                    if let batch = tidyRes.undoBatch {
                        combinedUndoMoves.append(contentsOf: batch.moves)
                        tidyFolderURLs.append(contentsOf: batch.createdFolderURLs)
                    }
                }
            }

            if shouldQuitHidden {
                let (closedApps, freedRAM) = MemoryMonitor.shared.terminateHiddenHeavyApps()
                if closedApps > 0 {
                    totalCleaned += closedApps
                    parts.append(self.language.t(
                        "앱 \(closedApps)개(\(ByteCountFormatter.hwaekString(freedRAM)))",
                        "\(closedApps) apps (\(ByteCountFormatter.hwaekString(freedRAM)))"
                    ))
                }
            }

            // Re-scan cleanly with user's exact config
            async let bundleTask = Task.detached(priority: .userInitiated) {
                FileScanner.shared.scanAll(config: cfg)
            }.value
            async let diskTask = Task.detached(priority: .userInitiated) {
                CleanerService.shared.diskOverview()
            }.value
            async let batTask = Task.detached(priority: .utility) {
                BatteryMonitor.shared.currentStatus()
            }.value
            async let heavyTask = MemoryMonitor.shared.fetchHeavyAppsAsync()

            let (bundle, diskInfo, batInfo, heavy) = await (bundleTask, diskTask, batTask, heavyTask)

            self.itemsByCategory = bundle.itemsByCategory
            self.hasPermissionWarning = bundle.hasPermissionWarning
            self.looseDesktopCount = bundle.looseDesktopCount
            self.disk = diskInfo
            self.heavyApps = heavy
            self.battery = batInfo
            if totalCleaned > 0 {
                self.streak = StreakTracker.shared.recordCleanup(freedBytes: totalFreed)
            }
            self.isBusy = false

            NSSound(named: totalCleaned > 0 ? "Hero" : "Glass")?.play()
            self.triggerHaptic(.generic)

            if !parts.isEmpty {
                let summary = parts.joined(separator: " · ")
                self.showFloatingBadge(self.metaphorText(for: totalFreed) ?? "\(summary) 홱!")
                withAnimation(.spring(response: 0.34, dampingFraction: 0.72)) {
                    self.mood = .clean
                    self.statusHeadline = self.language.t("\(summary) 완료", "\(summary) done")
                }
                if !combinedUndoMoves.isEmpty {
                    self.registerUndo(UndoBatch(
                        label: self.language.t(
                            "방금 정리 \(combinedUndoMoves.count)개 되돌리기",
                            "Undo \(combinedUndoMoves.count) moved items"
                        ),
                        moves: combinedUndoMoves,
                        createdFolderURLs: tidyFolderURLs
                    ))
                }
                self.onNeedsAttentionChanged?(false)
            } else {
                self.showFloatingBadge(self.language.t("이미 깔끔해요", "Already spotless"))
                self.updateMoodAndHeadline()
            }
        }
    }

    // MARK: - 1-Second Desktop Tidy (Now Rescans `itemsByCategory` so Stale Desktop Paths Vanish!)

    func tidyDesktopNow() {
        guard !isBusy else { return }
        isBusy = true
        triggerHaptic(.alignment)

        let cfg = routineConfig
        Task {
            let result = await Task.detached(priority: .userInitiated) {
                CleanerService.shared.tidyDesktopIntoFolder()
            }.value
            let bundle = await Task.detached(priority: .userInitiated) {
                FileScanner.shared.scanAll(config: cfg)
            }.value

            withAnimation(.spring(response: 0.34, dampingFraction: 0.84)) {
                self.itemsByCategory = bundle.itemsByCategory
                self.looseDesktopCount = bundle.looseDesktopCount
                if result.cleanedCount > 0 {
                    self.streak = StreakTracker.shared.recordCleanup(freedBytes: 0)
                    self.statusHeadline = self.language.t(
                        result.message,
                        "Sorted \(result.cleanedCount) Desktop files by type"
                    )
                    self.showFloatingBadge(self.language.t("바탕화면 \(result.cleanedCount)개 형식별 정리!", "\(result.cleanedCount) files auto-sorted!"))
                } else {
                    self.statusHeadline = self.language.t("바탕화면이 이미 깔끔해요", "Desktop is already tidy")
                }
                self.isBusy = false
            }
            NSSound(named: result.cleanedCount > 0 ? "Hero" : "Tink")?.play()
            if let batch = result.undoBatch {
                self.registerUndo(UndoBatch(
                    label: self.language.t("바탕화면 \(batch.moves.count)개 원위치", "Restore \(batch.moves.count) Desktop files"),
                    moves: batch.moves,
                    createdFolderURLs: batch.createdFolderURLs
                ))
            }
        }
    }

    // MARK: - Drag-and-Drop Swallow (Respects Config on Rescan)

    func swallowDroppedFiles(_ urls: [URL]) {
        guard !urls.isEmpty, !isBusy else { return }
        isBusy = true
        isDropTargeted = false
        mood = .blasting
        statusHeadline = language.t("깔끔하게 휴지통으로 옮기는 중...", "Swallowing safely to Trash...")

        let cfg = routineConfig
        Task {
            let result = await Task.detached(priority: .userInitiated) {
                CleanerService.shared.swallowDroppedURLs(urls)
            }.value
            let bundle = await Task.detached(priority: .userInitiated) {
                FileScanner.shared.scanAll(config: cfg)
            }.value
            let diskInfo = await Task.detached(priority: .utility) {
                CleanerService.shared.diskOverview()
            }.value

            self.itemsByCategory = bundle.itemsByCategory
            self.looseDesktopCount = bundle.looseDesktopCount
            self.disk = diskInfo
            if result.cleanedCount > 0 {
                self.streak = StreakTracker.shared.recordCleanup(freedBytes: result.freedBytes)
            }
            self.isBusy = false
            NSSound(named: result.cleanedCount > 0 ? "Hero" : "Basso")?.play()
            self.triggerHaptic(.generic)

            if result.cleanedCount > 0 {
                let sizeStr = ByteCountFormatter.hwaekString(result.freedBytes)
                self.showFloatingBadge(result.freedBytes > 0 ? "-\(sizeStr)" : self.language.t("휴지통 이동 완료", "Moved to Trash"))
                withAnimation(.spring(response: 0.34, dampingFraction: 0.72)) {
                    self.mood = .clean
                    self.statusHeadline = self.language.t(result.message, "Moved \(result.cleanedCount) item(s) to Trash")
                }
                self.registerUndo(result.undoBatch)
            } else {
                withAnimation(.spring(response: 0.34, dampingFraction: 0.72)) {
                    self.mood = .idle
                    self.statusHeadline = self.language.t(result.message, "Protected system item skipped")
                }
            }
        }
    }

    // MARK: - 1-Click Undo (Respects Config on Rescan)

    private func registerUndo(_ batch: UndoBatch?) {
        undoClearTask?.cancel()
        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
            latestUndo = batch
        }
        onLayoutChange?()
        guard let batch else { return }
        let batchID = batch.id
        undoClearTask = Task {
            try? await Task.sleep(nanoseconds: 14_000_000_000)
            guard !Task.isCancelled else { return }
            if self.latestUndo?.id == batchID {
                withAnimation(.easeOut(duration: 0.22)) {
                    self.latestUndo = nil
                }
                self.onLayoutChange?()
            }
        }
    }

    func performUndo() {
        guard let batch = latestUndo, !isBusy else { return }
        isBusy = true
        undoClearTask?.cancel()
        let cfg = routineConfig
        Task {
            let restored = await Task.detached(priority: .userInitiated) {
                CleanerService.shared.undo(batch: batch)
            }.value
            let bundle = await Task.detached(priority: .userInitiated) {
                FileScanner.shared.scanAll(config: cfg)
            }.value

            self.itemsByCategory = bundle.itemsByCategory
            self.looseDesktopCount = bundle.looseDesktopCount
            self.latestUndo = nil
            self.isBusy = false
            NSSound(named: "Tink")?.play()
            withAnimation(.spring(response: 0.30, dampingFraction: 0.75)) {
                self.statusHeadline = self.language.t("\(restored)개 안전하게 되돌렸어요", "Restored \(restored) item(s)")
                self.mood = .idle
            }
            self.onLayoutChange?()
        }
    }

    // MARK: - ↗ App Speed Boost (2 o'clock Pull!)

    func boostAppSpeedNow() {
        guard !isBusy else { return }
        isBusy = true
        triggerHaptic(.alignment)

        Task {
            let preloaded = await MemoryMonitor.shared.fetchHeavyAppsAsync()
            let (closedApps, freedRAM, _) = MemoryMonitor.shared.terminateBackgroundGhostApps(from: preloaded)
            if closedApps > 0 {
                try? await Task.sleep(nanoseconds: 650_000_000)
            }
            async let heavyTask = MemoryMonitor.shared.fetchHeavyAppsAsync()
            async let batTask = Task.detached(priority: .utility) {
                BatteryMonitor.shared.currentStatus()
            }.value
            async let memTask = Task.detached(priority: .utility) {
                MemoryMonitor.shared.readSystemMemoryStats()
            }.value
            let (refreshed, bat, mem) = await (heavyTask, batTask, memTask)

            self.heavyApps = refreshed
            self.battery = bat
            self.memoryStats = mem
            self.isBusy = false

            if closedApps > 0 {
                let ramStr = ByteCountFormatter.hwaekString(freedRAM)
                NSSound(named: "Hero")?.play()
                self.showFloatingBadge(self.language.t("메모리 \(ramStr) 확보!", "Freed \(ramStr) RAM!"))
                withAnimation(.spring(response: 0.34, dampingFraction: 0.78)) {
                    self.mood = .clean
                    self.statusHeadline = self.language.t(
                        "창 없는 앱 \(closedApps)개 정리 (\(ramStr))",
                        "Quit \(closedApps) background app(s) (\(ramStr))"
                    )
                }
                if mem.isHighPressure {
                    self.appsSubSegment = 0
                    self.selectTab(.apps)
                }
            } else {
                NSSound(named: "Tink")?.play()
                self.appsSubSegment = 0
                self.selectTab(.apps)
                if let top = refreshed.first {
                    let topStr = ByteCountFormatter.hwaekString(top.memoryBytes)
                    self.statusHeadline = self.language.t(
                        "\(top.name) \(topStr) 사용 중",
                        "\(top.name) using \(topStr)"
                    )
                } else {
                    self.statusHeadline = self.language.t("백그라운드가 이미 쾌적해요", "Background apps are already light")
                }
            }
        }
    }

    // MARK: - Heavy App Safe Quit

    func quitHeavyApp(_ app: RunningAppInfo) {
        let ok = MemoryMonitor.shared.terminateApp(app)
        triggerHaptic(.alignment)
        NSSound(named: "Pop")?.play()
        if ok {
            let ramStr = ByteCountFormatter.hwaekString(app.memoryBytes)
            withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                heavyApps.removeAll { $0.id == app.id }
                statusHeadline = language.t("\(app.name) 종료 (\(ramStr) 확보)", "Quit \(app.name) (freed \(ramStr))")
            }
            Task {
                try? await Task.sleep(nanoseconds: 750_000_000)
                async let heavyTask = MemoryMonitor.shared.fetchHeavyAppsAsync()
                async let memTask = Task.detached(priority: .utility) {
                    MemoryMonitor.shared.readSystemMemoryStats()
                }.value
                let (refreshed, mem) = await (heavyTask, memTask)
                withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                    self.heavyApps = refreshed
                    self.memoryStats = mem
                }
            }
        } else {
            statusHeadline = language.t("앱에서 저장 확인 필요", "Check app to save first")
        }
    }

    // MARK: - Safe Reversible User LaunchAgent Toggle

    func toggleStartupAgent(_ agent: StartupAgentInfo) {
        guard !agent.isProtected, !isBusy else { return }
        let nextEnabled = !agent.isEnabled
        triggerHaptic(.alignment)

        Task {
            let ok = await Task.detached(priority: .userInitiated) {
                StartupAgentService.shared.setEnabled(nextEnabled, for: agent)
            }.value
            let refreshed = await Task.detached(priority: .utility) {
                StartupAgentService.shared.scanUserLaunchAgents()
            }.value

            withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                self.startupAgents = refreshed
                if ok {
                    NSSound(named: nextEnabled ? "Tink" : "Pop")?.play()
                    self.statusHeadline = nextEnabled
                        ? self.language.t("\(agent.title(for: self.language)) 자동 실행 복원", "Restored \(agent.title(for: self.language))")
                        : self.language.t("\(agent.title(for: self.language)) 자동 실행 중지", "Paused \(agent.title(for: self.language))")
                } else {
                    NSSound(named: "Basso")?.play()
                    self.statusHeadline = self.language.t("변경 권한이 필요해요", "Permission needed to update")
                }
            }
        }
    }

    // MARK: - Settings, Morning Schedule & Utilities

    func updateRoutineConfig() {
        routineConfig.save()
        refreshAll()
    }

    func updateMorningSchedule() {
        MorningScheduler.shared.hour = morningHour
        MorningScheduler.shared.minute = morningMinute
        MorningScheduler.shared.isEnabled = morningEnabled
        statusHeadline = morningEnabled
            ? language.t("매일 \(MorningScheduler.shared.formattedTime) 알림", "Daily reminder at \(MorningScheduler.shared.formattedTime)")
            : language.t("모닝 알람 꺼짐", "Morning reminder off")
    }

    func toggleLaunchAtLogin() {
        let target = launchAtLogin
        let ok = MorningScheduler.shared.setLaunchAtLogin(target)
        if !ok {
            launchAtLogin = MorningScheduler.shared.isLaunchAtLoginEnabled
        }
        triggerHaptic(.alignment)
        statusHeadline = launchAtLogin
            ? language.t("맥북 켤 때 자동 실행 켜짐", "Launch at Login enabled")
            : language.t("맥북 켤 때 자동 실행 꺼짐", "Launch at Login disabled")
    }

    func revealInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    func openFullDiskAccessSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }

    func quitHwaekApp() {
        NSApplication.shared.terminate(nil)
    }

    // MARK: - Helpers

    private func triggerHaptic(_ pattern: NSHapticFeedbackManager.FeedbackPattern = .generic) {
        NSHapticFeedbackManager.defaultPerformer.perform(pattern, performanceTime: .now)
    }

    private func showFloatingBadge(_ text: String) {
        withAnimation(.spring(response: 0.30, dampingFraction: 0.66)) {
            floatingPopBadge = text
        }
        Task {
            try? await Task.sleep(nanoseconds: 1_550_000_000)
            withAnimation(.easeOut(duration: 0.30)) {
                if self.floatingPopBadge == text {
                    self.floatingPopBadge = nil
                }
            }
        }
    }

    private func metaphorText(for bytes: Int64) -> String? {
        let mb = Double(bytes) / (1024.0 * 1024.0)
        if mb >= 1200 {
            let movies = max(1, Int(round(mb / 1200.0)))
            return language.t("영화 \(movies)편 무게 비움!", "Freed ~\(movies) HD movie(s)!")
        } else if mb >= 30 {
            let photos = max(10, Int(round(mb / 3.0)))
            return language.t("사진 \(photos)장 무게 홱!", "Freed ~\(photos) photos!")
        } else if mb >= 2 {
            let str = ByteCountFormatter.hwaekString(bytes)
            return language.t("-\(str) 깔끔하게 비움!", "-\(str) peeled clean!")
        }
        return nil
    }
}
