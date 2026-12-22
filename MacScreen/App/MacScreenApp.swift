import ServiceManagement
import SwiftUI

@main
struct MacScreenApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    // Shared menu bar grid: 16 pt canvas, 14 pt optical width, 1.5 pt round strokes.
    private static let menuIcon: NSImage = {
        let image = NSImage(size: NSSize(width: 16, height: 16), flipped: false) { _ in
            let outline = NSBezierPath(roundedRect: NSRect(x: 1.75, y: 5.25, width: 12.5, height: 8.5),
                                       xRadius: 1.75, yRadius: 1.75)
            outline.move(to: NSPoint(x: 8, y: 5.25))
            outline.line(to: NSPoint(x: 8, y: 2.25))
            outline.move(to: NSPoint(x: 5.25, y: 2.25))
            outline.line(to: NSPoint(x: 10.75, y: 2.25))
            outline.lineWidth = 1.5
            outline.lineCapStyle = .round
            NSColor.black.setStroke()
            outline.stroke()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Mac Screen"
        return image
    }()

    var body: some Scene {
        MenuBarExtra {
            ControlPanel(store: delegate.store, showPreferences: delegate.showPreferences)
        } label: {
            Image(nsImage: Self.menuIcon)
                .accessibilityLabel("Mac Screen")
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
