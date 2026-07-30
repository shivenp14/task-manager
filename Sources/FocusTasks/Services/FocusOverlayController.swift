import AppKit
import Observation
import SwiftData
import SwiftUI

/// Owns the detachable focus panel. The panel deliberately hosts the same
/// `FocusSessionManager` as the main window so hiding it never affects timers.
@MainActor
@Observable
final class FocusOverlayController: NSObject, NSWindowDelegate {
    static let shared = FocusOverlayController()

    @ObservationIgnored
    private var panel: FocusOverlayPanel?
    @ObservationIgnored
    private var expirationTimer: Timer?
    @ObservationIgnored
    private weak var focusSession: FocusSessionManager?
    @ObservationIgnored
    private var screenParametersObserver: NSObjectProtocol?

    private(set) var isVisible = false

    override init() {
        super.init()
        screenParametersObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self, let panel = self.panel else { return }
                self.updatePosition(of: panel)
            }
        }
    }

    func show(focusSession: FocusSessionManager, modelContext: ModelContext) {
        self.focusSession = focusSession
        let panel = makePanelIfNeeded(focusSession: focusSession, modelContext: modelContext)
        startExpirationMonitoring()
        let destination = targetFrame(for: panel, session: focusSession)
        let shouldAnimate = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        if !panel.isVisible, shouldAnimate {
            panel.setFrame(destination.offsetBy(dx: -12, dy: 0), display: false)
        } else {
            panel.setFrame(destination, display: false)
        }
        panel.alphaValue = shouldAnimate ? 0 : 1
        panel.makeKeyAndOrderFront(nil)
        isVisible = true
        NSApp.activate(ignoringOtherApps: true)
        guard shouldAnimate else { return }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.18
            panel.animator().alphaValue = 1
            panel.animator().setFrame(destination, display: false)
        }
    }

    func hide() {
        guard let panel, panel.isVisible else { return }
        isVisible = false
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            panel.orderOut(nil)
            return
        }
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.14
            panel.animator().alphaValue = 0
            panel.animator().setFrame(panel.frame.offsetBy(dx: -8, dy: 0), display: false)
        }, completionHandler: { [weak panel] in
            Task { @MainActor in
                panel?.orderOut(nil)
                panel?.alphaValue = 1
            }
        })
    }

    func sessionDidEnd() {
        expirationTimer?.invalidate()
        expirationTimer = nil
        hide()
        revealMainWindow()
    }

    func toggle(focusSession: FocusSessionManager, modelContext: ModelContext) {
        if panel?.isVisible == true {
            hide()
        } else {
            show(focusSession: focusSession, modelContext: modelContext)
        }
    }

    func windowDidResignKey(_ notification: Notification) {
        // The panel must remain visible while users interact with another app.
    }

    func windowDidChangeScreen(_ notification: Notification) {
        guard let panel else { return }
        updatePosition(of: panel)
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        hide()
        return false
    }

    private func makePanelIfNeeded(
        focusSession: FocusSessionManager,
        modelContext: ModelContext
    ) -> FocusOverlayPanel {
        if let panel { return panel }

        let panel = FocusOverlayPanel(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 420),
            styleMask: [.borderless, .fullSizeContentView, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isReleasedWhenClosed = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.titleVisibility = .hidden
        panel.titlebarAppearsTransparent = true
        panel.delegate = self
        let visualEffectView = NSVisualEffectView(frame: panel.contentRect(forFrameRect: panel.frame))
        visualEffectView.material = .hudWindow
        visualEffectView.blendingMode = .behindWindow
        visualEffectView.state = .active
        visualEffectView.wantsLayer = true
        visualEffectView.layer?.cornerRadius = 18
        visualEffectView.layer?.masksToBounds = true
        visualEffectView.layer?.borderWidth = 0.5
        visualEffectView.layer?.borderColor = NSColor.white.withAlphaComponent(0.12).cgColor

        let hostingView = NSHostingView(
            rootView: FocusOverlayView()
                .environment(focusSession)
                .environment(\.modelContext, modelContext)
        )
        hostingView.sizingOptions = [.intrinsicContentSize]
        hostingView.translatesAutoresizingMaskIntoConstraints = false
        visualEffectView.addSubview(hostingView)
        NSLayoutConstraint.activate([
            hostingView.leadingAnchor.constraint(equalTo: visualEffectView.leadingAnchor),
            hostingView.trailingAnchor.constraint(equalTo: visualEffectView.trailingAnchor),
            hostingView.topAnchor.constraint(equalTo: visualEffectView.topAnchor),
            hostingView.bottomAnchor.constraint(equalTo: visualEffectView.bottomAnchor)
        ])
        panel.contentView = visualEffectView
        self.panel = panel
        return panel
    }

    private func targetFrame(for panel: NSPanel, session: FocusSessionManager? = nil) -> NSRect {
        // A newly-created panel has no screen. Use the app's window before the
        // global main screen so the first presentation starts where the user is.
        let screen = panel.screen ?? applicationWindowScreen() ?? NSScreen.main ?? NSScreen.screens.first
        guard let screen else { return panel.frame }
        let visibleFrame = screen.visibleFrame
        let session = session ?? focusSession
        // Keep layout driven by session state; the SwiftUI view resolves these
        // IDs against its live query without making the controller own storage.
        let taskCount = session?.orderedTaskIDs.count ?? 0
        let completedTaskCount: Int
        if let session {
            completedTaskCount = session.orderedTaskIDs.filter {
                session.hasCompletedInSession($0)
            }.count
        } else {
            completedTaskCount = 0
        }
        let frame = FocusOverlayFrameCalculator.frame(
            taskCount: taskCount,
            completedTaskCount: completedTaskCount,
            visibleFrame: visibleFrame
        )
        return NSRect(
            x: frame.minX,
            y: frame.minY,
            width: frame.width,
            height: frame.height
        )
    }

    private func applicationWindowScreen() -> NSScreen? {
        let preferredWindows = [NSApp.keyWindow, NSApp.mainWindow]
            .compactMap { $0 }
            .filter { !($0 is NSPanel) }

        return (preferredWindows + NSApp.windows).first { window in
            !(window is NSPanel) && window.screen != nil
        }?.screen
    }

    private func updatePosition(of panel: NSPanel) {
        let destination = targetFrame(for: panel)
        guard destination != panel.frame else { return }
        let shouldAnimate = panel.isVisible && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        panel.setFrame(destination, display: true, animate: shouldAnimate)
    }

    private func startExpirationMonitoring() {
        guard expirationTimer == nil else { return }
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, let focusSession = self.focusSession else { return }
                let expired = focusSession.processExpirations()
                if !expired.isEmpty { self.revealForExpiration() }
                if self.panel?.isVisible == true, let panel = self.panel {
                    self.updatePosition(of: panel)
                }
                if !focusSession.isActive { self.sessionDidEnd() }
            }
        }
        expirationTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func revealForExpiration() {
        guard let panel else { return }
        if !panel.isVisible {
            // The view already has its shared state and model context; this only reveals it.
            updatePosition(of: panel)
            panel.makeKeyAndOrderFront(nil)
            isVisible = true
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    private func revealMainWindow() {
        NSApp.activate(ignoringOtherApps: true)
        let window = NSApp.windows.first { !($0 is NSPanel) }
        window?.makeKeyAndOrderFront(nil)
        window?.orderFrontRegardless()
    }
}

/// Pure layout arithmetic for the focus panel. The scroll view owns overflow;
/// the footer remains visible because the panel height is capped here.
enum FocusOverlayFrameCalculator {
    static let edgeInset: CGFloat = 12
    static let panelWidth: CGFloat = 360
    static let minimumHeight: CGFloat = 420
    static let maximumVisibleHeightFraction: CGFloat = 0.78

    static func height(
        taskCount: Int,
        completedTaskCount: Int,
        visibleHeight: CGFloat
    ) -> CGFloat {
        let total = max(0, taskCount)
        let completed = min(max(0, completedTaskCount), total)
        let active = total - completed
        let upcoming = max(0, active - 1)

        // Header/footer and the active card form the fixed portion; rows add
        // their approximate intrinsic heights until the visible-height cap.
        let contentHeight = 340 + CGFloat(upcoming * 77) + CGFloat(completed * 69)
        let maximumHeight = max(0, visibleHeight * maximumVisibleHeightFraction)
        let availableHeight = max(0, visibleHeight - (edgeInset * 2))
        return min(max(minimumHeight, CGFloat(contentHeight)), min(maximumHeight, availableHeight))
    }

    static func frame(
        taskCount: Int,
        completedTaskCount: Int,
        visibleFrame: NSRect
    ) -> NSRect {
        let width = min(panelWidth, max(0, visibleFrame.width - (edgeInset * 2)))
        let height = height(
            taskCount: taskCount,
            completedTaskCount: completedTaskCount,
            visibleHeight: visibleFrame.height
        )
        return NSRect(
            x: visibleFrame.minX + edgeInset,
            y: visibleFrame.midY - (height / 2),
            width: width,
            height: height
        )
    }
}

private final class FocusOverlayPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}
