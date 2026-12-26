import SwiftUI
import Combine

@main
struct BrightTimerApp: App {
    @StateObject private var controller = BrightnessController()

    var body: some Scene {
        MenuBarExtra("BrightTimer", systemImage: "sun.max.fill") {
            ControlPanel(controller: controller)
        }
        .menuBarExtraStyle(.window)
    }
}

struct ControlPanel: View {
    @ObservedObject var controller: BrightnessController
    @State private var isEditingSchedule = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Monitor Brightness: \(Int(controller.brightness))%")
                .font(.headline)

            Slider(value: $controller.brightness, in: 0...100, step: 5) { editing in
                // Pause the schedule from the start of the drag so it can't move the slider.
                controller.manualOverride = true
                if !editing {
                    controller.applyBrightness(Int(controller.brightness))
                }
            }

            Divider()

            Toggle("Auto-Timer", isOn: $controller.autoTimerEnabled)
                .onChange(of: controller.autoTimerEnabled) { _, enabled in
                    if enabled {
                        controller.manualOverride = false
                        controller.evaluateSchedule()
                    }
                }

            if controller.autoTimerEnabled && !controller.manualOverride {
                TimelineView(.everyMinute) { context in
                    Text(nextChange(after: context.date))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if controller.manualOverride && controller.autoTimerEnabled {
                Button("Resume Auto-Timer Now") {
                    controller.manualOverride = false
                    controller.evaluateSchedule()
                }
            }

            if isEditingSchedule {
                ScheduleEditorView(controller: controller)
            }

            Button(isEditingSchedule ? "Done" : "Edit Schedule") {
                if isEditingSchedule { controller.sortRules() }
                isEditingSchedule.toggle()
            }

            Divider()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .padding()
        .frame(width: 300)
    }

    private func nextChange(after date: Date) -> String {
        if let change = controller.change(at: date) {
            let end = ScheduleRule.date(for: change.endMinute).formatted(date: .omitted, time: .shortened)
            return "Changing to \(change.to)% by \(end)"
        }
        guard let rule = ScheduleRule.next(after: ScheduleRule.minute(of: date), in: controller.rules) else { return "" }
        let time = ScheduleRule.date(for: rule.minute).formatted(date: .omitted, time: .shortened)
        return "Next: \(rule.brightness)% at \(time)"
    }
}

final class BrightnessController: ObservableObject {
    @Published var brightness: Double = 70
    @Published var autoTimerEnabled: Bool {
        didSet { store.saveAutoTimerEnabled(autoTimerEnabled) }
    }
    @Published var manualOverride: Bool = false
    @Published var rules: [ScheduleRule] {
        didSet { if rules != oldValue { store.save(rules) } }
    }

    @Published var changesGradually: Bool {
        didSet { store.saveChangesGradually(changesGradually) }
    }
    @Published var gradualMinutes: Int {
        didSet { store.saveGradualMinutes(gradualMinutes) }
    }

    private let store: ScheduleStore
    private let monitor: MonitorCommandRunner
    private var lastApplied: Int?

    private var timer: AnyCancellable?
    private var wakeObserver: NSObjectProtocol?

    init(store: ScheduleStore = ScheduleStore(), monitor: MonitorCommandRunner = MonitorCommandRunner()) {
        self.store = store
        self.monitor = monitor
        autoTimerEnabled = store.loadAutoTimerEnabled()
        rules = store.loadRules()
        changesGradually = store.loadChangesGradually()
        gradualMinutes = store.loadGradualMinutes()
        evaluateSchedule()

        // Check often enough for gradual changes to look smooth
        timer = Timer.publish(every: 5, tolerance: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.evaluateSchedule()
            }

        // Re-apply schedule immediately when Mac wakes from sleep
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.manualOverride = false
            self?.evaluateSchedule()
        }
    }

    func evaluateSchedule() {
        guard autoTimerEnabled, !manualOverride,
              let target = ScheduleRule.brightness(
                  atSecond: ScheduleRule.second(of: Date()), in: rules, over: activeGradualMinutes
              )
        else { return }

        if Int(brightness) != target || lastApplied != target {
            brightness = Double(target)
            applyBrightness(target)
        }
    }

    private var activeGradualMinutes: Int { changesGradually ? gradualMinutes : 0 }

    func change(at date: Date) -> ScheduleRule.Change? {
        ScheduleRule.change(atSecond: ScheduleRule.second(of: date), in: rules, over: activeGradualMinutes)
    }

    /// Adds a time with the level that already applies then, so nothing changes until it is edited.
    func addRule() {
        guard let minute = ScheduleRule.unusedMinute(in: rules) else { return }
        let level = ScheduleRule.active(at: minute, in: rules)?.brightness ?? 80
        rules.append(ScheduleRule(minute: minute, brightness: level))
        evaluateSchedule()
    }

    func deleteRule(id: ScheduleRule.ID) {
        guard rules.count > 1 else { return }
        rules.removeAll { $0.id == id }
        evaluateSchedule()
    }

    func sortRules() {
        rules.sort { $0.minute < $1.minute }
    }

    func applyBrightness(_ value: Int) {
        let clamped = max(0, min(100, value))
        lastApplied = clamped
        monitor.setBrightness(clamped)
    }
}
