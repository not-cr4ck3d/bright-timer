import SwiftUI

/// The controls, shown in the menu bar panel and in the window that opens from Spotlight.
struct MenuBarView: View {
    @ObservedObject var controller: BrightnessController
    @StateObject private var loginItem = LoginItem()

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

            HStack {
                Toggle("Auto Schedule", isOn: $controller.autoScheduleEnabled)
                    .onChange(of: controller.autoScheduleEnabled) { _, enabled in
                        if enabled { controller.resumeSchedule() }
                    }
                Spacer()
                Toggle("Open at Login", isOn: Binding(get: { loginItem.isEnabled }, set: loginItem.setEnabled))
            }

            Toggle("Match Mac Brightness", isOn: $controller.matchesMac)

            if controller.matchesMac {
                Text(controller.macLevel.map { "Following your Mac's screen: \(Int($0.rounded()))%" }
                    ?? "Can't read your Mac's screen brightness. If the lid is closed, open it. Your monitors stay as they are.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let message = loginItem.message {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if controller.autoScheduleEnabled {
                if controller.manualOverride {
                    Button("Resume Auto Schedule", action: controller.resumeSchedule)
                } else {
                    TimelineView(.everyMinute) { context in
                        Text(nextChange(after: context.date))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                ScheduleEditorView(controller: controller)
            }

            Divider()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
        .padding()
        .frame(width: 300)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in
            loginItem.refresh()
            controller.sortRules()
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
