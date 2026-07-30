# Focus Tasks

Focus Tasks is a local-first macOS task manager built around a focused working
queue. Plan work on a Kanban board, order the tasks in Today, and start that
complete list as a focus session with an independent timer for each task.

The app is native SwiftUI and AppKit. It does not require an account, network
connection, API key, or Codex subscription at runtime.

## Features

- Create, edit, complete, restore, filter, and delete tasks
- Organize tasks across a Kanban board
- Use the ordered Today column as the focused task queue
- Run independent, timestamp-based timers for queued tasks
- Pause, resume, switch tasks, and change task duration
- Keep focus-session state while the compact side panel is hidden
- Store task data locally with SwiftData

## Requirements

- macOS 14 or later
- Swift 6 toolchain
- Xcode 16 or later for development in Xcode

## Build and run

From the repository root:

```sh
swift run FocusTasks
```

To build without launching the app:

```sh
swift build
```

## Test

```sh
swift test
```

## Project structure

- `Sources/FocusTasks/` — application source
- `Tests/FocusTasksTests/` — automated tests
- `PRODUCT.md` — product goals and constraints
- `DESIGN.md` — visual and interaction design system
- `KANBAN_BOARD_SPEC.md` — approved Kanban behavior and implementation requirements

## Privacy and credentials

Focus Tasks currently operates entirely on-device. It contains no Codex or
OpenAI integration and requires no credentials to build or run. Do not commit
local environment files, API keys, signing certificates, provisioning profiles,
or user-specific Xcode data; the repository's `.gitignore` excludes common
forms of each.

## Status

Focus Tasks is under active development. TickTick interoperability is planned
but is not currently implemented.

## License

No open-source license has been selected. Public visibility does not by itself
grant permission to copy, modify, or redistribute the source.
