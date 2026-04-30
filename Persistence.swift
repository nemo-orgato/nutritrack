import Foundation
import SwiftData

enum Persistence {
    static func ensureSettings(in context: ModelContext) throws -> UserSettings {
        var desc = FetchDescriptor<UserSettings>()
        desc.fetchLimit = 1
        let list = try context.fetch(desc)
        if let s = list.first { return s }
        let s = UserSettings()
        context.insert(s)
        try context.save()
        return s
    }

    static func dayLog(for date: Date, in context: ModelContext) throws -> DayLog {
        let start = CalendarHelpers.startOfDay(for: date)
        let fd = FetchDescriptor<DayLog>(predicate: #Predicate { $0.dayStart == start })
        let existing = try context.fetch(fd)
        if let d = existing.first { return d }
        let d = DayLog(dayStart: start)
        context.insert(d)
        try context.save()
        return d
    }

    static func weightEntry(for date: Date, in context: ModelContext) throws -> WeightEntry? {
        let start = CalendarHelpers.startOfDay(for: date)
        let fd = FetchDescriptor<WeightEntry>(predicate: #Predicate { $0.dayStart == start })
        return try context.fetch(fd).first
    }

    static func upsertWeight(for date: Date, kg: Double, note: String?, in context: ModelContext) throws -> WeightEntry {
        let start = CalendarHelpers.startOfDay(for: date)
        if let e = try weightEntry(for: date, in: context) {
            e.kgValue = kg
            e.note = note
            return e
        }
        let e = WeightEntry(dayStart: start, kgValue: kg, note: note)
        context.insert(e)
        return e
    }
}
