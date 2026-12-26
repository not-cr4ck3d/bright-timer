import Foundation

/// A time and level saved by version 0.2.0 and earlier. Only read, to turn it into points on the curve.
struct ScheduleRule: Codable, Equatable {
    var id = UUID()
    var minute: Int // Minutes after midnight, 0-1439
    var brightness: Int // Percent, 0-100

    var isValid: Bool {
        (0..<DayTime.minutesPerDay).contains(minute) && (0...100).contains(brightness)
    }
}

/// Keeps the schedule and its settings between launches.
struct ScheduleStore {
    private let defaults: UserDefaults
    private let pointsKey = "schedulePoints"
    private let rulesKey = "scheduleRules" // Left as it is, so going back to 0.2.0 still works
    private let autoScheduleKey = "autoTimerEnabled" // The name used by earlier versions
    private let lastBrightnessKey = "lastBrightness"
    private let matchesMacKey = "matchesMac"
    private let macOffsetKey = "macOffset"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// The saved points, or the schedule from an earlier version, or the default curve.
    func loadPoints() -> [SchedulePoint] {
        if let data = defaults.data(forKey: pointsKey),
           let points = try? JSONDecoder().decode([SchedulePoint].self, from: data),
           !points.isEmpty,
           points.allSatisfy(\.isValid),
           Set(points.map(\.id)).count == points.count,
           Set(points.map(\.minute)).count == points.count {
            return points.sorted { $0.minute < $1.minute }
        }
        return loadRules().map(ScheduleCurve.points) ?? ScheduleCurve.defaults
    }

    func save(_ points: [SchedulePoint]) {
        guard let data = try? JSONEncoder().encode(points) else { return }
        defaults.set(data, forKey: pointsKey)
    }

    private func loadRules() -> [ScheduleRule]? {
        guard let data = defaults.data(forKey: rulesKey),
              let rules = try? JSONDecoder().decode([ScheduleRule].self, from: data),
              !rules.isEmpty,
              rules.allSatisfy(\.isValid)
        else { return nil }
        return rules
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
