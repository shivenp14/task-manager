import Testing
@testable import FocusTasks

@Test func taskEntryDefaultsToAValidTwentyFiveMinuteEstimate() throws {
    let entry = try InlineTaskEntryValidator.validate(
        title: "Default duration",
        duration: InlineTaskEntryValidator.defaultDuration,
        unit: .minutes
    )

    #expect(entry.estimatedDurationMinutes == 25)
}

@Test func taskEntryValidationTrimsTitleAndNormalizesMinutes() throws {
    let entry = try InlineTaskEntryValidator.validate(
        title: "  Review proposal  ",
        duration: " 45 ",
        unit: .minutes
    )

    #expect(entry == ValidatedTaskEntry(title: "Review proposal", estimatedDurationMinutes: 45))
}

@Test func taskEntryValidationConvertsHours() throws {
    let entry = try InlineTaskEntryValidator.validate(title: "Draft", duration: "2", unit: .hours)
    #expect(entry.estimatedDurationMinutes == 120)
}

@Test func taskEntryValidationRejectsInvalidValues() {
    #expect(throws: TaskValidationError.emptyTitle) {
        try InlineTaskEntryValidator.validate(title: " ", duration: "25", unit: .minutes)
    }
    for duration in ["", "zero", "0", "-1", "1441"] {
        #expect(throws: TaskValidationError.invalidDuration) {
            try InlineTaskEntryValidator.validate(title: "Task", duration: duration, unit: .minutes)
        }
    }
    #expect(throws: TaskValidationError.invalidDuration) {
        try InlineTaskEntryValidator.validate(title: "Task", duration: "25", unit: .hours)
    }
}
