import AppKit
import Observation
import ServiceManagement

@MainActor @Observable
final class ScreenStore: NSObject {
    let updates = UpdateStore()
    let power = PowerSession()
    let appearance = AppearanceAutomation()
    var automaticAppearance = UserDefaults.standard.bool(forKey: "automaticAppearance") {
        didSet {
            UserDefaults.standard.set(automaticAppearance, forKey: "automaticAppearance")
            refresh()
        }
    }
    let location = LocationRequest()
    private let filter = DisplayFilter()
    private(set) var solar: SolarCycle
    private(set) var fluxRunning = false
    private(set) var filterError: String?
    private(set) var loginError: String?
    private(set) var login = SMAppService.mainApp.status
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var settling: Task<Void, Never>?

    var prefs: Preferences {
        didSet {
            if let data = try? JSONEncoder().encode(prefs) { UserDefaults.standard.set(data, forKey: "settings") }
            if prefs.mode != oldValue.mode || prefs.place != oldValue.place || prefs.temperature != oldValue.temperature {
                refresh()
            }
            if power.active {
                if prefs.minutes != oldValue.minutes {
                    start()
                } else if prefs.display != oldValue.display {
                    power.start(until: power.end, display: prefs.display)
                }
            }
        }
    }

    override init() {
        let saved = UserDefaults.standard.data(forKey: "settings")
        let preferences = saved.flatMap { try? JSONDecoder().decode(Preferences.self, from: $0) } ?? Preferences()
        prefs = preferences
        solar = SolarCycle(now: .now, place: preferences.place)
        super.init()
        let workspace = NSWorkspace.shared.notificationCenter
        for event in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification] {
            workspace.addObserver(self, selector: #selector(reconfigure), name: event, object: nil)
        }
        for event in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            workspace.addObserver(self, selector: #selector(appChanged(_:)), name: event, object: nil)
        }
        for event in [NSApplication.didChangeScreenParametersNotification, .NSSystemClockDidChange, .NSSystemTimeZoneDidChange] {
            NotificationCenter.default.addObserver(self, selector: #selector(reconfigure), name: event, object: nil)
        }
        refresh()
    }

    @objc private func appChanged(_ note: Notification) {
        let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
        if app?.bundleIdentifier == "org.herf.Flux" { reconfigure() }
    }

    @objc private func reconfigure() {
        power.schedule()
        updates.checks.schedule()
        settling?.cancel()
        settling = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(750)) } catch { return }
            self?.refresh()
        }
    }

    var effectiveTemperature: Double {
        switch prefs.mode {
        case .off: 6500
        case .manual: prefs.temperature
        case .solar: 6500 - solar.warmth * (6500 - prefs.temperature)
        }
    }

    func refresh() {
        timer?.invalidate()
        solar = SolarCycle(now: .now, place: prefs.place)
        fluxRunning = !NSRunningApplication.runningApplications(withBundleIdentifier: "org.herf.Flux").isEmpty
        filterError = filter.update(kelvin: fluxRunning ? 6500 : effectiveTemperature)
        appearance.update(for: solar, enabled: automaticAppearance)
        guard let date = solar.nextRefresh(filter: prefs.mode == .solar && !fluxRunning,
                                           appearance: automaticAppearance) else { return }
        let next = Timer(fire: date, interval: 0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        next.tolerance = 1
        RunLoop.main.add(next, forMode: .common)
        timer = next
    }

    func retryAppearance() {
        appearance.stop()
        refresh()
    }

    func refreshLogin() {
        let status = SMAppService.mainApp.status
        if status != login { loginError = nil }
        login = status
    }

    func opened() {
        refreshLogin()
        power.schedule()
        refresh()
    }

    func start() { power.start(minutes: prefs.minutes, display: prefs.display) }

    func setLogin(_ enabled: Bool) {
        loginError = nil
        refreshLogin()
        if enabled && login == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
            return
        }
        guard enabled != (login == .enabled) else { return }
        do {
            if enabled { try SMAppService.mainApp.register() }
            else { try SMAppService.mainApp.unregister() }
        } catch {
            loginError = "Autostart konnte nicht geändert werden. " + error.localizedDescription
        }
        refreshLogin()
    }

    func shutdown() {
        settling?.cancel()
        timer?.invalidate()
        appearance.stop()
        power.stop()
        filter.restore()
    }
}
