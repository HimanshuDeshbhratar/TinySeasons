import XCTest
@testable import TinySeasonsCore

final class SleighFlightTests: XCTestCase {
    func testClimbsAndDescendsWithLevelEndpoints() {
        func pose(_ time: Double) -> SleighFlight {
            SleighFlight(fraction: time, distance: 1200, climb: 65)
        }
        XCTAssertEqual(pose(0).progress, 0, accuracy: 0.00001)
        XCTAssertEqual(pose(1).progress, 1, accuracy: 0.00001)
        XCTAssertEqual(pose(0.5).lift, 65, accuracy: 0.00001)
        XCTAssertGreaterThan(pose(0.25).pitch, 0)
        XCTAssertLessThan(pose(0.75).pitch, 0)
        XCTAssertEqual(pose(1).pitch, 0, accuracy: 0.00001)
    }
}
