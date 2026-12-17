---
name: cleanup-worktrees
description: >-
  Dry-run, inspect, and clean up old git worktrees older than N days (default 1 day)
  with safety checks, exclusion support, and reclaimed disk space reporting. Use when
  the user asks to clean up, prune, or list old git worktrees.
---

# Cleanup Old Git Worktrees

Safely inspect and remove old git worktrees for the current repository using a mandatory dry-run before any deletion.

## Workflow

1. **Dry Run (Always First)**
   Run the helper script without `--delete` (adjust `--days` if the user specified a different threshold than 1 day):
   ```bash
   python3 /home/enisn/.gemini/config/skills/cleanup-worktrees/scripts/worktree_cleanup.py --days 1
   ```
   - The script automatically protects the **main repository** and the **currently active worktree**.
   - A worktree is marked for deletion only if **both** its last commit date and its last file modification time (excluding `.git`) are older than `--days`.
   - Present the output table to the user (including path, branch, last file modification, last commit date, `clean`/`DIRTY` status, size, and `Silinecek mi?`).
   - Explicitly point out any `DIRTY` worktrees (uncommitted changes) and wait for the user's confirmation before deleting anything.

2. **Delete After User Confirmation**
   Once the user approves (optionally excluding specific worktrees), run the script with `--delete` and `--exclude <name>` for each excluded branch/folder/path:
   ```bash
   python3 /home/enisn/.gemini/config/skills/cleanup-worktrees/scripts/worktree_cleanup.py --days 1 --exclude <name> --delete
   ```
   Then run `git worktree list` to verify the remaining worktrees and report the reclaimed storage space to the user.
