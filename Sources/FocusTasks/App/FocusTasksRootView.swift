import SwiftData
import SwiftUI

/// Coordinates the normal workspace and the detachable panel without creating a
/// second focus-session state.
struct FocusTasksRootView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(FocusSessionManager.self) private var focusSession

    var body: some View {
        Group {
            if focusSession.isActive {
                FocusActiveStatusView()
            } else {
                MainTaskView()
            }
        }
        .onAppear {
            FocusViewShortcutManager.shared.configure(
                focusSession: focusSession,
                modelContext: modelContext
            )
            if focusSession.isActive {
                FocusOverlayController.shared.show(
                    focusSession: focusSession,
                    modelContext: modelContext
                )
            }
        }
        .onChange(of: focusSession.isActive) { _, isActive in
            if isActive {
                FocusOverlayController.shared.show(
                    focusSession: focusSession,
                    modelContext: modelContext
                )
            } else {
                FocusOverlayController.shared.sessionDidEnd()
            }
        }
    }
}
