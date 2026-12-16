---
name: stacked-pull-requests
description: Manage stacked pull requests on GitHub with the gh stack CLI extension. Use whenever the user mentions stacked PRs, stacking branches or PRs, linking PRs into a chain, dependent PRs, "merge in order", gh stack, or wants to split large work into reviewable layers. Covers creating stacks from existing PRs, the classic wrong-branch commit mistake, rebasing upstack branches, and merge order.
---

# Stacked Pull Requests (gh stack)

GitHub's native stacked PRs (public preview) + the official `gh stack` extension.
A stack is a chain of PRs where each PR's base is the branch of the PR below it;
review each layer independently, merge bottom-up.

## Setup

```bash
gh extension install github/gh-stack
```

- Reuses gh CLI auth.
- Stacked PRs must be enabled on the repository (repo **Settings → Pull Requests**).
  Exit code 9 = "Stacked pull requests are not enabled for this repository" — ask the
  user to flip the setting; it cannot be enabled via CLI.

## Link EXISTING PRs into a stack (no new PRs)

Arguments are **bottom-to-top**; existing open PRs are matched by number or URL:

```bash
gh stack link 615 617 619
gh stack link https://github.com/owner/repo/pull/10 20
gh stack link 7 48 feature-ui   # append to existing stack #7
```

`link` automatically retargets each PR's base to the branch below it (this is what
makes each PR show only its own diff). The update is additive — PRs are never removed.

## New stacks from local branches

```bash
gh stack init -b main backend ui docs   # register branches bottom-to-top
gh stack add feature-x                  # append current/selected branch
gh stack submit                          # push branches + open one PR per branch
```

`sync` never opens PRs — use `submit` for that.

## The local-view gotcha

`gh stack view` (no args) only works when the **current branch is locally attached**
to a stack. After `link`ing remote PRs, attach once:

```bash
gh stack checkout <pr-number | pr-url | branch>
gh stack view          # now renders the whole stack
```

This also works from a git worktree.

## The classic mistake: committing on the wrong stack layer

When a worktree sits on the **top** branch of a stack, it is easy to commit a fix that
belongs to a **lower** PR onto the top branch. Recover with cherry-pick + rebase:

```bash
FIX=$(git rev-parse HEAD)                          # the misplaced commit
git checkout <lower-branch>
git cherry-pick $FIX
git push origin <lower-branch>                     # lower PR updated
git checkout <top-branch>
git rebase <lower-branch>                          # duplicate commit drops out automatically
git push --force-with-lease origin <top-branch>
```

`gh stack rebase --upstack` / `gh stack sync` can propagate too, but the plain git
rebase above is transparent and safe. Prefer `--force-with-lease`, never bare `--force`.

## Merging

Merge **bottom-first**; GitHub retargets the PRs above automatically.

```bash
gh stack merge <stack-number | pr-number> --merge   # or --squash / --rebase
```

For stacks living on a shared default-branch flow (e.g. `dev`), follow the repo's own
merge convention — the stack does not change merge policy.

## Handy extras

| Command | Purpose |
| --- | --- |
| `gh stack view --json` | machine-readable stack state |
| `gh stack up` / `down` / `top` / `bottom` | navigate between layers |
| `gh stack unstack --local` | detach branches back to standalone |
| `gh stack alias gs` | short alias (`gs ...`) |
