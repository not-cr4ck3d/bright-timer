import SwiftUI

/// The controls, shown in the menu bar panel and in the window that opens from Spotlight.
struct MenuBarView: View {
    @ObservedObject var controller: BrightnessController
    @StateObject private var loginItem = LoginItem()
    @State private var isEditingSchedule = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Monitor Brightness: \(Int(controller.brightness))%")
                .font(.headline)
                .monospacedDigit()

            Slider(
                value: Binding(get: { controller.brightness }, set: controller.setManually),
                in: 0...100, step: 5
            )
            .accessibilityLabel("Monitor brightness")

            if let problem = controller.problem {
                Label(problem.message, systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Divider()

            Toggle("Auto-Timer", isOn: $controller.autoTimerEnabled)
                .onChange(of: controller.autoTimerEnabled) { _, enabled in
                    if enabled { controller.resumeSchedule() }
                }

            if controller.autoTimerEnabled {
                if controller.manualOverride {
                    Button("Resume Auto-Timer Now", action: controller.resumeSchedule)
                } else {
                    TimelineView(.everyMinute) { context in
                        Text(nextChange(after: context.date))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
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

            Toggle("Open at Login", isOn: Binding(get: { loginItem.isEnabled }, set: loginItem.setEnabled))

            if let message = loginItem.message {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .padding()
        .frame(width: 300)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            loginItem.refresh()
        }
    }

    private func nextChange(after date: Date) -> String {
        if let change = controller.change(at: date) {
            return "Changing to \(change.to)% by \(ScheduleRule.timeText(change.endMinute))"
        }
        guard let rule = ScheduleRule.next(after: ScheduleRule.minute(of: date), in: controller.rules) else { return "" }
        return "Next: \(rule.brightness)% at \(ScheduleRule.timeText(rule.minute))"
    }
}
