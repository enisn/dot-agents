# Component Fit Guide

Read this reference when selecting, replacing, or reviewing a component whose fit is unclear, custom, contested, or likely driven by appearance rather than the user's job.

This is a decision guide, not a mandatory catalog. Existing design-system components and platform conventions remain important when they support the intended behavior.

## Start with the job

Before naming a component, answer:

1. Is the person navigating, initiating an action, changing persistent state, choosing a value, entering data, inspecting information, or requesting more detail?
2. Is the effect immediate or committed later? Is it reversible, destructive, expensive, or permission-sensitive?
3. How many options or records exist now, and how much can that number grow?
4. Must options be compared, searched, grouped, scanned repeatedly, or understood before choosing?
5. Is the interaction frequent, time-sensitive, keyboard-heavy, mobile-heavy, or accessibility-critical?
6. Does it need a permanent place in the page, temporary disclosure, or a separate step?

Use native semantic elements whenever they satisfy the behavior. A custom control inherits responsibility for keyboard behavior, focus, state exposure, announcements, touch behavior, and edge cases.

## Actions and navigation

| Pattern | Fits when | Reconsider when |
|---|---|---|
| Button | Initiates an action in the current context: submit, save, create, open a dialog, retry. | It only navigates to a resource; use a link with a real destination. |
| Link | Navigates to another location, resource, or anchored section and supports normal browser behaviors. | It mutates data or opens an action with no navigation; use a button. |
| Menu button | Offers a compact list of actions related to a trigger. | The actions are primary, need comparison, or should remain visible; use direct buttons or another persistent structure. |
| Split button | One dominant action has a small set of closely related variants and the default is safe and obvious. | Users must understand the variants before acting or accidental default activation is costly. |
| Icon-only button | The icon is highly familiar in context and has an accessible name; space is genuinely constrained. | The action is unfamiliar, consequential, ambiguous, or frequently mistaken; add a visible label. |
| Floating action button | A platform convention supports one unmistakable primary creation action. | Multiple actions compete, content context matters, or it obscures information. |

Visual styling does not change semantics. A link may look prominent, and a button may look quiet, while retaining the correct underlying behavior.

## Selecting values and changing state

| Pattern | Fits when | Reconsider when |
|---|---|---|
| Checkbox | Each option is independently on/off, including consent or multi-select. | Exactly one option must be chosen; use radios or another single-select control. |
| Radio group | One choice is required or strongly encouraged from a short, visible set where comparison matters. | The list is long, highly dynamic, or needs search. |
| Select | One value is chosen from a moderate, familiar set and compactness matters more than simultaneous comparison. | There are very few options that deserve visibility, the list is huge, or users must search and inspect rich details. |
| Combobox/autocomplete | Users benefit from typing to filter or enter/select from a large or remote set. | The option set is tiny or exact available choices must be visible. |
| Switch | A binary setting takes effect immediately and its current on/off state matters. | The change is submitted with a form, requires confirmation, or labels describe two non-binary choices; use a checkbox, radios, or explicit actions. |
| Segmented control | A small set of peer modes or views switches immediately and space permits clear labels. | It navigates among complex sections, contains many options, or labels wrap poorly; consider tabs, radios, or a select. |
| Slider | Approximate position within a bounded range is more important than exact entry. | Precision, comparison, accessibility, or direct numeric entry matters; add or use an input. |
| Date/time picker | Calendar or clock context reduces errors for the supported task. | Users enter known dates faster by typing, ranges are distant, locale is unclear, or time zones matter but are hidden. Offer appropriate text entry and clarify zone/format. |

Show safe defaults only when they reflect a defensible user benefit. Do not preselect consent, destructive, paid, or privacy-sensitive choices merely to increase completion.

## Organizing content and views

| Pattern | Fits when | Reconsider when |
|---|---|---|
| Tabs | A small number of peer sections share one context, and users switch among them without losing work or orientation. | The sections form ordered steps, need simultaneous comparison, or deep-link/history behavior is undefined. |
| Accordion/disclosure | Users need optional detail or independently expandable sections, usually while preserving page context. | Most people need all content, cross-section comparison is frequent, or collapsed labels cannot communicate contents. |
| Stepper/wizard | A long or conditional task benefits from sequencing, validation boundaries, and progress. | Steps are arbitrary, users need non-linear comparison, or splitting creates unnecessary navigation and hidden dependencies. |
| Card | A bounded item combines related summary information and actions, often within a collection. | It is used as generic decoration, fragments a simple hierarchy, or makes comparison harder than a list or table. |
| Data table | Users scan and compare repeated records across consistent attributes, perhaps sorting or selecting them. | Content is heterogeneous, comparison is unimportant, or the small-screen strategy hides essential relationships. |
| List | Items share a simpler repeated structure and scanning order matters more than cross-column comparison. | Rich multi-attribute comparison or spreadsheet-like operations are central. |
| Carousel | A secondary collection is intentionally browsed in sequence and all controls/status are accessible. | Content is essential, discovery matters, auto-rotation distracts, or hidden items must be compared. Prefer a visible list or grid. |

Information architecture should determine containers. Do not begin with cards, tabs, or accordions and then force content into them.

## Temporary surfaces

| Pattern | Fits when | Reconsider when |
|---|---|---|
| Modal dialog | A bounded decision or task requires focused attention before returning to the parent context. | The work is lengthy, needs navigation/deep links, depends on substantial page context, or stacks another modal. Use an inline section or page. |
| Alert dialog | Immediate acknowledgment is required for a genuinely urgent or destructive decision. | It is merely informational or routinely interrupts work. |
| Drawer/sheet | Supplementary detail or a short task benefits from retaining visible parent context, especially under a known platform pattern. | The content is primary, dense, long-lived, nested, or needs a stable URL. |
| Popover | Short contextual content or controls are anchored to a trigger and dismissible. | Content is essential, lengthy, modal, or must remain visible while working elsewhere. |
| Menu | A temporary list of actions or choices follows established keyboard behavior. | It contains complex form fields, rich explanations, or primary navigation that should be visible. |
| Tooltip | A brief nonessential label or explanation supplements an element and is also available to keyboard users. | It contains required instructions, interactive content, errors, or information needed on touch. Put essential content in the interface. |

Define focus entry, focus containment where appropriate, Escape behavior, outside-click behavior, return focus, background interaction, and nested-surface prevention before implementing a temporary surface.

## Feedback and system status

| Pattern | Fits when | Reconsider when |
|---|---|---|
| Inline validation/message | Feedback belongs to a specific field or local action and needs nearby recovery. | A form has multiple dispersed errors; also provide an appropriate summary or focus strategy. |
| Banner/alert | Persistent page- or section-level status needs attention and context. | It is low-value, transient, or repeated so often that users stop noticing it. |
| Toast/snackbar | A brief, noncritical confirmation follows an action and does not require immediate reading or interaction. | It contains an error needing recovery, essential information, multiple actions, or content that disappears before assistive technology/users can act. |
| Progress indicator | Work duration is perceptible; determinate progress is shown when genuinely measurable. | The operation is instant or the displayed percentage is fabricated. |
| Skeleton | The layout is predictable and progressive loading reduces perceived disruption. | It disguises a long delay, mimics content misleadingly, or causes more movement than a stable status message. |
| Empty state | No data exists yet or filters yield no results, with explanation and a relevant next action. | A generic illustration replaces diagnosis; distinguish first-use, no-permission, error, and no-results states. |

Feedback must say what happened, whether data was saved, and what the person can do next. Do not rely on color, animation, or disappearance alone.

## Data entry and editing

- Use persistent visible labels; placeholders are examples or hints, not label replacements.
- Match input type, keyboard, formatting, and validation to the data while accepting reasonable user formats.
- Validate at a moment when the user can act. Avoid aggressive errors before input is complete.
- Preserve entered data after errors and identify how to recover.
- Group fields by the user's mental task, not the storage schema.
- Ask only for information needed now. Explain unusual, sensitive, or seemingly unrelated requests.
- For destructive actions, match confirmation friction to risk. Prefer undo for simple reversible actions; require explicit confirmation when consequences are severe or irreversible.
- Drag-and-drop, gestures, and rich editors need keyboard and non-precision alternatives when relevant.

## Record the decision

For any non-obvious choice, use one line:

```text
Component: [choice] — Job: [user need] — Fit: [semantic/interaction reason] — Basis: [evidence, constraint, or explicit preference] — Alternative: [candidate and why not]
```

If the basis is only an assumption, say so. If the user explicitly prefers a less suitable component, preserve the preference unless changing it is necessary; explain the trade-off and seek agreement before a material substitution.
