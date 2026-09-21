---
name: ui-ux-research-first
description: Research UI/UX before creating, modifying, refactoring, or reviewing user-facing interfaces. Use for screens, pages, UI mockups, components, forms, navigation, dashboards, design systems, and interaction flows; require a pre-coding user-flow and component-fit gate. Do not use for backend-only work or visual assets unrelated to an interface.
---

# UI/UX Research First

Protect the user's intended outcome by understanding the experience before committing to an interface solution. Inspect first; do not edit UI code, generate a final UI implementation, or lock in a component structure until the research gate below passes.

Research is not automatically web research. Prefer direct evidence from the product, repository, design system, screenshots, prototypes, requirements, feedback, and available usage data. Use current authoritative external sources when platform conventions, accessibility guidance, library behavior, or unfamiliar domain practices could affect the decision. Never invent research findings.

## Scope the gate

Apply this skill to any task that creates, changes, or evaluates what a person sees, navigates, enters, selects, or receives as feedback. This includes apparently small UI fixes because they can alter a larger flow. For review-only work, use the gate as the evaluation framework, report findings and recommendations, and do not proceed to implementation.

Scale the work without skipping it:

- **Small patch:** inspect the containing flow, the existing pattern, the affected states, and the semantic fit of the component. A few concise findings can be enough.
- **Feature or redesign:** map the end-to-end flow, inspect the product's patterns and constraints, compare plausible components, and cover alternate states.
- **New, unfamiliar, multi-step, or high-stakes flow:** perform a deeper evidence review. Read [research-playbook.md](references/research-playbook.md).

If the user asks to move quickly or says “just code it,” run the smallest credible gate and continue. Do not create research theater or block routine work on low-impact preferences.

## Run the pre-coding research gate

### 1. Separate the need from the proposed solution

Identify:

- the user or role, their situation, and the job they are trying to complete;
- the required outcome and success signal;
- explicit product, technical, brand, legal, accessibility, or platform constraints;
- UI details that are hard requirements versus provisional solution preferences;
- assumptions and missing information.

Treat the user's desired outcome as authoritative. Treat an explicitly requested component or visual pattern as an intentional preference, not as evidence that it is the best fit. Honor it by default and treat it as a hard constraint when the user or supplied specification says it is required. If another component would materially improve usability, accessibility, safety, or the stated goal, explain the trade-off and seek agreement before changing the requested direction; never silently substitute it.

### 2. Map the actual user flow

Trace the experience, not only the requested screen:

- trigger and entry point;
- prerequisite state and information the user already has;
- ordered actions, decisions, and system responses;
- back, cancel, undo, retry, and recovery paths;
- success, exit, and next step;
- loading, empty, partial, error, permission, disabled, and unavailable states that can occur;
- differences for relevant roles, devices, input methods, or viewport sizes.

For each interaction, state what the user does, what changes, where focus or context goes, and how the system communicates the result. Do not assume the happy path is the whole feature.

### 3. Inspect the existing experience and evidence

For an existing product, inspect the current UI, nearby flows, reusable components, tokens, content style, platform conventions, and implemented behavior before proposing a new pattern. Reuse a consistent pattern when it is fit for purpose; consistency alone does not justify repeating a known mismatch.

Use evidence in this order when available:

1. direct user requirements, observed behavior, research, support themes, and usage data;
2. the current product, its information architecture, and its design system;
3. applicable platform and accessibility conventions;
4. relevant external examples, used as comparison rather than proof.

Label observations, reported facts, assumptions, and recommendations separately. Do not claim that a pattern is “best practice” without a reason tied to this flow.

For greenfield, unfamiliar, high-stakes, or disputed pattern decisions, consult current authoritative guidance and representative products when browsing is available and allowed. Keep the research tied to the decision at hand.

### 4. Test every meaningful component for purpose

For each component introduced, changed, or materially implicated, record the relevant points below. Group unchanged, established primitives when individual analysis would add no value.

- the user job it serves;
- why its native semantics and behavior match that job;
- choice count, data complexity, frequency of use, risk, reversibility, and space constraints;
- keyboard, focus, touch, screen-reader, validation, responsive, contrast, non-color-cue, zoom/reflow, and motion implications;
- at least one plausible alternative when the choice is not obvious;
- whether it exists because of evidence, a system constraint, an explicit user preference, or an untested assumption.

Prefer the simplest familiar component that communicates the action or information accurately. Do not choose a component merely because it is fashionable, visually compact, already convenient to code, or requested as a loose example. Read [component-fit-guide.md](references/component-fit-guide.md) when a choice is ambiguous, custom, contested, or likely mismatched.

### 5. Produce a decision-ready research brief

Before coding, keep a compact brief in the task context or a working artifact with these fields:

```markdown
UI research brief
- User and job:
- Required outcome:
- Evidence inspected:
- Flow: entry -> actions/decisions -> feedback -> success/exit
- Alternate states and recovery:
- Component decisions: component -> purpose -> evidence/constraint -> alternative considered
- Accessibility and responsive implications:
- Assumptions or unresolved questions:
- Recommendation and acceptance criteria:
```

Surface the decisions to the user before implementation when they materially change the requested flow, component, scope, or visual direction. For a small, uncontroversial patch, a concise commentary update or internal working note is enough.

### 6. Pass or stop the gate

The gate passes only when:

- the primary user and outcome are clear enough to implement;
- the main flow and consequential alternate states are accounted for;
- meaningful components have a purpose-based justification;
- accessibility, feedback, focus, color/contrast, zoom/reflow, motion, and responsive behavior are defined in proportion to the task;
- assumptions are explicit and no unresolved question would materially change the implementation.

Ask the smallest focused set of questions when missing answers would change the primary workflow, data model, irreversible action, public behavior, or mandated design constraint. Otherwise choose the lowest-risk reasonable assumptions, record them, and proceed.

## Carry findings into implementation

Translate the brief into acceptance criteria and implementation choices. Preserve the existing design system where it is suitable. Implement all relevant states and interaction feedback, not only the static happy path.

Verify the implemented flow against the brief with the tools available. Exercise relevant keyboard and focus behavior, small and large viewports, touch targets, labels and errors, cancellation or recovery, and loading/empty/error/success states. If implementation evidence contradicts the brief, update the decision rather than defending the first idea.

At handoff, summarize the researched flow, important component decisions, assumptions, and any deliberate departure from the user's initial suggestion. Do not bury the delivered change beneath a long generic UX report.

## Boundaries

- Preserve explicit user choices and authorization boundaries. Research may support a recommendation; it does not authorize unrelated redesigns.
- Do not use manipulative or deceptive interaction patterns to improve a metric.
- Do not conduct external outreach, user interviews, analytics changes, or production experiments without explicit authorization.
- When the request is review-only, provide the evidence-backed review and do not implement changes.
- When reproducing an exact supplied design, preserve the requested fidelity while still checking flow, semantics, states, and accessibility; flag conflicts rather than silently redesigning it.
