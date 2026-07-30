---
target: kanban board view
total_score: 22
max_score: 40
na_heuristics: 
p0_count: 0
p1_count: 3
timestamp: 2026-07-30T16-27-45Z
slug: ocustasks-features-maintasks-kanbanboardview-swift
---
Method: dual-agent (A: /root/assessment_a · B: /root/assessment_b)

## Design Health Score

| # | Heuristic | Score | Key Issue |
|---|-----------|-------|-----------|
| 1 | Visibility of System Status | 3/4 | Counts and drag/focus states exist, but sighted users receive no move/complete/delete confirmation. |
| 2 | Match System / Real World | 3/4 | The stage model is natural; “Start Focus” hides that it starts every Today task. |
| 3 | User Control and Freedom | 2/4 | Cancel/restore paths exist, but delete has no undo and the board cannot visibly curate a session. |
| 4 | Consistency and Standards | 2/4 | Native interactions are solid, but implementation violates the documented one-accent, opaque-surface system. |
| 5 | Error Prevention | 2/4 | Inline validation is strong; immediate deletion and drag-anywhere lack recovery/safeguards. |
| 6 | Recognition Rather Than Recall | 1/4 | Completion, edit, movement, reordering, and deletion are hidden behind context menus or invisible shortcuts. |
| 7 | Flexibility and Efficiency | 3/4 | Keyboard and drag accelerators are good; mandatory duration and a crowded context menu add friction. |
| 8 | Aesthetic and Minimalist Design | 2/4 | Calm and compact, but generic equal-weight columns, dividers, pills, and multiple accents dilute hierarchy. |
| 9 | Error Recovery | 2/4 | Validation recovery is specific; task mutations lack undo or visible recovery. |
| 10 | Help and Documentation | 2/4 | Empty states help, but the core interaction vocabulary is undocumented in the visible UI. |
| **Total** | | **22/40** | **Acceptable — significant improvements needed** |

## Design Specificity Verdict

**LLM assessment:** Low-to-moderate specificity. Backlog → This Week → Today → Done is product-specific, and Today → Focus gives the board a useful purpose. Visually, it is a competent generic dark Kanban rather than “Quiet Mission Control.” The implementation contradicts the authored system: blue plus green routine accents instead of one Signal Lime, opacity-built layers instead of opaque tonal steps, full-width dividers despite the container rule, a large Today tint, undersized typography, and hidden task actions. It is calm, but not distinctly Focus Tasks.

**Deterministic scan:** The detector returned exit 0 and `[]`: zero findings, zero rule names, zero locations. This does not validate the design. The detector’s markup rules have little coverage over a native SwiftUI view, so the clean result is a coverage limitation rather than evidence of quality. The design review caught system drift the detector could not express in `FocusTheme.swift:4-16`, `KanbanBoardView.swift:236-278`, and `KanbanTaskCard.swift:28-175`.

**Visual overlays:** None. This is native SwiftUI/AppKit with no DOM or injectable browser surface. The app built and launched, but Computer Use could not attach to the unbundled SwiftPM executable, so there is no reliable user-visible overlay or screenshot. All visual claims are explicitly source-backed, not invented rendered observations.

## Overall Impression

This is a surprisingly capable interaction engine trapped inside a timid, category-interchangeable shell. Drag/drop, keyboard movement, reduced-motion handling, VoiceOver announcements, validation, and focus initiation show care. Yet the board visually communicates almost none of that care. The single biggest opportunity is to make Today and the next focus commitment the composition’s organizing idea, then expose essential task actions without turning every card into a toolbar.

## What’s Working

- The planning funnel is exceptionally legible. Four stages map cleanly from capture to commitment to completion, and Today alone owns session start.
- Native interaction coverage is unusually thorough: drag preview, insertion markers, cross-column drop, arrow-key movement, context actions, reduced-motion support, and accessibility announcements are implemented.
- Empty and invalid states are concise and useful. Inline creation returns focus to the offending field and explains the valid duration range.

## Priority Issues

### [P1] Essential card actions are effectively undiscoverable

**Why it matters:** A card visibly exposes only title and duration. Completion, edit, move, reorder, and delete live in a context menu; drag-anywhere and arrow semantics are invisible. The board asks users to recall behaviors it never teaches, giving Recognition Rather Than Recall the weakest score.

**Fix:** Add a persistent leading completion control and a compact trailing overflow action on hover and keyboard focus. Add a subtle drag affordance/cursor. Let Return or double-click edit. Keep gesture and keyboard accelerators as shortcuts, not as the only access path.

**Suggested command:** `$impeccable clarify`

### [P1] “Start Focus” conceals a surprisingly large commitment

**Why it matters:** The button starts every Today task, but only an accessibility hint explains that. This conflicts with the product promise of a short curated queue and can convert an energizing commitment into anxiety.

**Fix:** Show “4 tasks · 1h 35m” beside the action, label it “Focus 4 Today Tasks,” and add a secondary “Choose tasks…” path into the existing session builder. Preserve one-click start for users who want it.

**Suggested command:** `$impeccable shape`

### [P1] Destructive and state-changing actions lack recovery

**Why it matters:** Delete is immediate; movement and completion have no sighted confirmation. Users can lose work or doubt whether a mutation happened.

**Fix:** Add a compact toast for deleted, moved, and completed tasks with Undo. Mirror the same message through accessibility announcements. Prefer reliable undo to repetitive confirmation dialogs.

**Suggested command:** `$impeccable harden`

### [P2] The implementation violates its own visual north star

**Why it matters:** Blue, green, and amber signals compete; translucent region layers and a full Today wash contradict the opaque, one-signal system; interior dividers and the metrics pill add generic dashboard chrome. The result looks assembled, not authored.

**Fix:** Collapse routine blue/green usage into the semantic Signal Lime token; use solid canvas/region/card values; remove header/footer rules; mark Today with a small lime rail, header detail, or selected border rather than a full-column tint. Reserve semantic error color for actual errors.

**Suggested command:** `$impeccable colorize`

### [P2] Typography and completed-state contrast are too quiet

**Why it matters:** 11-point uppercase headings, 12-point task titles, and stacked opacity reductions flatten hierarchy and risk illegibility. Completed metadata can be faded multiple times.

**Fix:** Use 13-point task titles and 14–16-point mixed-case column titles; reserve uppercase 10–11 point type for eyebrow labels. Never fade the entire completed card; retain readable text and communicate completion with icon, strikethrough, and a modest metadata shift. Verify Increase Contrast.

**Suggested command:** `$impeccable typeset`

## Cognitive Load

The board has moderate cognitive load, with three checklist failures:

- **Visual hierarchy fails:** four equal full-height regions and repetitive Add Task controls make Today insufficiently dominant.
- **Minimal choices fails:** a card context menu exposes six top-level actions plus up to three move destinations, mixing semantic actions, spatial ordering, and destruction.
- **Working memory fails:** users must remember that cards drag anywhere, right-click reveals essential actions, arrows move/reorder, Right from Today completes, and Start Focus means every Today task.

Chunking, grouping, single-focus capture, one-thing-at-a-time inline entry, and progressive disclosure are generally sound. The hidden interaction model, not sheer visible density, creates most of the extraneous load. Mandatory estimation also forces a premature planning decision during Backlog capture.

## Emotional Journey

- **Arrival:** controlled but administratively flat; equal columns and undersized type do not establish a confident priority.
- **Capture:** “Capture unscheduled work” is reassuring, but mandatory duration turns a quick thought into an estimation chore.
- **Planning peak:** drag feedback and insertion markers should feel tactile, but there is no visible invitation to discover them.
- **Commitment:** Start Focus should be the emotional peak; ambiguous all-task scope makes it risky instead.
- **Ending:** Done dims and stores tasks without an undo, closure moment, progress cue, or feeling of accomplishment.

## Persona Red Flags

**Alex (Impatient Power User):** Alex finds strong arrow-key and Command-Return accelerators only by accident. Right Arrow from Today completes work, a consequential semantic transition attached to a spatial navigation key. Mandatory duration slows capture, while no visible bulk/session curation path undermines the promised power workflow.

**Jordan (Confused First-Timer):** Jordan sees task titles and durations but no completion control, drag cue, or overflow button. “Start Focus” is interpreted literally, with no indication that every Today task will start. After move, completion, or deletion, there is no visible confirmation or undo, so Jordan cannot build confidence.

**Sam (Accessibility-Dependent User):** Sam benefits from named movement actions, focus outlines, announcements, reduced-motion support, and labeled controls. Low-vision use is weaker: fixed 9–12 point type and compounded opacity reductions threaten readability. Invalid move actions may still be announced and card containment plus a custom label may duplicate narration; both require VoiceOver verification.

## Minor Observations

- Forced horizontal scroll indicators add chrome even when all columns fit; automatic visibility would be calmer.
- Independent vertical scrolling inside every column makes cross-column position harder to compare with long lists.
- The toolbar metrics capsule violates the documented “No Accidental Pills” rule.
- Toolbar copy is accurate but generic and consumes persistent vertical space.
- Empty Today says “Choose focus work,” but the available action is “Add Task,” not choose or move existing work.
- Done reports only total completed count; “3 completed today” would offer stronger closure without becoming a dashboard.
- A 28-point minimum target is defensible for macOS pointer use but leaves little margin for small icon controls.

## Questions to Consider

- If execution is the product’s defining value, why do four columns receive equal visual authority instead of Today and the next session?
- Is duration truly required at capture time, or is the user being forced to serve the data model?
- Should Right Arrow ever complete work?
- What should Done make the user feel: relief, momentum, or merely reduced contrast?
- If the system says one Signal Lime, opaque nesting, and no redundant dividers, why do the foundational tokens encode the opposite?
