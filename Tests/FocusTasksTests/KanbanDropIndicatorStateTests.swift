import Testing
@testable import FocusTasks

@Test func dropIndicatorMovesBetweenCardsWithoutEndingTheDrag() {
    var state = KanbanDropIndicatorState()

    state.setColumnTarget(true, taskCount: 3)
    #expect(state.insertionIndex == 3)

    state.setCardTarget(true, index: 0, taskCount: 3)
    #expect(state.insertionIndex == 0)

    state.setCardTarget(false, index: 0, taskCount: 3)
    #expect(state.insertionIndex == 3)
    #expect(state.isDropTarget)

    state.setCardTarget(true, index: 2, taskCount: 3)
    #expect(state.insertionIndex == 2)
    #expect(state.isDropTarget)
}

@Test func dropIndicatorClearsOnlyAfterLeavingAllTargets() {
    var state = KanbanDropIndicatorState()

    state.setColumnTarget(true, taskCount: 2)
    state.setCardTarget(true, index: 1, taskCount: 2)
    state.setColumnTarget(false, taskCount: 2)

    #expect(state.insertionIndex == 1)
    #expect(state.isDropTarget)

    state.setCardTarget(false, index: 1, taskCount: 2)
    #expect(state.insertionIndex == nil)
    #expect(!state.isDropTarget)
}
