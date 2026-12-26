import AppKit

struct ExternalMonitor: Identifiable {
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

/// Sends brightness commands off the main thread, to all monitors at the same time.
/// Each monitor gets one command at a time. If several values arrive meanwhile, only the latest is sent.
final class MonitorCommandRunner: @unchecked Sendable {
    private let tools: [MonitorTool]
    private let timeout: TimeInterval
    private let queue = DispatchQueue(label: "BrightTimer.monitor", attributes: .concurrent)
    private let lock = NSLock()
    private var monitors: [ExternalMonitor] = []
    private var pending: [ExternalMonitor.ID: (value: Int, monitor: ExternalMonitor)] = [:]
    private var busy: Set<ExternalMonitor.ID> = []
    private var failed: Set<ExternalMonitor.ID> = []

    init(tools: [MonitorTool] = MonitorTool.supported, timeout: TimeInterval = 5) {
        self.tools = tools
        self.timeout = timeout
    }

    /// Calls `completion` on the main queue after each command, with the state of all monitors.
    func setBrightness(_ value: Int, on monitors: [ExternalMonitor], completion: @escaping (MonitorProblem?) -> Void) {
        lock.withLock {
            self.monitors = monitors
            for monitor in monitors {
                pending[monitor.id] = (value, monitor)
                if busy.insert(monitor.id).inserted {
                    queue.async { [self] in sendPending(to: monitor.id, completion: completion) }
                }
            }
        }
    }

    private func sendPending(to id: ExternalMonitor.ID, completion: @escaping (MonitorProblem?) -> Void) {
        while let next = takePending(for: id) {
            let problem = send(next.value, to: next.monitor)
            DispatchQueue.main.async { completion(problem) }
        }
    }

    private func takePending(for id: ExternalMonitor.ID) -> (value: Int, monitor: ExternalMonitor)? {
        lock.withLock {
            let next = pending.removeValue(forKey: id)
            if next == nil { busy.remove(id) }
            return next
        }
    }

    private func send(_ value: Int, to monitor: ExternalMonitor) -> MonitorProblem? {
        guard let tool = tools.first(where: { FileManager.default.isExecutableFile(atPath: $0.path) }) else {
            return .toolMissing
        }
        let succeeded = run(tool.path, tool.arguments(value, monitor))
        return lock.withLock {
            if succeeded { failed.remove(monitor.id) } else { failed.insert(monitor.id) }
            let names = monitors.filter { failed.contains($0.id) }.map(\.name)
            return names.isEmpty ? nil : .notResponding(names)
        }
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
