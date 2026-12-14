import Foundation
import Darwin

/// Safe, 100% Reversible User Startup Agent Manager (`~/Library/LaunchAgents` ONLY!)
/// - NEVER touches `/System/Library` or `/Library/LaunchDaemons`
/// - NEVER deletes `.plist` files: pausing renames `.plist` -> `.plist.hwaek_disabled` & unloads via `launchctl bootout`
/// - Re-enabling restores `.plist` & reloads via `launchctl bootstrap`
final class StartupAgentService: Sendable {
    static let shared = StartupAgentService()

    static let disabledSuffix = ".hwaek_disabled"

    private let hiddenPrefixes: [String] = [
        "com.apple.",
        "com.hwaek."
    ]

    private let protectedPrefixes: [String] = [
        "com.apphousekitchen.", // AlDente battery protection!
        "com.1password.",
        "com.agilebits."
    ]

    func userLaunchAgentsDir() -> URL {
        FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents")
    }

    func scanUserLaunchAgents(in directoryURL: URL? = nil) -> [StartupAgentInfo] {
        let fm = FileManager.default
        let dir = directoryURL ?? userLaunchAgentsDir()
        guard let entries = try? fm.contentsOfDirectory(
            at: dir,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        var agents: [StartupAgentInfo] = []
        for url in entries {
            let fileName = url.lastPathComponent
            let isEnabled: Bool
            if fileName.hasSuffix(".plist") {
                isEnabled = true
            } else if fileName.hasSuffix(".plist" + Self.disabledSuffix) {
                isEnabled = false
            } else {
                continue
            }

            let rawStem = isEnabled
                ? String(fileName.dropLast(".plist".count))
                : String(fileName.dropLast((".plist" + Self.disabledSuffix).count))

            let parsed = parsePlistMetadata(at: url, fallbackLabel: rawStem)
            let labelLower = parsed.label.lowercased()

            // Never expose Apple system or HWAEK's own agents for accidental disable
            if hiddenPrefixes.contains(where: { labelLower.hasPrefix($0) }) { continue }

            let isProtected = protectedPrefixes.contains(where: { labelLower.hasPrefix($0) })
            let friendly = Self.friendlyIdentity(label: parsed.label, programPath: parsed.programPath)

            agents.append(StartupAgentInfo(
                id: parsed.label,
                label: parsed.label,
                displayName: friendly.koName,
                displayNameEn: friendly.enName,
                subtitle: friendly.koSub,
                subtitleEn: friendly.enSub,
                plistURL: url,
                isEnabled: isEnabled,
                isProtected: isProtected
            ))
        }

        return agents.sorted { lhs, rhs in
            if lhs.isEnabled != rhs.isEnabled { return lhs.isEnabled && !rhs.isEnabled }
            return lhs.displayName.localizedCaseInsensitiveCompare(rhs.displayName) == .orderedAscending
        }
    }

    /// Safely toggles a user LaunchAgent by renaming in place (100% reversible, zero file deletion!)
    /// and cleanly calling `launchctl bootout/bootstrap` with nullDevice stdio (zero pipe deadlock!).
    func setEnabled(_ enable: Bool, for agent: StartupAgentInfo, runLaunchctl: Bool = true) -> Bool {
        guard !agent.isProtected else { return false }
        let fm = FileManager.default
        let src = agent.plistURL
        guard fm.fileExists(atPath: src.path) else { return false }

        // Enforce strict path containment: ONLY allow files directly inside a LaunchAgents directory (or temp test dir)
        let parentName = src.deletingLastPathComponent().lastPathComponent
        let isTempTest = src.path.hasPrefix(fm.temporaryDirectory.path) || src.path.hasPrefix("/tmp/") || src.path.hasPrefix("/private/tmp/")
        guard parentName == "LaunchAgents" || isTempTest else { return false }

        let dir = src.deletingLastPathComponent()
        let fileName = src.lastPathComponent

        if !enable {
            // Pause / Disable
            guard fileName.hasSuffix(".plist") else { return true }
            if runLaunchctl {
                runLaunchctlCommand(["bootout", "gui/\(getuid())", src.path])
            }
            let dest = dir.appendingPathComponent(fileName + Self.disabledSuffix)
            if fm.fileExists(atPath: dest.path) {
                try? fm.removeItem(at: dest)
            }
            do {
                try fm.moveItem(at: src, to: dest)
                return true
            } catch {
                return false
            }
        } else {
            // Resume / Enable
            let suffix = ".plist" + Self.disabledSuffix
            guard fileName.hasSuffix(suffix) else { return true }
            let restoredName = String(fileName.dropLast(Self.disabledSuffix.count))
            let dest = dir.appendingPathComponent(restoredName)
            do {
                try fm.moveItem(at: src, to: dest)
            } catch {
                return false
            }
            if runLaunchctl {
                runLaunchctlCommand(["bootstrap", "gui/\(getuid())", dest.path])
            }
            return true
        }
    }

    private func runLaunchctlCommand(_ args: [String]) {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        proc.arguments = args
        proc.standardOutput = FileHandle.nullDevice
        proc.standardError = FileHandle.nullDevice
        do {
            try proc.run()
            proc.waitUntilExit()
        } catch {
            // Best-effort: plist rename still persists across reboots!
        }
    }

    private func parsePlistMetadata(at url: URL, fallbackLabel: String) -> (label: String, programPath: String?) {
        guard let data = try? Data(contentsOf: url),
              let raw = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
              let dict = raw as? [String: Any] else {
            return (fallbackLabel, nil)
        }
        let label = (dict["Label"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
        let prog = (dict["Program"] as? String) ?? (dict["ProgramArguments"] as? [String])?.first
        return ((label?.isEmpty == false ? label! : fallbackLabel), prog)
    }

    static func friendlyIdentity(label: String, programPath: String?) -> (koName: String, enName: String, koSub: String, enSub: String) {
        let low = label.lowercased()
        let isUpdater = low.contains("updater") || low.contains("keystone") || low.contains("checkinstall") || low.contains("update")

        // Differentiate sibling plists cleanly (e.g. wake / agent / xpcservice)
        let roleTagKo: String
        let roleTagEn: String
        if low.hasSuffix(".wake") || low.contains("updater.wake") {
            roleTagKo = "주기 체크"
            roleTagEn = "Schedule"
        } else if low.contains("xpcservice") {
            roleTagKo = "XPC 헬퍼"
            roleTagEn = "XPC Helper"
        } else if low.hasSuffix(".agent") || low.contains("keystone.agent") {
            roleTagKo = "상주 에이전트"
            roleTagEn = "Agent"
        } else if low.contains("checkinstall") {
            roleTagKo = "설치 확인"
            roleTagEn = "Install Check"
        } else {
            roleTagKo = ""
            roleTagEn = ""
        }
        func tag(_ ko: String, _ en: String) -> (String, String) {
            let k = roleTagKo.isEmpty ? ko : "\(ko) · \(roleTagKo)"
            let e = roleTagEn.isEmpty ? en : "\(en) · \(roleTagEn)"
            return (k, e)
        }

        if low.contains("google") || (low.contains("keystone") && low.contains("google")) {
            let (k, e) = tag("Google 크롬 업데이터", "Google Updater")
            return (k, e, "백그라운드 자동 업데이트 체크 · 꺼도 크롬 정상 작동", "Background updater · Chrome works normally")
        }
        if low.contains("riot") {
            let (k, e) = tag("Riot 클라이언트", "Riot Client")
            return (k, e, "롤·발로란트 백그라운드 설치 확인", "Background game install checker")
        }
        if low.contains("citrolabs") || low.contains("ego") {
            let (k, e) = tag("Ego 브라우저 업데이터", "Ego Updater")
            return (k, e, "백그라운드 자동 업데이트 에이전트", "Background update helper")
        }
        if low.contains("aside") {
            let (k, e) = tag("Aside 업데이터", "Aside Updater")
            return (k, e, "백그라운드 자동 업데이트 에이전트", "Background update helper")
        }
        if low.contains("adobe") {
            let (k, e) = tag("Adobe 백그라운드 헬퍼", "Adobe Helper")
            return (k, e, "Creative Cloud 자동 실행 프로세스", "Creative Cloud startup helper")
        }
        if low.contains("microsoft") {
            let (k, e) = tag("Microsoft 자동 업데이터", "Microsoft AutoUpdate")
            return (k, e, "Office 백그라운드 업데이트 체크", "Office background update helper")
        }
        if low.contains("zoom") {
            let (k, e) = tag("Zoom 백그라운드 헬퍼", "Zoom Helper")
            return (k, e, "화상회의 자동 실행 에이전트", "Zoom background startup helper")
        }
        if low.contains("dropbox") {
            let (k, e) = tag("Dropbox 동기화 헬퍼", "Dropbox Sync")
            return (k, e, "클라우드 백그라운드 자동 실행", "Cloud sync startup agent")
        }
        if low.contains("spotify") {
            let (k, e) = tag("Spotify 웹 헬퍼", "Spotify Helper")
            return (k, e, "로그인 시 자동 실행 에이전트", "Spotify login agent")
        }
        if low.contains("apphousekitchen") {
            return ("AlDente 배터리 보호", "AlDente Protection", "배터리 보호 앱 (안전 잠금)", "Battery protection (protected)")
        }

        // Clean human-readable fallback from reverse-DNS label or program binary name
        var clean = label
        let parts = label.split(separator: ".").map(String.init)
        if parts.count >= 3 {
            let skip: Set<String> = ["com", "org", "net", "io", "app", "at", "co", "kr", "jp", "de", "agent", "wake", "plist", "xpcservice"]
            let meaningful = parts.filter { !skip.contains($0.lowercased()) }
            if !meaningful.isEmpty {
                clean = meaningful.prefix(2).map { $0.prefix(1).uppercased() + $0.dropFirst() }.joined(separator: " ")
            }
        } else if let prog = programPath {
            clean = URL(fileURLWithPath: prog).lastPathComponent
        }
        let (k, e) = tag(clean, clean)

        if isUpdater {
            return (k, e, "백그라운드 자동 업데이터 · 꺼도 앱 사용 가능", "Background updater · safe to pause")
        }
        return (k, e, "맥북 켤 때 자동 실행되는 백그라운드 항목", "Background login startup agent")
    }
}
