import Foundation

enum AppLanguage: String, CaseIterable {
    case ko
    case en

    static func load() -> AppLanguage {
        if let saved = UserDefaults.standard.string(forKey: "hwaek.language"),
           let lang = AppLanguage(rawValue: saved) {
            return lang
        }
        let preferred = Locale.preferredLanguages.first ?? "ko"
        return preferred.hasPrefix("ko") ? .ko : .en
    }

    func save() {
        UserDefaults.standard.set(rawValue, forKey: "hwaek.language")
    }

    var toggleBadge: String {
        self == .ko ? "EN" : "한"
    }

    func t(_ ko: String, _ en: String) -> String {
        self == .ko ? ko : en
    }
}
