import AppKit
import Observation

@MainActor @Observable
final class UpdateStore {
    enum State {
        case idle, checking, current, downloading, restarting, failed(String)
    }

    let checks = UpdateChecks(current: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–")
    var current: String { checks.current }
    private(set) var state: State = .idle

    var busy: Bool {
        switch state {
        case .checking, .downloading, .restarting: true
        default: false
        }
    }

    var restarting: Bool {
        if case .restarting = state { return true }
        return false
    }

    func close() {
        if !busy { state = .idle }
    }

    func check() {
        guard !busy else { return }
        state = .checking
        Task {
            do {
                let release = try await checks.request().value
                state = release == nil ? .current : .idle
            } catch {
                state = .failed(error.localizedDescription)
            }
        }
    }

    func install(from store: ScreenStore) {
        guard !busy, let release = checks.available else { return }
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
                    try await update.install(relaunch: StagedUpdate.relaunch)
                } catch {
                    store.opened()
                    if wasActive { store.power.start(until: deadline, display: store.prefs.display) }
                    throw error
                }
                state = .idle
                NSApp.terminate(nil)
            } catch {
                state = .failed(error.localizedDescription)
            }
        }
    }
}
