---
name: Focus Tasks
description: A quiet, dark mission-control system for planning work and staying focused.
colors:
  accent-lime: "#C8E45B"
  canvas: "#0B0C0D"
  region: "#121416"
  card: "#1C1F21"
  card-hover: "#23272A"
  border: "#2C3033"
  text-primary: "#F1F3EF"
  text-secondary: "#A5AAA2"
  text-tertiary: "#6C726A"
typography:
  display:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'SF Pro Display', sans-serif"
    fontSize: "22pt"
    fontWeight: 600
    lineHeight: 1.15
    letterSpacing: "normal"
  title:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'SF Pro Text', sans-serif"
    fontSize: "16pt"
    fontWeight: 600
    lineHeight: 1.25
    letterSpacing: "normal"
  body:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'SF Pro Text', sans-serif"
    fontSize: "13pt"
    fontWeight: 400
    lineHeight: 1.35
    letterSpacing: "normal"
  label:
    fontFamily: "-apple-system, BlinkMacSystemFont, 'SF Pro Text', sans-serif"
    fontSize: "11pt"
    fontWeight: 500
    lineHeight: 1.2
    letterSpacing: "normal"
  timer:
    fontFamily: "'SF Mono', ui-monospace, monospace"
    fontSize: "48pt"
    fontWeight: 600
    lineHeight: 1
    letterSpacing: "normal"
rounded:
  control: "8pt"
  card: "10pt"
  region: "12pt"
  capsule: "999pt"
spacing:
  xxs: "4pt"
  xs: "8pt"
  sm: "12pt"
  md: "16pt"
  lg: "20pt"
  xl: "24pt"
components:
  button-primary:
    backgroundColor: "{colors.accent-lime}"
    textColor: "{colors.canvas}"
    typography: "{typography.label}"
    rounded: "{rounded.control}"
    padding: "8pt 14pt"
    height: "30pt"
  button-secondary:
    backgroundColor: "{colors.card}"
    textColor: "{colors.text-primary}"
    typography: "{typography.label}"
    rounded: "{rounded.control}"
    padding: "8pt 12pt"
    height: "30pt"
  kanban-region:
    backgroundColor: "{colors.region}"
    textColor: "{colors.text-primary}"
    rounded: "{rounded.region}"
    padding: "14pt"
  task-card:
    backgroundColor: "{colors.card}"
    textColor: "{colors.text-primary}"
    typography: "{typography.body}"
    rounded: "{rounded.card}"
    padding: "12pt"
  input:
    backgroundColor: "{colors.card}"
    textColor: "{colors.text-primary}"
    typography: "{typography.body}"
    rounded: "{rounded.control}"
    padding: "8pt 10pt"
    height: "30pt"
---

# Design System: Focus Tasks

## Overview

**Creative North Star: "Quiet Mission Control"**

Focus Tasks is a deep-dark native macOS utility for moving deliberately between two modes of work: planning across the Kanban board and executing from the compact focus panel. The board provides the holistic view; the focus panel is the product's defining environment and receives slightly greater visual emphasis.

The system is monochrome first. Black and charcoal surfaces establish hierarchy through nested, consistently rounded silhouettes. A restrained yellow-green accent appears only where it communicates active intent, focus, progress, or selection. The interface is solid and opaque: no blur, translucent material, decorative glow, or ornamental line work.

Structure comes from meaningful containers rather than a grid of separators. Kanban regions, task cards, focus cards, fields, and controls share one softly geometric component language so moving between planning and focus feels like changing scale, not changing products.

**Key Characteristics:**

- Deep monochrome, opaque surfaces
- Compact, softly geometric utility
- Nested region and card silhouettes
- One restrained yellow-green accent
- Dense, calm, native macOS operation
- Focus view as the strongest product expression

## Colors

The palette progresses from near-black canvas to charcoal regions and cards, with light neutral text and a single sharp yellow-green signal.

### Primary

- **Signal Lime:** The only routine chromatic accent. Use it for the active timer, focus selection, progress, keyboard focus, and the single primary action in a local context.

### Neutral

- **Deep Canvas:** The outermost application ground and the quietest visual plane.
- **Command Region:** The bounded surface for Kanban columns and major focus-panel groups.
- **Task Charcoal:** The default task-card, field, and secondary-control surface.
- **Responsive Charcoal:** A small tonal lift for hover and pressed feedback.
- **Quiet Edge:** The low-contrast outline around meaningful containers.
- **Primary Ink:** Task titles, active values, and essential controls.
- **Secondary Ink:** Supporting labels, durations, and navigation.
- **Tertiary Ink:** Counts, hints, inactive metadata, and empty states.

### Named Rules

**The One Signal Rule.** Yellow-green is the only routine accent and must remain rare enough to identify active intent immediately.

**The Opaque Dark Rule.** Every application surface is solid. Do not use blur, translucency, glass material, or alpha-based layering to create the visual hierarchy.

**The Future Accent Rule.** Treat the accent as a semantic token rather than embedding its value in components so a later user-facing color preference can replace it safely.

## Typography

**Display Font:** macOS system display face  
**Body Font:** macOS system text face  
**Label/Mono Font:** SF Mono for timers and time-critical numeric data

**Character:** Native, direct, and highly legible. Type does not perform branding theatrically; disciplined sizing, weight, and alignment make the interface feel authored.

### Hierarchy

- **Display:** Window and focus-panel headings only.
- **Title:** Column headings, active task titles, and compact section titles.
- **Body:** Task names and normal interface content.
- **Label:** Durations, counts, buttons, state labels, and supporting metadata.
- **Timer:** Countdown values and other changing time data; always use tabular figures.

### Named Rules

**The Weight Has Meaning Rule.** Semibold type marks hierarchy or active state; ordinary task content remains regular or medium so emphasis stays scarce.

**The Stable Time Rule.** Countdown values use monospaced, tabular digits so timer updates never shift surrounding content.

## Layout

The main window opens as a full-width Kanban planning surface. Its persistent stages—Backlog, This Week, Today, and Done—read as separate bounded regions arranged horizontally. Each region owns its header, task stack, inline creation control, and any local summary. At the minimum window size, horizontal scrolling is acceptable; column contents remain vertically scannable.

`KANBAN_BOARD_SPEC.md` is the binding surface specification for the board. It defines the approved equal-width column layout, Today emphasis, task-card affordances, 25-minute creation default, all-Today focus behavior, mutation recovery, and acceptance criteria.

The compact focus view anchors to the side of the display and becomes the primary working environment during a session. It keeps the active task, timer, controls, and curated queue within one narrow visual field. The main window may remain available but becomes operationally secondary.

Spacing follows a compact four-point rhythm. Regions use enough outer breathing room to remain distinct, while cards use tighter internal spacing for efficient scanning. Repeated gaps separate items; separator lines do not substitute for spacing.

**The Two-Scale Rule.** The Kanban board shows the whole workload; the focus panel shows only the curated working set. Both use the same tokens and shapes, but their information density follows their jobs.

**The Container Earns Its Border Rule.** Outline only a meaningful region, card, field, or control. Do not draw dividers between content that spacing and alignment already separate.

## Elevation & Depth

Focus Tasks is flat and tonally layered. Depth comes from the ordered progression of canvas, region, card, and hover surfaces plus restrained outlines around functional containers. Routine components have no shadow. Native window shadow and a temporary drag preview shadow are allowed because they communicate actual window or drag elevation.

### Named Rules

**The Flat at Rest Rule.** A resting application surface has no shadow, glow, blur, or simulated floating effect.

**The Tonal Nesting Rule.** A child surface is distinguished from its parent by opaque tonal contrast first and a quiet outline only when its boundary needs reinforcement.

## Shapes

The form language is built from consistently nested rounded rectangles. Large work regions have the broadest radius, task cards use a slightly tighter radius, and compact controls use the tightest radius. Capsules are reserved for timer progress, compact status treatments, and actions whose horizontal silhouette improves recognition.

Outlines are thin, quiet, and close in value to their surrounding surfaces. They describe the full silhouette of a meaningful object; they are not used as ornamental rules through the interior of a screen.

**The Nested Geometry Rule.** Parent regions are always at least as rounded as their child cards, and child cards are always at least as rounded as their internal controls.

**The No Accidental Pills Rule.** Do not turn ordinary buttons, metadata, tags, or task cards into capsules.

## Components

### Kanban Regions

Kanban regions are bounded, opaque work zones with a calm header and an uninterrupted task stack. Their outline and rounded silhouette replace most internal dividers. The Today region may use a small accent detail or selected state but must not become a large tinted block.

### Task Cards

Task cards are compact charcoal rectangles with a task title, estimated duration, focused-work value where applicable, and contextual actions. Default cards use tonal contrast and a quiet outline. Hover lifts the tone slightly; keyboard focus and focus selection introduce the accent without adding glow.

Completed cards reduce text contrast and may use a restrained strikethrough. Selection, completion, and timer state must never rely on color alone.

### Focus Panel

The focus panel is the strongest expression of Quiet Mission Control. It uses the same opaque regions and cards as the board, but makes the current task and timer dominant. The upcoming queue stays immediately available in lower contrast. The panel must not use macOS blur material or transparent black overlays.

### Buttons

Primary buttons use Signal Lime with dark text and appear once per immediate decision area. Secondary buttons use a charcoal surface or a borderless treatment. Hover uses a small tonal shift; pressed state lowers emphasis briefly; keyboard focus uses a crisp accent outline.

### Inputs

Inputs use the task-card surface and control radius. Their resting boundary is quiet. Focus uses the accent outline, errors use native semantic feedback, and disabled fields retain legible text without looking actionable.

### Progress and Status

Progress bars, active timer indicators, and selection marks are small, high-information uses of the accent. Paused and completed states add text or symbol changes so the meaning remains clear without color.

## Do's and Don'ts

### Do:

- **Do** use bounded rounded regions for each Kanban stage and consistent rounded cards inside them.
- **Do** preserve a compact scan rhythm with strong alignment and restrained metadata.
- **Do** keep every surface opaque and derive hierarchy from solid tonal steps.
- **Do** reserve the accent for focus, progress, selection, keyboard focus, and the immediate primary action.
- **Do** reuse the same region, card, control, and outline language in the board and focus panel.
- **Do** let empty space and grouping replace unnecessary separator lines.

### Don't:

- **Don't** add blur, translucent materials, glass effects, gradients, glow, or ambient animation.
- **Don't** use blue, green, amber, or other routine accents alongside Signal Lime.
- **Don't** draw dividers when a rounded container, gap, or alignment already communicates structure.
- **Don't** turn the interface into a generic dashboard of metrics, floating tiles, or oversized headers.
- **Don't** soften every element into a pill or inflate corner radii beyond the established hierarchy.
- **Don't** allow the Kanban board and focus panel to look like separate visual systems.
