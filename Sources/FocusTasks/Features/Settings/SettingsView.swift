import AppKit
import Carbon
import SwiftUI

/// A deliberately small preferences surface for the settings that affect the
/// focus workflow immediately. Values are stored in UserDefaults through
/// `AppStorage`, making them available to every scene without a separate model.
struct SettingsView: View {
    @AppStorage("defaultFocusDurationMinutes") private var defaultFocusDurationMinutes = 25
    @AppStorage("automaticallyStartAfterSwitching") private var automaticallyStartAfterSwitching = false
    @State private var shortcut = FocusViewShortcutManager.shared.shortcut
    @State private var isRecordingShortcut = false
    @State private var shortcutError: String?

    private let durationOptions = [15, 25, 45, 60]

    var body: some View {
        Form {
            Section("Focus session") {
                Picker("Default timer", selection: $defaultFocusDurationMinutes) {
                    ForEach(durationOptions, id: \.self) { minutes in
                        Text(FocusDurationFormatter.string(forMinutes: minutes)).tag(minutes)
                    }
                }

                Toggle("Start timer when switching tasks", isOn: $automaticallyStartAfterSwitching)
            }

            Section("Keyboard shortcut") {
                HStack(alignment: .center, spacing: 12) {
                    Text("Show or hide focus view")
                    Spacer()
                    Button {
                        shortcutError = nil
                        isRecordingShortcut = true
                    } label: {
                        Text(isRecordingShortcut ? "Type shortcut…" : shortcut.displayName)
                            .lineLimit(1)
                    }
                    .frame(minWidth: 120, minHeight: FocusTheme.minimumInteractiveTarget)
                    .buttonStyle(.bordered)
                    .tint(FocusTheme.focusAccent)
                    .background {
                        ShortcutCaptureView(isRecording: $isRecordingShortcut) { event in
                            captureShortcut(from: event)
                        }
                        .frame(width: 0, height: 0)
                    }
                }

                if isRecordingShortcut {
                    HStack(alignment: .firstTextBaseline, spacing: 7) {
                        Circle()
                            .fill(FocusTheme.focusAccent)
                            .frame(width: 8, height: 8)
                            .accessibilityHidden(true)
                        Text("Listening for a shortcut")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(FocusTheme.focusAccent)
                        Text("Press Escape to cancel.")
                            .font(.footnote)
                            .foregroundStyle(FocusTheme.secondaryText)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("Listening for a shortcut. Press Escape to cancel.")
                } else if let shortcutError {
                    Text(shortcutError)
                        .font(.footnote)
                        .foregroundStyle(.red)
                } else {
                    Text("Click the shortcut, then press a new key combination.")
                        .font(.footnote)
                        .foregroundStyle(FocusTheme.secondaryText)
                }
            }

            Section {
                Text("Timer changes apply to new focus sessions. The focus-view shortcut works from any app while a focus session is active.")
                    .font(.footnote)
                    .foregroundStyle(FocusTheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .background(FocusTheme.appBackground)
        .foregroundStyle(FocusTheme.primaryText)
        .tint(FocusTheme.focusAccent)
        .padding(20)
        .frame(minWidth: 420, idealWidth: 460)
    }

    private func captureShortcut(from event: NSEvent) {
        if event.keyCode == UInt16(kVK_Escape) {
            isRecordingShortcut = false
            return
        }

        let newShortcut = FocusViewShortcut(event: event)
        guard !newShortcut.modifiers.isEmpty else {
            shortcutError = "Include ⌘, ⌥, ⌃, or ⇧ in the shortcut."
            return
        }

        if FocusViewShortcutManager.shared.setShortcut(newShortcut) {
            shortcut = newShortcut
            shortcutError = nil
            isRecordingShortcut = false
        } else {
            shortcutError = "That shortcut is already in use. Try another."
        }
    }
}

private struct ShortcutCaptureView: NSViewRepresentable {
    @Binding var isRecording: Bool
    let onKeyDown: (NSEvent) -> Void

    func makeNSView(context: Context) -> KeyCaptureNSView {
        let view = KeyCaptureNSView()
        view.onKeyDown = onKeyDown
        return view
    }

    func updateNSView(_ view: KeyCaptureNSView, context: Context) {
        view.onKeyDown = onKeyDown
        guard isRecording else { return }
        DispatchQueue.main.async {
            view.window?.makeFirstResponder(view)
        }
    }
}

private final class KeyCaptureNSView: NSView {
    var onKeyDown: ((NSEvent) -> Void)?

    override var acceptsFirstResponder: Bool { true }

    override func keyDown(with event: NSEvent) {
        onKeyDown?(event)
    }
}
