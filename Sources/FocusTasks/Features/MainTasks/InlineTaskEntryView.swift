import SwiftUI

enum TaskDurationUnit: String, CaseIterable, Identifiable {
    case minutes = "min"
    case hours = "hr"

    var id: Self { self }
    var multiplier: Int { self == .minutes ? 1 : 60 }
}

struct ValidatedTaskEntry: Equatable {
    let title: String
    let estimatedDurationMinutes: Int
}

enum InlineTaskEntryValidator {
    static let defaultDuration = "25"

    static func validate(
        title: String,
        duration: String,
        unit: TaskDurationUnit
    ) throws -> ValidatedTaskEntry {
        let cleanedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanedTitle.isEmpty else { throw TaskValidationError.emptyTitle }
        guard let amount = Int(duration.trimmingCharacters(in: .whitespacesAndNewlines)), amount > 0 else {
            throw TaskValidationError.invalidDuration
        }

        let (minutes, overflow) = amount.multipliedReportingOverflow(by: unit.multiplier)
        guard !overflow, (1...TaskRepository.maximumEstimatedDurationMinutes).contains(minutes) else {
            throw TaskValidationError.invalidDuration
        }
        return ValidatedTaskEntry(title: cleanedTitle, estimatedDurationMinutes: minutes)
    }
}

struct InlineTaskEntryView: View {
    let onCreate: (String, Int) throws -> Void
    let onCancel: () -> Void

    @State private var title = ""
    @State private var duration = InlineTaskEntryValidator.defaultDuration
    @State private var durationUnit = TaskDurationUnit.minutes
    @State private var validationError: TaskValidationError?
    @FocusState private var focusedField: Field?

    private enum Field: Hashable {
        case title
        case duration
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Task name", text: $title)
                .focused($focusedField, equals: .title)
                .onSubmit(advanceFromTitle)
                .accessibilityLabel("Task name")
                .taskEntryField(isFocused: focusedField == .title)

            HStack(spacing: 8) {
                TextField("Duration", text: $duration)
                    .focused($focusedField, equals: .duration)
                    .onSubmit(submit)
                    .accessibilityLabel("Estimated duration")
                    .taskEntryField(isFocused: focusedField == .duration)

                Picker("Unit", selection: $durationUnit) {
                    ForEach(TaskDurationUnit.allCases) { unit in
                        Text(unit.rawValue).tag(unit)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .frame(width: 62, height: FocusTheme.minimumInteractiveTarget)
                .accessibilityLabel("Duration unit")
            }

            if let validationError {
                Text(message(for: validationError))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Color.red)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(FocusTheme.raisedBackground, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .stroke(Color.red.opacity(0.65), lineWidth: 1)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel("Error: \(message(for: validationError))")
            }

            HStack(spacing: 8) {
                Button("Cancel", action: cancel)
                    .buttonStyle(FocusActionButtonStyle(prominent: false, accent: FocusTheme.signalAccent))
                Spacer()
                Button("Add", action: submit)
                    .buttonStyle(FocusActionButtonStyle(prominent: true, accent: FocusTheme.signalAccent))
                    .disabled(!canSubmit)
                    .keyboardShortcut(.return, modifiers: [.command])
            }
            .font(.system(size: 11, weight: .medium))
        }
        .textFieldStyle(.plain)
        .font(.system(size: 12, weight: .regular))
        .foregroundStyle(FocusTheme.primaryText)
        .padding(12)
        .background(
            FocusTheme.raisedBackground,
            in: RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous)
                .stroke(FocusTheme.border, lineWidth: 1)
        }
        .onAppear { focusedField = .title }
        .onExitCommand(perform: cancel)
        .onChange(of: title) { _, _ in validationError = nil }
        .onChange(of: duration) { _, _ in validationError = nil }
        .onChange(of: durationUnit) { _, _ in validationError = nil }
    }

    private var canSubmit: Bool {
        (try? InlineTaskEntryValidator.validate(
            title: title,
            duration: duration,
            unit: durationUnit
        )) != nil
    }

    private func advanceFromTitle() {
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            validationError = .emptyTitle
            focusedField = .title
            return
        }
        validationError = nil
        focusedField = .duration
    }

    private func submit() {
        do {
            let entry = try InlineTaskEntryValidator.validate(
                title: title,
                duration: duration,
                unit: durationUnit
            )
            try onCreate(entry.title, entry.estimatedDurationMinutes)
            title = ""
            duration = InlineTaskEntryValidator.defaultDuration
            validationError = nil
            focusedField = .title
        } catch let error as TaskValidationError {
            validationError = error
            focusedField = error == .emptyTitle ? .title : .duration
        } catch {
            validationError = .invalidDuration
        }
    }

    private func cancel() {
        focusedField = nil
        onCancel()
    }

    private func message(for error: TaskValidationError) -> String {
        switch error {
        case .emptyTitle:
            "Enter a task name."
        case .invalidDuration:
            "Enter a duration from 1 minute to 24 hours."
        }
    }
}

private extension View {
    func taskEntryField(isFocused: Bool) -> some View {
        padding(.horizontal, 8)
            .frame(minHeight: 34)
            .background(
                FocusTheme.appBackground,
                in: RoundedRectangle(cornerRadius: 6, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .stroke(isFocused ? FocusTheme.focusAccent : FocusTheme.border, lineWidth: isFocused ? 1.5 : 1)
            }
    }
}
