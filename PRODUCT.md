# Product

<!-- impeccable:product-schema 1 -->

## Platform

macOS

## Users

Focus Tasks is built for a single primary user: its creator. It supports personal task planning and focused work on a Mac, especially when the user wants to choose a short queue of tasks and work through them one at a time.

## Product Purpose

Focus Tasks combines lightweight task management with a dedicated focus workflow. The user can keep a local task list, assemble an ordered focus session, and work through each selected task with its own countdown timer in a compact side panel.

Success means the app provides the core working experience of BlitzIt without a subscription paywall while remaining useful as a local-first personal tool.

## Positioning

Focus Tasks is a personal, native macOS alternative to BlitzIt that preserves its task-driven focus model without requiring a paid subscription. Its longer-term differentiator is bringing tasks from TickTick into that focused working experience instead of requiring the user to maintain an isolated task list.

## Operating Context

The user manages tasks in the main macOS window, selects and orders a smaller queue for a focus session, then works primarily from a compact side panel. Each queued task retains an independent timer, so switching tasks does not discard elapsed or remaining time.

The app is intended to fit alongside the user's other Mac work rather than become a full project-management system. TickTick is the planned upstream task source once integration work is implemented.

## Capabilities and Constraints

- The app is a native macOS application built with Swift, SwiftUI, AppKit, SwiftData, and Observation.
- Task data is local-first and remains usable without a network connection.
- Current task workflows include creation, editing, deletion, completion and restoration, filtering, focus selection, and ordered focus queues.
- Focus sessions use a compact AppKit side panel with per-task, timestamp-based countdown timers.
- A focus session supports starting, pausing, resuming, changing duration, switching the active task, completing tasks, and undoing in-session completion.
- Only one task timer runs at a time, and hiding the focus panel must not interrupt session state.
- TickTick task import and synchronization are planned capabilities, not current product claims.
- The product is for personal use; multi-user collaboration, teams, and administrative roles are outside its intended scope.
- Future work must preserve the native macOS, local-first, compact side-panel, and per-task-timer foundations.

## Brand Commitments

The product name is `Focus Tasks`.

BlitzIt is the binding behavioral reference: Focus Tasks should look and function like a polished, focused desktop task utility with a compact working surface. It must remain its own product and must not depend on BlitzIt assets or proprietary implementation details.

The product must not introduce a subscription paywall for its core experience.

## Evidence on Hand

- `DESIGN.md` records the existing native macOS visual and interaction specification.
- `Sources/FocusTasks/` contains the working Swift implementation.
- `Tests/FocusTasksTests/` contains automated coverage for core task, focus-session, timer, migration, formatting, and overlay behavior.
- No testimonials, customer claims, usage benchmarks, pricing claims, or third-party endorsements are available and future work must not fabricate them.

## Product Principles

1. Make starting and progressing through a focused task queue faster than managing the task system itself.
2. Preserve task and timer state reliably across switching, hiding the panel, sleep, and delayed UI updates.
3. Keep the product lightweight, local-first, and fully useful without an account or network connection.
4. Maintain a compact, native macOS experience centered on the task currently being done.
5. Extend the workflow through TickTick interoperability without making synchronization part of the timer-critical path.
