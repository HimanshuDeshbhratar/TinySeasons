import Foundation

public final class SettingsManager {
    private let defaults: UserDefaults
    private enum Key {
        static let enabled = "animationsEnabled"
        static let intensity = "snowfallIntensity"
        static let lowPower = "lowPowerMode"
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [Key.enabled: true, Key.intensity: 0.55, Key.lowPower: false])
    }

    public var enabled: Bool {
        get { defaults.bool(forKey: Key.enabled) }
        set { defaults.set(newValue, forKey: Key.enabled) }
    }

    public var intensity: Double {
        get { Self.clamp(defaults.double(forKey: Key.intensity)) }
        set { defaults.set(Self.clamp(newValue), forKey: Key.intensity) }
    }

    public var lowPower: Bool {
        get { defaults.bool(forKey: Key.lowPower) }
        set { defaults.set(newValue, forKey: Key.lowPower) }
    }

    private static func clamp(_ value: Double) -> Double {
        value.isFinite ? min(1, max(0, value)) : 0.55
    }
}

public struct SnowfallPolicy {
    public let isVisible: Bool
    public let framesPerSecond: Int
    public let density: Double

    public init(settings: SettingsManager, reduceMotion: Bool, displaySleeping: Bool) {
        isVisible = settings.enabled && settings.intensity > 0 && !reduceMotion && !displaySleeping
        framesPerSecond = settings.lowPower ? 30 : 60
        density = settings.intensity * (settings.lowPower ? 0.5 : 1)
    }

    public func birthRate(width: Double) -> Double {
        guard isVisible, width.isFinite, width > 0 else { return 0 }
        return min(width / 1440, 2) * 32 * density
    }
}
