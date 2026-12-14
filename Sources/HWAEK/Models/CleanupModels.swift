import Foundation
import AppKit

enum BotMood: Equatable {
    case scanning
    case overloaded
    case hot
    case idle
    case hungry
    case blasting
    case clean
    case airpods
    case iphone
    case sleepy

    var imageName: String {
        switch self {
        case .scanning: return "hwaek_vision"
        case .overloaded: return "hwaek_overloaded"
        case .hot: return "hwaek_hot"
        case .hungry, .blasting: return "hwaek_blast"
        case .idle: return "hwaek_idle"
        case .clean: return "hwaek_clean"
        case .airpods: return "hwaek_airpods"
        case .iphone: return "hwaek_iphone"
        case .sleepy: return "hwaek_ipad_sleepy"
        }
    }
}

enum DrawerTab: String, CaseIterable, Identifiable {
    case files
    case apps

    var id: String { rawValue }

    var title: String {
        switch self {
        case .files: return "큰 파일"
        case .apps: return "무거운 앱"
        }
    }

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .files: return lang.t("큰 파일", "Big Files")
        case .apps: return lang.t("무거운 앱", "Heavy Apps")
        }
    }

    var icon: String {
        switch self {
        case .files: return "folder.fill"
        case .apps: return "flame.fill"
        }
    }

    var hint: String {
        switch self {
        case .files:
            return "캡쳐·다운로드·오래된 대용량 파일 중 필요한 것만 미리 보고 비워요."
        case .apps:
            return "지금 무거운 앱을 종료하거나 오래 안 쓴 앱을 정리해요."
        }
    }
}

enum CleanupCategory: String, CaseIterable, Identifiable {
    case safeJunk
    case screenshots
    case downloads
    case documents
    case apps
    case heavyApps

    var id: String { rawValue }

    var shortTitle: String {
        switch self {
        case .safeJunk: return "안전 찌꺼기"
        case .screenshots: return "캡쳐"
        case .downloads: return "다운로드"
        case .documents: return "서류"
        case .apps: return "안 쓰는 앱"
        case .heavyApps: return "무거운 앱"
        }
    }

    var emoji: String {
        switch self {
        case .safeJunk: return "🟢"
        case .screenshots: return "📸"
        case .downloads: return "📦"
        case .documents: return "📄"
        case .apps: return "🧩"
        case .heavyApps: return "🔥"
        }
    }

    var systemIcon: String {
        switch self {
        case .safeJunk: return "sparkles"
        case .screenshots: return "camera.viewfinder"
        case .downloads: return "arrow.down.circle.fill"
        case .documents: return "doc.text.fill"
        case .apps: return "app.badge.checkmark"
        case .heavyApps: return "flame.fill"
        }
    }

    var isAutoSafe: Bool {
        self == .safeJunk
    }

    var beginnerHint: String {
        switch self {
        case .safeJunk:
            return "임시 캐시·설치 끝난 dmg·휴지통이에요. 바로 비워도 내 파일이나 로그인은 안전해요!"
        case .screenshots:
            return "바탕화면·캡쳐 폴더에 쌓인 스크린샷이에요. 미리 보고 필요 없는 것만 홱! 휴지통으로 보내요."
        case .downloads:
            return "다운로드 폴더의 오래된 파일과 압축 파일이에요. 선택한 항목만 안전하게 휴지통으로 이동해요."
        case .documents:
            return "문서·바탕화면의 용량이 크거나 오래 안 연 파일이에요. 실수해도 휴지통에서 복구할 수 있어요."
        case .apps:
            return "설치된 앱과 숨어 있던 캐시·설정 잔여물을 한 번에 묶어 찾았어요. 앱과 찌꺼기를 함께 정리해요."
        case .heavyApps:
            return "지금 맥북 메모리를 많이 쓰고 있는 앱이에요. 안 쓰는 앱을 종료하면 맥북이 바로 가벼워져요!"
        }
    }
}

enum SafeJunkKind: String {
    case appCache = "앱 임시 캐시"
    case containerCache = "앱 컨테이너 캐시"
    case webCache = "브라우저·앱 웹 캐시"
    case devCache = "개발·패키지 캐시"
    case mediaCache = "영상·편집 임시 캐시"
    case appLogs = "오래된 로그·리포트"
    case brokenDownload = "미완료 다운로드"
    case installer = "설치 끝난 파일 (.dmg/.pkg)"
    case duplicateCopy = "중복 다운로드 사본"
    case oldArchive = "오래된 압축 파일"
    case oldScreenshot = "7일 지난 스크린샷"
    case orphanedLeftover = "지운 앱 고아 찌꺼기"
    case trash = "휴지통 비우기"

    func title(for lang: AppLanguage) -> String {
        switch self {
        case .appCache: return lang.t("앱 임시 캐시", "App Caches")
        case .containerCache: return lang.t("컨테이너 캐시", "Container Caches")
        case .webCache: return lang.t("브라우저·웹 캐시", "Browser & Web Caches")
        case .devCache: return lang.t("개발·패키지 캐시", "Developer Caches")
        case .mediaCache: return lang.t("영상·편집 캐시", "Media & Creative Caches")
        case .appLogs: return lang.t("앱 로그·리포트", "App Logs & Reports")
        case .brokenDownload: return lang.t("미완료 다운로드", "Broken Downloads")
        case .installer: return lang.t("설치 끝난 파일", "Finished Installers")
        case .duplicateCopy: return lang.t("중복 다운로드 사본", "Duplicate Copies")
        case .oldArchive: return lang.t("오래된 압축 파일", "Old Archives (30d+)")
        case .oldScreenshot: return lang.t("7일 지난 스크린샷", "Old Screenshots (7d+)")
        case .orphanedLeftover: return lang.t("지운 앱 고아 찌꺼기", "Orphaned Leftovers")
        case .trash: return lang.t("휴지통 영구 비우기", "Empty Trash")
        }
    }
}

struct HwaekRoutineConfig: Equatable {
    var includeOldClutter: Bool       // 7일 지난 캡쳐 + 중복 (1) 파일 + 30일 지난 zip
    var autoTidyDesktop: Bool         // 바탕화면 흩어진 파일 -> 홱 정리함 1초 이동
    var autoQuitHiddenHeavyApps: Bool // 숨겨둔(Hidden) 무거운 앱만 안전 종료
    var emptyTrashOnOneTap: Bool      // 기본 OFF: 휴지통 영구 비우기 (선택 옵션)

    static func load() -> HwaekRoutineConfig {
        let d = UserDefaults.standard
        let oldClutter = d.object(forKey: "hwaek.cfg.oldClutter") as? Bool ?? true
        let tidyDesktop = d.object(forKey: "hwaek.cfg.tidyDesktop") as? Bool ?? true
        let quitHidden = d.object(forKey: "hwaek.cfg.quitHidden") as? Bool ?? false
        let emptyTrash = d.object(forKey: "hwaek.cfg.emptyTrash") as? Bool ?? false
        return HwaekRoutineConfig(
            includeOldClutter: oldClutter,
            autoTidyDesktop: tidyDesktop,
            autoQuitHiddenHeavyApps: quitHidden,
            emptyTrashOnOneTap: emptyTrash
        )
    }

    func save() {
        let d = UserDefaults.standard
        d.set(includeOldClutter, forKey: "hwaek.cfg.oldClutter")
        d.set(autoTidyDesktop, forKey: "hwaek.cfg.tidyDesktop")
        d.set(autoQuitHiddenHeavyApps, forKey: "hwaek.cfg.quitHidden")
        d.set(emptyTrashOnOneTap, forKey: "hwaek.cfg.emptyTrash")
    }
}

struct CleanableItem: Identifiable, Hashable {
    let id: UUID
    let url: URL
    let name: String
    let nameEn: String
    let subtitle: String
    let subtitleEn: String
    let sizeBytes: Int64
    let modifiedDate: Date?
    let lastUsedDate: Date?
    let category: CleanupCategory
    let safeJunkKind: SafeJunkKind?
    let relatedURLs: [URL] // For apps: leftover Library paths
    var isSelected: Bool

    init(
        id: UUID = UUID(),
        url: URL,
        name: String,
        nameEn: String = "",
        subtitle: String,
        subtitleEn: String = "",
        sizeBytes: Int64,
        modifiedDate: Date? = nil,
        lastUsedDate: Date? = nil,
        category: CleanupCategory,
        safeJunkKind: SafeJunkKind? = nil,
        relatedURLs: [URL] = [],
        isSelected: Bool = false
    ) {
        self.id = id
        self.url = url
        self.name = name
        self.nameEn = nameEn
        self.subtitle = subtitle
        self.subtitleEn = subtitleEn
        self.sizeBytes = sizeBytes
        self.modifiedDate = modifiedDate
        self.lastUsedDate = lastUsedDate
        self.category = category
        self.safeJunkKind = safeJunkKind
        self.relatedURLs = relatedURLs
        self.isSelected = isSelected
    }

    func displayName(for lang: AppLanguage) -> String {
        lang == .en && !nameEn.isEmpty ? nameEn : name
    }

    func displaySubtitle(for lang: AppLanguage) -> String {
        lang == .en && !subtitleEn.isEmpty ? subtitleEn : subtitle
    }
}

struct RunningAppInfo: Identifiable, Hashable {
    let id: pid_t
    let name: String
    let bundleIdentifier: String?
    let memoryBytes: Int64
    let cpuPercent: Double
    let processCount: Int
    let isBackgroundGhost: Bool // Hidden (Cmd+H) OR 0 open windows across all Spaces
    let isActive: Bool
    let icon: NSImage?
    let appURL: URL?

    init(
        id: pid_t,
        name: String,
        bundleIdentifier: String?,
        memoryBytes: Int64,
        cpuPercent: Double = 0,
        processCount: Int = 1,
        isBackgroundGhost: Bool = false,
        isActive: Bool = false,
        icon: NSImage?,
        appURL: URL?
    ) {
        self.id = id
        self.name = name
        self.bundleIdentifier = bundleIdentifier
        self.memoryBytes = memoryBytes
        self.cpuPercent = cpuPercent
        self.processCount = max(1, processCount)
        self.isBackgroundGhost = isBackgroundGhost
        self.isActive = isActive
        self.icon = icon
        self.appURL = appURL
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
        hasher.combine(name)
    }

    static func == (lhs: RunningAppInfo, rhs: RunningAppInfo) -> Bool {
        lhs.id == rhs.id &&
        lhs.memoryBytes == rhs.memoryBytes &&
        lhs.processCount == rhs.processCount &&
        lhs.isBackgroundGhost == rhs.isBackgroundGhost
    }
}

struct SystemMemoryStats: Equatable {
    let totalBytes: Int64
    let usedBytes: Int64
    let compressedBytes: Int64
    let uptimeSeconds: TimeInterval

    var usedRatio: Double {
        guard totalBytes > 0 else { return 0 }
        return min(1.0, max(0.0, Double(usedBytes) / Double(totalBytes)))
    }

    var uptimeDays: Int {
        Int(uptimeSeconds / 86_400)
    }

    var isHighPressure: Bool {
        usedRatio >= 0.84 || compressedBytes >= 4_500 * 1024 * 1024
    }

    var isElevated: Bool {
        usedRatio >= 0.72 || compressedBytes >= 2_500 * 1024 * 1024
    }

    func statusBadge(for lang: AppLanguage) -> String {
        if isHighPressure { return lang.t("압박 높음", "High Pressure") }
        if isElevated { return lang.t("조금 답답", "Elevated") }
        return lang.t("쾌적", "Smooth")
    }

    func adviceText(for lang: AppLanguage) -> String? {
        let compGB = Double(compressedBytes) / (1024 * 1024 * 1024)
        if compGB >= 4.0 && uptimeDays >= 3 {
            return lang.t(
                "압축 RAM \(String(format: "%.1f", compGB))GB · \(uptimeDays)일 연속 가동 (앱 종료나 재시동 추천)",
                "\(String(format: "%.1f", compGB))GB compressed · \(uptimeDays)d uptime (quit apps or restart)"
            )
        }
        if isHighPressure {
            return lang.t("메모리가 꽉 찼어요 · 아래 무거운 앱을 종료해 보세요", "RAM is tight · quit heavy apps below")
        }
        if compGB >= 2.5 {
            return lang.t(
                "압축 메모리 \(String(format: "%.1f", compGB))GB 누적 · 안 쓰는 앱 정리 추천",
                "\(String(format: "%.1f", compGB))GB compressed RAM · closing unused apps helps"
            )
        }
        return nil
    }
}

struct StartupAgentInfo: Identifiable, Hashable {
    let id: String // LaunchAgent label or filename stem
    let label: String
    let displayName: String
    let displayNameEn: String
    let subtitle: String
    let subtitleEn: String
    let plistURL: URL
    let isEnabled: Bool
    let isProtected: Bool

    func title(for lang: AppLanguage) -> String {
        lang == .en ? displayNameEn : displayName
    }

    func description(for lang: AppLanguage) -> String {
        lang == .en ? subtitleEn : subtitle
    }
}

struct DiskOverview {
    let totalBytes: Int64
    let availableBytes: Int64
    var usedBytes: Int64 { max(0, totalBytes - availableBytes) }
    var usedRatio: Double {
        guard totalBytes > 0 else { return 0 }
        return Double(usedBytes) / Double(totalBytes)
    }
}

struct UndoMove: Hashable {
    let originalURL: URL
    let currentURL: URL
}

struct UndoBatch: Equatable {
    let id: UUID
    let label: String
    let moves: [UndoMove]
    let createdFolderURLs: [URL]

    init(
        id: UUID = UUID(),
        label: String,
        moves: [UndoMove],
        createdFolderURL: URL? = nil,
        createdFolderURLs: [URL] = []
    ) {
        self.id = id
        self.label = label
        self.moves = moves
        if !createdFolderURLs.isEmpty {
            self.createdFolderURLs = createdFolderURLs
        } else if let single = createdFolderURL {
            self.createdFolderURLs = [single]
        } else {
            self.createdFolderURLs = []
        }
    }
}

struct CleanupResult {
    let freedBytes: Int64
    let cleanedCount: Int
    let failedCount: Int
    let message: String
    let undoBatch: UndoBatch?
}
