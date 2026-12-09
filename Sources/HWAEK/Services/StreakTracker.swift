import Foundation

struct StreakStats: Equatable {
    let streakDays: Int
    let totalFreedBytes: Int64
    let cleanedToday: Bool
}

final class StreakTracker {
    static let shared = StreakTracker()

    private let defaults = UserDefaults.standard
    private let streakKey = "hwaek.streak.days"
    private let lastDayKey = "hwaek.streak.lastDay"
    private let freedTotalKey = "hwaek.streak.totalFreed"

    private var dayFormatter: DateFormatter {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        df.locale = Locale(identifier: "en_US_POSIX")
        return df
    }

    func currentStats() -> StreakStats {
        let today = dayFormatter.string(from: Date())
        let yesterday = dayFormatter.string(from: Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())
        let last = defaults.string(forKey: lastDayKey)
        let savedStreak = defaults.integer(forKey: streakKey)
        let totalFreed = Int64(defaults.double(forKey: freedTotalKey))

        if last == today {
            return StreakStats(streakDays: max(1, savedStreak), totalFreedBytes: totalFreed, cleanedToday: true)
        } else if last == yesterday {
            return StreakStats(streakDays: savedStreak, totalFreedBytes: totalFreed, cleanedToday: false)
        } else {
            return StreakStats(streakDays: 0, totalFreedBytes: totalFreed, cleanedToday: false)
        }
    }

    @discardableResult
    func recordCleanup(freedBytes: Int64) -> StreakStats {
        let today = dayFormatter.string(from: Date())
        let yesterday = dayFormatter.string(from: Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())
        let last = defaults.string(forKey: lastDayKey)
        var streak = defaults.integer(forKey: streakKey)

        if last == today {
            streak = max(1, streak)
        } else if last == yesterday {
            streak += 1
        } else {
            streak = 1
        }

        let newTotal = Int64(defaults.double(forKey: freedTotalKey)) + max(0, freedBytes)
        defaults.set(streak, forKey: streakKey)
        defaults.set(today, forKey: lastDayKey)
        defaults.set(Double(newTotal), forKey: freedTotalKey)

        return StreakStats(streakDays: streak, totalFreedBytes: newTotal, cleanedToday: true)
    }
}
