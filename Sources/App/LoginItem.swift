import Combine
import ServiceManagement

/// The app's entry under System Settings > General > Login Items.
@MainActor
final class LoginItem: ObservableObject {
    @Published private(set) var isEnabled = false
    @Published private(set) var message: String?

    init() {
        refresh()
    }

    /// Reads the system's state, which can also be changed in System Settings.
    func refresh() {
        let status = SMAppService.mainApp.status
        isEnabled = status == .enabled
        message = status == .requiresApproval ? "Allow BrightTimer in System Settings > General > Login Items." : nil
    }

    func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            refresh()
        } catch {
            refresh()
            message = message ?? "macOS didn't allow this change: \(error.localizedDescription)"
        }
    }
}
