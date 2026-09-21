# UI/UX Research Playbook

Read this reference for new interfaces, multi-step journeys, unfamiliar domains, high-stakes actions, broad redesigns, or flows where the available evidence is weak or contradictory.

## Choose research depth by decision risk

Deepen research when a mistake would be hard to reverse, affect many users, expose sensitive data, create financial or safety consequences, change navigation or information architecture, or establish a reusable design-system pattern.

Use a lighter pass when the task preserves an established pattern and changes only presentation or local behavior. Even then, inspect the containing flow and affected states.

The goal is sufficient confidence for the next implementation decision, not a fixed number of sources or a polished research report.

## Build an evidence set

Gather the smallest useful set of direct evidence:

- user request, requirements, stories, acceptance criteria, and stated constraints;
- current screens, recordings, prototypes, and the live or locally running product;
- nearby flows, navigation structure, terminology, content hierarchy, and design-system primitives;
- current implementation behavior, including validation, permissions, errors, telemetry already available, and responsive variants;
- supplied research, feedback, support themes, usability findings, or analytics;
- authoritative platform, accessibility, and component-library documentation;
- representative external products only when they illuminate a real alternative.

External examples show what exists; they do not establish what this product's users need. Record the date and source for facts that can change. Prefer primary sources. Distinguish:

- **Observed:** directly visible in an artifact or behavior.
- **Reported:** stated by a user, stakeholder, study, or source.
- **Inferred:** a conclusion drawn from evidence.
- **Assumed:** a temporary premise required to proceed.
- **Recommended:** a proposed decision and its trade-off.

If evidence conflicts, state the conflict. Weight direct evidence from the actual users and product more heavily than generic convention, unless accessibility, safety, law, or platform behavior imposes a stronger constraint.

## Frame the experience

Write one sentence for each:

- **Actor:** who is doing this, including relevant role or capability differences.
- **Situation:** what triggered the task and what context the person already has.
- **Job:** what progress the person is trying to make, independent of a specific UI.
- **Outcome:** what observable state means the task succeeded.
- **Cost of failure:** confusion, lost work, delay, privacy exposure, financial loss, safety risk, or merely cosmetic friction.

Separate outcome requirements from solution statements. “Let a buyer choose one delivery speed” is an outcome; “use a dropdown” is a proposed solution. An exact component can still be a valid hard constraint when the user says so.

## Map the flow

Use this compact notation when useful:

```text
Entry/context
  -> action
  -> system feedback
  -> decision
      -> success and next step
      -> cancel/back
      -> error and recovery
```

For each step capture:

| Field | Question |
|---|---|
| User intent | What is the person trying to learn, decide, or do now? |
| Action | What do they click, tap, type, drag, select, or confirm? |
| System response | What changes immediately and what takes time? |
| Feedback | How do they know the action was received and whether it worked? |
| State | What data, selection, focus, URL, or navigation state changes? |
| Escape | Can they go back, cancel, undo, dismiss, or retry without losing work? |
| Failure | What can be invalid, unavailable, unauthorized, interrupted, or stale? |

Check cross-step continuity: retained inputs, back-button behavior, deep links, refresh, duplicate submission, interrupted sessions, and the next meaningful action after success.

## Cover interaction states

Select states that can actually occur; do not add ceremonial variants.

- initial and default;
- hover only where pointer feedback matters, never as the sole way to reveal essential content;
- keyboard focus and focus-visible;
- pressed, selected, expanded, checked, or current;
- disabled only when the reason is understandable; otherwise consider allowing the action and explaining what is missing;
- loading, slow, optimistic, and completed;
- empty because there is no data versus empty because filters removed all results;
- inline validation, submission failure, partial failure, and recovery;
- permissions, expired sessions, unavailable features, and offline behavior when relevant;
- destructive confirmation, undo, and auditability when relevant.

For asynchronous operations, define what remains interactive, how progress is communicated, how duplicate actions are prevented, and what happens if the person navigates away.

## Check accessibility and inclusive use

Use native semantics before custom roles. Consult current authoritative accessibility and platform guidance when behavior is non-trivial. In the research brief, address what is relevant:

- accessible name, role, value, state, and relationship;
- logical reading and focus order;
- visible focus and keyboard operation without traps;
- focus placement after navigation, dialogs, errors, additions, and removals;
- labels, instructions, error identification, and recovery that do not rely only on color;
- contrast, zoom, text reflow, reduced motion, and target size;
- screen-reader announcements for meaningful dynamic changes;
- language, date, number, time-zone, name, and address assumptions;
- alternatives to drag, hover, gesture, audio, or time-limited interaction.

Do not promise formal conformance without testing against the applicable standard and scope.

## Inspect responsive and contextual behavior

Do not reduce responsive research to “stack on mobile.” Decide:

- what content and action remain primary at each size;
- what may wrap, scroll, collapse, move, or become progressively disclosed;
- whether a component changes form and, if so, whether its semantics remain consistent;
- how virtual keyboards, safe areas, touch input, orientation, zoom, and long localized text affect the flow;
- whether dense data requires comparison, scanning, selection, or editing on small screens.

## Turn findings into acceptance criteria

Write criteria that can be observed, for example:

- A keyboard user can open, operate, and close the chooser, and focus returns to its trigger.
- Submitting invalid data leaves entries intact, focuses or summarizes the problem appropriately, and connects each message to its field.
- An interrupted save communicates the failure and provides a retry without duplicating the record.
- At the narrow supported viewport, the primary action and essential comparison data remain available without hidden context.

Avoid criteria that only prescribe appearance unless appearance is itself the requirement.

## Gate status

Use a simple status when the decision is complex:

- **Ready:** evidence and assumptions support an implementable flow; consequential states and components are decided.
- **Ready with assumptions:** no critical blocker; list the assumptions that implementation will use.
- **Needs decision:** one or more unresolved choices would materially change the flow or contract. Ask the smallest focused question needed.

Never mark a gate ready merely because a deadline exists. Reduce depth, surface risk, and choose reversible defaults when speed matters.
