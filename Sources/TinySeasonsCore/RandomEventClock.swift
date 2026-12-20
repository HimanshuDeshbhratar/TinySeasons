import Foundation

/// A repeating deadline with bounded jitter and no catch-up bursts after a stall.
public struct RandomEventClock {
    private var deadline: TimeInterval?
    public init() {}

    public mutating func reset() { deadline = nil }

    public mutating func isDue(
        at time: TimeInterval,
        interval: TimeInterval,
        firstInterval: TimeInterval? = nil,
        sample: () -> Double
    ) -> Bool {
        if let deadline, time < deadline { return false }
        let started = deadline != nil
        let jitter = 0.65 + min(1, max(0, sample())) * 0.7
        deadline = time + (started ? interval : firstInterval ?? interval) * jitter
        return started
    }
}
