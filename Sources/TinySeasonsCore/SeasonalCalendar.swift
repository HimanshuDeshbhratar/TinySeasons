import Foundation

public enum SeasonalCalendar {
    public enum Hemisphere {
        case northern, southern
    }

    public enum Season: String, Equatable {
        case winter, spring, summer, autumn
    }

    /// Meteorological seasons change on the first day of a month in the selected location.
    public static func season(
        on date: Date,
        in timeZone: TimeZone,
        hemisphere: Hemisphere
    ) -> Season {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let month = calendar.component(.month, from: date)
        let seasonalMonth = hemisphere == .southern ? (month + 5) % 12 + 1 : month
        switch seasonalMonth {
        case 3...5: return .spring
        case 6...8: return .summer
        case 9...11: return .autumn
        default: return .winter
        }
    }
}
