import Foundation

public enum SceneLook: String, CaseIterable {
    case soft, balanced, vivid

    public var title: String { rawValue.capitalized }
    public var snowBrightness: Double {
        switch self {
        case .soft: return 0.72
        case .balanced: return 1
        case .vivid: return 1.3
        }
    }
}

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

    public var christmas: ChristmasOptions {
        get {
            let features = defaults.stringArray(forKey: "christmas.features")
                .map { Set($0.compactMap(ChristmasFeature.init(rawValue:))) }
                ?? ChristmasOptions.defaultFeatures
            return ChristmasOptions(
                features: features,
                santaInterval: defaults.object(forKey: "christmas.santaInterval") as? Double ?? ChristmasOptions.defaultSantaInterval,
                eventInterval: defaults.object(forKey: "christmas.eventInterval") as? Double ?? 48
            )
        }
        set {
            let options = ChristmasOptions(features: newValue.features,
                santaInterval: newValue.santaInterval, eventInterval: newValue.eventInterval)
            defaults.set(options.features.map(\.rawValue).sorted(), forKey: "christmas.features")
            defaults.set(options.santaInterval, forKey: "christmas.santaInterval")
            defaults.set(options.eventInterval, forKey: "christmas.eventInterval")
        }
    }

    public var sceneLook: SceneLook {
        get { defaults.string(forKey: "sceneLook").flatMap(SceneLook.init(rawValue:)) ?? .vivid }
        set { defaults.set(newValue.rawValue, forKey: "sceneLook") }
    }

    public var desktop: DesktopPreferences {
        get {
            guard let data = defaults.data(forKey: "desktopPreferences"),
                  let preferences = try? JSONDecoder().decode(DesktopPreferences.self, from: data) else {
                return DesktopPreferences()
            }
            return preferences.normalized
        }
        set {
            if let data = try? JSONEncoder().encode(newValue.normalized) {
                defaults.set(data, forKey: "desktopPreferences")
            }
        }
    }

    public var activeThemeID: String {
        get { defaults.string(forKey: "activeThemeID") ?? "christmas" }
        set { defaults.set(newValue, forKey: "activeThemeID") }
    }

    public var completedWelcome: Bool {
        get { defaults.bool(forKey: "completedWelcome") }
        set { defaults.set(newValue, forKey: "completedWelcome") }
    }

    private static func clamp(_ value: Double) -> Double {
        value.isFinite ? min(1, max(0, value)) : 0.55
    }
}

public struct SnowfallPolicy {
    public let isVisible: Bool
    public let framesPerSecond: Int
    public let density: Double
    public let canAnimate: Bool
    public let lowPower: Bool
    public let look: SceneLook

    public init(settings: SettingsManager, reduceMotion: Bool, displaySleeping: Bool) {
        canAnimate = settings.enabled && !reduceMotion && !displaySleeping
        let desktop = settings.desktop
        lowPower = settings.lowPower
        look = settings.sceneLook
        isVisible = canAnimate && settings.intensity > 0 && desktop.intensity > 0
        framesPerSecond = min(desktop.frameRate, settings.lowPower ? 30 : 60)
        density = settings.intensity * desktop.intensity * (settings.lowPower ? 0.5 : 1)
    }

    public func birthRate(width: Double) -> Double {
        guard isVisible, width.isFinite, width > 0 else { return 0 }
        return min(width / 1440, 2) * 32 * density
    }
}
