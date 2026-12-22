import ServiceManagement
import SwiftUI

@main
struct MacScreenApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra {
            ControlPanel(store: delegate.store, showPreferences: delegate.showPreferences)
        } label: {
            Label("Mac Screen", systemImage: "display")
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let store = ScreenStore()

    private var preferencesWindow: NSWindow?

    func showPreferences() {
        NSApp.activate()
        if let preferencesWindow {
            preferencesWindow.makeKeyAndOrderFront(nil)
            return
        }
        let controller = NSHostingController(rootView: PreferencesView(store: store))
        controller.sizingOptions = [.preferredContentSize]
        let window = NSWindow(contentViewController: controller)
        window.title = "Mac Screen – Einstellungen"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        preferencesWindow = window
        window.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        preferencesWindow = nil
        store.updates.close()
    }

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
        alert.messageText = "Mac Screen bei Anmeldung starten?"
        alert.informativeText = "So ist Mac Screen nach jeder Anmeldung direkt in der Menüleiste verfügbar. Du kannst das später in den Einstellungen ändern."
        alert.addButton(withTitle: "Bei Anmeldung starten")
        alert.addButton(withTitle: "Nein, danke").keyEquivalent = "\u{1b}"
        NSApp.activate()
        return alert.runModal() == .alertFirstButtonReturn
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        store.updates.restarting ? .terminateCancel : .terminateNow
    }

    func applicationWillTerminate(_ notification: Notification) { store.shutdown() }
}
