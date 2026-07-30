import Testing
@testable import FocusTasks

@Test func formatsZeroMinutes() {
    #expect(FocusDurationFormatter.string(forMinutes: 0) == "0 min")
}

@Test func formatsSubHourDuration() {
    #expect(FocusDurationFormatter.string(forMinutes: 25) == "25 min")
}

@Test func formatsExactHour() {
    #expect(FocusDurationFormatter.string(forMinutes: 60) == "1 hr")
}

@Test func formatsHoursAndMinutes() {
    #expect(FocusDurationFormatter.string(forMinutes: 75) == "1 hr 15 min")
}

@Test func clampsNegativeMinutesToZero() {
    #expect(FocusDurationFormatter.string(forMinutes: -15) == "0 min")
}
