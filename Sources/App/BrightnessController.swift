import AppKit
import Combine

final class BrightnessController: ObservableObject {
    @Published var brightness: Double
    @Published var manualOverride = false
    @Published private(set) var problem: MonitorProblem?
    @Published var autoScheduleEnabled: Bool {
        didSet { store.saveAutoScheduleEnabled(autoScheduleEnabled) }
    }
    @Published var rules: [ScheduleRule] {
        didSet { if rules != oldValue { store.save(rules) } }
    }
    @Published var changesGradually: Bool {
        didSet { store.saveChangesGradually(changesGradually) }
    }
    @Published var gradualMinutes: Int {
        didSet { store.saveGradualMinutes(gradualMinutes) }
    }

    private let store: ScheduleStore
    private let monitor: MonitorCommandRunner
    private let connectedMonitors: () -> [ExternalMonitor]
    private let now: () -> Date
    private var lastRequested: Int?
    private var needsResend = false
    private var retryDate = Date.distantPast
    private var subscriptions: Set<AnyCancellable> = []

    init(
        store: ScheduleStore = ScheduleStore(),
        monitor: MonitorCommandRunner = MonitorCommandRunner(),
        connectedMonitors: @escaping () -> [ExternalMonitor] = ExternalMonitor.connected,
        now: @escaping () -> Date = Date.init
    ) {
        self.store = store
        self.monitor = monitor
        self.connectedMonitors = connectedMonitors
        self.now = now
        brightness = Double(store.loadLastBrightness())
        autoScheduleEnabled = store.loadAutoScheduleEnabled()
        rules = store.loadRules()
        changesGradually = store.loadChangesGradually()
        gradualMinutes = store.loadGradualMinutes()
        evaluateSchedule()

        // Check often enough for gradual changes to look smooth
        Timer.publish(every: 5, tolerance: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.tick() }
            .store(in: &subscriptions)

        // Go back to the schedule as soon as the Mac wakes from sleep
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.wake() }
            .store(in: &subscriptions)

        // A monitor that was unplugged or asleep missed its commands, so send the level again.
        // Wait a moment first, because monitors ignore commands while they start up.
        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .merge(with: NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.screensDidWakeNotification))
            .debounce(for: .seconds(3), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in self?.resend() }
            .store(in: &subscriptions)
    }

    private var activeGradualMinutes: Int { changesGradually ? gradualMinutes : 0 }

    func evaluateSchedule() {
        guard autoScheduleEnabled, !manualOverride,
              let target = ScheduleRule.brightness(
                  atSecond: ScheduleRule.second(of: now()), in: rules, over: activeGradualMinutes
              )
        else { return }

        if Int(brightness) != target || lastRequested != target {
            brightness = Double(target)
            applyBrightness(target)
        }
    }

    /// Sets a level by hand, which pauses the schedule. This runs for every step, so the
    /// monitor follows the slider whether it is moved by mouse, keyboard or VoiceOver.
    func setManually(_ value: Double) {
        guard value != brightness else { return }
        manualOverride = true
        brightness = value
        applyBrightness(Int(value))
    }

    func resumeSchedule() {
        manualOverride = false
        evaluateSchedule()
    }

    /// Follows the schedule, and tries a failed command again every 30 seconds.
    func tick() {
        evaluateSchedule()
        if needsResend, Date() >= retryDate { resend() }
    }

    func wake() {
        resumeSchedule()
        resend()
    }

    /// Sends the current level again, even if it hasn't changed.
    func resend() {
        guard let lastRequested else { return }
        applyBrightness(lastRequested)
    }

    func applyBrightness(_ value: Int) {
        lastRequested = value
        store.saveLastBrightness(value)
        let monitors = connectedMonitors()
        guard !monitors.isEmpty else {
            // Connecting a monitor triggers a resend, so there is nothing to retry until then.
            needsResend = false
            problem = .noMonitor
            return
        }
        monitor.setBrightness(value, on: monitors) {[weak self] problem in
            guard let self else { return }
            needsResend = problem != nil
            retryDate = Date().addingTimeInterval(30)
            if self.problem != problem { self.problem = problem }
        }
    }

    func change(at date: Date) -> ScheduleRule.Change? {
        ScheduleRule.change(atSecond: ScheduleRule.second(of: date), in: rules, over: activeGradualMinutes)
    }

    /// Adds a time with the level that already applies then, so nothing changes until it is edited.
    func addRule() {
        guard let minute = ScheduleRule.unusedMinute(in: rules),
              let level = ScheduleRule.active(at: minute, in: rules)?.brightness
        else { return }
        rules.append(ScheduleRule(minute: minute, brightness: level))
        sortRules()
        evaluateSchedule()
    }

    func deleteRule(id: ScheduleRule.ID) {
        guard rules.count > 1 else { return }
        rules.removeAll { $0.id == id }
        evaluateSchedule()
    }

    /// Puts the times in order. Not done while a time is being edited, so rows don't move under the pointer.
    func sortRules() {
        rules.sort { $0.minute < $1.minute }
    }
}
