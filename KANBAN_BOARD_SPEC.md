# Kanban Board Specification

Status: Approved design direction  
Target: `Sources/FocusTasks/Features/MainTasks/KanbanBoardView.swift` and its supporting task-card, task-entry, theme, and main-toolbar components  
Mode: Operate  
Visual authority: `DESIGN.md`  
Product authority: `PRODUCT.md`

## 1. Job and outcome

The Kanban board is the planning surface for moving work through four stages:

1. Backlog
2. This Week
3. Today
4. Done

The primary outcome is a deliberate Today list that can be started immediately as a focus session. Today is the focus queue: pressing Start Focus starts every active task in Today, in the order shown. The user does not select a separate subset or build a second queue.

Success means the user can capture a task quickly, understand what is planned now, move work between stages with the pointer, and begin the entire Today list without ambiguity.

## 2. Binding product decisions

- All four columns have equal width at every supported window size.
- Today is visually distinguished without becoming wider or receiving a full tinted background.
- Task duration is required.
- New task entry defaults to 25 minutes.
- Start Focus starts all active Today tasks in visible board order.
- No task-selection or separate focus-queue builder is part of the board workflow.
- Current work prioritizes pointer interaction, visual clarity, and visual polish. New accessibility-specific and keyboard-only enhancements are outside this specification.
- Existing accessibility and keyboard behavior must not be intentionally removed when implementing this work.

## 3. Structural hierarchy

### Window toolbar

The toolbar is compact and subordinate to the board.

- Show `Focus Tasks` as the sole primary heading.
- Remove the persistent explanatory subtitle.
- Show the pending-task count and total estimate as plain secondary text, not inside a capsule.
- Keep Settings at the trailing edge with a visible, conventional settings icon.
- Use spacing or the board’s region boundaries instead of a full-width separator beneath the toolbar.

### Board

- Present Backlog, This Week, Today, and Done in one horizontal row.
- Every column receives the same computed width.
- Preserve a minimum usable column width of 220 points.
- When the window cannot fit four minimum-width columns, allow horizontal scrolling.
- Horizontal scroll indicators use automatic visibility; they must not remain visible when no scrolling is needed.
- Column headers align to the same top baseline.
- Task stacks may scroll independently only when their content exceeds the available height. Headers remain fixed and aligned.
- Vertical task-stack scroll indicators remain hidden at all times; scrolling continues through the mouse wheel, trackpad, and drag auto-scroll.
- Today’s Start Focus footer remains fixed at the bottom of the Today region while its task stack scrolls.

## 4. Column design

Every column uses the same opaque Command Region surface, geometry, padding, and internal structure.

### Default columns

- Use the solid region token from `DESIGN.md`.
- Use one quiet outline around the full region.
- Do not add an internal rule beneath the header.
- Use spacing and tonal nesting to distinguish the header from the task stack.

### Today emphasis

Today must stand out through its boundary and header, not through size or a large color field.

- Use a crisp Signal Lime outline around the full Today region.
- The outline may be slightly stronger than default borders but must not glow.
- Use Signal Lime for the Today title and one small header marker or rail.
- Do not apply a green or lime wash across the column background.
- Do not change Today’s width, corner radius, elevation, or overall padding.
- The Start Focus action provides the strongest lime surface inside Today.

The intended reading order is:

1. Today boundary
2. Today task list
3. Start Focus commitment
4. Other planning columns

### Column headers

- Use mixed-case titles: `Backlog`, `This Week`, `Today`, and `Done`.
- Use 14–16 point semibold type for column titles.
- Show task count and estimated duration beneath active-stage titles.
- Backlog, This Week, and Today use the format `4 tasks · 1h 40m`.
- Done uses `12 completed · 3 today` when completion timestamps are available.
- Supporting summaries use monospaced digits but remain visually secondary.

## 5. Task cards

Task cards must expose their primary pointer actions instead of relying on hidden context-menu knowledge.

### Resting layout

Each active card contains:

- A persistent completion control at the leading edge.
- A task title using at least 13 point medium text, with a two-line maximum.
- A compact duration row with a clock symbol and formatted estimate.
- No permanently visible toolbar of secondary actions.

The completion control must be recognizable as interactive at rest and must not rely on color alone to communicate completion.

### Hover state

Pointer hover reveals:

- A compact overflow button at the trailing edge.
- A restrained drag affordance, such as a grip or move cursor.
- A small opaque tonal lift.

Hover must not change card size or cause text reflow.

### Direct manipulation

- Clicking the completion control completes or restores the task.
- Double-clicking the card opens rename/edit.
- Dragging the card body moves or reorders the task.
- Interactive controls inside the card must not initiate a drag.
- Once dragging begins, remove the source card from the visible stack and close its space immediately; do not leave a stationary placeholder or ghost card behind.
- Drag preview may use a temporary shadow because it represents actual elevation.
- Insertion feedback uses only a Primary Ink card outline whose width, height, and corner geometry match the card currently being dragged.

### Overflow and context menu

The overflow button and secondary-click context menu expose the same grouped actions:

1. Edit
2. Mark Done or Restore
3. Move to… submenu
4. Move Up and Move Down
5. Delete, separated and destructive

Do not present movement destinations as additional top-level items. Disable or omit actions that are not currently valid.

### Completed cards

- Retain readable title and metadata contrast.
- Do not reduce opacity on the entire card.
- Use a completed control state, restrained strikethrough, and modest metadata de-emphasis.
- Preserve the previous stage so Restore returns the task predictably.

## 6. Task creation

Each active column retains an Add Task control. Done does not allow task creation.

### Closed state

- Show a quiet `Add Task` row with a plus symbol.
- The row spans the available card-stack width and is visibly clickable.
- In an empty column, place Add Task before the explanatory empty-state copy.

### Open state

- Task name is required.
- Duration is required.
- Duration is prefilled with `25`.
- Minutes is the default unit.
- The user may change the number or switch between minutes and hours.
- Valid duration remains 1 minute through 24 hours.
- Add remains disabled only while the current values are invalid.
- Validation appears beside the relevant entry area in plain language.
- Successful creation keeps the entry open, resets the task name, and restores the duration to 25 minutes for fast repeated capture.

The user must never be forced to type `25` merely to accept the default.

## 7. Focus-session commitment

Today owns one fixed footer.

### Non-empty Today

- Show a compact summary: `4 tasks · 1h 40m`.
- Show one prominent action labeled `Start Focus`.
- The accessible and visible meaning is identical: the action starts every active Today task in visible order.
- Do not show task-selection controls, checkboxes, “Choose tasks…”, or a queue-builder detour.
- Starting focus should transition directly into the existing focus-session experience.

### Empty Today

- Keep Start Focus disabled.
- Show `Move or add tasks to Today to begin a focus session.`
- The Today empty-state copy should reinforce the same action rather than saying only “Choose focus work.”

### While adding a task

- Keep Start Focus disabled to prevent partially entered work from being lost or misread.
- Present a visible, concise reason near the footer instead of limiting the explanation to an accessibility hint.

## 8. Feedback and recovery

Use a compact, non-modal toast at the bottom of the board for consequential task mutations.

- Delete: `Task deleted` with Undo.
- Complete: `Task completed` with Undo.
- Restore: `Task restored` with Undo.
- Cross-column move: `Moved to Today` or the relevant destination with Undo.
- Reordering within the same column does not need a toast because the result is directly visible.

Requirements:

- Toasts remain available for approximately five seconds.
- A new toast may replace the previous toast while preserving the latest undo operation.
- Undo restores the task’s previous stage, completion state, and board position.
- Routine task mutations must not use confirmation dialogs when undo is available.

## 9. Empty and summary states

- Backlog: `Capture unscheduled work`
- This Week: `Plan work for this week`
- Today: `Move or add work here to focus`
- Done: `Completed tasks appear here`

Empty states remain concise and vertically centered in the available stack area. They do not need decorative illustrations.

Done should provide closure through its summary (`12 completed · 3 today`) rather than celebration effects, badges, or dashboard metrics.

## 10. Visual system

The board follows `DESIGN.md` without exceptions:

- Signal Lime is the only routine accent.
- Remove routine blue and secondary green accents from the board.
- Use native semantic destructive/error color only for destructive actions and validation errors.
- Canvas, region, card, input, and hover surfaces are opaque tonal steps.
- No blur, translucent material, glow, gradient, or resting shadow.
- Region radius is greater than or equal to card radius; card radius is greater than or equal to control radius.
- Ordinary metrics are text, not pills.
- Borders describe meaningful containers; they do not become interior decoration.
- Repeated content is separated through spacing rather than divider lines.

## 11. Motion

- Hover and pressed feedback should feel immediate and restrained.
- Task insertion and column movement may use short ease-out transitions.
- Opening inline task entry may use a small fade and vertical offset.
- Toasts enter and leave without spring overshoot.
- No ambient animation, pulsing Today outline, glow, or celebratory particle effects.

## 12. Content ranges and edge cases

The implementation must remain coherent for:

- Zero tasks in every column.
- One task in a column.
- At least 100 tasks across the board.
- Task titles containing emoji, punctuation, and right-to-left text.
- Two-line titles and titles long enough to truncate.
- Estimates from 1 minute through 24 hours.
- Today durations large enough to exceed 24 total hours.
- Window width at the 720-point minimum and at large desktop sizes.
- Deleting, restoring, or moving the first and last item in a column.
- Starting focus immediately after reordering Today.

When Today changes during an active focus session, session behavior remains governed by the focus-session subsystem; this specification does not mutate an already-running queue.

## 13. Scope boundaries

### In scope

- Main board toolbar
- Four-column board layout
- Today visual emphasis
- Task-card presentation and pointer affordances
- Inline task creation defaults and validation
- Start Focus footer and all-Today behavior
- Mutation feedback and undo
- Board-specific theme/token cleanup
- Empty states and column summaries

### Out of scope

- New accessibility-specific features
- New keyboard-only features or shortcut documentation
- Focus-overlay redesign
- Settings redesign
- TickTick synchronization
- Accounts, collaboration, projects, labels, tags, priorities, or due dates
- Separate task-selection or focus-queue-building workflows
- Changes to an already-running focus session when Today is edited

## 14. Acceptance criteria

The specification is satisfied when:

1. All four columns remain equal width and Today is distinguished by a lime outline/header treatment without a tinted background.
2. New task entry opens with a valid 25-minute default while still requiring a duration.
3. Start Focus begins every active Today task in visible order without a selection step.
4. The Today footer visibly communicates task count and total duration.
5. Task completion, overflow actions, and drag behavior are discoverable with the pointer.
6. Delete, completion, restoration, and cross-column movement offer visible feedback and undo.
7. Completed cards remain readable without whole-card opacity reduction.
8. The board uses one routine accent and opaque tonal surfaces.
9. The toolbar no longer uses a metrics capsule or generic explanatory subtitle.
10. Horizontal scroll indicators appear only when needed.
11. Vertical task-stack scroll indicators never appear.
12. Existing accessibility and keyboard behavior is not intentionally removed.
13. Automated tests cover the 25-minute creation default, all-Today session ordering, and undo state restoration.
