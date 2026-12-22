import Foundation
import ServiceManagement
import Testing

struct FirstLaunchTests {
    private func withDefaults(_ test: (UserDefaults) -> Void) {
        let name = "FirstLaunchTests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        test(defaults)
    }

    @Test(arguments: [true, false])
    func promptsOnceForEitherChoice(accept: Bool) {
        withDefaults { defaults in
            var count = 0
            let first = FirstLaunch.requestLoginItem(defaults: defaults, status: .notRegistered) {
                count += 1
                return accept
            }
            #expect(first == accept)
            let next = FirstLaunch.requestLoginItem(defaults: defaults, status: .notRegistered) {
                count += 1
                return true
            }
            #expect(!next)
            #expect(count == 1)
        }
    }

    @Test func skipsExistingPreferences() {
        withDefaults { defaults in
            defaults.set(Data(), forKey: "settings")
            expectNoPrompt(defaults, status: .notRegistered)
        }
    }

    @Test func respectsExistingLoginItemEvenAfterRemoval() {
        for status in [SMAppService.Status.enabled, .requiresApproval] {
            withDefaults { defaults in
                expectNoPrompt(defaults, status: status)
                expectNoPrompt(defaults, status: .notRegistered)
            }
        }
    }

    private func expectNoPrompt(_ defaults: UserDefaults, status: SMAppService.Status) {
        let register = FirstLaunch.requestLoginItem(defaults: defaults, status: status) {
            Issue.record("Unexpected first-launch prompt")
            return true
        }
        #expect(!register)
    }
}
