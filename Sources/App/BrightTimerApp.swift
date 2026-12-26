import SwiftUI

@main
struct BrightTimerApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        MenuBarExtra("BrightTimer", systemImage: "sun.max.fill") {
            MenuBarView(controller: appDelegate.controller)
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let controller = BrightnessController()

    private var window: NSWindow?

    /// Hands over to a copy that is already running, for example one opened from another folder.
    func applicationDidFinishLaunching(_ notification: Notification) {
        guard let id = Bundle.main.bundleIdentifier,
              let other = NSRunningApplication.runningApplications(withBundleIdentifier: id)
                  .first(where: { $0 != .current }),
              let url = other.bundleURL
        else { return }
        NSWorkspace.shared.open(url)
        NSApp.terminate(nil)
    }

    /// Opening the app again from Spotlight or Finder shows the controls in a window,
    /// so they can be reached when the menu bar icon is hidden.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        let window = self.window ?? makeWindow()
        self.window = window
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        return false
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: MenuBarView(controller: controller)))
        window.title = "BrightTimer"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }
}
