import Foundation

/// Sets the brightness from a time of day until the next rule starts.
struct ScheduleRule: Codable, Identifiable, Equatable {
    var id = UUID()
    var minute: Int // Minutes after midnight, 0-1439
    var brightness: Int // Percent, 0-100

    static let defaults = [
        ScheduleRule(minute: 8 * 60, brightness: 80),
        ScheduleRule(minute: 20 * 60, brightness: 25)
    ]

    var isValid: Bool {
        (0..<1440).contains(minute) && (0...100).contains(brightness)
    }

    /// The latest rule at or before `minute`. Before the first rule of the day,
    /// the last rule of the previous day still applies.
    static func active(at minute: Int, in rules: [ScheduleRule]) -> ScheduleRule? {
        let started = rules.filter { $0.minute <= minute }
        return (started.isEmpty ? rules : started).max { $0.minute < $1.minute }
    }

    /// The first rule after `minute`, wrapping round to the next day.
    static func next(after minute: Int, in rules: [ScheduleRule]) -> ScheduleRule? {
        let upcoming = rules.filter { $0.minute > minute }
        return (upcoming.isEmpty ? rules : upcoming).min { $0.minute < $1.minute }
    }

    /// A time no rule uses yet: noon if it is free, then the hours after it, then any minute.
    static func unusedMinute(in rules: [ScheduleRule]) -> Int? {
        let used = Set(rules.map(\.minute))
        let hours = (0..<24).map { ($0 + 12) % 24 * 60 }
        return (hours + Array(0..<1440)).first { !used.contains($0) }
    }

    static func minute(of date: Date) -> Int {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    /// A date with this time of day, for display and time pickers. The day is fixed
    /// so that daylight saving changes can't shift the time.
    static func date(for minute: Int) -> Date {
        let parts = DateComponents(year: 2001, month: 1, day: 1, hour: minute / 60, minute: minute % 60)
        return Calendar.current.date(from: parts) ?? Date()
    }
}

/// Keeps the schedule and the Auto-Timer switch between launches.
struct ScheduleStore {
    var defaults: UserDefaults = .standard

    private let rulesKey = "scheduleRules"
    private let autoTimerKey = "autoTimerEnabled"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func loadRules() -> [ScheduleRule] {
        guard let data = defaults.data(forKey: rulesKey),
              let rules = try? JSONDecoder().decode([ScheduleRule].self, from: data),
              !rules.isEmpty,
              rules.allSatisfy(\.isValid),
              Set(rules.map(\.id)).count == rules.count
        else { return ScheduleRule.defaults }
        return rules.sorted { $0.minute < $1.minute }
    }

    func save(_ rules: [ScheduleRule]) {
        guard let data = try? JSONEncoder().encode(rules) else { return }
        defaults.set(data, forKey: rulesKey)
    }

    func loadAutoTimerEnabled() -> Bool {
        defaults.object(forKey: autoTimerKey) as? Bool ?? true
    }

    func saveAutoTimerEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: autoTimerKey)
    }
}
