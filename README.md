# ~/.agents

My agent skills, shared by every coding agent on every computer I use.

- `skills/` holds the skills. This folder is the single source of truth.
- `bin/agents-sync` syncs this repo with GitHub and links the skills into the
  agents that don't look in `~/.agents/skills` by themselves.
- `tests/run.sh` tests the script against throwaway home folders.

## Set up another computer

If `~/.agents` does not exist there yet:

```bash
gh repo clone enisn/dot-agents ~/.agents
~/.agents/bin/agents-sync
```

If `~/.agents` already exists there, keep it aside, clone, then copy back only
the files this repo doesn't have yet. The sync then uploads them.

```bash
mv ~/.agents ~/.agents.old
gh repo clone enisn/dot-agents ~/.agents
cp -Rn ~/.agents.old/skills/. ~/.agents/skills/
~/.agents/bin/agents-sync
```

Delete `~/.agents.old` once everything looks right. Then clean up old copies
of the skills once per computer (preview it first with `-n`):

```bash
~/.agents/bin/agents-sync dedupe
```

## Commands

| Command | What it does |
|---|---|
| `agents-sync` | Commits local changes, pulls, pushes, then links. |
| `agents-sync link` | Only links. Works offline. |
| `agents-sync dedupe` | Replaces real copies of shared skills that sit in agent folders, but only copies identical to the shared version. They are moved to `~/.local/state/agents-sync/backup/`, not deleted. |
| `agents-sync timer on` / `off` | Runs the sync by itself 2 minutes after login and then every 15 minutes (systemd). |
| `-n` | Dry run for any command: shows what would change and changes nothing. |

The script never replaces a real folder or a symlink it didn't create, and it
only removes its own links when the skill they point at is gone.

## Which agents get links

Checked against each agent's documentation in September 2026.

| Reads `~/.agents/skills` by itself | Gets one symlink per skill |
|---|---|
| Codex, Cursor, Gemini CLI, OpenCode, Copilot CLI | Claude Code (`~/.claude/skills`), Kiro (`~/.kiro/skills`), Antigravity (`~/.gemini/config/skills`, `~/.gemini/antigravity-cli/skills`) |

An agent only gets links if it is installed on that computer. To support
another agent, add a line to `link_targets` in `bin/agents-sync`.

## When two computers change the same file

The sync stops with an error, keeps this computer's version committed, and
pushes nothing. Resolve it like any git conflict:

```bash
cd ~/.agents
git pull --rebase
```

Fix the files, `git add` them, run `git rebase --continue`, then run
`agents-sync` again.

## Notes

- The timer runs without a terminal, so git must be able to push without
  asking for a password. `gh auth setup-git` makes git use the GitHub CLI login.
- A skill that is itself a git clone (has its own `.git` folder) will not sync
  properly. Remove the inner `.git` folder first.
