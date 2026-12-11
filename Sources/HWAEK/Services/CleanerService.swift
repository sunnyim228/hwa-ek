import Foundation
import AppKit

final class CleanerService: Sendable {
    static let shared = CleanerService()

    func diskOverview() -> DiskOverview {
        // Query user's writable APFS Data volume (not sealed root "/") with POSIX fallback
        let homeURL = FileManager.default.homeDirectoryForCurrentUser
        let vals = try? homeURL.resourceValues(forKeys: [
            .volumeTotalCapacityKey,
            .volumeAvailableCapacityForImportantUsageKey,
            .volumeAvailableCapacityKey
        ])
        var total = Int64(vals?.volumeTotalCapacity ?? 0)
        var avail = vals?.volumeAvailableCapacityForImportantUsage ?? 0
        if avail <= 0 {
            avail = Int64(vals?.volumeAvailableCapacity ?? 0)
        }
        if (total <= 0 || avail <= 0),
           let attrs = try? FileManager.default.attributesOfFileSystem(forPath: homeURL.path) {
            if total <= 0 {
                total = (attrs[.systemSize] as? NSNumber)?.int64Value ?? total
            }
            if avail <= 0 {
                avail = (attrs[.systemFreeSize] as? NSNumber)?.int64Value ?? avail
            }
        }
        return DiskOverview(totalBytes: total, availableBytes: avail)
    }

    /// Moves selected items safely to Trash (or safely clears safe app cache contents / Trash)
    func clean(items: [CleanableItem]) -> CleanupResult {
        let fm = FileManager.default
        var freed: Int64 = 0
        var cleaned = 0
        var failed = 0
        var undoMoves: [UndoMove] = []

        // CRITICAL SAFETY ORDER: Empty pre-existing Trash FIRST so newly trashed
        // files remain intact in Trash and 1-click Undo always works reliably!
        let orderedItems = items.sorted { lhs, rhs in
            let lTrash = (lhs.safeJunkKind == .trash)
            let rTrash = (rhs.safeJunkKind == .trash)
            return lTrash && !rTrash
        }

        for item in orderedItems {
            if item.safeJunkKind == .trash {
                if emptyTrash(at: item.url) {
                    freed += item.sizeBytes
                    cleaned += 1
                } else {
                    failed += 1
                }
                continue
            }

            if item.safeJunkKind == .appCache || item.safeJunkKind == .webCache || item.safeJunkKind == .containerCache || item.safeJunkKind == .devCache || item.safeJunkKind == .mediaCache {
                let (ok, actualFreed) = clearCacheDirectoryContentsHonest(at: item.url, estimatedBytes: item.sizeBytes)
                if ok {
                    freed += actualFreed
                    cleaned += 1
                } else {
                    failed += 1
                }
                continue
            }

            if item.safeJunkKind == .appLogs {
                var logDest: NSURL?
                if (try? fm.trashItem(at: item.url, resultingItemURL: &logDest)) != nil {
                    freed += item.sizeBytes
                    cleaned += 1
                } else {
                    let (ok, actualFreed) = clearCacheDirectoryContentsHonest(at: item.url, estimatedBytes: item.sizeBytes)
                    if ok {
                        freed += actualFreed
                        cleaned += 1
                    } else {
                        failed += 1
                    }
                }
                continue
            }

            // If removing an .app bundle, politely terminate running instance first (CleanMyMac Uninstaller safety!)
            if item.url.pathExtension.lowercased() == "app" {
                terminateRunningAppIfNeeded(at: item.url)
            }

            // All user files, installers, screenshots, downloads, documents, and apps -> SAFE TRASH with Undo tracking!
            var trashedURL: NSURL?
            var itemSucceeded = false
            do {
                try fm.trashItem(at: item.url, resultingItemURL: &trashedURL)
                itemSucceeded = true
                if let dest = trashedURL as URL? {
                    undoMoves.append(UndoMove(originalURL: item.url, currentURL: dest))
                }
            } catch {
                failed += 1
            }

            if itemSucceeded {
                for related in item.relatedURLs {
                    var relDest: NSURL?
                    if (try? fm.trashItem(at: related, resultingItemURL: &relDest)) != nil,
                       let dest = relDest as URL? {
                        undoMoves.append(UndoMove(originalURL: related, currentURL: dest))
                    }
                }
                freed += item.sizeBytes
                cleaned += 1
            }
        }

        let summary: String
        if cleaned == 0 && failed > 0 {
            summary = "권한이 필요해 일부 항목을 비우지 못했어요."
        } else if failed > 0 {
            summary = "\(cleaned)개 (\(ByteCountFormatter.hwaekString(freed))) 홱! 정리"
        } else {
            summary = "\(cleaned)개 · \(ByteCountFormatter.hwaekString(freed)) 홱! 완료"
        }

        let undoBatch = undoMoves.isEmpty ? nil : UndoBatch(
            label: "\(undoMoves.count)개 항목 되돌리기",
            moves: undoMoves
        )

        return CleanupResult(
            freedBytes: freed,
            cleanedCount: cleaned,
            failedCount: failed,
            message: summary,
            undoBatch: undoBatch
        )
    }

    /// Drag-and-Drop Swallow: gobbles dropped files, folders, or .app bundles (+ their Library leftovers!) safely to Trash
    func swallowDroppedURLs(_ urls: [URL]) -> CleanupResult {
        let fm = FileManager.default
        let homePath = fm.homeDirectoryForCurrentUser.standardizedFileURL.path
        let protectedRoots: Set<String> = [
            "/", "/System", "/Applications", "/Library", "/Users",
            homePath,
            "\(homePath)/Desktop",
            "\(homePath)/Documents",
            "\(homePath)/Downloads",
            "\(homePath)/Library"
        ]

        var freed: Int64 = 0
        var cleaned = 0
        var failed = 0
        var leftoverTotal = 0
        var undoMoves: [UndoMove] = []

        for rawURL in urls {
            let url = rawURL.standardizedFileURL
            let path = url.path
            if protectedRoots.contains(path) || path.hasPrefix("/System/") || url.lastPathComponent == "HWAEK.app" {
                failed += 1
                continue
            }

            let baseSize = FileScanner.shared.fileOrDirectorySize(at: url)
            if url.pathExtension.lowercased() == "app" {
                terminateRunningAppIfNeeded(at: url)
            }
            let leftovers = (url.pathExtension == "app") ? FileScanner.shared.findLeftoversForApp(at: url) : []
            let leftoverSize = leftovers.reduce(Int64(0)) { $0 + FileScanner.shared.fileOrDirectorySize(at: $1) }

            var trashedURL: NSURL?
            do {
                try fm.trashItem(at: url, resultingItemURL: &trashedURL)
                if let dest = trashedURL as URL? {
                    undoMoves.append(UndoMove(originalURL: url, currentURL: dest))
                }
                for rel in leftovers {
                    var relDest: NSURL?
                    if (try? fm.trashItem(at: rel, resultingItemURL: &relDest)) != nil,
                       let dest = relDest as URL? {
                        undoMoves.append(UndoMove(originalURL: rel, currentURL: dest))
                        leftoverTotal += 1
                    }
                }
                freed += baseSize + leftoverSize
                cleaned += 1
            } catch {
                failed += 1
            }
        }

        let msg: String
        if cleaned == 0 {
            msg = "보호된 시스템 항목이라 삼키지 않았어요!"
        } else if leftoverTotal > 0 {
            msg = "꿀꺽! 앱+잔여물 \(leftoverTotal)개 (\(ByteCountFormatter.hwaekString(freed))) 홱!"
        } else {
            msg = "꿀꺽! \(cleaned)개 (\(ByteCountFormatter.hwaekString(freed))) 휴지통으로 홱!"
        }

        let undoBatch = undoMoves.isEmpty ? nil : UndoBatch(
            label: "방금 삼킨 \(cleaned)개 되돌리기",
            moves: undoMoves
        )

        return CleanupResult(
            freedBytes: freed,
            cleanedCount: cleaned,
            failedCount: failed,
            message: msg,
            undoBatch: undoBatch
        )
    }

    /// Smart file-type classifier for 1-Second Desktop Auto-Foldering:
    /// Sorts loose Desktop files into clean intuitive folders inside ~/Desktop/홱 정리함/
    static func desktopCategoryFolder(for url: URL) -> String {
        let lowerName = url.lastPathComponent.lowercased()
        let ext = url.pathExtension.lowercased()

        // 1. Screenshots & Screen Recordings (checked first so they don't fall into general images/video!)
        let screenshotPrefixes = [
            "스크린샷", "screenshot", "screen shot", "cleanshot",
            "화면 기록", "screen recording", "캡처", "캡쳐", "capture_"
        ]
        if screenshotPrefixes.contains(where: { lowerName.hasPrefix($0) }) ||
            lowerName.contains("스크린샷 ") || lowerName.contains("screenshot ") {
            return "스크린샷"
        }

        // 2. Images
        let imageExts: Set<String> = [
            "png", "jpg", "jpeg", "heic", "heif", "webp", "gif", "svg",
            "psd", "ai", "eps", "tiff", "tif", "bmp", "ico", "avif",
            "raw", "cr2", "nef", "arw", "dng", "fig"
        ]
        if imageExts.contains(ext) { return "이미지" }

        // 3. Documents
        let docExts: Set<String> = [
            "pdf", "doc", "docx", "hwp", "hwpx", "pages", "txt", "md", "rtf", "rtfd",
            "xls", "xlsx", "numbers", "csv", "tsv", "ppt", "pptx", "key", "epub",
            "odt", "ods", "odp", "json", "xml", "yaml", "yml"
        ]
        if docExts.contains(ext) { return "문서" }

        // 4. Video & Audio
        let mediaExts: Set<String> = [
            "mp4", "mov", "mkv", "avi", "webm", "m4v", "wmv", "flv", "ts",
            "mp3", "wav", "m4a", "aac", "flac", "ogg", "aiff", "aif", "wma"
        ]
        if mediaExts.contains(ext) { return "영상·오디오" }

        // 5. Archives & Installers
        let archiveExts: Set<String> = [
            "zip", "rar", "7z", "tar", "gz", "tgz", "bz2", "xz",
            "dmg", "pkg", "iso", "ipsw", "apk"
        ]
        if archiveExts.contains(ext) { return "압축·설치" }

        return "기타"
    }

    /// 1-Second Smart Desktop Tidy: sorts loose Desktop files by type directly into
    /// ~/Desktop/홱 정리함/{스크린샷, 이미지, 문서, 영상·오디오, 압축·설치, 기타}
    func tidyDesktopIntoFolder(desktopURL: URL? = nil) -> CleanupResult {
        let fm = FileManager.default
        let desktop = desktopURL ?? fm.homeDirectoryForCurrentUser.appendingPathComponent("Desktop")
        guard let entries = try? fm.contentsOfDirectory(
            at: desktop,
            includingPropertiesForKeys: [.isDirectoryKey, .isPackageKey],
            options: [.skipsHiddenFiles]
        ) else {
            return CleanupResult(freedBytes: 0, cleanedCount: 0, failedCount: 1, message: "바탕화면 접근 권한이 필요해요!", undoBatch: nil)
        }

        let looseFiles = entries.filter { url in
            if url.lastPathComponent == "홱 정리함" { return false }
            if url.pathExtension.lowercased() == "app" { return false }
            let vals = try? url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
            // Move loose files and document packages (like .pages/.key), never folders or .app bundles
            return vals?.isDirectory != true || vals?.isPackage == true
        }

        guard !looseFiles.isEmpty else {
            return CleanupResult(freedBytes: 0, cleanedCount: 0, failedCount: 0, message: "바탕화면이 이미 깔끔해요", undoBatch: nil)
        }

        let tidyRoot = desktop.appendingPathComponent("홱 정리함")
        let rootExisted = fm.fileExists(atPath: tidyRoot.path)
        var createdFolders: [URL] = []
        var createdSet = Set<String>()

        if !rootExisted {
            do {
                try fm.createDirectory(at: tidyRoot, withIntermediateDirectories: true)
                createdFolders.append(tidyRoot)
                createdSet.insert(tidyRoot.standardizedFileURL.path)
            } catch {
                return CleanupResult(freedBytes: 0, cleanedCount: 0, failedCount: looseFiles.count, message: "정리 폴더를 만들지 못했어요.", undoBatch: nil)
            }
        }

        var moves: [UndoMove] = []
        var failed = 0
        var usedCategories: [String] = []
        var usedCatSet = Set<String>()

        for file in looseFiles {
            let category = Self.desktopCategoryFolder(for: file)
            let categoryDir = tidyRoot.appendingPathComponent(category)
            let catPath = categoryDir.standardizedFileURL.path

            if !fm.fileExists(atPath: categoryDir.path) {
                do {
                    try fm.createDirectory(at: categoryDir, withIntermediateDirectories: true)
                    if !createdSet.contains(catPath) {
                        createdFolders.append(categoryDir)
                        createdSet.insert(catPath)
                    }
                } catch {
                    failed += 1
                    continue
                }
            }

            var dest = categoryDir.appendingPathComponent(file.lastPathComponent)
            if fm.fileExists(atPath: dest.path) {
                let stem = file.deletingPathExtension().lastPathComponent
                let ext = file.pathExtension
                let unique = ext.isEmpty ? "\(stem)_\(Int(Date().timeIntervalSince1970))" : "\(stem)_\(Int(Date().timeIntervalSince1970)).\(ext)"
                dest = categoryDir.appendingPathComponent(unique)
            }
            do {
                try fm.moveItem(at: file, to: dest)
                moves.append(UndoMove(originalURL: file, currentURL: dest))
                if !usedCatSet.contains(category) {
                    usedCategories.append(category)
                    usedCatSet.insert(category)
                }
            } catch {
                failed += 1
            }
        }

        let undoBatch = moves.isEmpty ? nil : UndoBatch(
            label: "바탕화면 \(moves.count)개 원위치",
            moves: moves,
            createdFolderURLs: createdFolders
        )

        let summaryMsg: String
        if usedCategories.count == 1, let only = usedCategories.first {
            summaryMsg = "바탕화면 \(moves.count)개 → ‘\(only)’ 폴더로 정리 완료"
        } else if !usedCategories.isEmpty {
            let preview = usedCategories.prefix(2).joined(separator: "·")
            let suffix = usedCategories.count > 2 ? " 등" : ""
            summaryMsg = "바탕화면 \(moves.count)개 → \(preview)\(suffix) 자동 분류 완료"
        } else {
            summaryMsg = "바탕화면 \(moves.count)개 → ‘홱 정리함’ 자동 분류 완료"
        }

        return CleanupResult(
            freedBytes: 0,
            cleanedCount: moves.count,
            failedCount: failed,
            message: summaryMsg,
            undoBatch: undoBatch
        )
    }

    /// Restores all items from the most recent Trash or Desktop Tidy batch!
    func undo(batch: UndoBatch) -> Int {
        let fm = FileManager.default
        var restored = 0
        for move in batch.moves {
            guard fm.fileExists(atPath: move.currentURL.path) else { continue }
            var target = move.originalURL
            if fm.fileExists(atPath: target.path) {
                let dir = target.deletingLastPathComponent()
                let stem = target.deletingPathExtension().lastPathComponent
                let ext = target.pathExtension
                target = dir.appendingPathComponent(ext.isEmpty ? "\(stem)_복구" : "\(stem)_복구.\(ext)")
            }
            if (try? fm.moveItem(at: move.currentURL, to: target)) != nil {
                restored += 1
            }
        }
        // Clean up newly created category folders (deepest first, then root if empty!)
        let sortedDirs = batch.createdFolderURLs.sorted { $0.path.count > $1.path.count }
        for dir in sortedDirs {
            if let remaining = try? fm.contentsOfDirectory(atPath: dir.path), remaining.isEmpty {
                try? fm.removeItem(at: dir)
            }
        }
        return restored
    }

    private func terminateRunningAppIfNeeded(at appURL: URL) {
        let stdTarget = appURL.standardizedFileURL.path
        let targetBundleID = Bundle(url: appURL)?.bundleIdentifier
        let matches = NSWorkspace.shared.runningApplications.filter { app in
            if app.isTerminated { return false }
            if let bURL = app.bundleURL, bURL.standardizedFileURL.path == stdTarget { return true }
            if let tid = targetBundleID, !tid.isEmpty, app.bundleIdentifier == tid { return true }
            return false
        }
        guard !matches.isEmpty else { return }
        for app in matches {
            app.terminate()
        }
        // Wait briefly (up to 0.45s) for graceful exit before trashing bundle
        let deadline = Date().addingTimeInterval(0.45)
        while Date() < deadline {
            if matches.allSatisfy({ $0.isTerminated }) { break }
            Thread.sleep(forTimeInterval: 0.05)
        }
    }

    private func clearCacheDirectoryContentsHonest(at folderURL: URL, estimatedBytes: Int64) -> (ok: Bool, freedBytes: Int64) {
        let fm = FileManager.default
        guard let children = try? fm.contentsOfDirectory(at: folderURL, includingPropertiesForKeys: nil) else {
            return (false, 0)
        }
        let beforeSize = FileScanner.shared.directorySize(at: folderURL, maxDepth: 4)
        var removedAny = false
        for child in children {
            do {
                try fm.removeItem(at: child)
                removedAny = true
            } catch {
                // Skip actively locked files gracefully
            }
        }
        let afterSize = FileScanner.shared.directorySize(at: folderURL, maxDepth: 4)
        let honestDelta = max(0, beforeSize - afterSize)
        if removedAny {
            return (true, honestDelta > 0 ? honestDelta : min(estimatedBytes, beforeSize))
        }
        if children.isEmpty {
            return (true, 0)
        }
        return (false, 0)
    }

    private func emptyTrash(at trashURL: URL) -> Bool {
        let fm = FileManager.default
        guard let children = try? fm.contentsOfDirectory(at: trashURL, includingPropertiesForKeys: nil) else {
            return false
        }
        var removedAny = false
        for child in children {
            do {
                try fm.removeItem(at: child)
                removedAny = true
            } catch {
                // Fallback below
            }
        }
        if !removedAny && !children.isEmpty {
            let script = NSAppleScript(source: "tell application \"Finder\" to empty the trash")
            var err: NSDictionary?
            script?.executeAndReturnError(&err)
            return err == nil
        }
        return true
    }
}

extension ByteCountFormatter {
    static func hwaekString(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        formatter.includesUnit = true
        formatter.isAdaptive = true
        return formatter.string(fromByteCount: max(0, bytes))
    }
}
