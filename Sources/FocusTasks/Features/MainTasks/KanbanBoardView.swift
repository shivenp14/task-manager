import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct KanbanBoardView: View {
    let tasks: [TaskRecord]
    let repository: TaskRepository
    let onStartFocus: () -> Void

    @State private var keyboardFocusedCardID: UUID?
    @State private var draggingTaskID: UUID?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            let columnWidth = max(220, (proxy.size.width - 58) / 4)

            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 10) {
                    ForEach(TaskStage.allCases, id: \.self) { stage in
                        KanbanColumnView(
                            title: title(for: stage),
                            summary: repository.summary(for: stage, from: tasks),
                            tasks: repository.activeTasks(in: stage, from: tasks),
                            isToday: stage == .today,
                            stage: stage,
                            width: columnWidth,
                             onCreate: { title, duration in
                                 try create(
                                     title: title,
                                     duration: duration,
                                     in: stage
                                 )
                            },
                            onRename: repository.rename,
                            onDelete: delete,
                            onToggleCompletion: toggleCompletion,
                            onMove: move,
                            onDrop: drop,
                            onReorder: reorder,
                             onStartFocus: stage == .today ? onStartFocus : nil,
                             keyboardFocusedCardID: $keyboardFocusedCardID,
                             draggingTaskID: $draggingTaskID
                        )
                    }

                    KanbanColumnView(
                        title: "Done",
                        summary: TaskColumnSummary(
                            count: repository.completedTasks(from: tasks).count,
                            estimatedDurationMinutes: 0
                        ),
                        tasks: repository.completedTasks(from: tasks),
                        isToday: false,
                        stage: nil,
                        width: columnWidth,
                        onCreate: { _, _ in },
                        onRename: repository.rename,
                        onDelete: delete,
                        onToggleCompletion: toggleCompletion,
                        onMove: move,
                        onDrop: drop,
                        onReorder: reorder,
                         onStartFocus: nil,
                         keyboardFocusedCardID: $keyboardFocusedCardID,
                         draggingTaskID: $draggingTaskID
                    )
                }
                .padding(14)
                .frame(minHeight: proxy.size.height)
            }
            .scrollIndicators(.visible)
        }
        .background(FocusTheme.appBackground)
        .contentShape(Rectangle())
        .simultaneousGesture(TapGesture().onEnded(clearKeyboardFocus))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Task board")
    }

    private func title(for stage: TaskStage) -> String {
        switch stage {
        case .backlog: "Backlog"
        case .thisWeek: "This Week"
        case .today: "Today"
        }
    }

    private func delete(_ task: TaskRecord) {
        animateMutation {
            repository.delete(task)
        }
    }

    private func create(title: String, duration: Int, in stage: TaskStage) throws {
        _ = try withAnimation(reduceMotion ? nil : FocusTheme.Motion.quick) {
            try repository.create(
                title: title,
                estimatedDurationMinutes: duration,
                stage: stage,
                after: tasks
            )
        }
    }

    private func toggleCompletion(_ task: TaskRecord) {
        animateMutation {
            repository.toggleCompletion(for: task, among: tasks)
        }
        announce(task, movedTo: task.isCompleted ? "Done" : title(for: task.stage))
    }

    private func move(_ task: TaskRecord, to stage: TaskStage) {
        animateMutation {
            if task.isCompleted {
                repository.restore(task, to: stage, among: tasks)
            } else {
                repository.move(task, to: stage, among: tasks)
            }
        }
        announce(task, movedTo: title(for: stage))
    }

    private func drop(_ taskID: UUID, into stage: TaskStage?, at index: Int?) {
        guard let task = tasks.first(where: { $0.id == taskID }) else { return }

        animateMutation {
            guard let stage else {
                if task.isCompleted, let index {
                    repository.reorderCompleted(task, to: adjustedDestinationIndex(for: task, index: index, in: nil), among: tasks)
                } else if task.isCompleted {
                    repository.reorderCompleted(task, to: max(0, repository.completedTasks(from: tasks).count - 1), among: tasks)
                } else if !task.isCompleted {
                    repository.complete(task, among: tasks)
                    if let index {
                        repository.reorderCompleted(task, to: index, among: tasks)
                    }
                }
                announce(task, movedTo: "Done")
                return
            }

            if task.isCompleted {
                repository.restore(task, to: stage, among: tasks)
            } else if task.stage != stage {
                repository.move(task, to: stage, among: tasks)
            }
            if let index {
                repository.reorder(
                    task,
                    to: adjustedDestinationIndex(for: task, index: index, in: stage),
                    in: stage,
                    among: tasks
                )
            } else {
                let lastIndex = max(0, repository.activeTasks(in: stage, from: tasks).count - 1)
                repository.reorder(task, to: lastIndex, in: stage, among: tasks)
            }
            announce(task, movedTo: title(for: stage))
        }
    }

    private func reorder(_ task: TaskRecord, to index: Int) {
        animateMutation {
            if task.isCompleted {
                repository.reorderCompleted(task, to: index, among: tasks)
                announce(task, movedTo: "Done")
            } else {
                repository.reorder(task, to: index, in: task.stage, among: tasks)
                announce(task, movedTo: title(for: task.stage))
            }
        }
    }

    private func adjustedDestinationIndex(for task: TaskRecord, index: Int, in stage: TaskStage?) -> Int {
        let orderedTasks = stage.map { repository.activeTasks(in: $0, from: tasks) }
            ?? repository.completedTasks(from: tasks)
        guard let sourceIndex = orderedTasks.firstIndex(where: { $0.id == task.id }), sourceIndex < index else {
            return index
        }
        return index - 1
    }

    private func animateMutation(_ action: () -> Void) {
        withAnimation(reduceMotion ? nil : FocusTheme.Motion.quick, action)
    }

    private func announce(_ task: TaskRecord, movedTo column: String) {
        let columnTasks = task.isCompleted
            ? repository.completedTasks(from: tasks)
            : repository.activeTasks(in: task.stage, from: tasks)
        let position = (columnTasks.firstIndex(where: { $0.id == task.id }) ?? 0) + 1
        let message = "\(task.title) moved to \(column), position \(position) of \(columnTasks.count)"
        NSAccessibility.post(
            element: NSApp as Any,
            notification: .announcementRequested,
            userInfo: [
                .announcement: message,
                .priority: NSAccessibilityPriorityLevel.medium.rawValue
            ]
        )
    }

    private func clearKeyboardFocus() {
        keyboardFocusedCardID = nil
    }
}

struct KanbanColumnView: View {
    let title: String
    let summary: TaskColumnSummary
    let tasks: [TaskRecord]
    let isToday: Bool
    let stage: TaskStage?
    let width: CGFloat
    let onCreate: (String, Int) throws -> Void
    let onRename: (TaskRecord, String) -> Void
    let onDelete: (TaskRecord) -> Void
    let onToggleCompletion: (TaskRecord) -> Void
    let onMove: (TaskRecord, TaskStage) -> Void
    let onDrop: (UUID, TaskStage?, Int?) -> Void
    let onReorder: (TaskRecord, Int) -> Void
    let onStartFocus: (() -> Void)?
    @Binding var keyboardFocusedCardID: UUID?
    @Binding var draggingTaskID: UUID?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isAddingTask = false
    @State private var isDropTarget = false
    @State private var isColumnDropTarget = false
    @State private var insertionIndex: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            columnHeader
            Rectangle()
                .fill(isToday ? FocusTheme.focusAccent.opacity(0.55) : FocusTheme.border)
                .frame(height: 1)

            ScrollView(.vertical) {
                LazyVStack(alignment: .leading, spacing: 8) {
                    if tasks.isEmpty {
                        if stage != nil {
                            addTaskControl
                        }
                        emptyState
                    } else {
                        taskCards
                        if stage != nil {
                            addTaskControl
                        }
                    }
                }
                .padding(10)
            }
            .frame(maxHeight: .infinity)

            if let onStartFocus {
                focusFooter(action: onStartFocus)
            }
        }
        .frame(width: width)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(
            FocusTheme.sidebarBackground.opacity(0.62),
            in: RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous)
        )
        .overlay {
            if isToday {
                RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous)
                    .fill(FocusTheme.todayTint)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous)
                .stroke(columnBorder, lineWidth: isDropTarget ? 1.5 : 1)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
         .dropDestination(for: String.self) { items, _ in
             handleDrop(items, at: nil)
         } isTargeted: {
             setColumnDropTarget($0)
         }
         .onChange(of: draggingTaskID) { _, taskID in
             if taskID == nil {
                 resetDropState()
             }
         }
         .contentShape(Rectangle())
        .simultaneousGesture(TapGesture().onEnded(clearKeyboardFocus))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("\(title), \(summary.count) tasks")
    }

    @ViewBuilder
    private var taskCards: some View {
        ForEach(Array(tasks.enumerated()), id: \.element.id) { index, task in
            if insertionIndex == index {
                insertionIndicator
            }
            KanbanTaskCard(
                task: task,
                onRename: { onRename(task, $0) },
                onDelete: { onDelete(task) },
                onToggleCompletion: { onToggleCompletion(task) },
                onMove: { onMove(task, $0) },
                canMoveUp: index > 0,
                canMoveDown: index < tasks.count - 1,
                onMoveUp: { onReorder(task, index - 1) },
                onMoveDown: { onReorder(task, index + 1) },
                keyboardFocusedCardID: $keyboardFocusedCardID,
                 draggingTaskID: $draggingTaskID,
                 dragPreview: AnyView(dragPreview(for: task, width: width)),
                 onDragStarted: { draggingTaskID = task.id },
                 onDragEnded: resetDropState
             )
            .dropDestination(for: String.self) { items, _ in
                handleDrop(items, at: index)
            } isTargeted: { targeted in
                setInsertionTarget(targeted, index: index)
            }
        }
        if insertionIndex == tasks.count {
            insertionIndicator
        }
    }

    private func dragPreview(for task: TaskRecord, width: CGFloat) -> some View {
        KanbanTaskCard(
            task: task,
            onRename: { _ in },
            onDelete: {},
            onToggleCompletion: {},
            onMove: { _ in },
            canMoveUp: false,
            canMoveDown: false,
            onMoveUp: {},
            onMoveDown: {},
            keyboardFocusedCardID: .constant(nil),
            draggingTaskID: .constant(nil),
            dragPreview: nil,
            onDragStarted: nil,
            onDragEnded: nil
        )
        .frame(width: width - 20)
        .scaleEffect(0.98)
        .shadow(color: .black.opacity(0.22), radius: 10, y: 5)
    }

    private var insertionIndicator: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(isToday ? FocusTheme.focusAccent : FocusTheme.accent)
                .frame(width: 5, height: 5)
            Rectangle()
                .fill(isToday ? FocusTheme.focusAccent : FocusTheme.accent)
                .frame(height: 2)
        }
        .padding(.horizontal, 2)
        .frame(height: 10)
        .transition(.opacity)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var addTaskControl: some View {
        if isAddingTask {
            InlineTaskEntryView(
                onCreate: onCreate,
                onCancel: { setAddingTask(false) }
            )
            .transition(.opacity.combined(with: .offset(y: -4)))
        } else {
            Button { setAddingTask(true) } label: {
                Label("Add Task", systemImage: "plus")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(FocusTheme.secondaryText)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(minHeight: 30)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Add task to \(title)")
            .transition(.opacity.combined(with: .offset(y: 4)))
        }
    }

    private func setAddingTask(_ adding: Bool) {
        withAnimation(reduceMotion ? nil : FocusTheme.Motion.quick) {
            isAddingTask = adding
        }
    }

    private func clearKeyboardFocus() {
        keyboardFocusedCardID = nil
    }

    private func setInsertionTarget(_ targeted: Bool, index: Int) {
        guard draggingTaskID != nil else {
            resetDropState()
            return
        }

        withAnimation(reduceMotion ? nil : FocusTheme.Motion.quick) {
            if targeted {
                insertionIndex = index
                isDropTarget = true
            } else if insertionIndex == index {
                insertionIndex = nil
                isDropTarget = isColumnDropTarget
                if !isColumnDropTarget {
                    draggingTaskID = nil
                }
            }
        }
    }

    private func setColumnDropTarget(_ targeted: Bool) {
        guard draggingTaskID != nil else {
            resetDropState()
            return
        }

        withAnimation(reduceMotion ? nil : FocusTheme.Motion.quick) {
            isColumnDropTarget = targeted
            if targeted {
                isDropTarget = true
                insertionIndex = tasks.count
            } else if insertionIndex == tasks.count {
                insertionIndex = nil
                isDropTarget = false
            }
            if !targeted, insertionIndex == nil {
                isDropTarget = false
                draggingTaskID = nil
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: emptyStateIcon)
                .font(.system(size: 18))
                .foregroundStyle(FocusTheme.tertiaryText)

            Text(emptyStateCopy)
                .font(.system(size: 12))
                .foregroundStyle(FocusTheme.secondaryText)
        }
        .frame(maxWidth: .infinity, minHeight: 144, alignment: .center)
        .accessibilityElement(children: .combine)
    }

    private var emptyStateIcon: String {
        switch stage {
        case .backlog: "tray"
        case .thisWeek: "calendar"
        case .today: "scope"
        case nil: "checkmark.circle"
        }
    }

    private var emptyStateCopy: String {
        switch stage {
        case .backlog: "Capture unscheduled work"
        case .thisWeek: "Upcoming work"
        case .today: "Choose focus work"
        case nil: "Completed tasks appear here"
        }
    }

    private func focusFooter(action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Divider()

            Button(action: action) {
                Label("Start Focus", systemImage: "scope")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(FocusActionButtonStyle(prominent: true))
            .disabled(tasks.isEmpty || isAddingTask)
            .keyboardShortcut(.return, modifiers: [.command])
            .accessibilityHint(
                isAddingTask
                    ? "Unavailable while adding a task. Command-Return submits the new task."
                    : tasks.isEmpty
                        ? "Unavailable because Today has no tasks"
                        : "Starts a focus session with all tasks in Today"
            )

            if tasks.isEmpty {
                Text("Add a task to Today to start focus.")
                    .font(.system(size: 11))
                    .foregroundStyle(FocusTheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 6)
        .padding(.bottom, 10)
    }

    private var columnHeader: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .tracking(0.8)
                .foregroundStyle(isToday ? FocusTheme.focusAccent : FocusTheme.primaryText)

            Text(summaryText)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(FocusTheme.secondaryText)
                .monospacedDigit()
        }
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
    }

    private var summaryText: String {
        let taskLabel = summary.count == 1 ? "task" : "tasks"
        guard title != "Done" else { return "\(summary.count) completed" }
        return "\(summary.count) \(taskLabel) - \(FocusDurationFormatter.string(forMinutes: summary.estimatedDurationMinutes))"
    }

    private var columnBorder: Color {
        if isDropTarget {
            return (isToday ? FocusTheme.focusAccent : FocusTheme.accent).opacity(0.8)
        }
        return FocusTheme.border
    }

    private func handleDrop(_ items: [String], at index: Int?) -> Bool {
        guard let rawID = items.first, let taskID = UUID(uuidString: rawID) else {
            resetDropState()
            return false
        }
        onDrop(taskID, stage, index)
        resetDropState()
        return true
    }

    private func resetDropState() {
        insertionIndex = nil
        isDropTarget = false
        isColumnDropTarget = false
        draggingTaskID = nil
    }

}

struct KanbanDragSource<Preview: View>: NSViewRepresentable {
    let taskID: UUID
    let preview: Preview
    let onPressed: () -> Void
    let onReleased: () -> Void
    let onStarted: () -> Void
    let onEnded: () -> Void

    func makeNSView(context: Context) -> DragSourceView {
        DragSourceView(
            taskID: taskID,
            previewImage: renderedPreview,
            onPressed: onPressed,
            onReleased: onReleased,
            onStarted: onStarted,
            onEnded: onEnded
        )
    }

    func updateNSView(_ nsView: DragSourceView, context: Context) {
        nsView.taskID = taskID
        nsView.previewImage = renderedPreview
        nsView.onPressed = onPressed
        nsView.onReleased = onReleased
        nsView.onStarted = onStarted
        nsView.onEnded = onEnded
    }

    private var renderedPreview: NSImage? {
        let renderer = ImageRenderer(content: preview)
        renderer.scale = NSScreen.main?.backingScaleFactor ?? 2
        return renderer.nsImage
    }
}

final class DragSourceView: NSView, NSDraggingSource {
    var taskID: UUID
    var previewImage: NSImage?
    var onPressed: () -> Void
    var onReleased: () -> Void
    var onStarted: () -> Void
    var onEnded: () -> Void

    private var mouseDownPoint: NSPoint?
    private var hasActiveDrag = false
    private var draggingSession: NSDraggingSession?

    init(
        taskID: UUID,
        previewImage: NSImage?,
        onPressed: @escaping () -> Void,
        onReleased: @escaping () -> Void,
        onStarted: @escaping () -> Void,
        onEnded: @escaping () -> Void
    ) {
        self.taskID = taskID
        self.previewImage = previewImage
        self.onPressed = onPressed
        self.onReleased = onReleased
        self.onStarted = onStarted
        self.onEnded = onEnded
        super.init(frame: .zero)
        setAccessibilityElement(false)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func mouseDown(with event: NSEvent) {
        onPressed()
        mouseDownPoint = convert(event.locationInWindow, from: nil)
    }

    override func mouseUp(with event: NSEvent) {
        mouseDownPoint = nil
        onReleased()
    }

    override func mouseDragged(with event: NSEvent) {
        guard let mouseDownPoint else { return }
        let currentPoint = convert(event.locationInWindow, from: nil)
        guard hypot(currentPoint.x - mouseDownPoint.x, currentPoint.y - mouseDownPoint.y) > 3 else {
            return
        }
        self.mouseDownPoint = nil

        let pasteboardItem = NSPasteboardItem()
        pasteboardItem.setString(taskID.uuidString, forType: .string)
        let item = NSDraggingItem(pasteboardWriter: pasteboardItem)
        item.setDraggingFrame(bounds, contents: previewImage)
        onStarted()
        hasActiveDrag = true
        draggingSession = beginDraggingSession(with: [item], event: event, source: self)
    }

    func draggingSession(
        _ session: NSDraggingSession,
        sourceOperationMaskFor context: NSDraggingContext
    ) -> NSDragOperation {
        .move
    }

    func draggingSession(
        _ session: NSDraggingSession,
        endedAt screenPoint: NSPoint,
        operation: NSDragOperation
    ) {
        finishDrag()
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        // Let the card's SwiftUI context menu receive secondary clicks.
        switch NSApp.currentEvent?.type {
        case .rightMouseDown, .rightMouseUp, .rightMouseDragged:
            return nil
        default:
            return super.hitTest(point)
        }
    }

    override func cancelOperation(_ sender: Any?) {
        mouseDownPoint = nil
        onReleased()
        finishDrag()
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            mouseDownPoint = nil
            onReleased()
            finishDrag()
        }
    }

    private func finishDrag() {
        guard hasActiveDrag else { return }
        hasActiveDrag = false
        draggingSession = nil
        onReleased()
        onEnded()
    }
}
