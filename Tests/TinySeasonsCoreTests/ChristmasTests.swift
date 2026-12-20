import Foundation
import XCTest
@testable import TinySeasonsCore

final class ChristmasTests: XCTestCase {
    func testExistingPreferencesAndChristmasOptionsPersistIndependently() throws {
        let name = "ChristmasTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        defaults.set(0.25, forKey: "snowfallIntensity")
        let settings = SettingsManager(defaults: defaults)
        XCTAssertEqual(settings.intensity, 0.25)
        XCTAssertEqual(settings.christmas.features, ChristmasOptions.defaultFeatures)

        settings.christmas = ChristmasOptions(features: [], santaInterval: 10, eventInterval: 900)
        let restored = SettingsManager(defaults: defaults)
        XCTAssertEqual(restored.christmas, ChristmasOptions(features: [], santaInterval: 15, eventInterval: 300))
        XCTAssertEqual(restored.intensity, 0.25)
    }

    func testDecorationsCanRemainVisibleWithoutSnowfall() {
        XCTAssertFalse(ChristmasOptions(features: [.snowfall, .lights]).hasIndependentContent)
        XCTAssertTrue(ChristmasOptions(features: [.trees]).hasIndependentContent)
        let options = ChristmasOptions(santaInterval: .infinity, eventInterval: .nan)
        XCTAssertEqual(options.santaInterval, 30)
        XCTAssertEqual(options.eventInterval, 48)
    }

    func testFirstPassUsesShorterDelayThanRepeats() {
        var clock = RandomEventClock()
        XCTAssertFalse(clock.isDue(at: 0, interval: 30, firstInterval: 8) { 0.5 })
        XCTAssertFalse(clock.isDue(at: 7, interval: 30, firstInterval: 8) { 0.5 })
        XCTAssertTrue(clock.isDue(at: 8, interval: 30, firstInterval: 8) { 0.5 })
        XCTAssertFalse(clock.isDue(at: 37, interval: 30, firstInterval: 8) { 0.5 })
        XCTAssertTrue(clock.isDue(at: 38, interval: 30, firstInterval: 8) { 0.5 })
    }

    func testClockJitterResetAndLongPause() {
        var clock = RandomEventClock()
        XCTAssertFalse(clock.isDue(at: 10, interval: 100) { 0 })
        XCTAssertFalse(clock.isDue(at: 74, interval: 100) { XCTFail("Should preserve deadline"); return 1 })
        XCTAssertTrue(clock.isDue(at: 75, interval: 100) { 1 })
        XCTAssertFalse(clock.isDue(at: 209, interval: 100) { 0 })
        XCTAssertTrue(clock.isDue(at: 1000, interval: 100) { 0.5 })
        XCTAssertFalse(clock.isDue(at: 1001, interval: 100) { 0 })
        clock.reset()
        XCTAssertFalse(clock.isDue(at: 1002, interval: 100) { 0 })
    }
}
