import AppKit

struct ExternalMonitor {
    let id: String // The display's system UUID, which stays the same when it is reconnected
    let name: String
    let position: Int // Counted from 1 among external monitors, for ddcctl

    /// Every connected display except the built-in one.
    static func connected() -> [ExternalMonitor] {
        var displays = [CGDirectDisplayID](repeating: 0, count: 16)
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(UInt32(displays.count), &displays, &count) == .success else { return [] }

        let numberKey = NSDeviceDescriptionKey("NSScreenNumber")
        return displays.prefix(Int(count))
            .filter { CGDisplayIsBuiltin($0) == 0 }
            .enumerated()
            .compactMap { offset, display in
                guard let uuid = CGDisplayCreateUUIDFromDisplayID(display)?.takeRetainedValue() else { return nil }
                let screen = NSScreen.screens.first { $0.deviceDescription[numberKey] as? CGDirectDisplayID == display }
                return ExternalMonitor(
                    id: CFUUIDCreateString(nil, uuid) as String,
                    name: screen?.localizedName ?? "External monitor",
                    position: offset + 1
                )
            }
    }
}

/// A command-line tool that sends DDC/CI commands to a monitor.
struct MonitorTool {
    let path: String
    let arguments: (Int, ExternalMonitor) -> [String]

    #if arch(arm64)
    /// The copy of m1ddc inside the app.
    static let supported = [
        MonitorTool(path: Bundle.main.bundleURL.appendingPathComponent("Contents/Helpers/m1ddc").path) {
            ["display", $1.id, "set", "luminance", "\($0)"]
        }
    ]
    static let missingMessage = "Part of BrightTimer is missing. Install the app again."
    #else
    static let supported = [
        MonitorTool(path: "/usr/local/bin/ddcctl") { ["-d", "\($1.position)", "-b", "\($0)"] }
    ]
    static let missingMessage = "Install ddcctl with Homebrew to control the monitor."
    #endif
}

enum MonitorProblem: Equatable {
    case noMonitor
    case toolMissing
    case notResponding([String])

    var message: String {
        switch self {
        case .noMonitor:
            return "No external monitor is connected."
        case .toolMissing:
            return MonitorTool.missingMessage
        case .notResponding(let names):
            return "No response from \(names.formatted()). Check that DDC/CI is on in the monitor's menu."
        }
    }
}

/// Sends brightness commands one at a time, off the main thread.
/// If several values arrive while commands are running, only the latest is sent.
final class MonitorCommandRunner: @unchecked Sendable {
    private let tools: [MonitorTool]
    private let timeout: TimeInterval
    private let queue = DispatchQueue(label: "BrightTimer.monitor")
    private let lock = NSLock()
    private var pending: (value: Int, monitors: [ExternalMonitor])?

    init(tools: [MonitorTool] = MonitorTool.supported, timeout: TimeInterval = 5) {
        self.tools = tools
        self.timeout = timeout
    }

    /// Calls `completion` on the main queue for each value that was sent.
    func setBrightness(_ value: Int, on monitors: [ExternalMonitor], completion: @escaping (MonitorProblem?) -> Void) {
        lock.withLock { pending = (value, monitors) }
        queue.async { [self] in
            let latest = lock.withLock {
                defer { pending = nil }
                return pending
            }
            guard let latest else { return }
            let problem = send(latest.value, to: latest.monitors)
            DispatchQueue.main.async { completion(problem) }
        }
    }

    private func send(_ value: Int, to monitors: [ExternalMonitor]) -> MonitorProblem? {
        guard let tool = tools.first(where: { FileManager.default.isExecutableFile(atPath: $0.path) }) else {
            return .toolMissing
        }
        let failed = monitors.filter { !run(tool.path, tool.arguments(value, $0)) }
        return failed.isEmpty ? nil : .notResponding(failed.map(\.name))
    }

    private func run(_ path: String, _ arguments: [String]) -> Bool {
        let process = Process()
        let finished = DispatchSemaphore(value: 0)
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        process.terminationHandler = { _ in finished.signal() }

        do {
            try process.run()
        } catch {
            return false
        }
        if finished.wait(timeout: .now() + timeout) == .timedOut {
            kill(process.processIdentifier, SIGKILL)
            finished.wait()
            return false
        }
        return process.terminationStatus == 0
    }
}
