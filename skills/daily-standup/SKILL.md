---
name: daily-standup
description: Generate a daily standup summary from the user's GitHub activity (gh CLI) for yesterday plus their Volobox agenda and assigned tasks for yesterday and today. Use whenever the user asks for a standup, daily standup, standup summary, daily summary, "what did I do yesterday", or daily-meeting prep — in any language (e.g. Turkish "standup özeti", "günlük özet hazırla", "dünkü aktivitelerim").
---

# Daily Standup

Produce a standup-ready summary of the user's previous working day and today's plan,
combining two data sources:

- **GitHub** (via the `gh` CLI): PRs opened/merged/reviewed, pushes, issues — for yesterday.
- **Volobox** (via MCP tools): agenda for yesterday and today, plus open tasks assigned to the user.

Write the summary in the language the user writes in.

## Step 0 — Resolve the dates

Let "today" be the current local date; "yesterday" is the previous calendar day.
If yesterday falls on a weekend (or the user's phrasing implies the last working day,
e.g. running the standup on Monday morning), ask which day to summarize —
default to the last working day. Date format everywhere: `YYYY-MM-DD`.

## Step 1 — Preflight checks

Run these checks before collecting anything, and report the status of each
data source to the user before proceeding.

### 1a. `gh` installed?

```bash
command -v gh && gh --version
```

If missing, do **not** install it on your own: tell the user the GitHub part needs
the GitHub CLI and ask whether to install it (apt/brew/winget depending on the OS).
If they decline, continue with a Volobox-only summary.

### 1b. `gh` authenticated?

```bash
gh auth status
```

If not logged in, you cannot fix this for them — `gh auth login` is interactive.
Direct the user to run it themselves in a terminal:

```bash
gh auth login        # choose GitHub.com → HTTPS → authenticate via browser
# or, non-interactively with a token:
gh auth login --with-token < token.txt
```

Ask them to tell you when done (or offer the Volobox-only summary meanwhile).
If auth fails mid-run (expired token), report the error verbatim and fall back to
whatever sources still work.

### 1c. Volobox MCP connected?

Look for Volobox tools in your harness's tool list (usually named
`volobox_get_my_profile`, `volobox_get_agenda`, `volobox_list_tasks_by_assignee`,
possibly with an `mcp__volobox__` prefix depending on the harness) and try the
cheapest call: `volobox_get_my_profile`.

- **Tool missing** → the Volobox MCP server is not configured in this harness.
  Tell the user and ask whether they want to install/configure the Volobox MCP
  server for this harness. If they decline, produce a GitHub-only summary.
- **Call errors** (auth expired, server unreachable) → report the error text,
  suggest reconnecting the MCP server, and continue GitHub-only unless fixed.

Never silently drop a data source: if GitHub or Volobox is unavailable, say so
in the final summary and mark the affected sections as unavailable.

## Step 2 — Collect GitHub activity for yesterday

Resolve the login first, then collect in parallel where the harness allows:

```bash
gh api /user --jq '{login: .login, name: .name}'
```

### Event stream (opens, merges, reviews, pushes, comments)

```bash
gh api --paginate --jq '
  .[] | select(.created_at | startswith("YYYY-MM-DD")) |
  if .type == "PullRequestEvent"        then "PR \(.payload.action): \(.repo.name)#\(.payload.pull_request.number)"
  elif .type == "PullRequestReviewEvent" then "REVIEW \(.payload.review.state): \(.repo.name)#\(.payload.pull_request.number)"
  elif .type == "PushEvent"             then "PUSH: \(.repo.name)"
  elif .type == "IssuesEvent"           then "ISSUE \(.payload.action): \(.repo.name)#\(.payload.issue.number)"
  elif .type == "IssueCommentEvent"     then "COMMENT: \(.repo.name)#\(.payload.issue.number)"
  else "\( .type ): \(.repo.name)" end' /users/LOGIN/events
```

### Cross-check with search (catches what the event stream truncates)

```bash
gh search prs    --author=LOGIN --created=YYYY-MM-DD   --limit 50 --json repository,number,title,state --template '{{range .}}{{.repository.nameWithOwner}}#{{.number}}	{{.state}}	{{.title}}{{"\n"}}{{end}}'
gh search prs    --author=LOGIN --merged-at=YYYY-MM-DD --limit 50 --json repository,number,title --template '{{range .}}{{.repository.nameWithOwner}}#{{.number}}	{{.title}}{{"\n"}}{{end}}'
gh search issues --author=LOGIN --created=YYYY-MM-DD   --limit 50 --json repository,number,title,state --template '{{range .}}{{.repository.nameWithOwner}}#{{.number}}	{{.state}}	{{.title}}{{"\n"}}{{end}}'
```

### Backfill PR titles

Event payloads **do not carry PR titles**. For every PR number that appears only in
the event stream, fetch the title:

```bash
gh pr view NUMBER -R OWNER/REPO --json title -q .title
```

### GitHub gotchas

- The system `jq` may not be installed — always use `gh`'s built-in `--jq` or
  `--template` flags instead of piping to `jq`.
- `--merged` is a boolean flag; the date filter is `--merged-at=YYYY-MM-DD`.
- The events endpoint only retains ~90 days / ~300 events — plenty for yesterday,
  but the search commands above are the safety net.
- Group personal/fork repos (e.g. `LOGIN/...`) separately from work repos in the
  output; standups usually care about the work ones.

## Step 3 — Collect Volobox data

All three can run in parallel:

1. `volobox_get_my_profile` → note `id` (the user's UUID).
2. `volobox_get_agenda` with `fromDate` = yesterday, `toDate` = today.
3. `volobox_list_tasks_by_assignee` with `assigneeUserId` = the profile `id`,
   `status` = `Open`, `maxResultCount` = `100`.

Reading the agenda payload:

- Items with `startTime` are meetings; items without are todo items pinned to the day.
- `isEffectivelyDone: true` (or `status: 2`) means completed — these belong in
  "what I did yesterday" / "completed" sections.
- Each item's `links[]` says what it refers to: `kind: 0` = project task,
  `kind: 1` = meeting, `kind: 2` = pull request. `links[].summary.statusKey`
  carries the current state (Open, Merged, Draft, Todo…) and
  `links[].lastKnownSubtitle` names the project — useful for grouping.

Reading the task list:

- Lead with `workStateName` = `InProgress`, then `Todo`; mention `priorityName`
  (High first) and tasks created/modified yesterday explicitly — those are the
  fresh ones.
- Roll older backlog items into a single line ("N tasks unchanged in backlog"),
  don't enumerate them all.
- Task URLs come from the `url` field; turn them into markdown links.

## Step 4 — Compose the summary

Skeleton (localize headings to the user's language):

```markdown
# Daily Standup — <Name> (<today, e.g. 18 September 2026, Thursday>)

## What I did yesterday (<date>) — GitHub
- PRs opened (merged same day): repo#N — title
- PRs merged (opened earlier): repo#N — title
- Reviews: N approves, M comment reviews (list repos)
- Other: pushes to <repos>, issues opened, branches created

## Yesterday's agenda
- Meetings held, agenda items completed (✅ with what they were)

## Today's plan
- Pending meetings (with time + join link if present), todo items on today's agenda

## Open assigned tasks
**In progress:** task — priority
**Todo (current):** recently created/updated tasks
**Backlog:** one-line rollup

**One-liner:** single sentence covering yesterday's main outcome and today's focus.
```

Rules:

- Lead with the outcome: the one-liner at the end is the TLDR; the sections are
  the detail. Show the same info nowhere twice.
- PR entries link to GitHub; task entries link to their `url`.
- If a data source failed preflight, keep its section header with an
  "unavailable" note instead of omitting it.
- Keep it standup-length: a screenful of detail, not a report.
