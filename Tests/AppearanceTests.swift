import Foundation
import Testing

@MainActor
struct AppearanceTests {
    private let noon = ISO8601DateFormatter().date(from: "2026-12-22T11:00:00Z")!

    @Test func switchesAtSunsetAndSunriseEvenWithoutFilter() async throws {
        var requests: [Bool] = []
        let automation = AppearanceAutomation { requests.append($0) }
        let day = SolarCycle(now: noon, place: .berlin)
        #expect(!day.isNight)
        #expect(day.nextRefresh(filter: false, appearance: false) == nil)
        #expect(day.nextRefresh(filter: true, appearance: false) == day.refresh)
        #expect(day.nextRefresh(filter: false, appearance: true) == day.next?.date)
        #expect(automation.update(for: day, enabled: false) == nil)
        await automation.update(for: day, enabled: true)?.value
        var cycle = day
        for dark in [true, false] {
            let event = try #require(cycle.next)
            let before = SolarCycle(now: event.date.addingTimeInterval(-2), place: .berlin)
            #expect(before.isNight != dark)
            #expect(before.nextRefresh(filter: true, appearance: true) == event.date)
            #expect(automation.update(for: before, enabled: true) == nil)
            cycle = SolarCycle(now: event.date, place: .berlin)
            #expect(cycle.isNight == dark)
            await automation.update(for: cycle, enabled: true)?.value
            #expect(automation.update(for: cycle, enabled: true) == nil)
        }
        #expect(requests == [false, true, false])
    }

    @Test func catchesUpAfterSleepAndRespectsManualChanges() async {
        var requests: [Bool] = []
        let automation = AppearanceAutomation { requests.append($0) }
        for hours in [0, 1, 8, 9, 32] {
            let cycle = SolarCycle(now: noon.addingTimeInterval(Double(hours) * 3600), place: .berlin)
            await automation.update(for: cycle, enabled: true)?.value
        }
        #expect(requests == [false, true, true])
        let day = SolarCycle(now: noon, place: .berlin)
        await automation.update(for: day, enabled: false)?.value
        #expect(requests.count == 3)
        await automation.update(for: day, enabled: true)?.value
        #expect(requests.last == false)
    }

    @Test func permissionFailureWaitsForRetry() async {
        var attempts = 0
        let automation = AppearanceAutomation { _ in
            attempts += 1
            if attempts == 1 { throw AppearanceAutomation.Failure.permission }
        }
        let cycle = SolarCycle(now: noon, place: .berlin)
        await automation.update(for: cycle, enabled: true)?.value
        #expect(automation.error == .permission)
        #expect(automation.update(for: cycle, enabled: true) == nil)
        automation.stop()
        await automation.update(for: cycle, enabled: true)?.value
        #expect(automation.error == nil && attempts == 2)
    }

    @Test func disablingCancelsPendingChange() async {
        var changed = false
        let automation = AppearanceAutomation { _ in changed = true }
        let cycle = SolarCycle(now: noon, place: .berlin)
        let task = automation.update(for: cycle, enabled: true)
        automation.update(for: cycle, enabled: false)
        await task?.value
        #expect(!changed && automation.error == nil)
    }

    @Test func polarDayAndNightScheduleReevaluation() {
        let place = Place(latitude: 69.65, longitude: 18.95)
        let winter = SolarCycle(now: noon, place: place)
        let summer = SolarCycle(now: noon.addingTimeInterval(-183 * 86400), place: place)
        #expect(winter.isNight && !summer.isNight)
        #expect(winter.nextRefresh(filter: false, appearance: true) == noon.addingTimeInterval(43200))
    }
}
