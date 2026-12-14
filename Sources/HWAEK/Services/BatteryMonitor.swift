import Foundation
import IOKit.ps

struct BatteryStatus: Equatable {
    let hasBattery: Bool
    let percentage: Int
    let isPluggedIn: Bool
    let isCharging: Bool
    let cycleCount: Int?
    let healthPercent: Int?
    let thermalState: ProcessInfo.ThermalState

    var isWarmOrOvercharged: Bool {
        if thermalState == .serious || thermalState == .critical {
            return true
        }
        return hasBattery && isPluggedIn && isCharging && percentage >= 90
    }

    var symbolName: String {
        if !hasBattery {
            return thermalState == .nominal ? "bolt.fill" : "thermometer.high"
        }
        if isCharging { return "bolt.fill" }
        if isPluggedIn { return "powerplug.fill" }
        return percentage >= 60 ? "battery.75percent" : (percentage >= 25 ? "battery.50percent" : "battery.25percent")
    }

    var shortLabel: String {
        shortLabel(for: .ko)
    }

    func shortLabel(for lang: AppLanguage) -> String {
        if !hasBattery {
            return thermalState == .nominal
                ? lang.t("전원 연결 · 쾌적", "AC Power · Cool")
                : lang.t("맥북 열기 높음", "Mac Running Warm")
        }
        if let health = healthPercent {
            return lang.t("\(percentage)% · 수명 \(health)%", "\(percentage)% · Health \(health)%")
        }
        return "\(percentage)%"
    }

    var adviceText: String? {
        adviceText(for: .ko)
    }

    func adviceText(for lang: AppLanguage) -> String? {
        if thermalState == .serious || thermalState == .critical {
            return lang.t("맥북이 좀 뜨거워요! 무거운 앱을 잠깐 쉬게 할까요?", "Mac is warm — rest heavy background apps?")
        }
        if hasBattery && isPluggedIn && isCharging && percentage >= 92 {
            return lang.t("배터리 \(percentage)% · 알단테·충전기 체크해 볼까요?", "Battery \(percentage)% — check charger / AlDente")
        }
        return nil
    }
}

/// 100% Read-Only Battery & Thermal Monitor — never writes SMC, zero conflict with AlDente!
final class BatteryMonitor: Sendable {
    static let shared = BatteryMonitor()

    func currentStatus() -> BatteryStatus {
        let thermal = ProcessInfo.processInfo.thermalState

        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef],
              !sources.isEmpty else {
            return BatteryStatus(
                hasBattery: false,
                percentage: 100,
                isPluggedIn: true,
                isCharging: false,
                cycleCount: nil,
                healthPercent: nil,
                thermalState: thermal
            )
        }

        var pct = 100
        var plugged = false
        var charging = false
        var foundBattery = false

        for ps in sources {
            guard let desc = IOPSGetPowerSourceDescription(snapshot, ps)?.takeUnretainedValue() as? [String: Any] else {
                continue
            }
            if let type = desc[kIOPSTypeKey as String] as? String, type == kIOPSInternalBatteryType as String {
                foundBattery = true
                let cur = desc[kIOPSCurrentCapacityKey as String] as? Int ?? 100
                let maxCap = max(1, desc[kIOPSMaxCapacityKey as String] as? Int ?? 100)
                pct = min(100, max(0, (cur * 100) / maxCap))
                let state = desc[kIOPSPowerSourceStateKey as String] as? String
                plugged = (state == kIOPSACPowerValue as String)
                charging = (desc[kIOPSIsChargingKey as String] as? Bool) ?? false
                break
            }
        }

        let (cycles, health) = foundBattery ? querySmartBatteryHealth() : (nil, nil)

        return BatteryStatus(
            hasBattery: foundBattery,
            percentage: pct,
            isPluggedIn: plugged,
            isCharging: charging,
            cycleCount: cycles,
            healthPercent: health,
            thermalState: thermal
        )
    }

    private func querySmartBatteryHealth() -> (cycles: Int?, healthPercent: Int?) {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/sbin/ioreg")
        proc.arguments = ["-rn", "AppleSmartBattery", "-d1"]
        let pipe = Pipe()
        proc.standardOutput = pipe
        proc.standardError = FileHandle.nullDevice

        do {
            try proc.run()
        } catch {
            return (nil, nil)
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        proc.waitUntilExit()
        guard let output = String(data: data, encoding: .utf8) else { return (nil, nil) }

        func extractInt(_ key: String) -> Int? {
            let pattern = "\"\(key)\"\\s*=\\s*(\\d+)"
            guard let regex = try? NSRegularExpression(pattern: pattern),
                  let match = regex.firstMatch(in: output, range: NSRange(output.startIndex..., in: output)),
                  let range = Range(match.range(at: 1), in: output) else {
                return nil
            }
            return Int(output[range])
        }

        let cycles = extractInt("CycleCount")
        let design = extractInt("DesignCapacity")
        let rawMax = extractInt("AppleRawMaxCapacity") ?? extractInt("NominalChargeCapacity")
        var health: Int? = nil
        if let d = design, let m = rawMax, d > 0 {
            health = min(100, max(1, Int(round((Double(m) / Double(d)) * 100.0))))
        }
        return (cycles, health)
    }
}
