import Foundation
import AppKit
import ServiceManagement

final class MorningScheduler {
    static let shared = MorningScheduler()

    private let defaults = UserDefaults.standard
    private let enabledKey = "hwaek.morning.enabled"
    private let hourKey = "hwaek.morning.hour"
    private let minuteKey = "hwaek.morning.minute"
    private let lastFiredDayKey = "hwaek.morning.lastFiredDay"
    private let label = "com.hwaek.morning"

    private var inAppTimer: Timer?
    private var inAppCallback: (@MainActor () -> Void)?

    var isEnabled: Bool {
        get { defaults.bool(forKey: enabledKey) }
        set {
            defaults.set(newValue, forKey: enabledKey)
            syncLaunchAgent()
        }
    }

    var hour: Int {
        get { defaults.object(forKey: hourKey) as? Int ?? 9 }
        set {
            defaults.set(newValue, forKey: hourKey)
            if isEnabled { syncLaunchAgent() }
        }
    }

    var minute: Int {
        get { defaults.object(forKey: minuteKey) as? Int ?? 0 }
        set {
            defaults.set(newValue, forKey: minuteKey)
            if isEnabled { syncLaunchAgent() }
        }
    }

    var formattedTime: String {
        String(format: "%02d:%02d", hour, minute)
    }

    // MARK: - Native macOS Launch at Login (SMAppService)

    var isLaunchAtLoginEnabled: Bool {
        guard Bundle.main.bundlePath.hasSuffix(".app") else { return false }
        return SMAppService.mainApp.status == .enabled
    }

    @discardableResult
    func setLaunchAtLogin(_ enabled: Bool) -> Bool {
        guard Bundle.main.bundlePath.hasSuffix(".app") else { return false }
        do {
            if enabled {
                if SMAppService.mainApp.status != .enabled {
                    try SMAppService.mainApp.register()
                }
            } else {
                if SMAppService.mainApp.status == .enabled {
                    try SMAppService.mainApp.unregister()
                }
            }
            return true
        } catch {
            return false
        }
    }

    // MARK: - Reliable In-App Timer (Fires even while HWAEK is already running!)

    func startInAppMonitor(onTrigger: @escaping @MainActor () -> Void) {
        inAppCallback = onTrigger
        inAppTimer?.invalidate()
        let timer = Timer(timeInterval: 30.0, repeats: true) { [weak self] _ in
            self?.checkInAppTrigger()
        }
        RunLoop.main.add(timer, forMode: .common)
        inAppTimer = timer
    }

    private func checkInAppTrigger() {
        guard isEnabled else { return }
        let now = Date()
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: now)
        guard comps.hour == hour, comps.minute == minute else { return }

        let dayStamp = "\(comps.year ?? 0)-\(comps.month ?? 0)-\(comps.day ?? 0)"
        guard defaults.string(forKey: lastFiredDayKey) != dayStamp else { return }
        defaults.set(dayStamp, forKey: lastFiredDayKey)

        if let cb = inAppCallback {
            Task { @MainActor in cb() }
        }
    }

    // MARK: - LaunchAgent Fallback (Wakes app even if quit)

    private var plistURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents/\(label).plist")
    }

    func syncLaunchAgent() {
        let fm = FileManager.default
        if !isEnabled {
            unloadAgent()
            try? fm.removeItem(at: plistURL)
            return
        }

        let appBundlePath = Bundle.main.bundlePath
        let programArgs: [String]
        if appBundlePath.hasSuffix(".app") {
            programArgs = ["/usr/bin/open", "-a", appBundlePath, "--args", "--morning"]
        } else {
            programArgs = [ProcessInfo.processInfo.arguments[0], "--morning"]
        }

        let plist: [String: Any] = [
            "Label": label,
            "ProgramArguments": programArgs,
            "StartCalendarInterval": [
                "Hour": hour,
                "Minute": minute
            ],
            "RunAtLoad": false
        ]

        let dir = plistURL.deletingLastPathComponent()
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)

        if let data = try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0) {
            unloadAgent()
            try? data.write(to: plistURL, options: .atomic)
            loadAgent()
        }
    }

    private func loadAgent() {
        let uid = getuid()
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        proc.arguments = ["bootstrap", "gui/\(uid)", plistURL.path]
        proc.standardError = Pipe()
        try? proc.run()
        proc.waitUntilExit()
    }

    private func unloadAgent() {
        guard FileManager.default.fileExists(atPath: plistURL.path) else { return }
        let uid = getuid()
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        proc.arguments = ["bootout", "gui/\(uid)", plistURL.path]
        proc.standardError = Pipe()
        try? proc.run()
        proc.waitUntilExit()
    }

    func sendMorningNotification(reclaimableText: String, language: AppLanguage = .ko) {
        let safeMsg = reclaimableText.replacingOccurrences(of: "\"", with: "")
        let title = language.t("hwa-EK! 모닝 청소", "hwa-EK! Morning Care")
        let subtitle = language.t("아침에 한 번 홱! 속 시원하게 비워볼까요?", "One gentle pull to keep your Mac fresh")
        let script = """
        display notification "\(safeMsg)" with title "\(title)" subtitle "\(subtitle)" sound name "Pop"
        """
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        proc.arguments = ["-e", script]
        try? proc.run()
    }
}
