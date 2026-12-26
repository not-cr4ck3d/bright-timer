import Foundation

/// Sends brightness commands to the monitor one at a time, off the main thread.
/// If several values arrive while a command is running, only the latest is sent.
final class MonitorCommandRunner: @unchecked Sendable {
    private let queue = DispatchQueue(label: "BrightTimer.monitor")
    private let lock = NSLock()
    private var pending: Int?
    private let send: (Int) -> Void

    init(send: @escaping (Int) -> Void = MonitorCommandRunner.runTool) {
        self.send = send
    }

    func setBrightness(_ value: Int) {
        lock.withLock { pending = value }
        queue.async { [self] in
            let latest: Int? = lock.withLock {
                defer { pending = nil }
                return pending
            }
            if let latest { send(latest) }
        }
    }

    private static func runTool(_ value: Int) {
        let process = Process()

        if FileManager.default.fileExists(atPath: "/opt/homebrew/bin/m1ddc") {
            process.executableURL = URL(fileURLWithPath: "/opt/homebrew/bin/m1ddc")
            process.arguments = ["set", "luminance", "\(value)"]
        } else if FileManager.default.fileExists(atPath: "/usr/local/bin/ddcctl") {
            process.executableURL = URL(fileURLWithPath: "/usr/local/bin/ddcctl")
            process.arguments = ["-d", "1", "-b", "\(value)"]
        } else {
            print("Neither m1ddc nor ddcctl found.")
            return
        }

        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            print("Could not run the monitor tool: \(error.localizedDescription)")
        }
    }
}
