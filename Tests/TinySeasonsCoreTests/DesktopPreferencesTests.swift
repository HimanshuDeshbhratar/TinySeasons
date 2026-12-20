import Foundation
import XCTest
@testable import TinySeasonsCore

final class DesktopPreferencesTests: XCTestCase {
    func testNewPreferencesPersistWithoutChangingExistingSnowfall() throws {
        let name = "DesktopPreferencesTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let settings = SettingsManager(defaults: defaults)
        settings.intensity = 0.8
        XCTAssertEqual(settings.desktop, DesktopPreferences())
        XCTAssertEqual(settings.sceneLook, .vivid)
        XCTAssertFalse(settings.completedWelcome)
        XCTAssertEqual(settings.activeThemeID, "christmas")

        settings.sceneLook = .soft
        settings.completedWelcome = true
        settings.desktop.displayMode = .floating
        settings.desktop.displays = .primary
        settings.desktop.appearance = .dark
        settings.desktop.characterSize = 5
        settings.desktop.speed = 0
        settings.desktop.frameRate = 24
        settings.desktop.intensity = 0.5

        let restored = SettingsManager(defaults: defaults)
        XCTAssertTrue(restored.completedWelcome)
        XCTAssertEqual(restored.intensity, 0.8)
        XCTAssertEqual(restored.desktop.displayMode, .floating)
        XCTAssertEqual(restored.desktop.displays, .primary)
        XCTAssertEqual(restored.desktop.appearance, .dark)
        XCTAssertEqual(restored.desktop.characterSize, 1.5)
        XCTAssertEqual(restored.desktop.speed, 0.5)
        restored.lowPower = true
        let policy = SnowfallPolicy(settings: restored, reduceMotion: false, displaySleeping: false)
        XCTAssertEqual(policy.look, .soft)
        XCTAssertEqual(policy.framesPerSecond, 24)
        XCTAssertEqual(policy.density, 0.2, accuracy: 0.0001)

        restored.desktop.intensity = 0
        XCTAssertFalse(SnowfallPolicy(settings: restored, reduceMotion: false, displaySleeping: false).isVisible)
    }
}
