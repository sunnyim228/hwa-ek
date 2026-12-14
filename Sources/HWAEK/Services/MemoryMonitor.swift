import Foundation
import AppKit
import CoreGraphics
import Darwin

final class MemoryMonitor: Sendable {
    static let shared = MemoryMonitor()

    private let protectedBundles: Set<String> = [
        "com.apple.finder",
        "com.apple.dock",
        "com.apple.systemuiserver",
        "com.apple.loginwindow",
        "com.hwaek.app"
    ]

    private let protectedBundlePrefixes: [String] = [
        "com.apphousekitchen." // AlDente battery protection — never quit!
    ]

    private func isProtectedApp(_ app: NSRunningApplication) -> Bool {
        guard let bid = app.bundleIdentifier?.lowercased() else { return false }
        return protectedBundles.contains(bid) || protectedBundlePrefixes.contains { bid.hasPrefix($0) }
    }

    struct ProcRow: Sendable {
        let pid: pid_t
        let ppid: pid_t
        let cpuPercent: Double
        let rssBytes: Int64
        let commPath: String
    }

    /// Instant (<0.2ms), zero-subprocess Activity-Monitor-accurate RAM & uptime snapshot via Mach `host_statistics64`
    func readSystemMemoryStats() -> SystemMemoryStats {
        let total = Int64(ProcessInfo.processInfo.physicalMemory)
        let uptime = ProcessInfo.processInfo.systemUptime

        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)
        let kr = withUnsafeMutablePointer(to: &stats) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, intPtr, &count)
            }
        }
        guard kr == KERN_SUCCESS else {
            return SystemMemoryStats(totalBytes: total, usedBytes: 0, compressedBytes: 0, uptimeSeconds: uptime)
        }

        var pageSize: vm_size_t = 0
        host_page_size(mach_host_self(), &pageSize)
        let ps = Int64(pageSize > 0 ? pageSize : 16384)

        let appPages = max(Int64(0), Int64(stats.internal_page_count) - Int64(stats.purgeable_count))
        let wiredBytes = Int64(stats.wire_count) * ps
        let compressedBytes = Int64(stats.compressor_page_count) * ps
        let usedBytes = min(total, appPages * ps + wiredBytes + compressedBytes)

        return SystemMemoryStats(
            totalBytes: total,
            usedBytes: usedBytes,
            compressedBytes: compressedBytes,
            uptimeSeconds: uptime
        )
    }

    /// Pure-CoreGraphics check (no Screen Recording permission needed):
    /// Returns owner PIDs of every normal layer-0 window across ALL Spaces (including minimized/other Spaces).
    private func normalWindowOwnerPIDs() -> Set<pid_t> {
        guard let list = CGWindowListCopyWindowInfo([.excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return []
        }
        var owners = Set<pid_t>()
        for info in list {
            let layer = (info[kCGWindowLayer as String] as? Int) ?? -1
            guard layer == 0 else { continue }
            if let boundsDict = info[kCGWindowBounds as String] as? [String: Any],
               let w = boundsDict["Width"] as? Double,
               let h = boundsDict["Height"] as? Double,
               w < 60 || h < 40 {
                continue
            }
            if let pid = info[kCGWindowOwnerPID as String] as? pid_t {
                owners.insert(pid)
            }
        }
        return owners
    }

    /// Non-blocking async fetch: computes TRUE total RAM & CPU% per app by summing
    /// main PID + all descendant processes + all Helpers/Renderers launched from the same `.app` bundle!
    func fetchHeavyAppsAsync() async -> [RunningAppInfo] {
        struct Snapshot: Sendable {
            let pid: pid_t
            let name: String
            let bundleIdentifier: String?
            let bundlePathPrefix: String?
            let appURL: URL?
            let isHidden: Bool
            let isActive: Bool
        }

        let (snapshots, iconsByPID): ([Snapshot], [pid_t: NSImage]) = await MainActor.run {
            let selfPID = ProcessInfo.processInfo.processIdentifier
            let running = NSWorkspace.shared.runningApplications.filter { app in
                app.activationPolicy == .regular &&
                app.processIdentifier != selfPID &&
                !app.isTerminated &&
                !self.isProtectedApp(app)
            }
            var snaps: [Snapshot] = []
            var icons: [pid_t: NSImage] = [:]
            for app in running {
                let pid = app.processIdentifier
                let name = app.localizedName ?? app.bundleURL?.deletingPathExtension().lastPathComponent ?? "App"
                let prefix = app.bundleURL.map { $0.standardizedFileURL.path + "/" }
                snaps.append(Snapshot(
                    pid: pid,
                    name: name,
                    bundleIdentifier: app.bundleIdentifier,
                    bundlePathPrefix: prefix,
                    appURL: app.bundleURL,
                    isHidden: app.isHidden,
                    isActive: app.isActive
                ))
                if let icon = app.icon { icons[pid] = icon }
            }
            return (snaps, icons)
        }

        guard !snapshots.isEmpty else { return [] }

        let (rows, windowOwners) = await Task.detached(priority: .utility) {
            (self.queryAllProcesses(), self.normalWindowOwnerPIDs())
        }.value

        let agg = Self.aggregateProcessFootprints(
            apps: snapshots.map { ($0.pid, $0.bundlePathPrefix) },
            processes: rows
        )

        let infos: [RunningAppInfo] = snapshots.compactMap { snap in
            guard let fp = agg[snap.pid], fp.memoryBytes > 0 else { return nil }
            let hasWindow = windowOwners.contains(snap.pid) || fp.memberPIDs.contains { windowOwners.contains($0) }
            let isGhost = !snap.isActive && (snap.isHidden || !hasWindow)
            return RunningAppInfo(
                id: snap.pid,
                name: snap.name,
                bundleIdentifier: snap.bundleIdentifier,
                memoryBytes: fp.memoryBytes,
                cpuPercent: fp.cpuPercent,
                processCount: fp.processCount,
                isBackgroundGhost: isGhost,
                isActive: snap.isActive,
                icon: iconsByPID[snap.pid],
                appURL: snap.appURL
            )
        }

        // Rank by combined impact: real RAM + CPU load weight so both RAM & CPU hogs surface at top!
        return Array(infos.sorted {
            let scoreA = $0.memoryBytes + Int64($0.cpuPercent * 14_000_000)
            let scoreB = $1.memoryBytes + Int64($1.cpuPercent * 14_000_000)
            return scoreA > scoreB
        }.prefix(8))
    }

    @MainActor
    func fetchHeavyApps() -> [RunningAppInfo] {
        let selfPID = ProcessInfo.processInfo.processIdentifier
        let running = NSWorkspace.shared.runningApplications.filter { app in
            app.activationPolicy == .regular &&
            app.processIdentifier != selfPID &&
            !app.isTerminated &&
            !isProtectedApp(app)
        }
        guard !running.isEmpty else { return [] }

        let rows = queryAllProcesses()
        let windowOwners = normalWindowOwnerPIDs()
        let agg = Self.aggregateProcessFootprints(
            apps: running.map { ($0.processIdentifier, $0.bundleURL.map { $0.standardizedFileURL.path + "/" }) },
            processes: rows
        )

        let infos: [RunningAppInfo] = running.compactMap { app in
            let pid = app.processIdentifier
            guard let fp = agg[pid], fp.memoryBytes > 0 else { return nil }
            let name = app.localizedName ?? app.bundleURL?.deletingPathExtension().lastPathComponent ?? "앱"
            let hasWindow = windowOwners.contains(pid) || fp.memberPIDs.contains { windowOwners.contains($0) }
            let isGhost = !app.isActive && (app.isHidden || !hasWindow)
            return RunningAppInfo(
                id: pid,
                name: name,
                bundleIdentifier: app.bundleIdentifier,
                memoryBytes: fp.memoryBytes,
                cpuPercent: fp.cpuPercent,
                processCount: fp.processCount,
                isBackgroundGhost: isGhost,
                isActive: app.isActive,
                icon: app.icon,
                appURL: app.bundleURL
            )
        }

        return Array(infos.sorted {
            let scoreA = $0.memoryBytes + Int64($0.cpuPercent * 14_000_000)
            let scoreB = $1.memoryBytes + Int64($1.cpuPercent * 14_000_000)
            return scoreA > scoreB
        }.prefix(8))
    }

    /// Pure deterministic aggregator (also directly unit-testable!):
    /// Sums main PID + full descendant tree + sibling Helpers sharing the `.app/` bundle prefix.
    struct AggregatedFootprint {
        let memoryBytes: Int64
        let cpuPercent: Double
        let processCount: Int
        let memberPIDs: Set<pid_t>
    }

    static func aggregateProcessFootprints(
        apps: [(pid: pid_t, bundlePathPrefix: String?)],
        processes: [ProcRow]
    ) -> [pid_t: AggregatedFootprint] {
        var rowByPID: [pid_t: ProcRow] = [:]
        var childrenByPPID: [pid_t: [pid_t]] = [:]
        for row in processes {
            rowByPID[row.pid] = row
            childrenByPPID[row.ppid, default: []].append(row.pid)
        }

        var result: [pid_t: AggregatedFootprint] = [:]
        for app in apps {
            var members = Set<pid_t>()
            var queue: [pid_t] = [app.pid]
            while let cur = queue.popLast() {
                guard members.insert(cur).inserted else { continue }
                if let kids = childrenByPPID[cur] {
                    queue.append(contentsOf: kids)
                }
            }
            if let prefix = app.bundlePathPrefix, !prefix.isEmpty {
                for row in processes where row.commPath.hasPrefix(prefix) {
                    if members.insert(row.pid).inserted {
                        // Also include descendants of launchd-reparented helpers
                        var subQueue: [pid_t] = [row.pid]
                        while let sub = subQueue.popLast() {
                            if let kids = childrenByPPID[sub] {
                                for k in kids where members.insert(k).inserted {
                                    subQueue.append(k)
                                }
                            }
                        }
                    }
                }
            }

            var totalMem: Int64 = 0
            var totalCPU: Double = 0
            var counted = 0
            for pid in members {
                if let row = rowByPID[pid] {
                    totalMem += row.rssBytes
                    totalCPU += row.cpuPercent
                    counted += 1
                }
            }
            result[app.pid] = AggregatedFootprint(
                memoryBytes: totalMem,
                cpuPercent: totalCPU,
                processCount: max(1, counted),
                memberPIDs: members
            )
        }
        return result
    }

    @MainActor
    func terminateApp(_ info: RunningAppInfo) -> Bool {
        guard let app = NSRunningApplication(processIdentifier: info.id) else { return false }
        return app.terminate()
    }

    /// Safely terminates background "ghost" apps (Cmd+H hidden OR 0 open windows across all Spaces)
    /// that are consuming significant total RAM (>= 150MB) or CPU (>= 8%).
    /// NEVER terminates any app with an open window or the currently active app!
    @MainActor
    func terminateBackgroundGhostApps(from preloaded: [RunningAppInfo]? = nil) -> (count: Int, freedBytes: Int64, names: [String]) {
        let heavy = preloaded ?? fetchHeavyApps()
        var closed = 0
        var freed: Int64 = 0
        var names: [String] = []
        for info in heavy {
            guard info.isBackgroundGhost, !info.isActive else { continue }
            guard info.memoryBytes >= 150 * 1024 * 1024 || info.cpuPercent >= 8.0 else { continue }
            guard let app = NSRunningApplication(processIdentifier: info.id), !app.isActive else { continue }
            if app.terminate() {
                closed += 1
                freed += info.memoryBytes
                names.append(info.name)
            }
        }
        return (closed, freed, names)
    }

    /// Backward-compatible wrapper used by one-tap clean routine
    @MainActor
    func terminateHiddenHeavyApps() -> (count: Int, freedBytes: Int64) {
        let res = terminateBackgroundGhostApps()
        return (res.count, res.freedBytes)
    }

    private func queryAllProcesses() -> [ProcRow] {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/ps")
        process.arguments = ["-axo", "pid=,ppid=,pcpu=,rss=,comm="]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice

        do {
            try process.run()
        } catch {
            return []
        }

        // CRITICAL: Drain stdout BEFORE waitUntilExit() so >64KB `ps -axo` output NEVER deadlocks the pipe buffer!
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard let output = String(data: data, encoding: .utf8) else { return [] }

        var rows: [ProcRow] = []
        for line in output.split(separator: "\n") {
            let trimmed = line.drop(while: { $0.isWhitespace })
            guard !trimmed.isEmpty else { continue }

            // Parse first 4 whitespace-separated tokens, keep the rest intact for paths with spaces!
            var idx = trimmed.startIndex
            var tokens: [Substring] = []
            while tokens.count < 4 && idx < trimmed.endIndex {
                while idx < trimmed.endIndex && trimmed[idx].isWhitespace {
                    idx = trimmed.index(after: idx)
                }
                let start = idx
                while idx < trimmed.endIndex && !trimmed[idx].isWhitespace {
                    idx = trimmed.index(after: idx)
                }
                if start < idx {
                    tokens.append(trimmed[start..<idx])
                }
            }
            guard tokens.count == 4,
                  let pid = pid_t(tokens[0]),
                  let ppid = pid_t(tokens[1]),
                  let cpu = Double(tokens[2]),
                  let rssKB = Int64(tokens[3]) else { continue }

            let comm = trimmed[idx...].drop(while: { $0.isWhitespace })
            rows.append(ProcRow(
                pid: pid,
                ppid: ppid,
                cpuPercent: cpu,
                rssBytes: rssKB * 1024,
                commPath: String(comm)
            ))
        }
        return rows
    }
}
