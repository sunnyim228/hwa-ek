import Foundation
import AppKit

@main
struct VerifyRunner {
    static func main() {
        var passed = 0
        var failed = 0

        func check(_ name: String, _ condition: Bool, _ detail: String = "") {
            if condition {
                passed += 1
                print("PASS: \(name)\(detail.isEmpty ? "" : " — \(detail)")")
            } else {
                failed += 1
                print("FAIL: \(name)\(detail.isEmpty ? "" : " — \(detail)")")
            }
        }

        let fm = FileManager.default
        let tempRoot = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("hwaek_verify_\(ProcessInfo.processInfo.processIdentifier)")
        try? fm.createDirectory(at: tempRoot, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: tempRoot) }

        print("=== HWAEK CleanMyMac-Grade Verification Suite ===")

        // 1. Read-Only Scanner Safety & Apple Cache Protection
        let defaultCfg = HwaekRoutineConfig(
            includeOldClutter: true,
            autoTidyDesktop: true,
            autoQuitHiddenHeavyApps: false,
            emptyTrashOnOneTap: false
        )
        let scan = FileScanner.shared.scanAll(config: defaultCfg)
        let safeItems = scan.itemsByCategory[.safeJunk] ?? []
        let hasProtectedAppleCache = safeItems.contains {
            $0.safeJunkKind == .appCache && $0.url.lastPathComponent.hasPrefix("com.apple.")
        }
        check("Scanner protects Apple system caches (com.apple.*)", !hasProtectedAppleCache,
              "scanned \(safeItems.count) safe junk items, \(scan.looseDesktopCount) loose desktop files")

        // 2. Zero Duplicate Path Double-Counting in safeJunk
        let canonicalPaths = safeItems.map { $0.url.standardizedFileURL.resolvingSymlinksInPath().path }
        let uniquePaths = Set(canonicalPaths)
        check("Zero duplicate cache paths in safeJunk (no double-counting)",
              canonicalPaths.count == uniquePaths.count,
              "\(canonicalPaths.count) items / \(uniquePaths.count) unique paths")

        // 3. Default Config Excludes Permanent Empty Trash for 100% Undo Safety
        let hasTrashInDefault = safeItems.contains { $0.safeJunkKind == .trash }
        check("Default 1-pull config excludes permanent Trash emptying", !hasTrashInDefault)

        // 4. Honest Freed-Bytes Cache Math (reports real delta, not inflated estimate)
        let fakeCacheDir = tempRoot.appendingPathComponent("FakeAppCache")
        try? fm.createDirectory(at: fakeCacheDir, withIntermediateDirectories: true)
        let cacheFile1 = fakeCacheDir.appendingPathComponent("tmp1.bin")
        let cacheFile2 = fakeCacheDir.appendingPathComponent("tmp2.bin")
        try? Data(repeating: 0xAB, count: 4096).write(to: cacheFile1)
        try? Data(repeating: 0xCD, count: 4096).write(to: cacheFile2)

        let inflatedEstimate: Int64 = 500 * 1024 * 1024 // 500MB fake overestimate
        let cacheItem = CleanableItem(
            url: fakeCacheDir,
            name: "FakeApp 캐시",
            nameEn: "FakeApp Cache",
            subtitle: "테스트",
            subtitleEn: "Test",
            sizeBytes: inflatedEstimate,
            category: .safeJunk,
            safeJunkKind: .appCache,
            isSelected: true
        )
        let cacheRes = CleanerService.shared.clean(items: [cacheItem])
        let remainingCache = (try? fm.contentsOfDirectory(atPath: fakeCacheDir.path)) ?? ["err"]
        check("Safe cache clean removes temp contents & keeps folder",
              cacheRes.cleanedCount == 1 && remainingCache.isEmpty && fm.fileExists(atPath: fakeCacheDir.path))
        check("Honest cache byte math rejects inflated estimates",
              cacheRes.freedBytes > 0 && cacheRes.freedBytes < 1024 * 1024,
              "reported honest delta=\(cacheRes.freedBytes)B instead of 500MB")

        // 5. Trash-First Move + 1-Click Undo Round-Trip
        let sampleFile = tempRoot.appendingPathComponent("hwaek_test_installer.dmg")
        let samplePayload = "HWAEK_UNDO_VERIFICATION_PAYLOAD".data(using: .utf8)!
        try? samplePayload.write(to: sampleFile)

        let dmgItem = CleanableItem(
            url: sampleFile,
            name: sampleFile.lastPathComponent,
            subtitle: "테스트 dmg",
            sizeBytes: Int64(samplePayload.count),
            category: .safeJunk,
            safeJunkKind: .installer,
            isSelected: true
        )
        let dmgRes = CleanerService.shared.clean(items: [dmgItem])
        let trashedAway = !fm.fileExists(atPath: sampleFile.path)
        var undoOK = false
        if let batch = dmgRes.undoBatch {
            let restoredCount = CleanerService.shared.undo(batch: batch)
            let restoredData = try? Data(contentsOf: sampleFile)
            undoOK = (restoredCount == 1 && restoredData == samplePayload)
        }
        check("Trash-first move + 1-click Undo restores exact file",
              dmgRes.cleanedCount == 1 && trashedAway && undoOK)

        // 6. Drag-and-Drop System Path Protection Guard
        let dangerousURLs = [
            URL(fileURLWithPath: "/System"),
            URL(fileURLWithPath: "/Applications"),
            fm.homeDirectoryForCurrentUser,
            fm.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
        ]
        let guardRes = CleanerService.shared.swallowDroppedURLs(dangerousURLs)
        check("Drag-and-Drop blocks critical system & home paths",
              guardRes.cleanedCount == 0 && guardRes.failedCount == dangerousURLs.count)

        // 7. Drag-and-Drop Swallow + Undo for normal file
        let dropFile = tempRoot.appendingPathComponent("hwaek_drop_me.txt")
        try? "drop-test".data(using: .utf8)?.write(to: dropFile)
        let dropRes = CleanerService.shared.swallowDroppedURLs([dropFile])
        let dropGone = !fm.fileExists(atPath: dropFile.path)
        var dropRestored = false
        if let batch = dropRes.undoBatch {
            dropRestored = CleanerService.shared.undo(batch: batch) == 1 && fm.fileExists(atPath: dropFile.path)
        }
        check("Drag-and-Drop swallow moves file to Trash & Undo restores it",
              dropRes.cleanedCount == 1 && dropGone && dropRestored)

        // 8. Ignore & Reset Round-Trip (preserves any existing user ignored paths)
        let savedIgnored = Array(FileScanner.loadIgnoredPaths())
        let testIgnoredURL = tempRoot.appendingPathComponent("ignored_sample.mp4")
        FileScanner.addIgnoredPath(testIgnoredURL)
        let addedOK = FileScanner.loadIgnoredPaths().contains(testIgnoredURL.standardizedFileURL.path)
        FileScanner.clearIgnoredPaths()
        let clearedOK = FileScanner.ignoredPathsCount() == 0
        UserDefaults.standard.set(savedIgnored, forKey: "hwaek.ignoredPaths")
        check("Ignore & Reset hidden paths round-trip", addedOK && clearedOK)

        // 9. Read-Only Battery & Thermal Monitor (emoji-free KR/EN)
        let bat = BatteryMonitor.shared.currentStatus()
        let koLabel = bat.shortLabel(for: .ko)
        let enLabel = bat.shortLabel(for: .en)
        let hasStockEmoji = koLabel.contains("⚡") || koLabel.contains("🔋") || koLabel.contains("🔌")
        check("Read-only BatteryMonitor returns valid emoji-free KR/EN status",
              bat.percentage >= 0 && bat.percentage <= 100 && !hasStockEmoji && !enLabel.isEmpty,
              "KR='\(koLabel)', EN='\(enLabel)', icon='\(bat.symbolName)'")

        // 10. Disk Overview
        let disk = CleanerService.shared.diskOverview()
        check("DiskOverview reads live macOS disk capacity",
              disk.totalBytes > 0 && disk.availableBytes > 0,
              "avail \(ByteCountFormatter.hwaekString(disk.availableBytes)) / total \(ByteCountFormatter.hwaekString(disk.totalBytes))")

        // 11. Streak Tracker Persistence Check
        let streak = StreakTracker.shared.currentStats()
        check("StreakTracker reads cleanly", streak.streakDays >= 0 && streak.totalFreedBytes >= 0,
              "streak=\(streak.streakDays)d, totalFreed=\(ByteCountFormatter.hwaekString(streak.totalFreedBytes))")

        // 12. Smart Desktop Auto-Foldering by File Type + Full Undo Cleanup
        let mockDesktop = tempRoot.appendingPathComponent("MockDesktop")
        let keepFolder = mockDesktop.appendingPathComponent("기존폴더")
        try? fm.createDirectory(at: keepFolder, withIntermediateDirectories: true)
        let samples: [(String, String)] = [
            ("스크린샷 2026-12-11.png", "스크린샷"),
            ("vacation.jpg", "이미지"),
            ("proposal.pdf", "문서"),
            ("demo.mp4", "영상·오디오"),
            ("backup.zip", "압축·설치"),
            ("misc.xyz", "기타")
        ]
        for (name, _) in samples {
            try? Data("ok".utf8).write(to: mockDesktop.appendingPathComponent(name))
        }
        let tidyRes = CleanerService.shared.tidyDesktopIntoFolder(desktopURL: mockDesktop)
        let tidyRoot = mockDesktop.appendingPathComponent("홱 정리함")
        let allSortedCorrectly = samples.allSatisfy { (name, cat) in
            fm.fileExists(atPath: tidyRoot.appendingPathComponent(cat).appendingPathComponent(name).path)
        }
        let folderUntouched = fm.fileExists(atPath: keepFolder.path)
        var tidyUndoOK = false
        if let batch = tidyRes.undoBatch {
            let restored = CleanerService.shared.undo(batch: batch)
            let allBack = samples.allSatisfy { (name, _) in
                fm.fileExists(atPath: mockDesktop.appendingPathComponent(name).path)
            }
            let tidyRootRemoved = !fm.fileExists(atPath: tidyRoot.path)
            tidyUndoOK = (restored == samples.count && allBack && tidyRootRemoved)
        }
        check("Smart Desktop auto-foldering sorts by file type & Undo restores cleanly",
              tidyRes.cleanedCount == samples.count && allSortedCorrectly && folderUntouched && tidyUndoOK,
              tidyRes.message)

        // 13. Process-Tree RAM & CPU Aggregator (Main + Descendants + launchd-reparented Helpers, Zero Double-Count)
        let mockProcs: [MemoryMonitor.ProcRow] = [
            .init(pid: 100, ppid: 1, cpuPercent: 5.0, rssBytes: 200 * 1024 * 1024, commPath: "/Applications/Chrome.app/Contents/MacOS/Chrome"),
            .init(pid: 101, ppid: 100, cpuPercent: 12.5, rssBytes: 450 * 1024 * 1024, commPath: "/Applications/Chrome.app/Contents/Helpers/Renderer"),
            .init(pid: 102, ppid: 1, cpuPercent: 4.5, rssBytes: 350 * 1024 * 1024, commPath: "/Applications/Chrome.app/Contents/Helpers/GPU"),
            .init(pid: 103, ppid: 102, cpuPercent: 1.0, rssBytes: 100 * 1024 * 1024, commPath: "/usr/libexec/helper_worker"),
            .init(pid: 200, ppid: 1, cpuPercent: 2.0, rssBytes: 150 * 1024 * 1024, commPath: "/Applications/Notes.app/Contents/MacOS/Notes")
        ]
        let agg = MemoryMonitor.aggregateProcessFootprints(
            apps: [(100, "/Applications/Chrome.app/"), (200, "/Applications/Notes.app/")],
            processes: mockProcs
        )
        let chromeFP = agg[100]
        let expectedChromeRAM: Int64 = (200 + 450 + 350 + 100) * 1024 * 1024
        check("Process-tree aggregator sums main + child + bundle helpers accurately",
              chromeFP?.memoryBytes == expectedChromeRAM &&
              chromeFP?.processCount == 4 &&
              abs((chromeFP?.cpuPercent ?? 0) - 23.0) < 0.01,
              "RAM=\(ByteCountFormatter.hwaekString(chromeFP?.memoryBytes ?? 0)), procs=\(chromeFP?.processCount ?? 0), CPU=\(chromeFP?.cpuPercent ?? 0)%")

        // 14. Live SystemMemoryStats via Mach host_statistics64
        let mem = MemoryMonitor.shared.readSystemMemoryStats()
        check("SystemMemoryStats reads live macOS physical RAM & compressed memory",
              mem.totalBytes > 0 && mem.usedBytes > 0 && mem.usedBytes <= mem.totalBytes,
              "used=\(ByteCountFormatter.hwaekString(mem.usedBytes)) / total=\(ByteCountFormatter.hwaekString(mem.totalBytes)), compressed=\(ByteCountFormatter.hwaekString(mem.compressedBytes))")

        // 15. StartupAgentService Safety: Hides Apple/HWAEK, Protects AlDente, Reversible Pause/Restore (Zero Deletion!)
        let mockAgentsDir = tempRoot.appendingPathComponent("LaunchAgents")
        try? fm.createDirectory(at: mockAgentsDir, withIntermediateDirectories: true)
        func writePlist(_ fileName: String, label: String) {
            let dict: [String: Any] = ["Label": label, "Program": "/usr/bin/true"]
            if let data = try? PropertyListSerialization.data(fromPropertyList: dict, format: .xml, options: 0) {
                try? data.write(to: mockAgentsDir.appendingPathComponent(fileName))
            }
        }
        writePlist("com.apple.system.plist", label: "com.apple.system")
        writePlist("com.hwaek.morning.plist", label: "com.hwaek.morning")
        writePlist("com.apphousekitchen.aldente.plist", label: "com.apphousekitchen.aldente")
        writePlist("com.example.updater.plist", label: "com.example.updater")

        let scannedAgents = StartupAgentService.shared.scanUserLaunchAgents(in: mockAgentsDir)
        let hidesAppleAndHwaek = !scannedAgents.contains { $0.label.hasPrefix("com.apple.") || $0.label.hasPrefix("com.hwaek.") }
        let protectsAldente = scannedAgents.first { $0.label.hasPrefix("com.apphousekitchen.") }?.isProtected == true
        var toggleRoundTripOK = false
        if let updater = scannedAgents.first(where: { $0.label == "com.example.updater" }) {
            let disabledOK = StartupAgentService.shared.setEnabled(false, for: updater, runLaunchctl: false)
            let disabledList = StartupAgentService.shared.scanUserLaunchAgents(in: mockAgentsDir)
            let nowPaused = disabledList.first { $0.label == "com.example.updater" }
            let fileStillExists = nowPaused != nil && fm.fileExists(atPath: nowPaused!.plistURL.path)
            var reenabledOK = false
            if let paused = nowPaused {
                reenabledOK = StartupAgentService.shared.setEnabled(true, for: paused, runLaunchctl: false)
            }
            let finalList = StartupAgentService.shared.scanUserLaunchAgents(in: mockAgentsDir)
            let restoredEnabled = finalList.first { $0.label == "com.example.updater" }?.isEnabled == true
            toggleRoundTripOK = disabledOK && (nowPaused?.isEnabled == false) && fileStillExists && reenabledOK && restoredEnabled
        }
        check("StartupAgentService protects Apple/AlDente & toggles reversibly without deleting plists",
              hidesAppleAndHwaek && protectsAldente && toggleRoundTripOK)

        // 16. Orphaned Leftover Scanner: Strict Zero-False-Positive Safety Check
        let mockLib = tempRoot.appendingPathComponent("MockLibrary")
        let savedState = mockLib.appendingPathComponent("Saved Application State")
        let httpDir = mockLib.appendingPathComponent("HTTPStorages")
        try? fm.createDirectory(at: savedState, withIntermediateDirectories: true)
        try? fm.createDirectory(at: httpDir, withIntermediateDirectories: true)

        let bigDummy = Data(repeating: 0x41, count: 700 * 1024) // 700KB
        func makeStateDir(_ base: URL, _ name: String) {
            let d = base.appendingPathComponent(name)
            try? fm.createDirectory(at: d, withIntermediateDirectories: true)
            try? bigDummy.write(to: d.appendingPathComponent("data.bin"))
        }
        makeStateDir(savedState, "com.removed.oldapp.savedState")     // TRUE orphan -> should detect
        makeStateDir(httpDir, "com.installed.myapp")                  // Installed -> MUST NOT detect
        makeStateDir(httpDir, "com.installed.myapp.helper")           // Helper of installed -> MUST NOT detect
        makeStateDir(savedState, "com.apple.Safari.savedState")       // Apple -> MUST NOT detect
        makeStateDir(httpDir, "com.google.Chrome")                    // Protected ecosystem -> MUST NOT detect

        let mockOrphans = FileScanner.shared.scanOrphanedLeftovers(
            inLibraryURL: mockLib,
            installedBundleIDs: ["com.installed.myapp"]
        )
        check("Orphaned leftover scanner detects removed app state & protects installed/Apple/vendor apps",
              mockOrphans.count == 1 && mockOrphans[0].url.lastPathComponent == "com.removed.oldapp.savedState",
              "detected=\(mockOrphans.map { $0.url.lastPathComponent })")

        // 17. Live Read-Only Audit on Real ~/Library/LaunchAgents (Verify clean parsing & 0 Apple exposure)
        let realAgents = StartupAgentService.shared.scanUserLaunchAgents()
        let realHasApple = realAgents.contains { $0.label.lowercased().hasPrefix("com.apple.") }
        check("Live ~/Library/LaunchAgents scan parses safely with zero Apple system exposure",
              !realHasApple,
              "found \(realAgents.count) user agents: \(realAgents.prefix(5).map { $0.displayName }.joined(separator: ", "))")

        print("\nSummary: \(passed) passed, \(failed) failed")
        exit(failed == 0 ? 0 : 1)
    }
}
