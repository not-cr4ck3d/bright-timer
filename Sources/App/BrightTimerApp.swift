import SwiftUI
import Combine

@main
struct BrightTimerApp: App {
    @StateObject private var controller = BrightnessController()

    var body: some Scene {
        MenuBarExtra("BrightTimer", systemImage: "sun.max.fill") {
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

                Toggle("Auto-Timer (8 AM: 80% / 8 PM: 25%)", isOn: $controller.autoTimerEnabled)
                    .onChange(of: controller.autoTimerEnabled) { _, enabled in
                        if enabled {
                            controller.manualOverride = false
                            controller.evaluateSchedule()
                        }
                    }

                if controller.manualOverride && controller.autoTimerEnabled {
                    Button("Resume Auto-Timer Now") {
                        controller.manualOverride = false
                        controller.evaluateSchedule()
                    }
                }

                Divider()

                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .keyboardShortcut("q")
            }
            .padding()
            .frame(width: 260)
        }
        .menuBarExtraStyle(.window)
    }
}

final class BrightnessController: ObservableObject {
    @Published var brightness: Double = 70
    @Published var autoTimerEnabled: Bool = true
    @Published var manualOverride: Bool = false

    private var timer: AnyCancellable?
    private var wakeObserver: NSObjectProtocol?

    init() {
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
        guard autoTimerEnabled, !manualOverride else { return }
        let hour = Calendar.current.component(.hour, from: Date())
        let target = (hour >= 8 && hour < 20) ? 80 : 25

        if Int(brightness) != target {
            brightness = Double(target)
            applyBrightness(target)
        }
    }

    func applyBrightness(_ value: Int) {
        let clamped = max(0, min(100, value))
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
