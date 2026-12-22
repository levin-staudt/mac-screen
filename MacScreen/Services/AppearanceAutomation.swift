import AppKit
import Carbon
import Observation

@MainActor @Observable
final class AppearanceAutomation {
    enum Failure: LocalizedError {
        case permission, unavailable

        var errorDescription: String? {
            switch self {
            case .permission:
                "Erlaube Mac Screen unter „Datenschutz & Sicherheit → Automation“ den Zugriff auf „System Events“."
            case .unavailable:
                "macOS konnte das Erscheinungsbild nicht umstellen. Versuche es erneut."
            }
        }
    }

    private(set) var error: Failure?
    private let apply: (Bool) async throws -> Void
    @ObservationIgnored private var request: Task<Void, Never>?
    @ObservationIgnored private var lastNight: Bool?
    @ObservationIgnored private var nextEvent: Date?

    init(apply: @escaping (Bool) async throws -> Void = SystemAppearance.apply) {
        self.apply = apply
    }

    // Only act once per solar period. Opening the panel or moving the temperature
    // slider must not undo a manual appearance change or repeat a permission prompt.
    @discardableResult
    func update(for solar: SolarCycle, enabled: Bool) -> Task<Void, Never>? {
        guard enabled else { stop(); return nil }
        guard solar.isNight != lastNight || solar.next?.date != nextEvent else { return nil }
        stop()
        lastNight = solar.isNight
        nextEvent = solar.next?.date
        let task = Task { [weak self, apply, dark = solar.isNight] in
            do {
                try Task.checkCancellation()
                try await apply(dark)
            } catch {
                guard !Task.isCancelled else { return }
                self?.error = error as? Failure ?? .unavailable
            }
        }
        request = task
        return task
    }

    func stop() {
        request?.cancel()
        request = nil
        lastNight = nil
        nextEvent = nil
        error = nil
    }
}

// System Events exposes "dark mode of appearance preferences" in its scripting
// dictionary. Send only those property events, off the main thread.
private enum SystemAppearance {
    private static let bundleID = "com.apple.systemevents"
    private typealias Failure = AppearanceAutomation.Failure

    static func apply(dark: Bool) async throws {
        if NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).isEmpty {
            let workspace = NSWorkspace.shared
            guard let url = workspace.urlForApplication(withBundleIdentifier: bundleID) else { throw Failure.unavailable }
            let config = NSWorkspace.OpenConfiguration()
            config.activates = false
            _ = try await workspace.openApplication(at: url, configuration: config)
        }
        try Task.checkCancellation()
        // Ask for Automation access with a read first. If the user disables the
        // schedule while the prompt is open, no write follows.
        guard let current = try send(kAEGetData).paramDescriptor(forKeyword: keyDirectObject) else {
            throw Failure.unavailable
        }
        try Task.checkCancellation()
        guard current.booleanValue != dark else { return }
        _ = try send(kAESetData, dark: dark)
    }

    private static func property(_ code: String, of parent: NSAppleEventDescriptor = .null()) throws -> NSAppleEventDescriptor {
        let record = NSAppleEventDescriptor.record()
        let id = code.utf8.reduce(UInt32(0)) { ($0 << 8) | UInt32($1) }
        record.setDescriptor(.init(typeCode: typeProperty), forKeyword: AEKeyword(keyAEDesiredClass))
        record.setDescriptor(.init(enumCode: OSType(formPropertyID)), forKeyword: AEKeyword(keyAEKeyForm))
        record.setDescriptor(.init(typeCode: id), forKeyword: AEKeyword(keyAEKeyData))
        record.setDescriptor(parent, forKeyword: AEKeyword(keyAEContainer))
        guard let result = record.coerce(toDescriptorType: typeObjectSpecifier) else { throw Failure.unavailable }
        return result
    }

    private static func send(_ command: AEEventID, dark: Bool? = nil) throws -> NSAppleEventDescriptor {
        let event = NSAppleEventDescriptor(eventClass: AEEventClass(kAECoreSuite), eventID: command,
            targetDescriptor: NSAppleEventDescriptor(bundleIdentifier: bundleID),
            returnID: AEReturnID(kAutoGenerateReturnID), transactionID: AETransactionID(kAnyTransactionID))
        event.setParam(try property("thme", of: property("aprp")), forKeyword: keyDirectObject)
        if let dark { event.setParam(.init(boolean: dark), forKeyword: AEKeyword(keyAEData)) }
        let reply: NSAppleEventDescriptor
        do {
            reply = try event.sendEvent(options: [.waitForReply, .canInteract], timeout: 60)
        } catch {
            throw failure((error as NSError).code)
        }
        if let code = reply.paramDescriptor(forKeyword: keyErrorNumber)?.int32Value, code != 0 {
            throw failure(Int(code))
        }
        return reply
    }

    private static func failure(_ code: Int) -> Failure {
        switch code {
        case Int(errAEEventNotPermitted), Int(errAEEventWouldRequireUserConsent): .permission
        default: .unavailable
        }
    }
}
