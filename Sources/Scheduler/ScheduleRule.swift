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

    /// A change from one rule's brightness to the next, spread over a number of minutes.
    struct Change {
        var from: Int
        var to: Int
        var elapsed: Int // Seconds
        var duration: Int // Seconds
        var endMinute: Int

        var brightness: Int {
            from + Int((Double(to - from) * Double(elapsed) / Double(duration)).rounded())
        }
    }

    /// The gradual change running at `second` of the day, if there is one. It depends only on
    /// the clock, so it is still right after sleep or a relaunch. It starts at the rule's time
    /// and is shortened if the next rule starts before it would finish.
    static func change(atSecond second: Int, in rules: [ScheduleRule], over minutes: Int) -> Change? {
        guard let rule = active(at: second / 60, in: rules),
              let previous = active(at: (rule.minute + 1439) % 1440, in: rules),
              let following = next(after: rule.minute, in: rules),
              previous.brightness != rule.brightness
        else { return nil }

        let gap = (following.minute - rule.minute + 1440) % 1440
        let length = min(minutes, gap == 0 ? 1440 : gap)
        let elapsed = (second - rule.minute * 60 + 86_400) % 86_400
        guard elapsed < length * 60 else { return nil }

        return Change(
            from: previous.brightness,
            to: rule.brightness,
            elapsed: elapsed,
            duration: length * 60,
            endMinute: (rule.minute + length) % 1440
        )
    }

    static func brightness(atSecond second: Int, in rules: [ScheduleRule], over minutes: Int) -> Int? {
        change(atSecond: second, in: rules, over: minutes)?.brightness
            ?? active(at: second / 60, in: rules)?.brightness
    }

    static func second(of date: Date) -> Int {
        let parts = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
        return ((parts.hour ?? 0) * 60 + (parts.minute ?? 0)) * 60 + (parts.second ?? 0)
    }

    /// A time no rule uses yet: noon if it is free, then the hours after it, then any minute.
    static func unusedMinute(in rules: [ScheduleRule]) -> Int? {
        let used = Set(rules.map(\.minute))
        let hours = (0..<24).map { ($0 + 12) % 24 * 60 }
        return (hours + Array(0..<1440)).first { !used.contains($0) }
    }

    static func minute(of date: Date) -> Int {
        second(of: date) / 60
    }

    /// A date with this time of day, for display and time pickers. The day is fixed
    /// so that daylight saving changes can't shift the time.
    static func date(for minute: Int) -> Date {
        let parts = DateComponents(year: 2001, month: 1, day: 1, hour: minute / 60, minute: minute % 60)
        return Calendar.current.date(from: parts) ?? Date()
    }

    static func timeText(_ minute: Int) -> String {
        date(for: minute).formatted(date: .omitted, time: .shortened)
    }
}

/// Keeps the schedule and its settings between launches.
struct ScheduleStore {
    static let gradualMinuteChoices = [5, 15, 30, 60]

    private let defaults: UserDefaults
    private let rulesKey = "scheduleRules"
    private let autoScheduleKey = "autoTimerEnabled" // The name used by earlier versions
    private let gradualKey = "changesGradually"
    private let gradualMinutesKey = "gradualMinutes"
    private let lastBrightnessKey = "lastBrightness"
    private let matchesMacKey = "matchesMac"
    private let macOffsetKey = "macOffset"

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

    func loadChangesGradually() -> Bool {
        defaults.object(forKey: gradualKey) as? Bool ?? true
    }

    func saveChangesGradually(_ enabled: Bool) {
        defaults.set(enabled, forKey: gradualKey)
    }

    func loadGradualMinutes() -> Int {
        let minutes = defaults.integer(forKey: gradualMinutesKey)
        return Self.gradualMinuteChoices.contains(minutes) ? minutes : 15
    }

    func saveGradualMinutes(_ minutes: Int) {
        defaults.set(minutes, forKey: gradualMinutesKey)
    }

    /// The last level that was set, shown at launch when the schedule is off.
    func loadLastBrightness() -> Int {
        let level = defaults.object(forKey: lastBrightnessKey) as? Int ?? 70
        return (0...100).contains(level) ? level : 70
    }

    func saveLastBrightness(_ level: Int) {
        defaults.set(level, forKey: lastBrightnessKey)
    }

    func loadMatchesMac() -> Bool {
        defaults.bool(forKey: matchesMacKey)
    }

    func saveMatchesMac(_ enabled: Bool) {
        defaults.set(enabled, forKey: matchesMacKey)
    }

    /// How much brighter the monitors are than the Mac's screen, or nil if it isn't known yet.
    func loadMacOffset() -> Double? {
        guard let offset = defaults.object(forKey: macOffsetKey) as? Double, (-100...100).contains(offset) else { return nil }
        return offset
    }

    func saveMacOffset(_ offset: Double?) {
        defaults.set(offset, forKey: macOffsetKey)
    }

    func loadAutoScheduleEnabled() -> Bool {
        defaults.object(forKey: autoScheduleKey) as? Bool ?? true
    }

    func saveAutoScheduleEnabled(_ enabled: Bool) {
        defaults.set(enabled, forKey: autoScheduleKey)
    }
}
