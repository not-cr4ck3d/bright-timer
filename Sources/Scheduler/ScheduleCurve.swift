import Foundation

/// A point the brightness curve passes through, at a time of day.
struct SchedulePoint: Codable, Identifiable, Equatable {
    var id = UUID()
    var minute: Int // Minutes after midnight, 0-1439
    var brightness: Int // Percent, 0-100

    var isValid: Bool {
        (0..<DayTime.minutesPerDay).contains(minute) && (0...100).contains(brightness)
    }
}

/// A smooth daily brightness curve. Every function expects points sorted by time, with no two at the same time.
enum ScheduleCurve {
    static let minuteStep = 5

    static let defaults = [
        SchedulePoint(minute: 7 * 60, brightness: 25),
        SchedulePoint(minute: 9 * 60, brightness: 80),
        SchedulePoint(minute: 17 * 60, brightness: 80),
        SchedulePoint(minute: 20 * 60, brightness: 25)
    ]

    /// The level at a time of day. The curve joins up across midnight.
    ///
    /// This is monotone cubic interpolation: the slope at each point is a weighted harmonic mean of
    /// the slopes on either side, so the curve is smooth but never goes past the points around it.
    static func level(atMinute minute: Double, in points: [SchedulePoint]) -> Double? {
        guard let first = points.first else { return nil }
        guard points.count > 1 else { return Double(first.brightness) }

        let day = Double(DayTime.minutesPerDay)
        let count = points.count

        // The stretch between two points that contains `minute`. The last one wraps round to the first point.
        let start = points.lastIndex { Double($0.minute) <= minute } ?? count - 1
        let end = (start + 1) % count

        func width(from index: Int) -> Double {
            let gap = Double(points[(index + 1) % count].minute - points[index].minute)
            return gap > 0 ? gap : gap + day
        }
        func slope(from index: Int) -> Double {
            Double(points[(index + 1) % count].brightness - points[index].brightness) / width(from: index)
        }
        func tangent(at index: Int) -> Double {
            let before = (index + count - 1) % count
            let (slopeBefore, slopeAfter) = (slope(from: before), slope(from: index))
            // Flat at a peak, a dip or the edge of a level stretch
            guard slopeBefore * slopeAfter > 0 else { return 0 }
            let (widthBefore, widthAfter) = (width(from: before), width(from: index))
            let weightBefore = 2 * widthAfter + widthBefore
            let weightAfter = widthAfter + 2 * widthBefore
            return (weightBefore + weightAfter) / (weightBefore / slopeBefore + weightAfter / slopeAfter)
        }

        let length = width(from: start)
        var elapsed = minute - Double(points[start].minute)
        if elapsed < 0 { elapsed += day }
        let t = elapsed / length

        let level = (1 + 2 * t) * (1 - t) * (1 - t) * Double(points[start].brightness)
            + t * (1 - t) * (1 - t) * length * tangent(at: start)
            + t * t * (3 - 2 * t) * Double(points[end].brightness)
            + t * t * (t - 1) * length * tangent(at: end)
        return min(max(level, 0), 100)
    }

    static func brightness(atSecond second: Int, in points: [SchedulePoint]) -> Int? {
        level(atMinute: Double(second) / 60, in: points).map { Int($0.rounded()) }
    }

    /// The first point after `minute`, wrapping round to the next day.
    static func next(after minute: Int, in points: [SchedulePoint]) -> SchedulePoint? {
        points.first { $0.minute > minute } ?? points.first
    }

    // MARK: Editing

    /// The nearest time a point can be placed at.
    static func snapped(_ minute: Double) -> Int {
        let step = Double(minuteStep)
        let last = DayTime.minutesPerDay - minuteStep
        return min(max(Int((minute / step).rounded() * step), 0), last)
    }

    /// Adds a point, or returns nil if there is already one at that time.
    static func adding(_ point: SchedulePoint, to points: [SchedulePoint]) -> [SchedulePoint]? {
        guard point.isValid, !points.contains(where: { $0.minute == point.minute }) else { return nil }
        let index = points.firstIndex { $0.minute > point.minute } ?? points.count
        var result = points
        result.insert(point, at: index)
        return result
    }

    /// Adds a point on the curve, halfway between a point and the one after it. Nil if there is no room.
    static func addingPoint(after id: SchedulePoint.ID, to points: [SchedulePoint]) -> (points: [SchedulePoint], added: SchedulePoint)? {
        guard let index = points.firstIndex(where: { $0.id == id }) else { return nil }
        let start = points[index].minute
        var gap = points[(index + 1) % points.count].minute - start
        if gap <= 0 { gap += DayTime.minutesPerDay }
        let middle = (Double(start) + Double(gap) / 2).truncatingRemainder(dividingBy: Double(DayTime.minutesPerDay))
        let minute = snapped(middle)
        guard let level = level(atMinute: Double(minute), in: points) else { return nil }
        let point = SchedulePoint(minute: minute, brightness: Int(level.rounded()))
        return adding(point, to: points).map { ($0, point) }
    }

    /// Moves a point. It stops before its neighbours, so points keep their order and never share a time.
    static func moving(_ id: SchedulePoint.ID, toMinute minute: Double, brightness: Double, in points: [SchedulePoint]) -> [SchedulePoint] {
        guard let index = points.firstIndex(where: { $0.id == id }) else { return points }
        var result = points
        result[index].brightness = Int(min(max(brightness, 0), 100).rounded())
        // Times from an earlier version may not be on a 5-minute step. Changing only the level keeps them.
        guard minute != Double(points[index].minute) else { return result }

        let earliest = index == 0 ? 0 : (points[index - 1].minute / minuteStep + 1) * minuteStep
        let latest = index == points.count - 1
            ? DayTime.minutesPerDay - minuteStep
            : (points[index + 1].minute - 1) / minuteStep * minuteStep
        if earliest <= latest {
            result[index].minute = min(max(snapped(minute), earliest), latest)
        }
        return result
    }

    /// Removes a point, but always keeps the last one.
    static func removing(_ id: SchedulePoint.ID, from points: [SchedulePoint]) -> [SchedulePoint] {
        points.count > 1 ? points.filter { $0.id != id } : points
    }

    // MARK: Earlier versions

    /// Turns the times from version 0.2.0 and earlier into points. Those held the last level of the day
    /// overnight, so a point an hour before the first time stops the curve from rising all night.
    static func points(from rules: [ScheduleRule]) -> [SchedulePoint] {
        var points: [SchedulePoint] = []
        for rule in rules {
            points = adding(SchedulePoint(minute: rule.minute, brightness: rule.brightness), to: points) ?? points
        }
        guard let first = points.first, let last = points.last, first.brightness != last.brightness else { return points }

        let day = DayTime.minutesPerDay
        let minute = (first.minute - 60 + day) % day
        // Just after midnight, the hour before belongs to the previous day and must come after its last time.
        guard minute < first.minute || minute > last.minute else { return points }
        return adding(SchedulePoint(minute: minute, brightness: last.brightness), to: points) ?? points
    }
}

/// Times of day, counted from midnight.
enum DayTime {
    static let minutesPerDay = 1440

    static func second(of date: Date) -> Int {
        let parts = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
        return ((parts.hour ?? 0) * 60 + (parts.minute ?? 0)) * 60 + (parts.second ?? 0)
    }

    static func minute(of date: Date) -> Int {
        second(of: date) / 60
    }

    /// For example "8:05 AM" or "08:05", depending on the Mac's settings.
    static func text(_ minute: Int) -> String {
        date(for: minute).formatted(date: .omitted, time: .shortened)
    }

    /// For example "8 AM" or "08".
    static func hourText(_ hour: Int) -> String {
        date(for: hour % 24 * 60).formatted(.dateTime.hour())
    }

    /// The day is fixed so that daylight saving changes can't shift the time.
    private static func date(for minute: Int) -> Date {
        let parts = DateComponents(year: 2001, month: 1, day: 1, hour: minute / 60, minute: minute % 60)
        return Calendar.current.date(from: parts) ?? Date()
    }
}
