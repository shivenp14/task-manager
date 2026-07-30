import Foundation

enum FocusDurationFormatter {
    /// Formats display durations in whole minutes. Negative values are treated as zero.
    static func string(forMinutes minutes: Int) -> String {
        let clampedMinutes = max(0, minutes)
        let hours = clampedMinutes / 60
        let remainingMinutes = clampedMinutes % 60

        if hours == 0 {
            return "\(remainingMinutes) min"
        }
        if remainingMinutes == 0 {
            return "\(hours) hr"
        }
        return "\(hours) hr \(remainingMinutes) min"
    }
}
