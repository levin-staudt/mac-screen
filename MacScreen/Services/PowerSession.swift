import Foundation
import IOKit.pwr_mgt
import Observation

@MainActor @Observable
final class PowerSession {
    private(set) var end: Date?
    private(set) var active = false
    private(set) var error: String?
    @ObservationIgnored private var assertion: IOPMAssertionID?
    @ObservationIgnored private var timer: Timer?

    func start(minutes: Int, display: Bool) {
        let deadline = minutes > 0 ? Date.now.addingTimeInterval(Double(minutes) * 60) : nil
        start(until: deadline, display: display)
    }

    func start(until deadline: Date?, display: Bool) {
        stop()
        if let deadline, deadline <= .now { return }
        var id = IOPMAssertionID()
        let type = display ? kIOPMAssertionTypePreventUserIdleDisplaySleep : kIOPMAssertionTypePreventUserIdleSystemSleep
        let result = IOPMAssertionCreateWithName(type as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn),
                                                  "Mac Screen – Wachhalten" as CFString, &id)
        guard result == kIOReturnSuccess else {
            error = "macOS konnte das Wachhalten nicht aktivieren."
            return
        }
        assertion = id
        end = deadline
        active = true
        schedule()
    }

    func schedule() {
        timer?.invalidate()
        guard let end else { return }
        guard end > .now else { stop(); return }
        let expiry = Timer(fire: end, interval: 0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.schedule() }
        }
        RunLoop.main.add(expiry, forMode: .common)
        timer = expiry
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        if let assertion { IOPMAssertionRelease(assertion) }
        assertion = nil
        end = nil
        active = false
        error = nil
    }
}
