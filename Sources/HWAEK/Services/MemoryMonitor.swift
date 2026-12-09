import Foundation
import AppKit

final class MemoryMonitor: Sendable {
    static let shared = MemoryMonitor()

    private let protectedBundles: Set<String> = [
        "com.apple.finder",
        "com.apple.dock",
        "com.apple.systemuiserver",
        "com.apple.loginwindow",
        "com.hwaek.app"
    ]

    /// Non-blocking async fetch: snapshots NSWorkspace on MainActor, runs `/bin/ps` off main thread!
    func fetchHeavyAppsAsync() async -> [RunningAppInfo] {
        struct Snapshot: Sendable {
            let pid: pid_t
            let name: String
            let bundleIdentifier: String?
            let appURL: URL?
        }

        let (snapshots, iconsByPID): ([Snapshot], [pid_t: NSImage]) = await MainActor.run {
            let selfPID = ProcessInfo.processInfo.processIdentifier
            let running = NSWorkspace.shared.runningApplications.filter { app in
                app.activationPolicy == .regular &&
                app.processIdentifier != selfPID &&
                !app.isActive &&
                !app.isTerminated &&
                !(app.bundleIdentifier.map { self.protectedBundles.contains($0) } ?? false)
            }
            var snaps: [Snapshot] = []
            var icons: [pid_t: NSImage] = [:]
            for app in running {
                let pid = app.processIdentifier
                let name = app.localizedName ?? app.bundleURL?.deletingPathExtension().lastPathComponent ?? "App"
                snaps.append(Snapshot(pid: pid, name: name, bundleIdentifier: app.bundleIdentifier, appURL: app.bundleURL))
                if let icon = app.icon { icons[pid] = icon }
            }
            return (snaps, icons)
        }

        guard !snapshots.isEmpty else { return [] }
        let pidList = snapshots.map { String($0.pid) }.joined(separator: ",")
        let rssByPID = await Task.detached(priority: .utility) {
            self.queryRSSBytes(forPIDList: pidList)
        }.value

        let infos: [RunningAppInfo] = snapshots.compactMap { snap in
            let mem = rssByPID[snap.pid] ?? 0
            guard mem > 0 else { return nil }
            return RunningAppInfo(
                id: snap.pid,
                name: snap.name,
                bundleIdentifier: snap.bundleIdentifier,
                memoryBytes: mem,
                icon: iconsByPID[snap.pid],
                appURL: snap.appURL
            )
        }
        return Array(infos.sorted { $0.memoryBytes > $1.memoryBytes }.prefix(8))
    }

    @MainActor
    func fetchHeavyApps() -> [RunningAppInfo] {
        let selfPID = ProcessInfo.processInfo.processIdentifier
        let running = NSWorkspace.shared.runningApplications.filter { app in
            app.activationPolicy == .regular &&
            app.processIdentifier != selfPID &&
            !app.isActive &&
            !app.isTerminated &&
            !(app.bundleIdentifier.map { protectedBundles.contains($0) } ?? false)
        }
        guard !running.isEmpty else { return [] }

        let pidList = running.map { String($0.processIdentifier) }.joined(separator: ",")
        let rssByPID = queryRSSBytes(forPIDList: pidList)

        let infos: [RunningAppInfo] = running.compactMap { app in
            let pid = app.processIdentifier
            let mem = rssByPID[pid] ?? 0
            guard mem > 0 else { return nil }
            let name = app.localizedName ?? app.bundleURL?.deletingPathExtension().lastPathComponent ?? "앱"
            return RunningAppInfo(
                id: pid,
                name: name,
                bundleIdentifier: app.bundleIdentifier,
                memoryBytes: mem,
                icon: app.icon,
                appURL: app.bundleURL
            )
        }

        return Array(infos.sorted { $0.memoryBytes > $1.memoryBytes }.prefix(8))
    }

    @MainActor
    func terminateApp(_ info: RunningAppInfo) -> Bool {
        guard let app = NSRunningApplication(processIdentifier: info.id) else { return false }
        return app.terminate()
    }

    /// Safely terminates ONLY hidden (Cmd+H) non-active heavy apps (>= 350MB) when user enables opt-in
    @MainActor
    func terminateHiddenHeavyApps() -> (count: Int, freedBytes: Int64) {
        let heavy = fetchHeavyApps()
        var closed = 0
        var freed: Int64 = 0
        for info in heavy where info.memoryBytes >= 350 * 1024 * 1024 {
            guard let app = NSRunningApplication(processIdentifier: info.id),
                  app.isHidden,
                  !app.isActive else { continue }
            if app.terminate() {
                closed += 1
                freed += info.memoryBytes
            }
        }
        return (closed, freed)
    }

    private func queryRSSBytes(forPIDList pidList: String) -> [pid_t: Int64] {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/ps")
        process.arguments = ["-o", "pid=,rss=", "-p", pidList]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()

        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return [:]
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard let output = String(data: data, encoding: .utf8) else { return [:] }

        var map: [pid_t: Int64] = [:]
        for line in output.split(separator: "\n") {
            let parts = line.split(whereSeparator: { $0.isWhitespace })
            if parts.count >= 2,
               let pid = pid_t(parts[0]),
               let rssKB = Int64(parts[1]) {
                map[pid] = rssKB * 1024
            }
        }
        return map
    }
}
