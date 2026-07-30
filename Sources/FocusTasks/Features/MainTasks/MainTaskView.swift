import SwiftData
import SwiftUI

struct MainTaskView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    @Environment(FocusSessionManager.self) private var focusSession
    @Query(sort: \TaskRecord.sortOrder) private var tasks: [TaskRecord]

    @State private var newTaskTitle = ""
    @FocusState private var isAddTaskFocused: Bool
    @AppStorage("defaultFocusDurationMinutes") private var defaultFocusDurationMinutes = 25

    private var visibleTasks: [TaskRecord] {
        tasks.filter { task in
            switch appState.filter {
            case .all: true
            case .active: !task.isCompleted
            case .completed: task.isCompleted
            }
        }
    }

    private var activeTasks: [TaskRecord] { visibleTasks.filter { !$0.isCompleted } }
    private var completedTasks: [TaskRecord] { visibleTasks.filter(\.isCompleted) }
    private var queuedTasks: [TaskRecord] {
        appState.focusQueueTaskIDs.compactMap { id in
            tasks.first { $0.id == id && !$0.isCompleted }
        }
    }
    private var builderDuration: TimeInterval {
        TimeInterval(queuedTasks.reduce(0) { $0 + max(0, $1.estimatedDurationMinutes) } * 60)
    }

    var body: some View {
        let repository = TaskRepository(modelContext: modelContext)

        VStack(spacing: 0) {
            boardToolbar(repository: repository)
            Rectangle().fill(FocusTheme.border).frame(height: 1)
            KanbanBoardView(tasks: tasks, repository: repository, onStartFocus: startFocus)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(FocusTheme.appBackground)
        .preferredColorScheme(.dark)
    }

    private func boardToolbar(repository: TaskRepository) -> some View {
        let summary = repository.pendingSummary(from: tasks)

        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Focus Tasks")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundStyle(FocusTheme.primaryText)
                    .lineLimit(1)
                Text("Organize your work, then focus on today's tasks.")
                    .font(.system(size: 11))
                    .foregroundStyle(FocusTheme.secondaryText)
                    .lineLimit(1)
            }
            Spacer()
            Text("\(summary.count) pending  ·  estimated \(FocusDurationFormatter.string(forMinutes: summary.estimatedDurationMinutes))")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(FocusTheme.primaryText)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 9)
                .frame(minHeight: FocusTheme.minimumInteractiveTarget)
                .background(FocusTheme.raisedBackground, in: Capsule())
                .overlay(Capsule().stroke(FocusTheme.border, lineWidth: 1))
            SettingsLink {
                ToolbarSettingsLabel()
            }
            .buttonStyle(.plain)
            .focusable()
            .help("Open settings")
        }
        .padding(.horizontal, 18)
        .padding(.top, 24)
        .padding(.bottom, 12)
    }

    private func boardFocusBar(repository: TaskRepository) -> some View {
        let selected = repository.orderedFocusTasks(selectedIDs: appState.focusQueueTaskIDs, from: tasks)
        let selectedMinutes = selected.reduce(0) { $0 + max(0, $1.estimatedDurationMinutes) }

        return HStack(spacing: 12) {
            HStack(spacing: 7) {
                Circle()
                    .fill(Color.white.opacity(0.25))
                    .frame(width: 6, height: 6)
                Text("Local only")
            }
            .foregroundStyle(FocusTheme.tertiaryText)

            Spacer()
            Text("\(selected.count) \(selected.count == 1 ? "task" : "tasks") selected - estimated \(FocusDurationFormatter.string(forMinutes: selectedMinutes))")
                .foregroundStyle(selected.isEmpty ? FocusTheme.tertiaryText : FocusTheme.secondaryText)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer()

            Button("Clear", action: appState.clearSelection)
                .buttonStyle(.plain)
                .foregroundStyle(FocusTheme.secondaryText)
                .disabled(selected.isEmpty)
            Button("Start Focus", action: startFocus)
                .buttonStyle(.borderedProminent)
                .tint(FocusTheme.accent)
                .disabled(selected.isEmpty)
                .keyboardShortcut(.return, modifiers: [.command])
        }
        .font(.system(size: 11, weight: .medium))
        .padding(.horizontal, 18)
        .frame(height: 52)
        .overlay(alignment: .top) { Rectangle().fill(FocusTheme.border).frame(height: 1) }
    }

    private var sidebar: some View {
        @Bindable var appState = appState

        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(FocusTheme.accent)
                    Image(systemName: "checkmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                }
                .frame(width: 25, height: 25)

                Text("Focus Tasks")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(FocusTheme.primaryText)
            }
            .padding(.top, 39)
            .padding(.horizontal, 16)
            .padding(.bottom, 20)

            SidebarFilterRow(
                title: "Inbox",
                symbol: "tray",
                count: tasks.count,
                isSelected: appState.filter == .all
            ) { appState.filter = .all }

            SidebarFilterRow(
                title: "Active",
                symbol: "circle.dashed",
                count: tasks.filter { !$0.isCompleted }.count,
                isSelected: appState.filter == .active
            ) { appState.filter = .active }

            SidebarFilterRow(
                title: "Completed",
                symbol: "checkmark.circle",
                count: tasks.filter(\.isCompleted).count,
                isSelected: appState.filter == .completed
            ) { appState.filter = .completed }

            Rectangle()
                .fill(FocusTheme.border)
                .frame(height: 1)
                .padding(.horizontal, 16)
                .padding(.vertical, 18)

            Text("FOCUS")
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.7)
                .foregroundStyle(FocusTheme.tertiaryText)
                .padding(.horizontal, 18)
                .padding(.bottom, 8)

            Button {
                appState.isSelectionMode = true
            } label: {
                Label("Build a session", systemImage: "scope")
                    .font(.system(size: 13))
                    .foregroundStyle(FocusTheme.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 18)
                    .frame(height: 34)
            }
            .buttonStyle(.plain)

            Spacer()

            HStack(spacing: 7) {
                Circle()
                    .fill(Color.white.opacity(0.25))
                    .frame(width: 6, height: 6)
                Text("Local tasks")
                    .font(.system(size: 11))
                    .foregroundStyle(FocusTheme.tertiaryText)
                Spacer()
                SettingsLink {
                    ToolbarSettingsLabel()
                }
                .buttonStyle(.plain)
                .focusable()
                .help("Open settings")
            }
            .padding(16)
        }
        .background(FocusTheme.sidebarBackground)
    }

    private var listToolbar: some View {
        HStack(spacing: 10) {
            Text(appState.filter == .all ? "Inbox" : appState.filter.rawValue)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(FocusTheme.primaryText)
            Text("\(visibleTasks.count)")
                .font(.system(size: 12))
                .foregroundStyle(FocusTheme.tertiaryText)
            Spacer()

            Button {
                appState.isSelectionMode = true
            } label: {
                Image(systemName: "checklist")
                    .frame(width: 26, height: 26)
            }
            .buttonStyle(.plain)
            .foregroundStyle(FocusTheme.secondaryText)
            .help("Select tasks for focus")

            Menu {
                Button("Show all") { appState.filter = .all }
                Button("Show active") { appState.filter = .active }
                Button("Show completed") { appState.filter = .completed }
            } label: {
                Image(systemName: "ellipsis")
                    .frame(width: 26, height: 26)
                    .foregroundStyle(FocusTheme.secondaryText)
            }
            .menuStyle(.borderlessButton)
            .frame(width: 28)
        }
        .padding(.leading, 20)
        .padding(.trailing, 14)
        .padding(.top, 27)
        .frame(height: 71)
    }

    private func addTaskRow(repository: TaskRepository) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "plus")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(FocusTheme.accent)
            TextField("Add a task to \"\(appState.filter == .all ? "Inbox" : appState.filter.rawValue)\"", text: $newTaskTitle)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .focused($isAddTaskFocused)
                .onSubmit { createTask(using: repository) }
            if !newTaskTitle.isEmpty {
                Text("RETURN")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(FocusTheme.tertiaryText)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 38)
        .background(FocusTheme.raisedBackground, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
    }

    @ViewBuilder
    private func taskList(repository: TaskRepository) -> some View {
        if visibleTasks.isEmpty {
            VStack(spacing: 10) {
                Spacer()
                Image(systemName: appState.filter == .completed ? "checkmark.circle" : "tray")
                    .font(.system(size: 27, weight: .light))
                    .foregroundStyle(FocusTheme.tertiaryText)
                Text(appState.filter == .completed ? "No completed tasks" : "No tasks here")
                    .font(.system(size: 13))
                    .foregroundStyle(FocusTheme.secondaryText)
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    if !activeTasks.isEmpty {
                        sectionHeader("Tasks", count: activeTasks.count)
                        taskRows(activeTasks, repository: repository)
                    }
                    if !completedTasks.isEmpty {
                        sectionHeader("Completed", count: completedTasks.count)
                            .padding(.top, activeTasks.isEmpty ? 0 : 12)
                        taskRows(completedTasks, repository: repository)
                    }
                }
            }
        }
    }

    private func sectionHeader(_ title: String, count: Int) -> some View {
        HStack(spacing: 7) {
            Image(systemName: "chevron.down")
                .font(.system(size: 8, weight: .semibold))
            Text(title)
                .font(.system(size: 12, weight: .semibold))
            Text("\(count)")
                .font(.system(size: 11))
                .foregroundStyle(FocusTheme.tertiaryText)
            Spacer()
        }
        .foregroundStyle(FocusTheme.secondaryText)
        .padding(.horizontal, 18)
        .frame(height: 30)
    }

    @ViewBuilder
    private func taskRows(_ rows: [TaskRecord], repository: TaskRepository) -> some View {
        ForEach(rows) { task in
            TaskRow(
                task: task,
                isSelectionMode: appState.isSelectionMode,
                isSelected: appState.isQueued(task.id),
                onToggleSelection: {
                    appState.toggleSelection(for: task.id, isCompleted: task.isCompleted)
                },
                onToggleCompletion: {
                    repository.toggleCompletion(for: task, among: tasks)
                    if task.isCompleted { appState.removeSelection(for: task.id) }
                },
                onRename: { repository.rename(task, title: $0) },
                onDelete: {
                    appState.removeSelection(for: task.id)
                    repository.delete(task)
                }
            )
        }
    }

    private var focusFooter: some View {
        HStack(spacing: 12) {
            Text("Select tasks to begin a focus session")
                .font(.system(size: 12))
                .foregroundStyle(FocusTheme.tertiaryText)
            Spacer()
            Button("Select Tasks") {
                appState.isSelectionMode = true
            }
            .buttonStyle(.plain)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(FocusTheme.secondaryText)
        }
        .padding(.horizontal, 18)
        .frame(height: 52)
        .overlay(alignment: .top) { Rectangle().fill(FocusTheme.border).frame(height: 1) }
    }

    private func focusSessionBuilder(repository: TaskRepository) -> some View {
        VStack(spacing: 0) {
            builderHeader
            Rectangle().fill(FocusTheme.border).frame(height: 1)

            GeometryReader { proxy in
                if proxy.size.width >= 700 {
                    HStack(spacing: 14) {
                        builderTaskList(repository: repository)
                            .frame(minWidth: 0, maxWidth: .infinity)
                        queuePanel
                            .frame(width: max(300, proxy.size.width * 0.42))
                    }
                    .padding(14)
                } else {
                    VStack(spacing: 10) {
                        builderTaskList(repository: repository)
                            .frame(maxHeight: .infinity)
                        queuePanel
                            .frame(maxHeight: .infinity)
                    }
                    .padding(10)
                }
            }
        }
        .onAppear(perform: reconcileQueue)
        .onChange(of: tasks.filter { !$0.isCompleted }.map(\.id)) { _, _ in reconcileQueue() }
    }

    private var builderHeader: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Build Focus Session")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(FocusTheme.primaryText)
                Text("Choose and arrange the tasks for this session")
                    .font(.system(size: 12))
                    .foregroundStyle(FocusTheme.secondaryText)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Text(builderSummary)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(FocusTheme.focusAccent)
                .monospacedDigit()
            Button { appState.leaveSelectionMode() } label: {
                Image(systemName: "xmark")
                    .frame(width: 28, height: 28)
            }
            .buttonStyle(.plain)
            .foregroundStyle(FocusTheme.secondaryText)
            .help("Cancel focus session")
            .accessibilityLabel("Cancel building focus session")
        }
        .padding(.horizontal, 18)
        .padding(.top, 22)
        .padding(.bottom, 13)
    }

    private func builderTaskList(repository: TaskRepository) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text("AVAILABLE TASKS")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(0.8)
                Spacer()
                Text("\(tasks.filter { !$0.isCompleted }.count) active")
                    .font(.system(size: 10))
            }
            .foregroundStyle(FocusTheme.secondaryText)
            .padding(.horizontal, 8)
            .frame(height: 32)

            if tasks.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "tray")
                    Text("No tasks available")
                }
                .foregroundStyle(FocusTheme.tertiaryText)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        let available = tasks.filter { !$0.isCompleted }
                        let done = tasks.filter(\.isCompleted)
                        if !available.isEmpty {
                            sectionHeader("Available Tasks", count: available.count)
                            taskRows(available, repository: repository)
                        }
                        if !done.isEmpty {
                            sectionHeader("Completed", count: done.count)
                                .padding(.top, available.isEmpty ? 0 : 10)
                            taskRows(done, repository: repository)
                                .opacity(0.62)
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
    }

    private var queuePanel: some View {
        FocusSessionQueue(
            tasks: queuedTasks,
            estimatedDuration: builderDuration,
            onRemove: appState.removeSelection,
            onMove: appState.moveFocusQueueTask,
            onDrop: appState.moveFocusQueueTask,
            onStart: startFocus
        )
    }

    private var builderSummary: String {
        let count = queuedTasks.count
        let minutes = max(0, Int(builderDuration / 60))
        let duration = FocusDurationFormatter.string(forMinutes: minutes)
        return "\(count) \(count == 1 ? "task" : "tasks") - ~\(duration)"
    }

    private func reconcileQueue() {
        appState.reconcileFocusQueue(with: Set(tasks.lazy.filter { !$0.isCompleted }.map(\.id)))
    }

    private func startFocus() {
        let repository = TaskRepository(modelContext: modelContext)
        let todayTasks = repository.activeTasks(in: .today, from: tasks)
        guard !todayTasks.isEmpty else { return }
        let defaultDuration = TimeInterval(defaultFocusDurationMinutes * 60)
        focusSession.begin(with: todayTasks.map(\.id), defaultDuration: defaultDuration)
        for task in todayTasks {
            let estimate = TimeInterval(task.estimatedDurationMinutes * 60)
            focusSession.setDuration(estimate > 0 ? estimate : defaultDuration, for: task.id)
        }
    }

    private func createTask(using repository: TaskRepository) {
        repository.create(title: newTaskTitle, after: tasks)
        newTaskTitle = ""
        isAddTaskFocused = true
    }
}

private struct SidebarFilterRow: View {
    let title: String
    let symbol: String
    let count: Int
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .medium))
                    .frame(width: 18)
                Text(title)
                    .font(.system(size: 13, weight: isSelected ? .medium : .regular))
                Spacer()
                Text("\(count)")
                    .font(.system(size: 11))
                    .foregroundStyle(FocusTheme.tertiaryText)
            }
            .foregroundStyle(isSelected ? FocusTheme.primaryText : FocusTheme.secondaryText)
            .padding(.horizontal, 11)
            .frame(height: 34)
            .background(
                isSelected ? Color.white.opacity(0.075) : .clear,
                in: RoundedRectangle(cornerRadius: 7, style: .continuous)
            )
            .padding(.horizontal, 8)
        }
        .buttonStyle(.plain)
    }
}

private struct ToolbarSettingsLabel: View {
    @Environment(\.isFocused) private var isFocused
    @State private var isHovered = false

    var body: some View {
        Image(systemName: "gearshape")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(FocusTheme.primaryText)
            .frame(width: FocusTheme.minimumInteractiveTarget, height: FocusTheme.minimumInteractiveTarget)
            .background(
                isHovered ? FocusTheme.hoverBackground : .clear,
                in: RoundedRectangle(cornerRadius: 7, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .stroke(isFocused ? FocusTheme.focusAccent : FocusTheme.border, lineWidth: isFocused ? 1.5 : 1)
            }
            .onHover { isHovered = $0 }
    }
}
