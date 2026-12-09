import Foundation
import CoreServices

final class FileScanner: Sendable {
    static let shared = FileScanner()

    private let protectedCachePrefixes: [String] = [
        "com.apple.",
        "CloudKit",
        "GeoServices",
        "FamilyCircle",
        "PassKit",
        "com.hwaek.",
        "Maps",
        "VoiceTrigger",
        "Siri"
    ]

    private let installerExtensions: Set<String> = ["dmg", "pkg", "mpkg"]
    private let archiveExtensions: Set<String> = ["zip", "tar", "gz", "tgz", "rar", "7z"]
    private let screenshotImageExtensions: Set<String> = ["png", "jpg", "jpeg", "heic", "webp", "mov", "mp4"]

    private let brokenDownloadExtensions: Set<String> = ["crdownload", "download", "part", "opdownload"]

    static func loadIgnoredPaths() -> Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: "hwaek.ignoredPaths") ?? [])
    }

    static func addIgnoredPath(_ url: URL) {
        var current = loadIgnoredPaths()
        current.insert(url.standardizedFileURL.path)
        UserDefaults.standard.set(Array(current), forKey: "hwaek.ignoredPaths")
    }

    static func clearIgnoredPaths() {
        UserDefaults.standard.removeObject(forKey: "hwaek.ignoredPaths")
    }

    static func ignoredPathsCount() -> Int {
        loadIgnoredPaths().count
    }

    struct ScanBundle {
        let itemsByCategory: [CleanupCategory: [CleanableItem]]
        let hasPermissionWarning: Bool
        let looseDesktopCount: Int
    }

    func scanAll(config: HwaekRoutineConfig = .load()) -> ScanBundle {
        var result: [CleanupCategory: [CleanableItem]] = [:]
        var permissionWarning = false

        var promotedPaths = FileScanner.loadIgnoredPaths()
        let (safeItems, safeWarn) = scanSafeJunk(config: config, promotedPaths: &promotedPaths)
        let (shotItems, shotWarn) = scanScreenshots(excluding: promotedPaths)
        let (dlItems, dlWarn) = scanDownloads(excluding: promotedPaths)
        let (docItems, docWarn) = scanDocuments(excluding: promotedPaths)
        let appItems = scanAppsWithLeftovers()
        let looseDesktop = countLooseDesktopFiles()

        permissionWarning = safeWarn || shotWarn || dlWarn || docWarn

        result[.safeJunk] = safeItems
        result[.screenshots] = shotItems
        result[.downloads] = dlItems
        result[.documents] = docItems
        result[.apps] = appItems

        return ScanBundle(
            itemsByCategory: result,
            hasPermissionWarning: permissionWarning,
            looseDesktopCount: looseDesktop
        )
    }

    private func countLooseDesktopFiles() -> Int {
        let fm = FileManager.default
        let desktop = fm.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
        guard let entries = try? fm.contentsOfDirectory(
            at: desktop,
            includingPropertiesForKeys: [.isDirectoryKey, .isPackageKey],
            options: [.skipsHiddenFiles]
        ) else { return 0 }
        return entries.filter { url in
            if url.lastPathComponent == "홱 정리함" { return false }
            if url.pathExtension.lowercased() == "app" { return false }
            let vals = try? url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
            return vals?.isDirectory != true || vals?.isPackage == true
        }.count
    }

    // MARK: - 1. All-in-One Safe Junk (Zero Duplicates, CleanMyMac-Grade Coverage)

    private func scanSafeJunk(config: HwaekRoutineConfig, promotedPaths: inout Set<String>) -> ([CleanableItem], Bool) {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        var items: [CleanableItem] = []
        var warn = false
        var seenSafePaths = Set<String>()

        func claimSafePath(_ url: URL) -> Bool {
            let std = url.standardizedFileURL.resolvingSymlinksInPath().path
            if seenSafePaths.contains(std) { return false }
            seenSafePaths.insert(std)
            return true
        }

        // A) Trash (OPT-IN ONLY so default 1-pull stays 100% Undo-recoverable!)
        if config.emptyTrashOnOneTap {
            let trashURL = home.appendingPathComponent(".Trash")
            if claimSafePath(trashURL),
               let trashEntries = try? fm.contentsOfDirectory(at: trashURL, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]),
               !trashEntries.isEmpty {
                let trashSize = directorySize(at: trashURL, maxDepth: 4)
                if trashSize > 0 {
                    items.append(CleanableItem(
                        url: trashURL,
                        name: "휴지통 (\(trashEntries.count)개 항목)",
                        nameEn: "Trash (\(trashEntries.count) items)",
                        subtitle: "영구 비우기 옵션 켜짐 · 복구 불가",
                        subtitleEn: "Permanent empty enabled · Cannot undo",
                        sizeBytes: trashSize,
                        category: .safeJunk,
                        safeJunkKind: .trash,
                        isSelected: true
                    ))
                }
            }
        }

        // B) Finished Installers (.dmg / .pkg) in Downloads & Desktop
        for folderName in ["Downloads", "Desktop"] {
            let folderURL = home.appendingPathComponent(folderName)
            guard let contents = try? fm.contentsOfDirectory(
                at: folderURL,
                includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey, .isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) else {
                warn = true
                continue
            }
            for url in contents {
                let ext = url.pathExtension.lowercased()
                guard installerExtensions.contains(ext) else { continue }
                let std = url.standardizedFileURL.path
                if promotedPaths.contains(std) { continue }
                let size = fileOrDirectorySize(at: url)
                guard size > 0 else { continue }
                guard claimSafePath(url) else { continue }
                let mod = modificationDate(of: url)
                promotedPaths.insert(std)
                items.append(CleanableItem(
                    url: url,
                    name: url.lastPathComponent,
                    subtitle: "설치 후 남은 \(ext.uppercased()) 파일 · \(relativeAgeText(mod))",
                    subtitleEn: "Leftover \(ext.uppercased()) installer · \(relativeAgeTextEn(mod))",
                    sizeBytes: size,
                    modifiedDate: mod,
                    category: .safeJunk,
                    safeJunkKind: .installer,
                    isSelected: true
                ))
            }
        }

        // C0) CleanMyMac-grade Developer & Package Manager Caches FIRST (prevents ~/Library/Caches double-counting!)
        let devCacheTargets: [(label: String, labelEn: String, relPath: String)] = [
            ("Xcode 빌드 캐시 (DerivedData)", "Xcode DerivedData", "Library/Developer/Xcode/DerivedData"),
            ("Xcode 프리뷰 캐시", "Xcode Previews Cache", "Library/Developer/Xcode/UserData/Previews"),
            ("iOS 시뮬레이터 캐시", "iOS Simulator Caches", "Library/Developer/CoreSimulator/Caches"),
            ("Homebrew 다운로드 캐시", "Homebrew Cache", "Library/Caches/Homebrew"),
            ("npm 패키지 캐시", "npm Cache", ".npm/_cacache"),
            ("pnpm 스토어 캐시", "pnpm Cache", "Library/pnpm/store"),
            ("Yarn 패키지 캐시", "Yarn Cache", "Library/Caches/Yarn"),
            ("pip 패키지 캐시", "Python pip Cache", "Library/Caches/pip"),
            ("uv 패키지 캐시", "Python uv Cache", "Library/Caches/uv"),
            ("CocoaPods 캐시", "CocoaPods Cache", "Library/Caches/CocoaPods"),
            ("SwiftPM 패키지 캐시", "SwiftPM Cache", "Library/Caches/org.swift.swiftpm"),
            ("Gradle 빌드 캐시", "Gradle Cache", ".gradle/caches"),
            ("Rust Cargo 캐시", "Cargo Registry Cache", ".cargo/registry/cache")
        ]
        for target in devCacheTargets {
            let url = home.appendingPathComponent(target.relPath)
            guard fm.fileExists(atPath: url.path) else { continue }
            guard claimSafePath(url) else { continue }
            let size = directorySize(at: url, maxDepth: 3)
            guard size >= 5 * 1024 * 1024 else { continue }
            items.append(CleanableItem(
                url: url,
                name: target.label,
                nameEn: target.labelEn,
                subtitle: "필요할 때 자동으로 다시 받아지는 개발 캐시",
                subtitleEn: "Regenerable developer & package cache",
                sizeBytes: size,
                modifiedDate: modificationDate(of: url),
                category: .safeJunk,
                safeJunkKind: .devCache,
                isSelected: true
            ))
        }

        // C0-b) CleanMyMac-grade Media & Creative App Caches (Often GBs for creators!)
        let mediaCacheTargets: [(label: String, labelEn: String, relPath: String)] = [
            ("Adobe 미디어 캐시", "Adobe Media Cache", "Library/Application Support/Adobe/Common/Media Cache Files"),
            ("Adobe 미디어 DB 캐시", "Adobe Media Cache DB", "Library/Application Support/Adobe/Common/Media Cache"),
            ("CapCut 임시 캐시", "CapCut Temp Cache", "Movies/CapCut/User Data/Cache"),
            ("카카오톡 임시 캐시", "KakaoTalk Cache", "Library/Containers/com.kakao.KakaoTalkMac/Data/Library/Caches")
        ]
        for target in mediaCacheTargets {
            let url = home.appendingPathComponent(target.relPath)
            guard fm.fileExists(atPath: url.path) else { continue }
            guard claimSafePath(url) else { continue }
            let size = directorySize(at: url, maxDepth: 3)
            guard size >= 5 * 1024 * 1024 else { continue }
            items.append(CleanableItem(
                url: url,
                name: target.label,
                nameEn: target.labelEn,
                subtitle: "원본 파일은 유지되고 임시 렌더·미디어 캐시만 비워요",
                subtitleEn: "Safe regenerable media render cache",
                sizeBytes: size,
                modifiedDate: modificationDate(of: url),
                category: .safeJunk,
                safeJunkKind: .mediaCache,
                isSelected: true
            ))
        }

        // C) Safe User App Caches (~/Library/Caches, non-Apple, >= 1MB, deduplicated!)
        let cachesURL = home.appendingPathComponent("Library/Caches")
        if let cacheEntries = try? fm.contentsOfDirectory(
            at: cachesURL,
            includingPropertiesForKeys: [.isDirectoryKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) {
            var cacheItems: [CleanableItem] = []
            for entry in cacheEntries {
                let name = entry.lastPathComponent
                if protectedCachePrefixes.contains(where: { name.hasPrefix($0) }) { continue }
                if name.hasPrefix(".") { continue }
                guard claimSafePath(entry) else { continue }
                let size = directorySize(at: entry, maxDepth: 3)
                guard size >= 1 * 1024 * 1024 else { continue }
                let friendly = friendlyCacheName(name)
                cacheItems.append(CleanableItem(
                    url: entry,
                    name: "\(friendly) 임시 캐시",
                    nameEn: "\(friendly) Cache",
                    subtitle: "지워도 로그인·데이터는 유지돼요",
                    subtitleEn: "Safe temporary cache · Login stays intact",
                    sizeBytes: size,
                    modifiedDate: modificationDate(of: entry),
                    category: .safeJunk,
                    safeJunkKind: .appCache,
                    isSelected: true
                ))
            }
            cacheItems.sort { $0.sizeBytes > $1.sizeBytes }
            items.append(contentsOf: cacheItems.prefix(25))
        }

        // C2) CleanMyMac-grade Sandboxed App Container Caches (~/Library/Containers/*/Data/Library/Caches, non-Apple, >= 2MB)
        let containersURL = home.appendingPathComponent("Library/Containers")
        if let containerDirs = try? fm.contentsOfDirectory(
            at: containersURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) {
            var containerCaches: [CleanableItem] = []
            for container in containerDirs {
                let name = container.lastPathComponent
                if protectedCachePrefixes.contains(where: { name.hasPrefix($0) }) { continue }
                let cacheDir = container.appendingPathComponent("Data/Library/Caches")
                guard fm.fileExists(atPath: cacheDir.path) else { continue }
                guard claimSafePath(cacheDir) else { continue }
                let size = directorySize(at: cacheDir, maxDepth: 3)
                guard size >= 2 * 1024 * 1024 else { continue }
                let friendly = friendlyCacheName(name)
                containerCaches.append(CleanableItem(
                    url: cacheDir,
                    name: "\(friendly) 컨테이너 캐시",
                    nameEn: "\(friendly) Container Cache",
                    subtitle: "앱 실행 시 자동 재생성되는 안전한 임시 캐시",
                    subtitleEn: "Regenerable sandboxed app cache",
                    sizeBytes: size,
                    modifiedDate: modificationDate(of: cacheDir),
                    category: .safeJunk,
                    safeJunkKind: .containerCache,
                    isSelected: true
                ))
            }
            containerCaches.sort { $0.sizeBytes > $1.sizeBytes }
            items.append(contentsOf: containerCaches.prefix(15))
        }

        // D) Expanded Browser (Multi-Profile + Firefox) & Electron App Web/Code Caches (Regenerable ONLY!)
        var appWebCacheTargets: [(label: String, labelEn: String, relPath: String)] = [
            ("Arc 브라우저 캐시", "Arc Browser Cache", "Library/Application Support/Arc/User Data/Default/Cache"),
            ("Arc 코드 캐시", "Arc Code Cache", "Library/Application Support/Arc/User Data/Default/Code Cache"),
            ("Brave 브라우저 캐시", "Brave Browser Cache", "Library/Application Support/BraveSoftware/Brave-Browser/Default/Cache"),
            ("Brave 코드 캐시", "Brave Code Cache", "Library/Application Support/BraveSoftware/Brave-Browser/Default/Code Cache"),
            ("Edge 브라우저 캐시", "Edge Browser Cache", "Library/Application Support/Microsoft Edge/Default/Cache"),
            ("Whale 브라우저 캐시", "Whale Browser Cache", "Library/Application Support/Naver/Whale/Default/Cache"),
            ("Slack 임시 캐시", "Slack Cache", "Library/Application Support/Slack/Cache"),
            ("Slack 코드 캐시", "Slack Code Cache", "Library/Application Support/Slack/Code Cache"),
            ("Slack GPU 캐시", "Slack GPU Cache", "Library/Application Support/Slack/GPUCache"),
            ("Discord 임시 캐시", "Discord Cache", "Library/Application Support/discord/Cache"),
            ("Discord 코드 캐시", "Discord Code Cache", "Library/Application Support/discord/Code Cache"),
            ("Notion 임시 캐시", "Notion Cache", "Library/Application Support/Notion/Cache"),
            ("Notion 코드 캐시", "Notion Code Cache", "Library/Application Support/Notion/Code Cache"),
            ("Obsidian 임시 캐시", "Obsidian Cache", "Library/Application Support/obsidian/Cache"),
            ("VS Code 캐시", "VS Code Cache", "Library/Application Support/Code/CachedData"),
            ("VS Code 코드 캐시", "VS Code Code Cache", "Library/Application Support/Code/Code Cache"),
            ("Figma 임시 캐시", "Figma Cache", "Library/Application Support/Figma/Cache"),
            ("Figma GPU 캐시", "Figma GPU Cache", "Library/Application Support/Figma/GPUCache"),
            ("Cursor 캐시", "Cursor Cache", "Library/Application Support/Cursor/CachedData"),
            ("Cursor 코드 캐시", "Cursor Code Cache", "Library/Application Support/Cursor/Code Cache"),
            ("Spotify 스트리밍 캐시", "Spotify Stream Cache", "Library/Application Support/Spotify/PersistentCache"),
            ("Zoom 임시 캐시", "Zoom Cache", "Library/Application Support/zoom.us/data")
        ]
        // Add Chrome Default + Profile 1..5
        let chromeProfiles = ["Default", "Profile 1", "Profile 2", "Profile 3", "Profile 4", "Profile 5"]
        for profile in chromeProfiles {
            let tag = profile == "Default" ? "Chrome" : "Chrome (\(profile))"
            appWebCacheTargets.append(("\(tag) 웹 캐시", "\(tag) Web Cache", "Library/Application Support/Google/Chrome/\(profile)/Cache"))
            appWebCacheTargets.append(("\(tag) 코드 캐시", "\(tag) Code Cache", "Library/Application Support/Google/Chrome/\(profile)/Code Cache"))
            appWebCacheTargets.append(("\(tag) GPU 캐시", "\(tag) GPU Cache", "Library/Application Support/Google/Chrome/\(profile)/GPUCache"))
            appWebCacheTargets.append(("\(tag) 서비스워커 캐시", "\(tag) Service Worker Cache", "Library/Application Support/Google/Chrome/\(profile)/Service Worker/CacheStorage"))
        }

        // Firefox Profiles cache2
        let firefoxProfilesDir = home.appendingPathComponent("Library/Caches/Firefox/Profiles")
        if let ffProfiles = try? fm.contentsOfDirectory(at: firefoxProfilesDir, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) {
            for prof in ffProfiles {
                let cache2 = prof.appendingPathComponent("cache2")
                if fm.fileExists(atPath: cache2.path) {
                    let rel = "Library/Caches/Firefox/Profiles/\(prof.lastPathComponent)/cache2"
                    appWebCacheTargets.append(("Firefox 웹 캐시", "Firefox Web Cache", rel))
                }
            }
        }

        for target in appWebCacheTargets {
            let url = home.appendingPathComponent(target.relPath)
            guard fm.fileExists(atPath: url.path) else { continue }
            guard claimSafePath(url) else { continue }
            let size = directorySize(at: url, maxDepth: 3)
            guard size >= 2 * 1024 * 1024 else { continue }
            items.append(CleanableItem(
                url: url,
                name: target.label,
                nameEn: target.labelEn,
                subtitle: "로그인·북마크 영향 없는 재생성 가능 캐시",
                subtitleEn: "Regenerable web cache · Bookmarks safe",
                sizeBytes: size,
                modifiedDate: modificationDate(of: url),
                category: .safeJunk,
                safeJunkKind: .webCache,
                isSelected: true
            ))
        }

        // E) Old User Logs & Crash Reports (~/Library/Logs, >= 2MB)
        let logsURL = home.appendingPathComponent("Library/Logs")
        if let logEntries = try? fm.contentsOfDirectory(
            at: logsURL,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) {
            for entry in logEntries {
                let name = entry.lastPathComponent
                if name.hasPrefix("com.apple.") || name == "DiagnosticReports" { continue }
                guard claimSafePath(entry) else { continue }
                let size = fileOrDirectorySize(at: entry)
                guard size >= 2 * 1024 * 1024 else { continue }
                let friendly = friendlyCacheName(name)
                items.append(CleanableItem(
                    url: entry,
                    name: "\(friendly) 로그 기록",
                    nameEn: "\(friendly) Logs",
                    subtitle: "쌓여 있던 앱 실행 로그 파일이에요",
                    subtitleEn: "Old app runtime log files",
                    sizeBytes: size,
                    modifiedDate: modificationDate(of: entry),
                    category: .safeJunk,
                    safeJunkKind: .appLogs,
                    isSelected: true
                ))
            }
        }

        // F) Smart One-Tap Routine Clutter (Verified Duplicate Downloads, 30d+ Archives, 7d+ Screenshots)
        if config.includeOldClutter {
            // F1) Verified Duplicate Copies in Downloads ("name (1).ext" ONLY when "name.ext" exists!)
            let dlURL = home.appendingPathComponent("Downloads")
            if let dlFiles = try? fm.contentsOfDirectory(
                at: dlURL,
                includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey, .isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) {
                let existingNames = Set(dlFiles.map { $0.lastPathComponent })
                for url in dlFiles {
                    let std = url.standardizedFileURL.path
                    if promotedPaths.contains(std) { continue }
                    let size = fileOrDirectorySize(at: url)
                    guard size > 0 else { continue }
                    let mod = modificationDate(of: url)

                    if isVerifiedDuplicateCopy(url: url, existingNames: existingNames) {
                        guard claimSafePath(url) else { continue }
                        promotedPaths.insert(std)
                        items.append(CleanableItem(
                            url: url,
                            name: url.lastPathComponent,
                            subtitle: "원본이 이미 있는 중복 사본 · 휴지통 이동",
                            subtitleEn: "Verified duplicate copy · Moves to Trash",
                            sizeBytes: size,
                            modifiedDate: mod,
                            category: .safeJunk,
                            safeJunkKind: .duplicateCopy,
                            isSelected: true
                        ))
                        continue
                    }

                    // F0) Broken / Incomplete downloads older than 1 day (.crdownload, .download, .part)
                    let ext = url.pathExtension.lowercased()
                    if brokenDownloadExtensions.contains(ext) && daysSince(mod) >= 1 {
                        guard claimSafePath(url) else { continue }
                        promotedPaths.insert(std)
                        items.append(CleanableItem(
                            url: url,
                            name: url.lastPathComponent,
                            subtitle: "중단된 미완료 다운로드 · 휴지통 이동",
                            subtitleEn: "Incomplete broken download · Moves to Trash",
                            sizeBytes: size,
                            modifiedDate: mod,
                            category: .safeJunk,
                            safeJunkKind: .brokenDownload,
                            isSelected: true
                        ))
                        continue
                    }

                    // F2) 30+ day old compressed archives in Downloads
                    if archiveExtensions.contains(ext) && daysSince(mod) >= 30 {
                        guard claimSafePath(url) else { continue }
                        promotedPaths.insert(std)
                        items.append(CleanableItem(
                            url: url,
                            name: url.lastPathComponent,
                            subtitle: "\(relativeAgeText(mod)) 오래된 압축파일 · 휴지통 이동",
                            subtitleEn: "Old archive (\(relativeAgeTextEn(mod))) · Moves to Trash",
                            sizeBytes: size,
                            modifiedDate: mod,
                            category: .safeJunk,
                            safeJunkKind: .oldArchive,
                            isSelected: true
                        ))
                    }
                }
            }

            // F3) 7+ day old Screenshots
            for folder in screenshotFolders() {
                guard let contents = try? fm.contentsOfDirectory(
                    at: folder,
                    includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey],
                    options: [.skipsHiddenFiles]
                ) else { continue }
                for url in contents {
                    let std = url.standardizedFileURL.path
                    if promotedPaths.contains(std) { continue }
                    guard isScreenshotFile(url) else { continue }
                    let mod = modificationDate(of: url)
                    guard daysSince(mod) >= 7 else { continue }
                    let size = fileOrDirectorySize(at: url)
                    guard size > 0 else { continue }
                    guard claimSafePath(url) else { continue }
                    promotedPaths.insert(std)
                    items.append(CleanableItem(
                        url: url,
                        name: url.lastPathComponent,
                        subtitle: "\(relativeAgeText(mod)) 오래된 캡쳐 · 휴지통 이동",
                        subtitleEn: "Old screenshot (\(relativeAgeTextEn(mod))) · Moves to Trash",
                        sizeBytes: size,
                        modifiedDate: mod,
                        category: .safeJunk,
                        safeJunkKind: .oldScreenshot,
                        isSelected: true
                    ))
                }
            }
        }

        items.sort { $0.sizeBytes > $1.sizeBytes }
        return (items, warn)
    }

    private func isVerifiedDuplicateCopy(url: URL, existingNames: Set<String>) -> Bool {
        let ext = url.pathExtension
        let stem = url.deletingPathExtension().lastPathComponent
        // Matches "Report (1)", "Report (2)", "Report 복사본", "Report copy"
        let patterns = [
            " \\(\\d+\\)$",
            " 복사본( \\d+)?$",
            " copy( \\d+)?$"
        ]
        for pat in patterns {
            if let regex = try? NSRegularExpression(pattern: pat, options: .caseInsensitive),
               let match = regex.firstMatch(in: stem, range: NSRange(stem.startIndex..., in: stem)),
               let range = Range(match.range, in: stem) {
                let baseStem = String(stem[..<range.lowerBound])
                guard !baseStem.isEmpty else { continue }
                let originalName = ext.isEmpty ? baseStem : "\(baseStem).\(ext)"
                if existingNames.contains(originalName) {
                    return true
                }
            }
        }
        return false
    }

    private func screenshotFolders() -> [URL] {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        var folders: [URL] = []
        if let customPath = UserDefaults(suiteName: "com.apple.screencapture")?.string(forKey: "location") {
            let expanded = NSString(string: customPath).expandingTildeInPath
            let customURL = URL(fileURLWithPath: expanded)
            if fm.fileExists(atPath: customURL.path) {
                folders.append(customURL)
            }
        }
        let desktopURL = home.appendingPathComponent("Desktop")
        if !folders.contains(where: { $0.standardizedFileURL == desktopURL.standardizedFileURL }) {
            folders.append(desktopURL)
        }
        return folders
    }

    // MARK: - 2. Screenshots

    private func scanScreenshots(excluding promotedPaths: Set<String>) -> ([CleanableItem], Bool) {
        let fm = FileManager.default
        let folders = screenshotFolders()

        var items: [CleanableItem] = []
        var seen = promotedPaths
        var warn = false

        for folder in folders {
            guard let contents = try? fm.contentsOfDirectory(
                at: folder,
                includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey, .isRegularFileKey],
                options: [.skipsHiddenFiles]
            ) else {
                warn = true
                continue
            }
            for url in contents {
                let stdPath = url.standardizedFileURL.path
                if seen.contains(stdPath) { continue }
                guard isScreenshotFile(url) else { continue }
                seen.insert(stdPath)
                let size = fileOrDirectorySize(at: url)
                let mod = modificationDate(of: url)
                let ageDays = daysSince(mod)
                items.append(CleanableItem(
                    url: url,
                    name: url.lastPathComponent,
                    subtitle: "\(relativeAgeText(mod)) · \(folder.lastPathComponent)",
                    subtitleEn: "\(relativeAgeTextEn(mod)) · \(folder.lastPathComponent)",
                    sizeBytes: size,
                    modifiedDate: mod,
                    category: .screenshots,
                    isSelected: ageDays >= 7
                ))
            }
        }

        items.sort { ($0.modifiedDate ?? .distantPast) > ($1.modifiedDate ?? .distantPast) }
        return (items, warn)
    }

    private func isScreenshotFile(_ url: URL) -> Bool {
        let ext = url.pathExtension.lowercased()
        guard screenshotImageExtensions.contains(ext) else { return false }

        let name = url.lastPathComponent
        let lower = name.lowercased()
        if lower.hasPrefix("screenshot") ||
           lower.hasPrefix("screen shot") ||
           lower.hasPrefix("screen recording") ||
           name.hasPrefix("스크린샷") ||
           name.hasPrefix("화면 기록") ||
           name.contains("캡처") ||
           name.contains("캡쳐") {
            return true
        }

        // Check macOS Spotlight metadata kMDItemIsScreenCapture
        if let mdItem = MDItemCreateWithURL(kCFAllocatorDefault, url as CFURL),
           let val = MDItemCopyAttribute(mdItem, "kMDItemIsScreenCapture" as CFString) as? NSNumber,
           val.boolValue {
            return true
        }
        return false
    }

    // MARK: - 3. Downloads

    private func scanDownloads(excluding promotedPaths: Set<String>) -> ([CleanableItem], Bool) {
        let fm = FileManager.default
        let dlURL = fm.homeDirectoryForCurrentUser.appendingPathComponent("Downloads")
        guard let contents = try? fm.contentsOfDirectory(
            at: dlURL,
            includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey, .isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return ([], true)
        }

        var items: [CleanableItem] = []
        for url in contents {
            if promotedPaths.contains(url.standardizedFileURL.path) { continue }
            let ext = url.pathExtension.lowercased()
            if installerExtensions.contains(ext) { continue }
            let size = fileOrDirectorySize(at: url)
            let mod = modificationDate(of: url)
            let days = daysSince(mod)
            // Keep Downloads meaningful like CleanMyMac: >= 5MB, or >= 14 days old (>= 200KB), or archives >= 1MB
            let isMeaningful = (size >= 5 * 1024 * 1024)
                || (days >= 14 && size >= 200 * 1024)
                || (archiveExtensions.contains(ext) && size >= 1 * 1024 * 1024)
            guard isMeaningful else { continue }
            items.append(CleanableItem(
                url: url,
                name: url.lastPathComponent,
                subtitle: "다운로드 · \(relativeAgeText(mod))",
                subtitleEn: "Downloads · \(relativeAgeTextEn(mod))",
                sizeBytes: size,
                modifiedDate: mod,
                category: .downloads,
                isSelected: days >= 30
            ))
        }

        items.sort { $0.sizeBytes > $1.sizeBytes }
        return (Array(items.prefix(40)), false)
    }

    // MARK: - 4. CleanMyMac-style Large & Old Files (No tiny 16KB sample-file spam!)

    private func scanDocuments(excluding promotedPaths: Set<String>) -> ([CleanableItem], Bool) {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        let targets: [(url: URL, label: String, labelEn: String)] = [
            (home.appendingPathComponent("Documents"), "문서", "Documents"),
            (home.appendingPathComponent("Desktop"), "바탕화면", "Desktop"),
            (home.appendingPathComponent("Movies"), "동영상", "Movies")
        ]

        var items: [CleanableItem] = []
        var warn = false

        func walkFolder(_ folder: URL, label: String, labelEn: String, depth: Int) {
            guard depth <= 2 else { return }
            guard let contents = try? fm.contentsOfDirectory(
                at: folder,
                includingPropertiesForKeys: [.fileSizeKey, .contentModificationDateKey, .isDirectoryKey, .isPackageKey],
                options: [.skipsHiddenFiles]
            ) else {
                if depth == 0 { warn = true }
                return
            }

            for url in contents {
                let name = url.lastPathComponent
                if name == "홱 정리함" || name == "node_modules" || name == ".git" { continue }
                if promotedPaths.contains(url.standardizedFileURL.path) { continue }
                let ext = url.pathExtension.lowercased()
                if installerExtensions.contains(ext) || ext == "app" { continue }
                if isScreenshotFile(url) { continue }

                let vals = try? url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
                if vals?.isDirectory == true && vals?.isPackage != true {
                    walkFolder(url, label: label, labelEn: labelEn, depth: depth + 1)
                    continue
                }

                let size = fileOrDirectorySize(at: url)
                let mod = modificationDate(of: url)
                let days = daysSince(mod)

                // CleanMyMac "Large & Old Files" threshold:
                // Only surface genuinely meaningful space hogs (>= 10MB, or >= 3MB & unused 60+ days).
                // Eliminates annoying 16KB-200KB sample docs forever!
                guard size >= 10 * 1024 * 1024 || (size >= 3 * 1024 * 1024 && days >= 60) else { continue }
                items.append(CleanableItem(
                    url: url,
                    name: name,
                    subtitle: "\(label) · \(relativeAgeText(mod))",
                    subtitleEn: "\(labelEn) · \(relativeAgeTextEn(mod))",
                    sizeBytes: size,
                    modifiedDate: mod,
                    category: .documents,
                    isSelected: false
                ))
            }
        }

        for target in targets {
            walkFolder(target.url, label: target.label, labelEn: target.labelEn, depth: 0)
        }

        items.sort { $0.sizeBytes > $1.sizeBytes }
        return (Array(items.prefix(30)), warn)
    }

    // MARK: - 5. Unused Apps + Verified Library Leftovers

    private func scanAppsWithLeftovers() -> [CleanableItem] {
        let fm = FileManager.default
        let home = fm.homeDirectoryForCurrentUser
        let appDirs = [
            URL(fileURLWithPath: "/Applications"),
            home.appendingPathComponent("Applications")
        ]

        var items: [CleanableItem] = []

        for dir in appDirs {
            guard let entries = try? fm.contentsOfDirectory(
                at: dir,
                includingPropertiesForKeys: [.contentModificationDateKey],
                options: [.skipsHiddenFiles]
            ) else { continue }

            for url in entries where url.pathExtension == "app" {
                let appName = url.deletingPathExtension().lastPathComponent
                if appName == "HWAEK" { continue }

                let bundle = Bundle(url: url)
                let bundleID = bundle?.bundleIdentifier ?? ""
                // Never list Apple built-in system apps
                if bundleID.hasPrefix("com.apple.") { continue }

                let displayName = (bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
                    ?? (bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String)
                    ?? appName

                let lastUsed = lastUsedDate(of: url)
                // CleanMyMac-style focus: only surface apps truly unused for 30+ days (or never opened),
                // preventing noisy "앱·속도 25" badges for apps you use every day!
                if let lu = lastUsed, daysSince(lu) < 30 {
                    continue
                }
                if FileScanner.loadIgnoredPaths().contains(url.standardizedFileURL.path) {
                    continue
                }
                let leftovers = findSafeAppLeftovers(appName: appName, displayName: displayName, bundleID: bundleID)
                let appSize = directorySize(at: url, maxDepth: 4)
                let leftoverSize = leftovers.reduce(Int64(0)) { $0 + fileOrDirectorySize(at: $1) }
                let totalSize = appSize + leftoverSize

                let usedText: String
                let usedTextEn: String
                if let lu = lastUsed {
                    let days = daysSince(lu)
                    usedText = days == 0 ? "오늘 사용함" : "\(days)일 전 마지막 실행"
                    usedTextEn = days == 0 ? "Used today" : "Last used \(days)d ago"
                } else {
                    usedText = "실행 기록 없음"
                    usedTextEn = "Never opened"
                }
                let leftoverText = leftovers.isEmpty ? "" : " · 잔여물 \(leftovers.count)개 포함"
                let leftoverTextEn = leftovers.isEmpty ? "" : " · +\(leftovers.count) leftovers"

                items.append(CleanableItem(
                    url: url,
                    name: displayName,
                    subtitle: "\(usedText)\(leftoverText)",
                    subtitleEn: "\(usedTextEn)\(leftoverTextEn)",
                    sizeBytes: totalSize,
                    modifiedDate: modificationDate(of: url),
                    lastUsedDate: lastUsed,
                    category: .apps,
                    relatedURLs: leftovers,
                    isSelected: false
                ))
            }
        }

        // Prioritize least-recently-used and larger apps
        items.sort { a, b in
            let aDays = a.lastUsedDate.map { daysSince($0) } ?? 9999
            let bDays = b.lastUsedDate.map { daysSince($0) } ?? 9999
            if (aDays >= 30) != (bDays >= 30) {
                return aDays >= 30
            }
            return a.sizeBytes > b.sizeBytes
        }
        return Array(items.prefix(35))
    }

    /// Public helper for Drag-and-Drop app swallowing!
    func findLeftoversForApp(at appURL: URL) -> [URL] {
        guard appURL.pathExtension == "app" else { return [] }
        let appName = appURL.deletingPathExtension().lastPathComponent
        let bundle = Bundle(url: appURL)
        let bundleID = bundle?.bundleIdentifier ?? ""
        if bundleID.hasPrefix("com.apple.") || appName == "HWAEK" { return [] }
        let displayName = (bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
            ?? (bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String)
            ?? appName
        return findSafeAppLeftovers(appName: appName, displayName: displayName, bundleID: bundleID)
    }

    /// Pearcleaner / PureMac style conservative user-Library leftover matching
    private func findSafeAppLeftovers(appName: String, displayName: String, bundleID: String) -> [URL] {
        let fm = FileManager.default
        let library = fm.homeDirectoryForCurrentUser.appendingPathComponent("Library")
        var found: [URL] = []
        var seen = Set<String>()

        func addIfExists(_ url: URL) {
            let path = url.standardizedFileURL.path
            guard !seen.contains(path), fm.fileExists(atPath: path) else { return }
            seen.insert(path)
            found.append(url)
        }

        let cleanID = bundleID.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanID.isEmpty && !cleanID.hasPrefix("com.apple.") {
            addIfExists(library.appendingPathComponent("Caches/\(cleanID)"))
            addIfExists(library.appendingPathComponent("Application Support/\(cleanID)"))
            addIfExists(library.appendingPathComponent("Preferences/\(cleanID).plist"))
            addIfExists(library.appendingPathComponent("Saved Application State/\(cleanID).savedState"))
            addIfExists(library.appendingPathComponent("Logs/\(cleanID)"))
            addIfExists(library.appendingPathComponent("Containers/\(cleanID)"))
            addIfExists(library.appendingPathComponent("HTTPStorages/\(cleanID)"))
            addIfExists(library.appendingPathComponent("WebKit/\(cleanID)"))
        }

        // Exact app-name matches only (safe, avoids false positives on short words)
        let candidateNames = Set([appName, displayName]).filter { $0.count >= 4 }
        for name in candidateNames {
            addIfExists(library.appendingPathComponent("Application Support/\(name)"))
            addIfExists(library.appendingPathComponent("Caches/\(name)"))
            addIfExists(library.appendingPathComponent("Logs/\(name)"))
        }

        return found
    }

    // MARK: - Helpers

    private func lastUsedDate(of url: URL) -> Date? {
        if let mdItem = MDItemCreateWithURL(kCFAllocatorDefault, url as CFURL),
           let date = MDItemCopyAttribute(mdItem, kMDItemLastUsedDate) as? Date {
            return date
        }
        return (try? url.resourceValues(forKeys: [.contentAccessDateKey]))?.contentAccessDate
    }

    private func modificationDate(of url: URL) -> Date? {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
    }

    private func daysSince(_ date: Date?) -> Int {
        guard let date else { return 0 }
        return max(0, Calendar.current.dateComponents([.day], from: date, to: Date()).day ?? 0)
    }

    private func relativeAgeText(_ date: Date?) -> String {
        guard let date else { return "날짜 정보 없음" }
        let days = daysSince(date)
        if days == 0 { return "오늘" }
        if days == 1 { return "어제" }
        if days < 30 { return "\(days)일 전" }
        let months = days / 30
        return "\(months)개월 전"
    }

    private func relativeAgeTextEn(_ date: Date?) -> String {
        guard let date else { return "Unknown date" }
        let days = daysSince(date)
        if days == 0 { return "Today" }
        if days == 1 { return "Yesterday" }
        if days < 30 { return "\(days)d ago" }
        let months = days / 30
        return "\(months)mo ago"
    }

    private func friendlyCacheName(_ raw: String) -> String {
        let map: [(String, String)] = [
            ("Google", "Chrome / Google"),
            ("com.google.Chrome", "Chrome"),
            ("com.kakao.KakaoTalkMac", "카카오톡"),
            ("com.tinyspeck.slackmacgap", "Slack"),
            ("notion.id", "Notion"),
            ("com.spotify.client", "Spotify"),
            ("com.microsoft.VSCode", "VS Code"),
            ("com.hnc.Discord", "Discord"),
            ("com.figma.Desktop", "Figma"),
            ("com.openai.chat", "ChatGPT"),
            ("com.anthropic.claudefordesktop", "Claude"),
            ("Homebrew", "Homebrew"),
            ("pip", "Python (pip)"),
            ("Yarn", "Yarn"),
            ("typescript", "TypeScript"),
            ("node-gyp", "Node.js")
        ]
        for (prefix, label) in map {
            if raw.localizedCaseInsensitiveContains(prefix) { return label }
        }
        let parts = raw.split(separator: ".")
        if parts.count >= 3, let last = parts.last {
            return String(last)
        }
        return raw
    }

    func fileOrDirectorySize(at url: URL) -> Int64 {
        let vals = try? url.resourceValues(forKeys: [.isDirectoryKey, .totalFileAllocatedSizeKey, .fileSizeKey])
        if vals?.isDirectory == true {
            return directorySize(at: url, maxDepth: 4)
        }
        return Int64(vals?.totalFileAllocatedSize ?? vals?.fileSize ?? 0)
    }

    func directorySize(at url: URL, maxDepth: Int) -> Int64 {
        let fm = FileManager.default
        guard let enumerator = fm.enumerator(
            at: url,
            includingPropertiesForKeys: [.isRegularFileKey, .totalFileAllocatedSizeKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return 0 }

        var total: Int64 = 0
        var count = 0
        let baseDepth = url.pathComponents.count

        for case let fileURL as URL in enumerator {
            count += 1
            if count > 4000 { break } // Keep scans fast and snappy
            if fileURL.pathComponents.count - baseDepth > maxDepth {
                enumerator.skipDescendants()
                continue
            }
            if let vals = try? fileURL.resourceValues(forKeys: [.isRegularFileKey, .totalFileAllocatedSizeKey, .fileSizeKey]),
               vals.isRegularFile == true {
                total += Int64(vals.totalFileAllocatedSize ?? vals.fileSize ?? 0)
            }
        }
        return total
    }
}
