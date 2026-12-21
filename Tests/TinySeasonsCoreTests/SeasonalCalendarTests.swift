import Foundation
import XCTest
@testable import TinySeasonsCore

final class SeasonalCalendarTests: XCTestCase {
    func testSeasonsReverseBetweenHemispheres() throws {
        let utc = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        let formatter = ISO8601DateFormatter()
        let cases: [(String, SeasonalCalendar.Season, SeasonalCalendar.Season)] = [
            ("2026-01-01T12:00:00Z", .winter, .summer),
            ("2026-03-01T12:00:00Z", .spring, .autumn),
            ("2026-06-01T12:00:00Z", .summer, .winter),
            ("2026-09-01T12:00:00Z", .autumn, .spring)
        ]
        for (timestamp, north, south) in cases {
            let date = try XCTUnwrap(formatter.date(from: timestamp))
            XCTAssertEqual(SeasonalCalendar.season(on: date, in: utc, hemisphere: .northern), north)
            XCTAssertEqual(SeasonalCalendar.season(on: date, in: utc, hemisphere: .southern), south)
        }
    }

    func testTransitionUsesLocationTimeZone() throws {
        let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "2026-02-28T20:30:00Z"))
        let india = try XCTUnwrap(TimeZone(identifier: "Asia/Kolkata"))
        let utc = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        XCTAssertEqual(SeasonalCalendar.season(on: date, in: india, hemisphere: .northern), .spring)
        XCTAssertEqual(SeasonalCalendar.season(on: date, in: utc, hemisphere: .northern), .winter)
    }
}
