import AppKit
import Carbon
import Foundation
import SwiftData

struct FocusViewShortcut: Codable, Equatable {
    static let defaultsKey = "focusViewShortcut"
    static let defaultValue = FocusViewShortcut(
        keyCode: UInt32(kVK_Space),
        modifiers: [.option]
    )

    struct Modifiers: OptionSet, Codable, Equatable {
        let rawValue: UInt32

        static let command = Modifiers(rawValue: 1 << 0)
        static let option = Modifiers(rawValue: 1 << 1)
        static let control = Modifiers(rawValue: 1 << 2)
        static let shift = Modifiers(rawValue: 1 << 3)
    }

    let keyCode: UInt32
    let modifiers: Modifiers

    init(keyCode: UInt32, modifiers: Modifiers) {
        self.keyCode = keyCode
        self.modifiers = modifiers
    }

    init(event: NSEvent) {
        keyCode = UInt32(event.keyCode)
        var value: Modifiers = []
        if event.modifierFlags.contains(.command) { value.insert(.command) }
        if event.modifierFlags.contains(.option) { value.insert(.option) }
        if event.modifierFlags.contains(.control) { value.insert(.control) }
        if event.modifierFlags.contains(.shift) { value.insert(.shift) }
        modifiers = value
    }

    var displayName: String {
        var result = ""
        if modifiers.contains(.control) { result += "⌃" }
        if modifiers.contains(.option) { result += "⌥" }
        if modifiers.contains(.shift) { result += "⇧" }
        if modifiers.contains(.command) { result += "⌘" }
        result += Self.keyNames[keyCode] ?? "Key \(keyCode)"
        return result
    }

    fileprivate var carbonModifiers: UInt32 {
        var result: UInt32 = 0
        if modifiers.contains(.command) { result |= UInt32(cmdKey) }
        if modifiers.contains(.option) { result |= UInt32(optionKey) }
        if modifiers.contains(.control) { result |= UInt32(controlKey) }
        if modifiers.contains(.shift) { result |= UInt32(shiftKey) }
        return result
    }

    private static let keyNames: [UInt32: String] = [
        UInt32(kVK_Space): "Space", UInt32(kVK_Return): "↩",
        UInt32(kVK_Tab): "⇥", UInt32(kVK_Delete): "⌫",
        UInt32(kVK_ForwardDelete): "⌦", UInt32(kVK_Escape): "⎋",
        UInt32(kVK_LeftArrow): "←", UInt32(kVK_RightArrow): "→",
        UInt32(kVK_UpArrow): "↑", UInt32(kVK_DownArrow): "↓",
        UInt32(kVK_ANSI_A): "A", UInt32(kVK_ANSI_B): "B",
        UInt32(kVK_ANSI_C): "C", UInt32(kVK_ANSI_D): "D",
        UInt32(kVK_ANSI_E): "E", UInt32(kVK_ANSI_F): "F",
        UInt32(kVK_ANSI_G): "G", UInt32(kVK_ANSI_H): "H",
        UInt32(kVK_ANSI_I): "I", UInt32(kVK_ANSI_J): "J",
        UInt32(kVK_ANSI_K): "K", UInt32(kVK_ANSI_L): "L",
        UInt32(kVK_ANSI_M): "M", UInt32(kVK_ANSI_N): "N",
        UInt32(kVK_ANSI_O): "O", UInt32(kVK_ANSI_P): "P",
        UInt32(kVK_ANSI_Q): "Q", UInt32(kVK_ANSI_R): "R",
        UInt32(kVK_ANSI_S): "S", UInt32(kVK_ANSI_T): "T",
        UInt32(kVK_ANSI_U): "U", UInt32(kVK_ANSI_V): "V",
        UInt32(kVK_ANSI_W): "W", UInt32(kVK_ANSI_X): "X",
        UInt32(kVK_ANSI_Y): "Y", UInt32(kVK_ANSI_Z): "Z",
        UInt32(kVK_ANSI_0): "0", UInt32(kVK_ANSI_1): "1",
        UInt32(kVK_ANSI_2): "2", UInt32(kVK_ANSI_3): "3",
        UInt32(kVK_ANSI_4): "4", UInt32(kVK_ANSI_5): "5",
        UInt32(kVK_ANSI_6): "6", UInt32(kVK_ANSI_7): "7",
        UInt32(kVK_ANSI_8): "8", UInt32(kVK_ANSI_9): "9"
    ]
}

@MainActor
final class FocusViewShortcutManager {
    static let shared = FocusViewShortcutManager()

    private var eventHandler: EventHandlerRef?
    private var hotKey: EventHotKeyRef?
    private weak var focusSession: FocusSessionManager?
    private var modelContext: ModelContext?

    private init() {
        installEventHandler()
        _ = registerSavedShortcut()
    }

    var shortcut: FocusViewShortcut {
        guard
            let data = UserDefaults.standard.data(forKey: FocusViewShortcut.defaultsKey),
            let shortcut = try? JSONDecoder().decode(FocusViewShortcut.self, from: data)
        else { return .defaultValue }
        return shortcut
    }

    func configure(focusSession: FocusSessionManager, modelContext: ModelContext) {
        self.focusSession = focusSession
        self.modelContext = modelContext
    }

    @discardableResult
    func setShortcut(_ shortcut: FocusViewShortcut) -> Bool {
        let previousShortcut = self.shortcut
        guard register(shortcut) else {
            _ = register(previousShortcut)
            return false
        }
        if let data = try? JSONEncoder().encode(shortcut) {
            UserDefaults.standard.set(data, forKey: FocusViewShortcut.defaultsKey)
        }
        return true
    }

    private func registerSavedShortcut() -> Bool {
        register(shortcut)
    }

    private func register(_ shortcut: FocusViewShortcut) -> Bool {
        if let hotKey {
            UnregisterEventHotKey(hotKey)
            self.hotKey = nil
        }
        let identifier = EventHotKeyID(signature: 0x4654534B, id: 1) // FTSK
        let status = RegisterEventHotKey(
            shortcut.keyCode,
            shortcut.carbonModifiers,
            identifier,
            GetApplicationEventTarget(),
            0,
            &hotKey
        )
        return status == noErr
    }

    private func installEventHandler() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, userData in
                guard let userData else { return noErr }
                let manager = Unmanaged<FocusViewShortcutManager>
                    .fromOpaque(userData)
                    .takeUnretainedValue()
                MainActor.assumeIsolated {
                    manager.toggleFocusView()
                }
                return noErr
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandler
        )
    }

    private func toggleFocusView() {
        guard let focusSession, let modelContext, focusSession.isActive else {
            NSSound.beep()
            return
        }
        FocusOverlayController.shared.toggle(
            focusSession: focusSession,
            modelContext: modelContext
        )
    }
}
