import AppKit
import Testing
@testable import FocusTasks

@Test func focusOverlayUsesMinimumHeightForSmallSessions() {
    let height = FocusOverlayFrameCalculator.height(
        taskCount: 1,
        completedTaskCount: 0,
        visibleHeight: 900
    )

    #expect(height == 420)
}

@Test func focusOverlayUsesAvailableHeightWhenMinimumWouldNotFit() {
    let visibleFrame = NSRect(x: 0, y: 0, width: 800, height: 300)
    let frame = FocusOverlayFrameCalculator.frame(
        taskCount: 1,
        completedTaskCount: 0,
        visibleFrame: visibleFrame
    )

    // Containment takes precedence over the preferred minimum on short displays.
    #expect(frame.height < FocusOverlayFrameCalculator.minimumHeight)
    #expect(frame.height <= visibleFrame.height - (FocusOverlayFrameCalculator.edgeInset * 2))
    #expect(visibleFrame.contains(frame))
}

@Test func focusOverlayGrowsForModerateSessions() {
    let height = FocusOverlayFrameCalculator.height(
        taskCount: 4,
        completedTaskCount: 1,
        visibleHeight: 900
    )

    #expect(height == 563)
}

@Test func focusOverlayCapsLongSessionsForInternalScrolling() {
    let visibleHeight: CGFloat = 900
    let height = FocusOverlayFrameCalculator.height(
        taskCount: 30,
        completedTaskCount: 15,
        visibleHeight: visibleHeight
    )

    #expect(height == visibleHeight * FocusOverlayFrameCalculator.maximumVisibleHeightFraction)
    #expect(height < visibleHeight)
}

@Test func focusOverlayFrameIsCenteredAndInsideVisibleDisplay() {
    let visibleFrame = NSRect(x: 1920, y: 40, width: 2560, height: 1360)
    let frame = FocusOverlayFrameCalculator.frame(
        taskCount: 5,
        completedTaskCount: 1,
        visibleFrame: visibleFrame
    )

    #expect(frame.width == 360)
    #expect(frame.midY == visibleFrame.midY)
    #expect(visibleFrame.contains(frame))
}

@Test func focusOverlayFrameRemainsContainedOnVeryShortDisplay() {
    let visibleFrame = NSRect(x: 100, y: 20, width: 400, height: 180)
    let frame = FocusOverlayFrameCalculator.frame(
        taskCount: 30,
        completedTaskCount: 15,
        visibleFrame: visibleFrame
    )

    #expect(frame.height <= visibleFrame.height - (FocusOverlayFrameCalculator.edgeInset * 2))
    #expect(visibleFrame.contains(frame))
}
