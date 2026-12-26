import SwiftUI

struct ScheduleEditorView: View {
    @ObservedObject var controller: BrightnessController

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Scroll only a long list, so short ones keep the height their controls need.
            if controller.rules.count > 4 {
                ScrollView {
                    rows.padding(.trailing, 4)
                }
                .frame(height: 270)
            } else {
                rows
            }

            Button("Add Time", action: controller.addRule)

            HStack {
                Toggle("Change gradually", isOn: $controller.changesGradually)
                Spacer()
                Picker("Length of a gradual change", selection: $controller.gradualMinutes) {
                    ForEach(ScheduleStore.gradualMinuteChoices, id: \.self) { minutes in
                        Text("\(minutes) min").tag(minutes)
                    }
                }
                .labelsHidden()
                .fixedSize()
                .disabled(!controller.changesGradually)
            }
            .onChange(of: controller.changesGradually) { controller.evaluateSchedule() }
            .onChange(of: controller.gradualMinutes) { controller.evaluateSchedule() }
        }
    }

    private var rows: some View {
        VStack(spacing: 12) {
            ForEach($controller.rules) { $rule in
                ScheduleRuleRow(
                    rule: $rule,
                    canDelete: controller.rules.count > 1,
                    onCommit: controller.evaluateSchedule,
                    onDelete: { controller.deleteRule(id: rule.id) }
                )
            }
        }
    }
}

private struct ScheduleRuleRow: View {
    @Binding var rule: ScheduleRule
    let canDelete: Bool
    let onCommit: () -> Void
    let onDelete: () -> Void

    private var timeText: String { ScheduleRule.timeText(rule.minute) }

    private var time: Binding<Date> {
        Binding(
            get: { ScheduleRule.date(for: rule.minute) },
            set: {
                rule.minute = ScheduleRule.minute(of: $0)
                onCommit()
            }
        )
    }

    private var level: Binding<Double> {
        Binding(get: { Double(rule.brightness) }, set: { rule.brightness = Int($0) })
    }

    var body: some View {
        VStack(spacing: 4) {
            HStack {
                DatePicker("Start time", selection: time, displayedComponents: .hourAndMinute)
                    .labelsHidden()
                Spacer()
                Text("\(rule.brightness)%")
                    .monospacedDigit()
                Button(action: onDelete) {
                    Image(systemName: "trash")
                }
                .buttonStyle(.borderless)
                .disabled(!canDelete)
                .accessibilityLabel("Delete \(timeText)")
            }
            Slider(value: level, in: 0...100, step: 5) { editing in
                if !editing { onCommit() }
            }
            .accessibilityLabel("Brightness from \(timeText)")
        }
    }
}
