import Foundation

public struct SleighFlight {
    public let progress: Double
    public let lift: Double
    public let pitch: Double

    public init(fraction: Double, distance: Double, climb: Double) {
        let t = min(1, max(0, fraction))
        let turn = 2 * Double.pi * t
        progress = t - 0.055 * sin(turn)
        lift = climb * pow(sin(.pi * t), 2)
        let horizontalVelocity = max(1, distance) * (1 - 0.11 * .pi * cos(turn))
        pitch = atan2(climb * .pi * sin(turn), horizontalVelocity)
    }
}
