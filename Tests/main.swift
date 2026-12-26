// Checks for the schedule curve, saved settings and graph. Run them with scripts/test.sh.
// They use a temporary settings domain and no monitors, so they never change your brightness.
import AppKit
import SwiftUI

var failures = 0
var checks = 0

func check(_ condition: Bool, _ name: String) {
    checks += 1
    if !condition {
        failures += 1
        print("FAILED: \(name)")
    }
}

func curve(_ values: [(Int, Int)]) -> [SchedulePoint] {
    values.map { SchedulePoint(minute: $0.0, brightness: $0.1) }
}

func pairs(_ points: [SchedulePoint]) -> [[Int]] {
    points.map { [$0.minute, $0.brightness] }
}

/// Checks that a curve passes through its points, joins up at midnight and never overshoots.
func checkShape(_ points: [SchedulePoint], _ name: String) {
    let level = { (minute: Double) in ScheduleCurve.level(atMinute: minute, in: points)! }
    check(points.allSatisfy { abs(level(Double($0.minute)) - Double($0.brightness)) < 1e-9 }, "\(name): passes through its points")
    check(abs(level(1439.999) - level(0)) < 0.1, "\(name): joins up at midnight")

    var staysBetween = true
    var isMonotone = true
    for index in points.indices {
        let (from, to) = (points[index], points[(index + 1) % points.count])
        var length = to.minute - from.minute
        if length <= 0 { length += 1440 }
        let (low, high) = (Double(min(from.brightness, to.brightness)), Double(max(from.brightness, to.brightness)))
        var previous = Double(from.brightness)
        for step in 1...200 {
            let minute = (Double(from.minute) + Double(length) * Double(step) / 200).truncatingRemainder(dividingBy: 1440)
            let value = level(minute)
            if value < low - 1e-6 || value > high + 1e-6 { staysBetween = false }
            if (value - previous) * Double(to.brightness - from.brightness) < -1e-6 { isMonotone = false }
            previous = value
        }
    }
    check(staysBetween, "\(name): stays between neighbouring points")
    check(isMonotone, "\(name): never turns back between points")
}

// MARK: Curve

check(ScheduleCurve.level(atMinute: 0, in: []) == nil, "no points")
let single = curve([(600, 42)])
check([0.0, 599, 600, 1439].allSatisfy { ScheduleCurve.level(atMinute: $0, in: single) == 42 }, "one point is level all day")

checkShape(curve([(480, 80), (1200, 25)]), "two points")
checkShape(curve([(0, 10), (720, 90)]), "point at midnight")
checkShape(curve([(5, 0), (1435, 100)]), "steep across midnight")
checkShape(curve([(420, 5), (480, 50), (720, 90), (1020, 5)]), "a normal day")
checkShape(curve([(400, 0), (405, 100), (410, 0), (415, 100)]), "5 minutes apart")
checkShape(curve([(300, 50), (600, 50), (900, 50)]), "equal levels")
checkShape(curve([(300, 50), (600, 50), (900, 90)]), "partly equal levels")
checkShape(ScheduleCurve.defaults, "default curve")

var random = SystemRandomNumberGenerator()
for round in 0..<200 {
    let minutes = Set((0..<Int.random(in: 2...12, using: &random)).map { _ in Int.random(in: 0..<1440, using: &random) }).sorted()
    guard minutes.count > 1 else { continue }
    checkShape(minutes.map { SchedulePoint(minute: $0, brightness: .random(in: 0...100, using: &random)) }, "random curve \(round)")
}

// MARK: Editing

let day = curve([(420, 5), (480, 50), (720, 90), (1020, 5)])
check(ScheduleCurve.adding(SchedulePoint(minute: 600, brightness: 1), to: day).map(pairs)?[2] == [600, 1], "a point is added in order")
check(ScheduleCurve.adding(SchedulePoint(minute: 720, brightness: 1), to: day) == nil, "no two points at the same time")
check(ScheduleCurve.adding(SchedulePoint(minute: 1440, brightness: 1), to: day) == nil, "no point after the end of the day")
check([-9.0, 2, 3, 1438, 2000].map(ScheduleCurve.snapped) == [0, 0, 5, 1435, 1435], "times snap to 5 minutes")

let noon = day[2].id
check(pairs(ScheduleCurve.moving(noon, toMinute: 603, brightness: 33.4, in: day))[2] == [605, 33], "a point moves")
check(pairs(ScheduleCurve.moving(noon, toMinute: 0, brightness: -20, in: day))[2] == [485, 0], "a point stops after the one before it")
check(pairs(ScheduleCurve.moving(noon, toMinute: 1439, brightness: 200, in: day))[2] == [1015, 100], "a point stops before the one after it")
check(pairs(ScheduleCurve.moving(day[0].id, toMinute: -50, brightness: 5, in: day))[0] == [0, 5], "the first point stops at midnight")
check(pairs(ScheduleCurve.moving(day[3].id, toMinute: 5000, brightness: 5, in: day))[3] == [1435, 5], "the last point stops at the end of the day")
let tight = curve([(480, 1), (483, 2), (485, 3)])
check(pairs(ScheduleCurve.moving(tight[1].id, toMinute: 600, brightness: 9, in: tight))[1] == [483, 9], "a point with no room keeps its time")
check(pairs(ScheduleCurve.moving(tight[1].id, toMinute: 483, brightness: 7, in: tight))[1] == [483, 7], "changing the level keeps an old time")

check(ScheduleCurve.removing(noon, from: day).count == 3, "a point is removed")
check(ScheduleCurve.removing(single[0].id, from: single) == single, "the last point stays")
let between = ScheduleCurve.addingPoint(after: day[1].id, to: day)
check(between?.added.minute == 600 && between?.points.count == 5, "a point is added halfway to the next")
check(ScheduleCurve.addingPoint(after: day[3].id, to: day)?.added.minute == 0, "halfway can be past midnight")
let close = curve([(480, 1), (485, 2)])
check(ScheduleCurve.addingPoint(after: close[0].id, to: close) == nil, "no room between points 5 minutes apart")

// MARK: Saved settings

let suite = "BrightTimerTests-\(UUID().uuidString)"
let settings = UserDefaults(suiteName: suite)!
let store = ScheduleStore(defaults: settings)

func migrate(_ rules: [(Int, Int)]) -> [[Int]] {
    settings.set(try! JSONEncoder().encode(rules.map { ScheduleRule(minute: $0.0, brightness: $0.1) }), forKey: "scheduleRules")
    return pairs(store.loadPoints())
}

check(pairs(store.loadPoints()) == pairs(ScheduleCurve.defaults), "a new install gets the default curve")
check(migrate([(1020, 5), (480, 50), (720, 90)]) == [[420, 5], [480, 50], [720, 90], [1020, 5]], "times from 0.2.0 become points")
check(migrate([(600, 40)]) == [[600, 40]], "one time becomes one point")
check(migrate([(480, 50), (1200, 50)]) == [[480, 50], [1200, 50]], "no extra point when the night level is the same")
check(migrate([(30, 80), (1200, 20)]) == [[30, 80], [1200, 20], [1410, 20]], "the extra point can fall before midnight")
check(migrate([(30, 80), (1420, 20)]) == [[30, 80], [1420, 20]], "no extra point without room for it")
check(migrate([(480, 50), (480, 70)]) == [[480, 50]], "two levels at one time become one point")

let oldSchedule = settings.data(forKey: "scheduleRules")
store.save(day)
check(store.loadPoints() == day, "points are saved")
check(settings.data(forKey: "scheduleRules") == oldSchedule, "the 0.2.0 schedule is left alone")
let sameTime = [SchedulePoint(minute: 1, brightness: 1), SchedulePoint(minute: 1, brightness: 2)]
for (data, name) in [
    (Data("nonsense".utf8), "unreadable"),
    (Data("[]".utf8), "empty"),
    (try! JSONEncoder().encode(curve([(2000, 50)])), "impossible time"),
    (try! JSONEncoder().encode(curve([(480, 101)])), "impossible level"),
    (try! JSONEncoder().encode(sameTime), "repeated time")
] {
    settings.set(data, forKey: "schedulePoints")
    check(pairs(store.loadPoints()) == [[480, 50]], "\(name) points fall back to the 0.2.0 schedule")
}
settings.set(Data("nonsense".utf8), forKey: "scheduleRules")
check(pairs(store.loadPoints()) == pairs(ScheduleCurve.defaults), "with nothing readable, the default curve is used")

// MARK: Following the schedule

var time = Calendar.current.date(from: DateComponents(year: 2026, month: 6, day: 1, hour: 12))!
var macLevel: Double? = 60
store.save(day)
store.saveAutoScheduleEnabled(true)
let controller = BrightnessController(
    store: store, connectedMonitors: { [] }, readMacLevel: { macLevel }, now: { time }
)
check(controller.brightness == 90, "the level at noon")
time += 2.5 * 3600
controller.tick()
check(controller.brightness > 5 && controller.brightness < 90, "the level between two points")
controller.setManually(30)
time += 600
controller.tick()
check(controller.manualOverride && controller.brightness == 30, "moving the slider pauses the schedule")
controller.setPoints(ScheduleCurve.moving(noon, toMinute: 720, brightness: 80, in: controller.points))
check(controller.brightness == 30, "editing while paused doesn't change the brightness")
controller.resumeSchedule()
check(!controller.manualOverride && controller.brightness != 30, "the schedule resumes")
controller.setManually(30)
controller.wake()
check(!controller.manualOverride && controller.brightness != 30, "the schedule resumes after sleep")
controller.setPoints(curve([(600, 42)]))
check(controller.brightness == 42 && pairs(store.loadPoints()) == [[600, 42]], "an edit is saved and applied straight away")
controller.setPoints([])
check(controller.points.count == 1, "an empty schedule is refused")
controller.matchesMac = true
check(!controller.autoScheduleEnabled && controller.brightness == 60, "Match Mac Brightness takes over")
macLevel = 70
controller.followMac()
check(controller.brightness == 70, "Match Mac Brightness follows the Mac")
controller.tick()
check(controller.brightness == 70, "the schedule doesn't interfere with it")
controller.autoScheduleEnabled = true
controller.resumeSchedule()
check(!controller.matchesMac && controller.brightness == 42, "Auto Schedule takes over again")

// MARK: Graph

let scale = GraphScale(size: CGSize(width: 298, height: 160))
check(stride(from: 0, to: 1440, by: 5).allSatisfy { scale.minute(at: scale.position(minute: Double($0), level: 0)) == $0 }, "times match their place")
check((0...100).allSatisfy { scale.level(at: scale.position(minute: 0, level: Double($0))) == $0 }, "levels match their place")
check(scale.level(at: CGPoint(x: 0, y: -50)) == 100 && scale.level(at: CGPoint(x: 0, y: 500)) == 0, "levels stay between 0 and 100")

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)

// The window is never shown.
let window = NSWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
let hosting = NSHostingView(rootView: MenuBarView(controller: controller).background(Color(nsColor: .windowBackgroundColor)))
window.contentView = hosting

func settle() {
    window.setContentSize(hosting.fittingSize)
    hosting.layoutSubtreeIfNeeded()
    RunLoop.main.run(until: Date().addingTimeInterval(0.15))
}

func find(_ name: String, in view: NSView) -> NSView? {
    if String(describing: type(of: view)).contains(name) { return view }
    return view.subviews.lazy.compactMap { find(name, in: $0) }.first
}

settle()
if let area = find("PointerView", in: hosting) {
    let scale = GraphScale(size: area.bounds.size)

    func send(_ type: NSEvent.EventType, _ minute: Double, _ level: Double, clicks: Int = 1, flags: NSEvent.ModifierFlags = []) {
        let event = NSEvent.mouseEvent(
            with: type, location: area.convert(scale.position(minute: minute, level: level), to: nil), modifierFlags: flags,
            timestamp: 0, windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: clicks, pressure: 1
        )!
        switch type {
        case .leftMouseDown: area.mouseDown(with: event)
        case .leftMouseDragged: area.mouseDragged(with: event)
        case .leftMouseUp: area.mouseUp(with: event)
        default: area.rightMouseDown(with: event)
        }
        settle()
    }

    controller.setPoints(curve([(600, 42)]))
    settle()
    send(.rightMouseDown, 900, 80)
    check(pairs(controller.points) == [[600, 42], [900, 80]], "right-click adds a point there")
    send(.leftMouseDown, 300, 20)
    send(.leftMouseUp, 300, 20)
    check(controller.points.count == 2, "a single click adds nothing")
    send(.leftMouseDown, 300, 20, clicks: 2)
    send(.leftMouseUp, 300, 20, clicks: 2)
    check(pairs(controller.points) == [[300, 20], [600, 42], [900, 80]], "double-click adds a point there")
    send(.leftMouseDown, 1200, 10, flags: .control)
    send(.leftMouseUp, 1200, 10, flags: .control)
    check(controller.points.count == 4, "control-click adds a point")

    send(.leftMouseDown, 600, 42)
    send(.leftMouseDragged, 700, 60)
    check(pairs(controller.points)[1] == [600, 42], "a drag isn't applied until it ends")
    send(.leftMouseUp, 700, 60)
    check(pairs(controller.points)[1] == [700, 60], "a drag moves the point")
    send(.leftMouseDown, 700, 60)
    send(.leftMouseUp, 700, 60)
    check(pairs(controller.points)[1] == [700, 60], "clicking a point doesn't move it")
    send(.leftMouseDown, 700, 60)
    send(.leftMouseDragged, 1100, 60)
    send(.leftMouseUp, 1100, 60)
    check(pairs(controller.points)[1] == [895, 60], "a drag can't pass the next point")

    for point in controller.points { send(.rightMouseDown, Double(point.minute), Double(point.brightness)) }
    check(controller.points.count == 1, "right-click removes points, but not the last one")
} else {
    check(false, "the graph's pointer area exists")
}

// MARK: Pictures, only when a folder is given

if CommandLine.arguments.count > 1 {
    let folder = URL(fileURLWithPath: CommandLine.arguments[1])
    let schedules = [
        "1": curve([(720, 60)]),
        "4": day,
        "12": curve((0..<12).map { ($0 * 120 + 30, [5, 5, 10, 30, 60, 85, 100, 90, 70, 40, 20, 5][$0]) })
    ]
    for (name, points) in schedules {
        for (mode, appearance) in [("light", NSAppearance.Name.aqua), ("dark", .darkAqua)] {
            controller.setPoints(points)
            window.appearance = NSAppearance(named: appearance)
            settle()
            if let area = find("PointerView", in: hosting) {
                // Point at a place, so the picture shows the tooltip.
                let place = GraphScale(size: area.bounds.size).position(minute: name == "1" ? 1440 : name == "4" ? 720 : 0, level: name == "1" ? 0 : name == "4" ? 90 : 100)
                area.mouseMoved(with: NSEvent.mouseEvent(
                    with: .mouseMoved, location: area.convert(place, to: nil), modifierFlags: [], timestamp: 0,
                    windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 0, pressure: 0
                )!)
                settle()
            }
            guard let image = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) else { continue }
            hosting.cacheDisplay(in: hosting.bounds, to: image)
            try! image.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent("\(name)-\(mode).png"))
        }
    }
}

// The picture for the README, at twice the size. A stand-in monitor and tool keep the warning away.
if CommandLine.arguments.count > 1 {
    store.save(day)
    let controller = BrightnessController(
        store: store,
        monitor: MonitorCommandRunner(tools: [MonitorTool(path: "/usr/bin/true") { _, _ in [] }]),
        connectedMonitors: { [ExternalMonitor(id: "test", name: "Test", position: 1)] },
        readMacLevel: { nil }
    )
    controller.autoScheduleEnabled = true
    controller.resumeSchedule()
    window.appearance = NSAppearance(named: .aqua)
    let hosting = NSHostingView(rootView: MenuBarView(controller: controller)
        .background(Color(nsColor: .windowBackgroundColor))
        .environment(\.controlActiveState, .key))
    window.contentView = hosting
    window.setContentSize(hosting.fittingSize)
    hosting.layoutSubtreeIfNeeded()
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    let size = hosting.bounds.size
    let image = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(size.width * 2), pixelsHigh: Int(size.height * 2), bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    image.size = size
    hosting.cacheDisplay(in: hosting.bounds, to: image)
    try! image.representation(using: .png, properties: [:])!
        .write(to: URL(fileURLWithPath: CommandLine.arguments[1]).appendingPathComponent("readme.png"))
}

settings.removePersistentDomain(forName: suite)
print(failures == 0 ? "All \(checks) checks passed" : "\(failures) of \(checks) checks failed")
exit(failures == 0 ? 0 : 1)
