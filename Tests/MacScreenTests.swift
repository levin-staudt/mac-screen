import Foundation
import Testing

struct MacScreenTests {
    @Test func existingAutomaticModeIsPreserved() throws {
        let settings = #"{"mode":"Sonne","temperature":2800,"minutes":30,"display":true,"place":{"latitude":52.52,"longitude":13.405}}"#
        let prefs = try JSONDecoder().decode(Preferences.self, from: Data(settings.utf8))
        #expect(prefs.mode == .solar)
        #expect(prefs.mode.title == "Automatisch")
        #expect(prefs.temperature == 2800 && prefs.minutes == 30 && prefs.display)
    }

    private func date(_ iso: String) -> Date { ISO8601DateFormatter().date(from: iso)! }

    @Test func berlinSolstice() throws {
        let night = SolarCycle(now: date("2026-12-22T03:00:00Z"), place: .berlin)
        #expect(night.warmth == 1)
        let sunrise = try #require(night.next)
        #expect(sunrise.rising)
        #expect(abs(sunrise.date.timeIntervalSince(date("2026-12-22T07:15:00Z"))) < 300)
        let day = SolarCycle(now: date("2026-12-22T11:00:00Z"), place: .berlin)
        #expect(day.warmth == 0)
        let sunset = try #require(day.next)
        #expect(!sunset.rising)
        #expect(abs(sunset.date.timeIntervalSince(date("2026-12-22T14:55:00Z"))) < 300)
        for event in [sunrise, sunset] {
            let at = SolarCycle(now: event.date, place: .berlin)
            #expect(abs(at.warmth - 0.5) < 0.001)
            let before = SolarCycle(now: event.date.addingTimeInterval(-901), place: .berlin)
            let after = SolarCycle(now: event.date.addingTimeInterval(901), place: .berlin)
            #expect(before.warmth == (event.rising ? 1 : 0))
            #expect(after.warmth == (event.rising ? 0 : 1))
            #expect(at.refresh > event.date)
        }
    }

    @Test func polarSeasons() {
        let tromso = Place(latitude: 69.65, longitude: 18.95)
        let winter = SolarCycle(now: date("2026-12-21T11:00:00Z"), place: tromso)
        let summer = SolarCycle(now: date("2026-06-21T00:00:00Z"), place: tromso)
        #expect(winter.next == nil && winter.warmth == 1)
        #expect(summer.next == nil && summer.warmth == 0)
    }

    @Test func daylightSavingAndDateline() throws {
        for day in ["2026-03-29", "2026-10-25"] {
            let now = date(day + "T00:00:00Z")
            for place in [Place.berlin, Place(latitude: 0, longitude: 179), Place(latitude: 0, longitude: -179)] {
                let cycle = SolarCycle(now: now, place: place)
                let next = try #require(cycle.next)
                #expect(cycle.refresh > now)
                #expect(next.date > now && next.date.timeIntervalSince(now) < 86400)
                #expect(next.rising == (place == .berlin))
            }
        }
    }

    @Test func preservesOriginalAndReducesBlue() {
        let original = ColorCurve(red: [0, 0.9], green: [0, 0.8], blue: [0, 0.7])
        #expect(original.warmed(to: 6500) == original)
        let warm = original.warmed(to: 3400)
        #expect(warm.red == original.red)
        #expect(warm.green[1] < original.green[1])
        #expect(warm.blue[1] / original.blue[1] < warm.green[1] / original.green[1])
        #expect(original.warmed(to: 2000).blue[1] > 0)
    }

    @Test @MainActor func powerLifetime() async throws {
        let session = PowerSession()
        defer { session.stop() }
        session.start(minutes: 0, display: false)
        #expect(session.active && session.end == nil && session.error == nil)
        session.start(until: Date.now.addingTimeInterval(0.35), display: true)
        #expect(session.active && session.end != nil)
        try await Task.sleep(for: .seconds(1))
        #expect(!session.active && session.end == nil)
        session.start(until: Date.distantPast, display: false)
        #expect(!session.active)
    }
}
