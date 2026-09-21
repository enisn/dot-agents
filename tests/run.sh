#!/usr/bin/env bash
# Tests for bin/agents-sync. Every test runs against a throwaway $HOME, so
# nothing here touches your real folders.
#
#   tests/run.sh            run everything
#   tests/run.sh dedupe     run only tests whose name contains "dedupe"
set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="$ROOT/bin/agents-sync"
FILTER="${1:-}"

# ---------------------------------------------------------------- helpers ---

setup_env() {
  export HOME="$SANDBOX/home"
  mkdir -p "$HOME/.agents/skills"
  export GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@example.com
  export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@example.com
  unset XDG_CONFIG_HOME XDG_STATE_HOME AGENTS_HOME
}

# mk_skill <name> [body]   creates a skill in the current $HOME
mk_skill() {
  mkdir -p "$HOME/.agents/skills/$1"
  printf -- '---\nname: %s\ndescription: test skill\n---\n%s\n' "$1" "${2:-body}" \
    > "$HOME/.agents/skills/$1/SKILL.md"
}

# run <args...>   runs agents-sync, capturing output and exit code
run() { OUT="$("$SCRIPT" "$@" 2>&1)"; RC=$?; }

fail() { echo "    ASSERT: $*" >&2; exit 1; }
assert_rc() { [ "$RC" -eq "$1" ] || fail "exit code $RC, expected $1. Output: $OUT"; }
assert_rc_nonzero() { [ "$RC" -ne 0 ] || fail "exit code 0, expected failure. Output: $OUT"; }
assert_link() {
  [ -L "$1" ] || fail "$1 is not a symlink"
  [ "$(readlink "$1")" = "$2" ] || fail "$1 -> $(readlink "$1"), expected $2"
}
assert_real_dir() { [ -d "$1" ] && [ ! -L "$1" ] || fail "$1 is not a real directory"; }
assert_file() { [ -f "$1" ] || fail "$1 is not a file"; }
assert_missing() { [ ! -e "$1" ] && [ ! -L "$1" ] || fail "$1 exists"; }
assert_contains() { case "$1" in *"$2"*) ;; *) fail "expected '$2' in: $1" ;; esac; }
assert_eq() { [ "$1" = "$2" ] || fail "got '$1', expected '$2'"; }

# ------------------------------------------------------------------- link ---

test_link_creates_a_symlink_per_skill_in_claude_code() {
  mk_skill alpha; mk_skill beta; mkdir -p "$HOME/.claude"
  run link
  assert_rc 0
  assert_link "$HOME/.claude/skills/alpha" "$HOME/.agents/skills/alpha"
  assert_link "$HOME/.claude/skills/beta" "$HOME/.agents/skills/beta"
}

test_link_skips_harnesses_that_are_not_installed() {
  mk_skill alpha; mkdir -p "$HOME/.claude"
  run link
  assert_rc 0
  assert_missing "$HOME/.kiro"
  assert_missing "$HOME/.gemini"
}

test_link_covers_kiro_and_both_antigravity_locations() {
  mk_skill alpha
  mkdir -p "$HOME/.kiro" "$HOME/.gemini/config" "$HOME/.gemini/antigravity-cli"
  run link
  assert_rc 0
  assert_link "$HOME/.kiro/skills/alpha" "$HOME/.agents/skills/alpha"
  assert_link "$HOME/.gemini/config/skills/alpha" "$HOME/.agents/skills/alpha"
  assert_link "$HOME/.gemini/antigravity-cli/skills/alpha" "$HOME/.agents/skills/alpha"
}

test_link_does_not_touch_gemini_cli_without_antigravity() {
  mk_skill alpha; mkdir -p "$HOME/.gemini"
  run link
  assert_rc 0
  assert_missing "$HOME/.gemini/config"
  assert_missing "$HOME/.gemini/skills"
}

test_link_ignores_folders_without_a_skill_file() {
  mk_skill alpha; mkdir -p "$HOME/.claude" "$HOME/.agents/skills/notes"
  echo hi > "$HOME/.agents/skills/notes/readme.txt"
  run link
  assert_rc 0
  assert_missing "$HOME/.claude/skills/notes"
}

test_link_twice_changes_nothing_and_says_so() {
  mk_skill alpha; mkdir -p "$HOME/.claude"
  run link
  run link
  assert_rc 0
  assert_link "$HOME/.claude/skills/alpha" "$HOME/.agents/skills/alpha"
  assert_contains "$OUT" "up to date"
}

test_link_never_replaces_a_real_folder_that_differs() {
  mk_skill alpha "shared version"; mkdir -p "$HOME/.claude/skills/alpha"
  echo "local version" > "$HOME/.claude/skills/alpha/SKILL.md"
  run link
  assert_rc 0
  assert_real_dir "$HOME/.claude/skills/alpha"
  assert_eq "$(cat "$HOME/.claude/skills/alpha/SKILL.md")" "local version"
  assert_missing "$HOME/.claude/skills/alpha/alpha"
  assert_contains "$OUT" "differs"
}

test_link_leaves_an_identical_real_folder_and_points_to_dedupe() {
  mk_skill alpha; mkdir -p "$HOME/.claude/skills"
  cp -R "$HOME/.agents/skills/alpha" "$HOME/.claude/skills/alpha"
  run link
  assert_rc 0
  assert_real_dir "$HOME/.claude/skills/alpha"
  assert_missing "$HOME/.claude/skills/alpha/alpha"
  assert_contains "$OUT" "agents-sync dedupe"
}

test_link_leaves_symlinks_it_does_not_own_alone() {
  mk_skill alpha; mkdir -p "$HOME/.claude/skills" "$HOME/elsewhere/alpha"
  ln -s "$HOME/elsewhere/alpha" "$HOME/.claude/skills/alpha"
  run link
  assert_rc 0
  assert_link "$HOME/.claude/skills/alpha" "$HOME/elsewhere/alpha"
  assert_missing "$HOME/elsewhere/alpha/alpha"
}

test_link_repoints_its_own_link_when_it_points_at_the_wrong_skill() {
  mk_skill alpha; mk_skill beta; mkdir -p "$HOME/.claude/skills"
  ln -s "$HOME/.agents/skills/beta" "$HOME/.claude/skills/alpha"
  run link
  assert_rc 0
  assert_link "$HOME/.claude/skills/alpha" "$HOME/.agents/skills/alpha"
}

test_link_removes_its_own_dangling_links_only() {
  mk_skill alpha; mkdir -p "$HOME/.claude/skills/synced/bucket" "$HOME/.claude/skills/local-skill"
  ln -s "$HOME/.agents/skills/deleted-skill" "$HOME/.claude/skills/deleted-skill"
  ln -s "$HOME/elsewhere/gone" "$HOME/.claude/skills/foreign-dangling"
  run link
  assert_rc 0
  assert_missing "$HOME/.claude/skills/deleted-skill"
  assert_link "$HOME/.claude/skills/foreign-dangling" "$HOME/elsewhere/gone"
  assert_real_dir "$HOME/.claude/skills/synced/bucket"
  assert_real_dir "$HOME/.claude/skills/local-skill"
}

test_link_dry_run_reports_but_changes_nothing() {
  mk_skill alpha; mkdir -p "$HOME/.claude/skills"
  ln -s "$HOME/.agents/skills/deleted-skill" "$HOME/.claude/skills/deleted-skill"
  run -n link
  assert_rc 0
  assert_missing "$HOME/.claude/skills/alpha"
  assert_link "$HOME/.claude/skills/deleted-skill" "$HOME/.agents/skills/deleted-skill"
  assert_contains "$OUT" "would link"
  assert_contains "$OUT" "would prune"
}

# ----------------------------------------------------------------- dedupe ---

# backup_of <path relative to $HOME>   prints where dedupe moved that folder
backup_of() { ls -d "$HOME"/.local/state/agents-sync/backup/*/"$1" 2>/dev/null | head -n 1; }

test_dedupe_replaces_an_identical_copy_in_claude_code_with_a_link() {
  mk_skill alpha; mkdir -p "$HOME/.claude/skills"
  cp -R "$HOME/.agents/skills/alpha" "$HOME/.claude/skills/alpha"
  run dedupe
  assert_rc 0
  assert_link "$HOME/.claude/skills/alpha" "$HOME/.agents/skills/alpha"
  assert_file "$(backup_of .claude/skills/alpha)/SKILL.md"
}

test_dedupe_leaves_a_copy_that_differs_alone() {
  mk_skill alpha "shared version"; mkdir -p "$HOME/.claude/skills/alpha" "$HOME/.codex/skills/alpha"
  echo "local version" > "$HOME/.claude/skills/alpha/SKILL.md"
  echo "codex version" > "$HOME/.codex/skills/alpha/SKILL.md"
  run dedupe
  assert_rc 0
  assert_eq "$(cat "$HOME/.claude/skills/alpha/SKILL.md")" "local version"
  assert_eq "$(cat "$HOME/.codex/skills/alpha/SKILL.md")" "codex version"
  assert_contains "$OUT" "differs"
}

test_dedupe_moves_identical_copies_out_of_harnesses_that_read_agents_natively() {
  mk_skill alpha
  for d in .codex/skills .cursor/skills .gemini/skills .config/opencode/skills .config/opencode/skill .copilot/skills; do
    mkdir -p "$HOME/$d"; cp -R "$HOME/.agents/skills/alpha" "$HOME/$d/alpha"
  done
  run dedupe
  assert_rc 0
  for d in .codex/skills .cursor/skills .gemini/skills .config/opencode/skills .config/opencode/skill .copilot/skills; do
    assert_missing "$HOME/$d/alpha"
    assert_file "$(backup_of "$d/alpha")/SKILL.md"
  done
}

test_dedupe_leaves_folders_that_are_not_shared_skills_alone() {
  mk_skill alpha; mkdir -p "$HOME/.codex/skills/.system/x" "$HOME/.codex/skills/unity-mcp-skill"
  echo keep > "$HOME/.codex/skills/unity-mcp-skill/SKILL.md"
  run dedupe
  assert_rc 0
  assert_real_dir "$HOME/.codex/skills/.system/x"
  assert_file "$HOME/.codex/skills/unity-mcp-skill/SKILL.md"
}

test_dedupe_dry_run_reports_but_changes_nothing() {
  mk_skill alpha; mkdir -p "$HOME/.claude/skills" "$HOME/.codex/skills"
  cp -R "$HOME/.agents/skills/alpha" "$HOME/.claude/skills/alpha"
  cp -R "$HOME/.agents/skills/alpha" "$HOME/.codex/skills/alpha"
  run -n dedupe
  assert_rc 0
  assert_real_dir "$HOME/.claude/skills/alpha"
  assert_real_dir "$HOME/.codex/skills/alpha"
  assert_missing "$HOME/.local/state/agents-sync"
  assert_contains "$OUT" "would"
}

# ------------------------------------------------------------------- sync ---

# on <machine> <command...>   runs a command with that machine's $HOME
on() { local machine="$1"; shift; HOME="$SANDBOX/$machine" "$@"; }

agents_git() { local machine="$1"; shift; git -C "$SANDBOX/$machine/.agents" "$@"; }

# Two computers, "a" and "b", sharing one remote that already holds skill alpha.
# Both have Claude Code installed.
two_machines() {
  git init -q --bare -b main "$SANDBOX/remote.git"
  mkdir -p "$SANDBOX/a/.claude" "$SANDBOX/b/.claude" "$SANDBOX/a/.agents/skills"
  on a mk_skill alpha "original"
  agents_git a init -q -b main
  agents_git a add -A
  agents_git a commit -q -m "initial"
  agents_git a remote add origin "$SANDBOX/remote.git"
  agents_git a push -q -u origin main
  git clone -q "$SANDBOX/remote.git" "$SANDBOX/b/.agents"
}

test_sync_without_a_git_repository_still_links() {
  mk_skill alpha; mkdir -p "$HOME/.claude"
  run sync
  assert_rc 0
  assert_link "$HOME/.claude/skills/alpha" "$HOME/.agents/skills/alpha"
  assert_contains "$OUT" "not a git repository"
}

test_sync_is_the_default_command() {
  mk_skill alpha; mkdir -p "$HOME/.claude"
  run
  assert_rc 0
  assert_link "$HOME/.claude/skills/alpha" "$HOME/.agents/skills/alpha"
}

test_sync_without_a_remote_commits_locally_and_links() {
  mk_skill alpha; mkdir -p "$HOME/.claude"
  git -C "$HOME/.agents" init -q -b main
  run sync
  assert_rc 0
  assert_eq "$(git -C "$HOME/.agents" status --porcelain)" ""
  assert_eq "$(git -C "$HOME/.agents" rev-list --count HEAD)" "1"
  assert_link "$HOME/.claude/skills/alpha" "$HOME/.agents/skills/alpha"
}

test_sync_carries_a_new_skill_to_the_other_machine_and_links_it() {
  two_machines
  on a mk_skill beta
  on a run sync; assert_rc 0
  on b run sync; assert_rc 0
  assert_file "$SANDBOX/b/.agents/skills/beta/SKILL.md"
  assert_link "$SANDBOX/b/.claude/skills/beta" "$SANDBOX/b/.agents/skills/beta"
}

test_sync_carries_a_deleted_skill_and_prunes_its_link() {
  two_machines
  on b run sync; assert_rc 0
  assert_link "$SANDBOX/b/.claude/skills/alpha" "$SANDBOX/b/.agents/skills/alpha"
  rm -rf "$SANDBOX/a/.agents/skills/alpha"
  on a run sync; assert_rc 0
  on b run sync; assert_rc 0
  assert_missing "$SANDBOX/b/.agents/skills/alpha"
  assert_missing "$SANDBOX/b/.claude/skills/alpha"
}

test_sync_keeps_edits_made_to_different_skills_on_both_machines() {
  two_machines
  on a mk_skill alpha "edited on a"
  on b mk_skill beta "added on b"
  on a run sync; assert_rc 0
  on b run sync; assert_rc 0
  on a run sync; assert_rc 0
  assert_contains "$(cat "$SANDBOX/b/.agents/skills/alpha/SKILL.md")" "edited on a"
  assert_contains "$(cat "$SANDBOX/a/.agents/skills/beta/SKILL.md")" "added on b"
}

test_sync_conflict_fails_loudly_and_keeps_the_local_version() {
  two_machines
  on a mk_skill alpha "edited on a"
  on a run sync; assert_rc 0
  on b mk_skill alpha "edited on b"
  on b mk_skill gamma
  on b run sync
  assert_rc_nonzero
  assert_contains "$OUT" "both changed"
  assert_contains "$OUT" "skills/alpha/SKILL.md"
  local skill; skill="$(cat "$SANDBOX/b/.agents/skills/alpha/SKILL.md")"
  assert_contains "$skill" "edited on b"
  case "$skill" in *"<<<<<<<"*) fail "conflict markers were left in the skill" ;; esac
  assert_missing "$SANDBOX/b/.agents/.git/rebase-merge"
  assert_missing "$SANDBOX/b/.agents/.git/rebase-apply"
  assert_eq "$(agents_git b status --porcelain)" ""
  assert_eq "$(agents_git b rev-list --count HEAD)" "2"
  # Linking still happens, so new local skills are usable despite the conflict.
  assert_link "$SANDBOX/b/.claude/skills/gamma" "$SANDBOX/b/.agents/skills/gamma"
}

test_sync_fails_when_the_remote_is_unreachable_but_still_links() {
  two_machines
  agents_git b remote set-url origin "$SANDBOX/no-such-remote.git"
  on b mk_skill beta
  on b run sync
  assert_rc_nonzero
  assert_contains "$OUT" "could not reach"
  assert_eq "$(agents_git b status --porcelain)" ""
  assert_link "$SANDBOX/b/.claude/skills/beta" "$SANDBOX/b/.agents/skills/beta"
}

test_sync_dry_run_commits_pushes_and_links_nothing() {
  two_machines
  on a mk_skill beta
  on a run -n sync
  assert_rc 0
  assert_contains "$(agents_git a status --porcelain)" "skills/beta"
  assert_eq "$(git -C "$SANDBOX/remote.git" rev-list --count main)" "1"
  assert_missing "$SANDBOX/a/.claude/skills/beta"
  assert_contains "$OUT" "would commit"
}

# ------------------------------------------------------------------ timer ---

# Puts a fake systemctl first on PATH that only records how it was called.
fake_systemctl() {
  mkdir -p "$SANDBOX/fakebin"
  printf '#!/bin/sh\necho "$@" >> "%s"\n' "$SANDBOX/systemctl.log" > "$SANDBOX/fakebin/systemctl"
  chmod +x "$SANDBOX/fakebin/systemctl"
  PATH="$SANDBOX/fakebin:$PATH"
}

test_timer_on_writes_units_and_enables_the_timer() {
  fake_systemctl
  run timer on
  assert_rc 0
  local units="$HOME/.config/systemd/user"
  assert_contains "$(cat "$units/agents-sync.service")" "ExecStart=$HOME/.agents/bin/agents-sync"
  assert_contains "$(cat "$units/agents-sync.timer")" "OnUnitActiveSec=15min"
  assert_contains "$(cat "$SANDBOX/systemctl.log")" "--user enable --now agents-sync.timer"
}

test_timer_off_disables_the_timer_and_removes_the_units() {
  fake_systemctl
  run timer on
  run timer off
  assert_rc 0
  assert_missing "$HOME/.config/systemd/user/agents-sync.service"
  assert_missing "$HOME/.config/systemd/user/agents-sync.timer"
  assert_contains "$(cat "$SANDBOX/systemctl.log")" "--user disable --now agents-sync.timer"
}

test_timer_on_dry_run_writes_nothing() {
  fake_systemctl
  run -n timer on
  assert_rc 0
  assert_missing "$HOME/.config/systemd"
  assert_missing "$SANDBOX/systemctl.log"
  assert_contains "$OUT" "would"
}

test_timer_on_without_systemd_fails_and_suggests_cron() {
  mkdir -p "$SANDBOX/onlybash"
  ln -s "$(command -v bash)" "$SANDBOX/onlybash/bash"
  PATH="$SANDBOX/onlybash" run timer on
  assert_rc_nonzero
  assert_contains "$OUT" "cron"
  assert_missing "$HOME/.config/systemd"
}

test_timer_needs_on_or_off() {
  fake_systemctl
  run timer
  assert_rc 2
}

# ----------------------------------------------------------------- runner ---

PASSED=0; FAILED=0
for t in $(declare -F | awk '{print $3}' | grep '^test_'); do
  case "$t" in *"$FILTER"*) ;; *) continue ;; esac
  SANDBOX="$(mktemp -d "${TMPDIR:-/tmp}/agents-sync-test.XXXXXX")" || exit 2
  ( setup_env; "$t" ); rc=$?
  if [ "$rc" -eq 0 ]; then PASSED=$((PASSED + 1)); echo "PASS  $t"
  else FAILED=$((FAILED + 1)); echo "FAIL  $t"; fi
  [ -n "$SANDBOX" ] && rm -rf "$SANDBOX"
done
echo
echo "$PASSED passed, $FAILED failed"
[ "$FAILED" -eq 0 ]
