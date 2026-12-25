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
                if !editing {
                    controller.manualOverride = true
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

    private let store: ScheduleStore
    private var lastApplied: Int?

    private var timer: AnyCancellable?
    private var wakeObserver: NSObjectProtocol?

    init(store: ScheduleStore = ScheduleStore()) {
        self.store = store
        autoTimerEnabled = store.loadAutoTimerEnabled()
        rules = store.loadRules()
        evaluateSchedule()

        // Check schedule every 60 seconds
        timer = Timer.publish(every: 60, on: .main, in: .common)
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
              let target = ScheduleRule.active(at: ScheduleRule.minute(of: Date()), in: rules)?.brightness
        else { return }

        if Int(brightness) != target || lastApplied != target {
            brightness = Double(target)
            applyBrightness(target)
        }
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
        let process = Process()

        if FileManager.default.fileExists(atPath: "/opt/homebrew/bin/m1ddc") {
            process.executableURL = URL(fileURLWithPath: "/opt/homebrew/bin/m1ddc")
            process.arguments = ["set", "luminance", "\(clamped)"]
        } else if FileManager.default.fileExists(atPath: "/usr/local/bin/ddcctl") {
            process.executableURL = URL(fileURLWithPath: "/usr/local/bin/ddcctl")
            process.arguments = ["-d", "1", "-b", "\(clamped)"]
        } else {
            print("Neither m1ddc nor ddcctl found.")
            return
        }

        try? process.run()
    }
}
