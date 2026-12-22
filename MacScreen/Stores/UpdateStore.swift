import AppKit
import Observation

@MainActor @Observable
final class UpdateStore {
    enum State {
        case idle, checking, current, available(UpdateRelease), downloading, restarting, failed(String)
    }

    let checks = UpdateChecks(current: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–")
    var current: String { checks.current }
    private(set) var state: State = .idle

    var visible: Bool {
        if case .idle = state { return false }
        return true
    }

    var busy: Bool {
        switch state {
        case .checking, .downloading, .restarting: true
        default: false
        }
    }

    func close() {
        if !busy { state = .idle }
    }

    func showAvailable() {
        if !busy, let release = checks.available {
            state = .available(release)
        }
    }

    func check() {
        guard !busy else { return }
        state = .checking
        Task {
            do {
                if let release = try await checks.request().value {
                    state = .available(release)
                } else {
                    state = .current
                }
            } catch {
                state = .failed(error.localizedDescription)
            }
        }
    }

    private func relaunch(_ url: URL) async throws {
        let config = NSWorkspace.OpenConfiguration()
        config.createsNewApplicationInstance = true
        let app = try await NSWorkspace.shared.openApplication(at: url, configuration: config)
        guard app.processIdentifier != ProcessInfo.processInfo.processIdentifier else { throw UpdateError.restart }
        // Launch Services can return before the new process completes startup.
        for _ in 0..<100 {
            if app.isTerminated { throw UpdateError.restart }
            if app.isFinishedLaunching { return }
            try await Task.sleep(for: .milliseconds(100))
        }
        app.terminate()
        throw UpdateError.restart
    }

    func install(from store: ScreenStore) {
        guard case .available(let release) = state else { return }
        state = .downloading
        Task {
            do {
                guard let url = Bundle.main.url(forResource: "UpdatePublicKey", withExtension: "txt"),
                      let key = try? Data(base64Encoded: String(contentsOf: url, encoding: .utf8)
                        .trimmingCharacters(in: .whitespacesAndNewlines)) else { throw UpdateError.signature }
                let installer = UpdateInstaller(target: Bundle.main.bundleURL, publicKey: key)
                let update = try await installer.prepare(release)
                state = .restarting
                let wasActive = store.power.active
                let deadline = store.power.end
                store.shutdown()
                do {
                    try await update.install(relaunch: relaunch)
                } catch {
                    store.opened()
                    if wasActive { store.power.start(until: deadline, display: store.prefs.display) }
                    throw error
                }
                NSApp.terminate(nil)
            } catch {
                state = .failed(error.localizedDescription)
            }
        }
    }
}
