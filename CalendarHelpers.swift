import Foundation

enum CalendarHelpers {
    static var calendar: Calendar {
        var c = Calendar.current
        c.timeZone = .current
        return c
    }

    static func startOfDay(for date: Date) -> Date {
        calendar.startOfDay(for: date)
    }

    static func dateKey(_ date: Date) -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withFullDate]
        f.timeZone = .current
        return f.string(from: startOfDay(for: date))
    }

    static func addingDays(_ days: Int, to date: Date) -> Date {
        calendar.date(byAdding: .day, value: days, to: startOfDay(for: date)) ?? date
    }

    static func isSameDay(_ a: Date, _ b: Date) -> Bool {
        calendar.isDate(a, inSameDayAs: b)
    }

    /// Matches HTML mock: count consecutive days ending at today with logged calories > 0.
    static func streakDays(dayLogs: [DayLog]) -> Int {
        let today = startOfDay(for: Date())
        var streak = 0
        var check = today
        for _ in 0 ..< 366 {
            guard let log = dayLogs.first(where: { isSameDay($0.dayStart, check) }) else { break }
            let total = log.mealEntries.reduce(0) { $0 + $1.calories }
            guard total > 0 else { break }
            streak += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: check) else { break }
            check = prev
        }
        return streak
    }
}
