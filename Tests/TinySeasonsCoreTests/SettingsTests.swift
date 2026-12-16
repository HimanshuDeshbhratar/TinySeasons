import Foundation
import XCTest
@testable import TinySeasonsCore

final class SettingsTests: XCTestCase {
    func testDefaultsAndPersistence() {
        withDefaults { defaults in
            let settings = SettingsManager(defaults: defaults)
            XCTAssertTrue(settings.enabled)
            XCTAssertEqual(settings.intensity, 0.55)
            XCTAssertFalse(settings.lowPower)

            settings.enabled = false
            settings.intensity = 0.8
            settings.lowPower = true
            let restored = SettingsManager(defaults: defaults)
            XCTAssertFalse(restored.enabled)
            XCTAssertEqual(restored.intensity, 0.8)
            XCTAssertTrue(restored.lowPower)
        }
    }

    func testIntensityBounds() {
        withDefaults { defaults in
            let settings = SettingsManager(defaults: defaults)
            settings.intensity = -1
            XCTAssertEqual(settings.intensity, 0)
            settings.intensity = 2
            XCTAssertEqual(settings.intensity, 1)
            settings.intensity = .infinity
            XCTAssertEqual(settings.intensity, 0.55)
        }
    }

    func testRenderingPolicy() {
        withDefaults { defaults in
            let settings = SettingsManager(defaults: defaults)
            settings.intensity = 1
            let normal = SnowfallPolicy(settings: settings, reduceMotion: false, displaySleeping: false)
            XCTAssertEqual(normal.framesPerSecond, 60)
            XCTAssertEqual(normal.birthRate(width: 1440), 32)
            XCTAssertEqual(normal.birthRate(width: 10000), 64)
            XCTAssertEqual(normal.birthRate(width: 0), 0)

            settings.lowPower = true
            let reduced = SnowfallPolicy(settings: settings, reduceMotion: false, displaySleeping: false)
            XCTAssertEqual(reduced.framesPerSecond, 30)
            XCTAssertEqual(reduced.birthRate(width: 1440), 16)

            XCTAssertFalse(SnowfallPolicy(settings: settings, reduceMotion: true, displaySleeping: false).isVisible)
            XCTAssertFalse(SnowfallPolicy(settings: settings, reduceMotion: false, displaySleeping: true).isVisible)
            settings.enabled = false
            XCTAssertFalse(SnowfallPolicy(settings: settings, reduceMotion: false, displaySleeping: false).isVisible)
            settings.enabled = true
            settings.intensity = 0
            XCTAssertFalse(SnowfallPolicy(settings: settings, reduceMotion: false, displaySleeping: false).isVisible)
        }
    }

    private func withDefaults(_ body: (UserDefaults) -> Void) {
        let name = "TinySeasonsTests.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: name) else {
            XCTFail("Could not create test preferences")
            return
        }
        defer { defaults.removePersistentDomain(forName: name) }
        body(defaults)
    }
}
