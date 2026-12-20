import Foundation

public enum ChristmasFeature: String, CaseIterable {
    case snowfall, santa, snowmen, penguins, reindeer, trees, lights, accumulation, stars, presents

    public var title: String {
        switch self {
        case .snowfall: return "Snowfall"
        case .santa: return "Santa and sleigh team"
        case .snowmen: return "Snowmen"
        case .penguins: return "Penguins"
        case .reindeer: return "Walking reindeer"
        case .trees: return "Christmas trees"
        case .lights: return "Twinkling tree lights"
        case .accumulation: return "Snow accumulation"
        case .stars: return "Shooting stars"
        case .presents: return "Christmas presents"
        }
    }
}

public struct ChristmasOptions: Equatable {
    public static let defaultFeatures = Set(ChristmasFeature.allCases.filter { $0 != .accumulation })
    public static let defaultSantaInterval = 30.0
    public var features: Set<ChristmasFeature>
    public var santaInterval: Double
    public var eventInterval: Double

    public init(features: Set<ChristmasFeature> = ChristmasOptions.defaultFeatures,
                santaInterval: Double = ChristmasOptions.defaultSantaInterval, eventInterval: Double = 48) {
        self.features = features
        self.santaInterval = Self.interval(santaInterval, fallback: Self.defaultSantaInterval)
        self.eventInterval = Self.interval(eventInterval, fallback: 48)
    }

    public var hasIndependentContent: Bool {
        !features.subtracting([.snowfall, .lights]).isEmpty
    }

    private static func interval(_ value: Double, fallback: Double) -> Double {
        value.isFinite ? min(300, max(15, value)) : fallback
    }
}
