import ServiceManagement
import SwiftUI

@main
struct MacScreenApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra {
            ControlPanel(store: delegate.store)
        } label: {
            Label("Mac Screen", systemImage: delegate.store.power.active ? "cup.and.saucer.fill" : "sun.horizon.fill")
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = ScreenStore()

    func applicationDidFinishLaunching(_ notification: Notification) {
        store.updates.checks.schedule()
        // Wait for the menu bar app to finish launching before presenting a modal alert.
        Task { @MainActor in
            guard FirstLaunch.requestLoginItem(status: store.login, ask: confirmLoginItem) else { return }
            store.setLogin(true)
            if store.login == .requiresApproval {
                SMAppService.openSystemSettingsLoginItems()
            } else if let error = store.loginError {
                let alert = NSAlert()
                alert.messageText = "Autostart konnte nicht aktiviert werden"
                alert.informativeText = error + "\n\nDu kannst es in den Einstellungen von Mac Screen erneut versuchen."
                alert.runModal()
            }
        }
    }

    private func confirmLoginItem() -> Bool {
        let alert = NSAlert()
        alert.messageText = "Mac Screen beim Anmelden starten?"
        alert.informativeText = "So ist Mac Screen nach jeder Anmeldung direkt in der Menüleiste verfügbar. Du kannst das später in den Einstellungen ändern."
        alert.addButton(withTitle: "Beim Anmelden starten")
        alert.addButton(withTitle: "Nein, danke").keyEquivalent = "\u{1b}"
        NSApp.activate()
        return alert.runModal() == .alertFirstButtonReturn
    }

    func applicationWillTerminate(_ notification: Notification) { store.shutdown() }
}
