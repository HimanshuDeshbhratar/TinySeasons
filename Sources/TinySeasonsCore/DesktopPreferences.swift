import Foundation

public enum InterfaceAppearance: String, CaseIterable, Codable {
    case system, light, dark
}

public enum DisplayMode: String, CaseIterable, Codable {
    case desktop, floating
    public var title: String { self == .desktop ? "Desktop only" : "Above windows" }
}

public enum DisplaySelection: String, CaseIterable, Codable {
    case all, primary
    public var title: String { self == .all ? "All displays" : "Primary display only" }
}

public struct DesktopPreferences: Codable, Equatable {
    public var appearance = InterfaceAppearance.system
    public var displayMode = DisplayMode.desktop
    public var displays = DisplaySelection.all
    public var characterSize = 1.0
    public var intensity = 1.0
    public var speed = 1.0
    public var frameRate = 60
    public var pauseWhenInactive = true
    public init() {}

    var normalized: Self {
        var copy = self
        copy.characterSize = Self.limit(characterSize, to: 0.6...1.5)
        copy.intensity = Self.limit(intensity, to: 0...1)
        copy.speed = Self.limit(speed, to: 0.5...1.5)
        copy.frameRate = [24, 30, 60].contains(frameRate) ? frameRate : 60
        return copy
    }

    private static func limit(_ value: Double, to range: ClosedRange<Double>) -> Double {
        value.isFinite ? min(range.upperBound, max(range.lowerBound, value)) : 1
    }
}
