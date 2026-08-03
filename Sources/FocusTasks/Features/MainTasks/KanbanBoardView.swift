import AppKit
import SwiftUI
import UniformTypeIdentifiers

private struct BoardToast: Identifiable {
    let id = UUID()
    let message: String
    let undo: () -> Void
}

struct KanbanDropIndicatorState: Equatable {
    var insertionIndex: Int?
    var isDropTarget = false
    var isColumnDropTarget = false

    mutating func setCardTarget(_ targeted: Bool, index: Int, taskCount: Int) {
        if targeted {
            insertionIndex = index
            isDropTarget = true
        } else if insertionIndex == index {
            insertionIndex = isColumnDropTarget ? taskCount : nil
            isDropTarget = isColumnDropTarget
        }
    }

    mutating func setColumnTarget(_ targeted: Bool, taskCount: Int) {
        isColumnDropTarget = targeted
        if targeted {
            isDropTarget = true
            if insertionIndex == nil {
                insertionIndex = taskCount
            }
        } else {
            if insertionIndex == taskCount {
                insertionIndex = nil
            }
            isDropTarget = insertionIndex != nil
        }
    }

    mutating func clear() {
        insertionIndex = nil
        isDropTarget = false
        isColumnDropTarget = false
    }
}

struct KanbanBoardView: View {
    let tasks: [TaskRecord]
    let repository: TaskRepository
    let onStartFocus: () -> Void

    @State private var keyboardFocusedCardID: UUID?
    @State private var draggingTaskID: UUID?
    @State private var draggingCardSize: CGSize?
    @State private var toast: BoardToast?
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
                            completedTodayCount: nil,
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
                            draggingTaskID: $draggingTaskID,
                            draggingCardSize: $draggingCardSize
                        )
                    }

                    KanbanColumnView(
                        title: "Done",
                        summary: TaskColumnSummary(
                            count: repository.completedTasks(from: tasks).count,
                            estimatedDurationMinutes: 0
                        ),
                        completedTodayCount: completedTodayCount,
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
                        draggingTaskID: $draggingTaskID,
                        draggingCardSize: $draggingCardSize
                    )
                }
                .padding(14)
                .frame(minHeight: proxy.size.height)
            }
            .scrollIndicators(.automatic)
        }
        .background(FocusTheme.appBackground)
        .overlay(alignment: .bottom) {
            if let toast {
                mutationToast(toast)
                    .padding(.bottom, 18)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }
        }
        .task(id: toast?.id) {
            guard let toastID = toast?.id else { return }
            try? await Task.sleep(for: .seconds(5))
            guard toast?.id == toastID else { return }
            withAnimation(reduceMotion ? nil : FocusTheme.Motion.standard) {
                toast = nil
            }
        }
        .contentShape(Rectangle())
        .simultaneousGesture(TapGesture().onEnded(clearKeyboardFocus))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Task board")
    }

    private var completedTodayCount: Int {
        tasks.lazy.filter {
            $0.isCompleted && $0.completedAt.map(Calendar.current.isDateInToday) == true
        }.count
    }

    private func mutationToast(_ toast: BoardToast) -> some View {
        HStack(spacing: 14) {
            Text(toast.message)
                .font(.system(size: 12, weight: .medium))
            Button("Undo") {
                toast.undo()
                withAnimation(reduceMotion ? nil : FocusTheme.Motion.quick) {
                    self.toast = nil
                }
            }
            .buttonStyle(.plain)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(FocusTheme.signalAccent)
        }
        .foregroundStyle(FocusTheme.primaryText)
        .padding(.horizontal, 14)
        .frame(minHeight: 38)
        .background(
            FocusTheme.raisedBackground,
            in: RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous)
                .stroke(FocusTheme.border, lineWidth: 1)
        }
    }

    private func title(for stage: TaskStage) -> String {
        switch stage {
        case .backlog: "Backlog"
        case .thisWeek: "This Week"
        case .today: "Today"
        }
    }

    private func delete(_ task: TaskRecord) {
        let snapshot = repository.snapshot(of: tasks)
        animateMutation {
            repository.delete(task)
        }
        showToast("Task deleted", snapshot: snapshot)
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
        let wasCompleted = task.isCompleted
        let snapshot = repository.snapshot(of: tasks)
        animateMutation {
            repository.toggleCompletion(for: task, among: tasks)
        }
        showToast(wasCompleted ? "Task restored" : "Task completed", snapshot: snapshot)
        announce(task, movedTo: task.isCompleted ? "Done" : title(for: task.stage))
    }

    private func move(_ task: TaskRecord, to stage: TaskStage) {
        let snapshot = repository.snapshot(of: tasks)
        animateMutation {
            if task.isCompleted {
                repository.restore(task, to: stage, among: tasks)
            } else {
                repository.move(task, to: stage, among: tasks)
            }
        }
        showToast("Moved to \(title(for: stage))", snapshot: snapshot)
        announce(task, movedTo: title(for: stage))
    }

    private func drop(_ taskID: UUID, into stage: TaskStage?, at index: Int?) {
        guard let task = tasks.first(where: { $0.id == taskID }) else { return }
        let wasCompleted = task.isCompleted
        let sourceStage = task.stage
        let snapshot = repository.snapshot(of: tasks)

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
        let destinationTitle = stage.map(title(for:)) ?? "Done"
        if wasCompleted || stage == nil || sourceStage != stage {
            showToast("Moved to \(destinationTitle)", snapshot: snapshot)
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

    private func showToast(_ message: String, snapshot: TaskMutationSnapshot) {
        let nextToast = BoardToast(message: message) {
            animateMutation {
                _ = repository.restore(snapshot, among: repository.allTasks())
            }
        }
        withAnimation(reduceMotion ? nil : FocusTheme.Motion.standard) {
            toast = nextToast
        }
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
    let completedTodayCount: Int?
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
    @Binding var draggingCardSize: CGSize?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isAddingTask = false
    @State private var dropIndicatorState = KanbanDropIndicatorState()
    @State private var isAddTaskHovered = false
    @State private var taskCardSizes: [UUID: CGSize] = [:]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            columnHeader

            GeometryReader { stackProxy in
                ScrollView(.vertical) {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        if tasks.isEmpty {
                            if showsDropPlaceholder(at: 0) {
                                dropPlaceholder(at: 0)
                            }
                            if stage != nil {
                                addTaskControl
                                    .padding(.top, showsDropPlaceholder(at: 0) ? 8 : 0)
                            }
                            emptyState
                                .padding(
                                    .top,
                                    stage != nil || showsDropPlaceholder(at: 0) ? 8 : 0
                                )
                                .frame(
                                    minHeight: max(144, stackProxy.size.height - (stage == nil ? 20 : 64))
                                )
                        } else {
                            taskCards
                            if stage != nil {
                                addTaskControl
                                    .padding(.top, hasVisibleStackItem ? 8 : 0)
                            }
                        }
                    }
                    .padding(10)
                }
                .scrollIndicators(.hidden)
                .frame(maxHeight: .infinity)
            }
            .frame(maxHeight: .infinity)

            if let onStartFocus {
                focusFooter(action: onStartFocus)
            }
        }
        .frame(width: width)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(
            FocusTheme.sidebarBackground,
            in: RoundedRectangle(cornerRadius: FocusTheme.Radius.region, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: FocusTheme.Radius.region, style: .continuous)
                .stroke(columnBorder, lineWidth: isToday ? 1.5 : 1)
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
            let isDraggingTask = task.id == draggingTaskID

            if showsDropPlaceholder(at: index) {
                dropPlaceholder(at: index)
                    .padding(.top, placeholderTopPadding(at: index))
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
                dragPreview: AnyView(dragPreview(for: task, width: width)),
                onDragStarted: { beginDragging(task.id) },
                onDragEnded: resetDropState
            )
            .background {
                GeometryReader { cardProxy in
                    Color.clear
                        .onAppear {
                            cacheCardSize(cardProxy.size, for: task.id)
                        }
                        .onChange(of: cardProxy.size) { _, size in
                            cacheCardSize(size, for: task.id)
                        }
                }
            }
            .frame(height: isDraggingTask ? 0 : nil)
            .clipped()
            .opacity(isDraggingTask ? 0 : 1)
            .allowsHitTesting(!isDraggingTask)
            .accessibilityHidden(isDraggingTask)
            .padding(.top, cardTopPadding(at: index))
            .dropDestination(for: String.self) { items, _ in
                handleDrop(items, at: index)
            } isTargeted: { targeted in
                setInsertionTarget(targeted, index: index)
            }

            if index == tasks.count - 1, showsDropPlaceholder(at: tasks.count) {
                dropPlaceholder(at: tasks.count)
                    .padding(.top, placeholderTopPadding(at: tasks.count))
            }
        }
    }

    private func cardTopPadding(at index: Int) -> CGFloat {
        guard tasks[index].id != draggingTaskID else { return 0 }
        if showsDropPlaceholder(at: index) {
            return 8
        }
        let hasVisibleCardBefore = tasks[..<index].contains { $0.id != draggingTaskID }
        return hasVisibleCardBefore ? 8 : 0
    }

    private func placeholderTopPadding(at index: Int) -> CGFloat {
        let hasVisibleCardBefore = tasks[..<index].contains { $0.id != draggingTaskID }
        return hasVisibleCardBefore ? 8 : 0
    }

    private var hasVisibleStackItem: Bool {
        tasks.contains { $0.id != draggingTaskID }
            || dropIndicatorState.insertionIndex != nil
    }

    private func showsDropPlaceholder(at index: Int) -> Bool {
        draggingTaskID != nil
            && draggingCardSize != nil
            && dropIndicatorState.insertionIndex == index
    }

    private func beginDragging(_ taskID: UUID) {
        withAnimation(reduceMotion ? nil : FocusTheme.Motion.quick) {
            draggingCardSize = taskCardSizes[taskID]
                ?? CGSize(width: width - 20, height: 64)
            draggingTaskID = taskID
        }
    }

    private func cacheCardSize(_ size: CGSize, for taskID: UUID) {
        guard size.width > 0, size.height > 0, taskCardSizes[taskID] != size else { return }
        taskCardSizes[taskID] = size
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
            dragPreview: nil,
            onDragStarted: nil,
            onDragEnded: nil
        )
        .frame(width: width - 20)
        .scaleEffect(0.98)
        .shadow(color: .black.opacity(0.22), radius: 10, y: 5)
    }

    private func dropPlaceholder(at index: Int) -> some View {
        RoundedRectangle(cornerRadius: FocusTheme.Radius.card, style: .continuous)
            .stroke(FocusTheme.primaryText, lineWidth: 1.5)
            .frame(
                width: draggingCardSize?.width,
                height: draggingCardSize?.height ?? 64
            )
            .transition(.opacity.combined(with: .scale(scale: 0.985)))
            .dropDestination(for: String.self) { items, _ in
                handleDrop(items, at: index)
            } isTargeted: { targeted in
                setInsertionTarget(targeted, index: index)
            }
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
                    .foregroundStyle(isAddTaskHovered ? FocusTheme.primaryText : FocusTheme.secondaryText)
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(minHeight: 32)
                    .background(
                        isAddTaskHovered ? FocusTheme.hoverBackground : Color.clear,
                        in: RoundedRectangle(cornerRadius: FocusTheme.Radius.control, style: .continuous)
                    )
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .onHover { isAddTaskHovered = $0 }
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
            clearDropIndicators()
            return
        }

        withAnimation(reduceMotion ? nil : FocusTheme.Motion.quick) {
            dropIndicatorState.setCardTarget(targeted, index: index, taskCount: tasks.count)
        }
    }

    private func setColumnDropTarget(_ targeted: Bool) {
        guard draggingTaskID != nil else {
            clearDropIndicators()
            return
        }

        withAnimation(reduceMotion ? nil : FocusTheme.Motion.quick) {
            dropIndicatorState.setColumnTarget(targeted, taskCount: tasks.count)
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
        .frame(maxWidth: .infinity, alignment: .center)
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
        case .thisWeek: "Plan work for this week"
        case .today: "Move or add work here to focus"
        case nil: "Completed tasks appear here"
        }
    }

    private func focusFooter(action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(summaryText)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(FocusTheme.secondaryText)
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .center)

            Button(action: action) {
                Label("Start Focus", systemImage: "play.fill")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(FocusActionButtonStyle(prominent: true, accent: FocusTheme.signalAccent))
            .disabled(tasks.isEmpty || isAddingTask)
            .keyboardShortcut(.return, modifiers: [.command])
            .accessibilityHint(
                isAddingTask
                    ? "Unavailable while adding a task. Command-Return submits the new task."
                    : tasks.isEmpty
                        ? "Unavailable because Today has no tasks"
                        : "Starts a focus session with all tasks in Today"
            )

            if tasks.isEmpty || isAddingTask {
                Text(
                    isAddingTask
                        ? "Finish or cancel task entry to start focus."
                        : "Move or add tasks to Today to begin a focus session."
                )
                    .font(.system(size: 11))
                    .foregroundStyle(FocusTheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .padding(.bottom, 10)
    }

    private var columnHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                if isToday {
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(FocusTheme.signalAccent)
                        .frame(width: 3, height: 16)
                        .accessibilityHidden(true)
                }
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(isToday ? FocusTheme.signalAccent : FocusTheme.primaryText)
            }

            Text(summaryText)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(FocusTheme.secondaryText)
                .monospacedDigit()
        }
        .padding(.horizontal, 14)
        .padding(.top, 13)
        .padding(.bottom, 10)
        .frame(maxWidth: .infinity, minHeight: 62, alignment: .leading)
    }

    private var summaryText: String {
        let taskLabel = summary.count == 1 ? "task" : "tasks"
        guard title != "Done" else {
            return "\(summary.count) completed · \(completedTodayCount ?? 0) today"
        }
        return "\(summary.count) \(taskLabel) · \(FocusDurationFormatter.string(forMinutes: summary.estimatedDurationMinutes))"
    }

    private var columnBorder: Color {
        return isToday ? FocusTheme.signalAccent.opacity(0.78) : FocusTheme.border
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
        clearDropIndicators()
        draggingTaskID = nil
        draggingCardSize = nil
    }

    private func clearDropIndicators() {
        dropIndicatorState.clear()
    }

}

struct KanbanDragSource<Preview: View>: NSViewRepresentable {
    let taskID: UUID
    let preview: Preview
    let onPressed: () -> Void
    let onReleased: () -> Void
    let onDoubleClick: () -> Void
    let onStarted: () -> Void
    let onEnded: () -> Void

    func makeNSView(context: Context) -> DragSourceView {
        DragSourceView(
            taskID: taskID,
            previewImage: renderedPreview,
            onPressed: onPressed,
            onReleased: onReleased,
            onDoubleClick: onDoubleClick,
            onStarted: onStarted,
            onEnded: onEnded
        )
    }

    func updateNSView(_ nsView: DragSourceView, context: Context) {
        nsView.taskID = taskID
        nsView.previewImage = renderedPreview
        nsView.onPressed = onPressed
        nsView.onReleased = onReleased
        nsView.onDoubleClick = onDoubleClick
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
    var onDoubleClick: () -> Void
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
        onDoubleClick: @escaping () -> Void,
        onStarted: @escaping () -> Void,
        onEnded: @escaping () -> Void
    ) {
        self.taskID = taskID
        self.previewImage = previewImage
        self.onPressed = onPressed
        self.onReleased = onReleased
        self.onDoubleClick = onDoubleClick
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
        if event.clickCount == 2 {
            onDoubleClick()
        }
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
