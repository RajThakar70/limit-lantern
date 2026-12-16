import Testing
@testable import LimitLantern

@MainActor @Test func updaterStaysOffWithoutAReleaseKey() {
    let updater = Updater()
    #expect(!updater.isAvailable)
    #expect(!updater.canCheck)
}
