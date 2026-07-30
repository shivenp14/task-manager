import AppKit
import SwiftUI

/// Quick controls remain available while the main window is behind other apps.
struct FocusMenuBarView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(FocusSessionManager.self) private var focusSession

    var body: some View {
        if focusSession.isActive {
            Text("Focus session active").font(.headline)
            Button(focusSession.activeTimerIsRunning ? "Pause timer" : "Start timer") {
                focusSession.toggleTimer()
            }
            Button(FocusOverlayController.shared.isVisible ? "Hide focus panel" : "Show focus panel") {
                FocusOverlayController.shared.toggle(
                    focusSession: focusSession,
                    modelContext: modelContext
                )
            }
            Button("Open main window", action: revealMainWindow)
            Divider()
            Button("End session", role: .destructive) {
                focusSession.end()
                revealMainWindow()
            }
        } else {
            Text("No focus session").foregroundStyle(.secondary)
            Button("Open Focus Tasks", action: revealMainWindow)
        }

        Divider()
        Button("Quit Focus Tasks") { NSApp.terminate(nil) }
    }

    private func revealMainWindow() {
        NSApp.activate(ignoringOtherApps: true)
        let window = NSApp.windows.first { !($0 is NSPanel) }
        window?.makeKeyAndOrderFront(nil)
    }
}
