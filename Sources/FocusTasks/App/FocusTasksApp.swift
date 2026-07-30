   import AppKit
import SwiftData
import SwiftUI

@main
struct FocusTasksApp: App {
    @NSApplicationDelegateAdaptor(FocusTasksApplicationDelegate.self) private var applicationDelegate
    @State private var appState = AppState()
    @State private var focusSession = FocusSessionManager()
    private let modelContainer: ModelContainer

    init() {
        do {
            let applicationSupportURL = try Self.applicationSupportStoreURL()
            modelContainer = try ModelContainer(
                for: Schema(versionedSchema: FocusTasksSchemaV3.self),
                migrationPlan: FocusTasksMigrationPlan.self,
                configurations: ModelConfiguration(url: applicationSupportURL)
            )
        } catch {
            fatalError("Unable to create Focus Tasks data store: \(error)")
        }
    }

    private static func applicationSupportStoreURL() throws -> URL {
        guard let applicationSupportURL = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else {
            throw CocoaError(.fileNoSuchFile)
        }

        let storeDirectory = applicationSupportURL.appendingPathComponent("FocusTasks", isDirectory: true)
        try FileManager.default.createDirectory(
            at: storeDirectory,
            withIntermediateDirectories: true
        )
        return storeDirectory.appendingPathComponent("FocusTasks.store", isDirectory: false)
    }

    var body: some Scene {
        WindowGroup("Focus Tasks") {
            FocusTasksRootView()
            .environment(appState)
            .environment(focusSession)
            .frame(minWidth: 720, minHeight: 540)
        }
        .modelContainer(modelContainer)
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 940, height: 680)

        Settings {
            SettingsView()
        }

        MenuBarExtra("Focus Tasks", systemImage: focusSession.isActive ? "timer" : "checkmark.circle") {
            FocusMenuBarView()
                .environment(focusSession)
                .modelContainer(modelContainer)
        }
    }
}

/// Swift packages do not receive the normal app-bundle launch choreography.
/// Explicit activation keeps a `swift run` launch from appearing behind other apps.
final class FocusTasksApplicationDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        revealMainWindow()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        revealMainWindow()
        return true
    }

    private func revealMainWindow() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            NSApp.activate(ignoringOtherApps: true)
            let window = NSApp.windows.first { !($0 is NSPanel) }
            window?.makeKeyAndOrderFront(nil)
            window?.orderFrontRegardless()
        }
    }
}
