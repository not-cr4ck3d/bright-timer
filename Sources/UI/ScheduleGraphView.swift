import SwiftUI

/// The schedule as a curve over the day. Points can be added, dragged and removed.
struct ScheduleGraphView: View {
    @ObservedObject var controller: BrightnessController

    @StateObject private var interaction = GraphInteraction()
    @FocusState private var focusedID: SchedulePoint.ID?

    private static let axisWidth: CGFloat = 30
    private static let height: CGFloat = 160
    private static let grabDistance: CGFloat = 11

    private var points: [SchedulePoint] { interaction.draft ?? controller.points }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 0) {
                levelLabels
                VStack(spacing: 2) {
                    GeometryReader { geometry in
                        graph(GraphScale(size: geometry.size))
                    }
                    .frame(height: Self.height)
                    timeLabels
                }
            }

            Text("Right-click or double-click to add a point. Right-click a point to remove it.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Graph

    private func graph(_ scale: GraphScale) -> some View {
        ZStack {
            TimelineView(.everyMinute) { context in
                Canvas { canvas, _ in
                    draw(in: canvas, scale: scale, now: DayTime.minute(of: context.date))
                }
            }
            .accessibilityHidden(true)

            PointerArea(
                onDown: { pointerDown(at: $0, clicks: $1, scale: scale) },
                onDrag: { pointerDragged(to: $0, scale: scale) },
                onUp: endDrag,
                onSecondaryClick: { secondaryClick(at: $0, scale: scale) },
                onHover: {
                    interaction.pointer = $0
                    interaction.usesKeyboard = false
                }
            )
            .accessibilityHidden(true)

            ForEach(points) { point in
                handle(for: point, scale: scale)
            }

            if let tooltip = tooltip(scale) {
                Text(tooltip.text)
                    .font(.caption)
                    .monospacedDigit()
                    .fixedSize()
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Color(nsColor: .windowBackgroundColor), in: RoundedRectangle(cornerRadius: 5))
                    .overlay(RoundedRectangle(cornerRadius: 5).stroke(.primary.opacity(0.2)))
                    .position(tooltip.position)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
    }

    private func draw(in canvas: GraphicsContext, scale: GraphScale, now: Int) {
        var grid = Path()
        for level in stride(from: 0.0, through: 100, by: 25) {
            grid.move(to: scale.position(minute: 0, level: level))
            grid.addLine(to: scale.position(minute: Double(DayTime.minutesPerDay), level: level))
        }
        for hour in stride(from: 0.0, through: 24, by: 3) {
            grid.move(to: scale.position(minute: hour * 60, level: 0))
            grid.addLine(to: scale.position(minute: hour * 60, level: 100))
        }
        canvas.stroke(grid, with: .color(.primary.opacity(0.1)), lineWidth: 1)

        // Include the points themselves, so sharp peaks aren't cut off.
        let minutes = Set(stride(from: 0, through: DayTime.minutesPerDay, by: 5)).union(points.map(\.minute)).sorted()
        var curve = Path()
        curve.addLines(minutes.compactMap { minute in
            ScheduleCurve.level(atMinute: Double(minute % DayTime.minutesPerDay), in: points)
                .map { scale.position(minute: Double(minute), level: $0) }
        })
        var area = curve
        area.addLine(to: scale.position(minute: Double(DayTime.minutesPerDay), level: 0))
        area.addLine(to: scale.position(minute: 0, level: 0))
        area.closeSubpath()
        canvas.fill(area, with: .color(.accentColor.opacity(0.15)))
        canvas.stroke(curve, with: .color(.accentColor), style: StrokeStyle(lineWidth: 2, lineJoin: .round))

        var nowLine = Path()
        nowLine.move(to: scale.position(minute: Double(now), level: 0))
        nowLine.addLine(to: scale.position(minute: Double(now), level: 100))
        canvas.stroke(nowLine, with: .color(.primary), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
    }

    private func handle(for point: SchedulePoint, scale: GraphScale) -> some View {
        let isActive = interaction.drag?.id == point.id || focusedID == point.id || (interaction.drag == nil && hoveredPoint(scale)?.id == point.id)
        return Circle()
            .fill(isActive ? Color.accentColor : Color(nsColor: .windowBackgroundColor))
            .stroke(Color.accentColor, lineWidth: 2)
            .frame(width: isActive ? 13 : 10, height: isActive ? 13 : 10)
            .focusable(interactions: .edit)
            .focused($focusedID, equals: point.id)
            .focusEffectDisabled()
            .onKeyPress(keys: [.upArrow, .downArrow, .leftArrow, .rightArrow], phases: [.down, .repeat]) { press in
                interaction.usesKeyboard = true
                switch press.key {
                case .upArrow: nudge(point, level: 1)
                case .downArrow: nudge(point, level: -1)
                case .leftArrow: nudge(point, minutes: -ScheduleCurve.minuteStep)
                default: nudge(point, minutes: ScheduleCurve.minuteStep)
                }
                return .handled
            }
            .onKeyPress(.return) {
                interaction.usesKeyboard = true
                add(after: point)
                return .handled
            }
            .onKeyPress(keys: [.delete, .deleteForward], phases: .down) { _ in
                remove(point)
                return .handled
            }
            .accessibilityElement()
            .accessibilityLabel("Brightness at \(DayTime.text(point.minute))")
            .accessibilityValue("\(point.brightness)%")
            .accessibilityAdjustableAction { nudge(point, level: $0 == .increment ? 5 : -5) }
            .accessibilityAction(named: "Move earlier") { nudge(point, minutes: -15) }
            .accessibilityAction(named: "Move later") { nudge(point, minutes: 15) }
            .accessibilityAction(named: "Add a point after this one") { add(after: point) }
            .accessibilityAction(named: "Remove") { remove(point) }
            .position(scale.position(of: point))
            .allowsHitTesting(false)
    }

    // MARK: Labels

    private var levelLabels: some View {
        VStack(alignment: .trailing, spacing: 0) {
            Text("100%")
            Spacer()
            Text("50%")
            Spacer()
            Text("0%")
        }
        .font(.system(size: 9))
        .foregroundStyle(.secondary)
        .frame(width: Self.axisWidth, height: Self.height)
        .padding(.bottom, 14)
        .accessibilityHidden(true)
    }

    private var timeLabels: some View {
        GeometryReader { geometry in
            let scale = GraphScale(size: geometry.size)
            ForEach([0, 6, 12, 18, 24], id: \.self) { hour in
                Text(DayTime.hourText(hour))
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
                    .fixedSize()
                    // Keep the outer labels inside the panel.
                    .position(x: min(max(scale.position(minute: Double(hour * 60), level: 0).x, 14), geometry.size.width - 14), y: 6)
            }
        }
        .frame(height: 12)
        .accessibilityHidden(true)
    }

    // MARK: Tooltip

    /// The time and level of the point being dragged or pointed at, of the curve at the pointer's time,
    /// or of a point that was just changed with the keyboard.
    private func tooltip(_ scale: GraphScale) -> (text: String, position: CGPoint)? {
        func tip(_ minute: Int, _ level: Int, at position: CGPoint) -> (text: String, position: CGPoint) {
            // Above the place, or below it near the top, and always inside the graph
            let x = min(max(position.x, 46), scale.size.width - 46)
            return ("\(DayTime.text(minute)), \(level)%", CGPoint(x: x, y: position.y < 34 ? position.y + 24 : position.y - 24))
        }
        let selected = interaction.drag?.id ?? hoveredPoint(scale)?.id ?? (interaction.usesKeyboard ? focusedID : nil)
        if let point = points.first(where: { $0.id == selected }) {
            return tip(point.minute, point.brightness, at: scale.position(of: point))
        }
        guard let pointer = interaction.pointer else { return nil }
        let minute = scale.minute(at: pointer)
        return ScheduleCurve.brightness(atSecond: minute * 60, in: points).map { tip(minute, $0, at: pointer) }
    }

    // MARK: Pointer

    private func hoveredPoint(_ scale: GraphScale) -> SchedulePoint? {
        interaction.pointer.flatMap { nearestPoint(to: $0, scale: scale) }
    }

    private func nearestPoint(to position: CGPoint, scale: GraphScale) -> SchedulePoint? {
        func distance(_ point: SchedulePoint) -> CGFloat {
            let place = scale.position(of: point)
            return hypot(place.x - position.x, place.y - position.y)
        }
        return points.min { distance($0) < distance($1) }.flatMap { distance($0) <= Self.grabDistance ? $0 : nil }
    }

    private func pointerDown(at position: CGPoint, clicks: Int, scale: GraphScale) {
        if let point = nearestPoint(to: position, scale: scale) {
            let place = scale.position(of: point)
            interaction.drag = GraphInteraction.Drag(id: point.id, offset: CGSize(width: place.x - position.x, height: place.y - position.y))
            focusedID = point.id
        } else if clicks == 2 {
            add(at: position, scale: scale)
        }
    }

    private func pointerDragged(to position: CGPoint, scale: GraphScale) {
        guard let drag = interaction.drag else { return }
        let place = CGPoint(x: position.x + drag.offset.width, y: position.y + drag.offset.height)
        interaction.draft = ScheduleCurve.moving(
            drag.id, toMinute: scale.exactMinute(at: place), brightness: scale.exactLevel(at: place), in: points
        )
    }

    private func endDrag() {
        if let draft = interaction.draft { controller.setPoints(draft) }
        interaction.draft = nil
        interaction.drag = nil
    }

    private func secondaryClick(at position: CGPoint, scale: GraphScale) {
        guard interaction.drag == nil else { return }
        if let point = nearestPoint(to: position, scale: scale) {
            remove(point)
        } else {
            add(at: position, scale: scale)
        }
    }

    // MARK: Editing

    private func add(at position: CGPoint, scale: GraphScale) {
        let point = SchedulePoint(minute: scale.minute(at: position), brightness: scale.level(at: position))
        guard let points = ScheduleCurve.adding(point, to: controller.points) else { return }
        controller.setPoints(points)
        focusedID = point.id
    }

    private func add(after point: SchedulePoint) {
        guard let result = ScheduleCurve.addingPoint(after: point.id, to: controller.points) else { return }
        controller.setPoints(result.points)
        focusedID = result.added.id
    }

    private func remove(_ point: SchedulePoint) {
        let index = controller.points.firstIndex { $0.id == point.id } ?? 0
        let points = ScheduleCurve.removing(point.id, from: controller.points)
        controller.setPoints(points)
        if focusedID == point.id { focusedID = points[min(index, points.count - 1)].id }
    }

    private func nudge(_ point: SchedulePoint, minutes: Int = 0, level: Int = 0) {
        controller.setPoints(ScheduleCurve.moving(
            point.id, toMinute: Double(point.minute + minutes), brightness: Double(point.brightness + level), in: controller.points
        ))
    }
}

/// What the pointer is doing in the graph.
private final class GraphInteraction: ObservableObject {
    struct Drag {
        var id: SchedulePoint.ID
        var offset: CGSize // From the pointer to the point, so it doesn't jump when the drag starts
    }

    /// The points while one is being dragged. They are applied when the drag ends.
    @Published var draft: [SchedulePoint]?
    @Published var drag: Drag?
    @Published var pointer: CGPoint?
    @Published var usesKeyboard = false
}

/// Converts between places in the graph and times and levels. The margin leaves room for points at the edges.
struct GraphScale: Equatable {
    static let margin: CGFloat = 8
    var size: CGSize

    private var width: CGFloat { max(size.width - 2 * Self.margin, 1) }
    private var height: CGFloat { max(size.height - 2 * Self.margin, 1) }

    func position(minute: Double, level: Double) -> CGPoint {
        CGPoint(
            x: Self.margin + width * minute / Double(DayTime.minutesPerDay),
            y: Self.margin + height * (1 - level / 100)
        )
    }

    func position(of point: SchedulePoint) -> CGPoint {
        position(minute: Double(point.minute), level: Double(point.brightness))
    }

    func exactMinute(at position: CGPoint) -> Double {
        (position.x - Self.margin) / width * Double(DayTime.minutesPerDay)
    }

    func exactLevel(at position: CGPoint) -> Double {
        (1 - (position.y - Self.margin) / height) * 100
    }

    func minute(at position: CGPoint) -> Int {
        ScheduleCurve.snapped(exactMinute(at: position))
    }

    func level(at position: CGPoint) -> Int {
        Int(min(max(exactLevel(at: position), 0), 100).rounded())
    }
}

/// Reports clicks, drags and hovering with their position. SwiftUI has no right-click gesture that says where it was.
private struct PointerArea: NSViewRepresentable {
    var onDown: (CGPoint, _ clicks: Int) -> Void
    var onDrag: (CGPoint) -> Void
    var onUp: () -> Void
    var onSecondaryClick: (CGPoint) -> Void
    var onHover: (CGPoint?) -> Void

    func makeNSView(context: Context) -> PointerView { PointerView(area: self) }
    func updateNSView(_ view: PointerView, context: Context) { view.area = self }

    final class PointerView: NSView {
        var area: PointerArea

        init(area: PointerArea) {
            self.area = area
            super.init(frame: .zero)
            addTrackingArea(NSTrackingArea(
                rect: .zero,
                options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                owner: self
            ))
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

        override var isFlipped: Bool { true }
        override var mouseDownCanMoveWindow: Bool { false }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

        private func position(of event: NSEvent) -> CGPoint { convert(event.locationInWindow, from: nil) }

        override func mouseDown(with event: NSEvent) {
            // Control-click is the same as a right-click.
            if event.modifierFlags.contains(.control) {
                area.onSecondaryClick(position(of: event))
            } else {
                area.onDown(position(of: event), event.clickCount)
            }
        }

        override func mouseDragged(with event: NSEvent) {
            area.onHover(position(of: event))
            area.onDrag(position(of: event))
        }

        override func mouseUp(with event: NSEvent) { area.onUp() }
        override func rightMouseDown(with event: NSEvent) { area.onSecondaryClick(position(of: event)) }
        override func mouseEntered(with event: NSEvent) { area.onHover(position(of: event)) }
        override func mouseMoved(with event: NSEvent) { area.onHover(position(of: event)) }
        override func mouseExited(with event: NSEvent) { area.onHover(nil) }
    }
}
