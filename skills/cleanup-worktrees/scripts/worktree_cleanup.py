#!/usr/bin/env python3
"""Inspect and clean up git worktrees older than a given number of days."""

from __future__ import annotations

import argparse
import datetime
import os
import subprocess
import sys
import time
from dataclasses import dataclass


@dataclass
class WorktreeInfo:
    index: int
    path: str
    branch: str
    exists: bool
    dirty: str
    commit_ts: int
    commit_date: str
    last_mtime: float
    mtime_date: str
    size_bytes: int
    is_main: bool
    is_current: bool
    will_delete: bool
    reason: str


def format_size(num_bytes: int) -> str:
    if num_bytes <= 0:
        return "0 B"
    units = ["B", "KiB", "MiB", "GiB", "TiB"]
    val = float(num_bytes)
    for unit in units:
        if val < 1024.0 or unit == units[-1]:
            return f"{val:.2f} {unit}" if unit != "B" else f"{int(val)} B"
        val /= 1024.0
    return f"{num_bytes} B"


def get_dir_size(path: str) -> int:
    try:
        out = subprocess.check_output(["du", "-sb", path], text=True).strip()
        return int(out.split()[0])
    except Exception:
        return 0


def get_latest_mtime(path: str) -> float:
    latest = 0.0
    for root, dirs, files in os.walk(path):
        dirs[:] = [d for d in dirs if d != ".git"]
        for name in files:
            fp = os.path.join(root, name)
            try:
                mt = os.lstat(fp).st_mtime
                if mt > latest:
                    latest = mt
            except OSError:
                pass
    return latest


def parse_worktrees(days: float, excludes: list[str]) -> list[WorktreeInfo]:
    now = time.time()
    cutoff = now - (days * 86400.0)
    cwd_real = os.path.realpath(os.getcwd())

    out = subprocess.check_output(["git", "worktree", "list", "--porcelain"], text=True)
    blocks = [b.strip() for b in out.strip().split("\n\n") if b.strip()]

    results: list[WorktreeInfo] = []
    for idx, block in enumerate(blocks, start=1):
        wt_path = ""
        branch = ""
        for line in block.splitlines():
            if line.startswith("worktree "):
                wt_path = line[9:]
            elif line.startswith("branch "):
                branch = line[7:].replace("refs/heads/", "")
            elif line == "detached":
                branch = "(detached)"

        exists = os.path.exists(wt_path)
        is_main = idx == 1
        is_current = os.path.realpath(wt_path) == cwd_real if exists else False

        commit_ts = 0
        commit_date = "N/A"
        dirty = "MISSING"
        last_mtime = 0.0
        mtime_date = "N/A"
        size_bytes = 0

        if exists:
            try:
                res = subprocess.check_output(
                    ["git", "-C", wt_path, "log", "-1", "--format=%ct|%ci"],
                    text=True,
                ).strip()
                ts_str, ci_str = res.split("|", 1)
                commit_ts = int(ts_str)
                commit_date = ci_str
            except Exception:
                commit_date = "N/A"

            try:
                st = subprocess.check_output(
                    ["git", "-C", wt_path, "status", "--porcelain"],
                    text=True,
                ).strip()
                dirty = "DIRTY" if st else "clean"
            except Exception:
                dirty = "error"

            last_mtime = get_latest_mtime(wt_path)
            if last_mtime > 0:
                mtime_date = (
                    datetime.datetime.fromtimestamp(last_mtime)
                    .astimezone()
                    .strftime("%Y-%m-%d %H:%M:%S %z")
                )
            size_bytes = get_dir_size(wt_path)

        basename = os.path.basename(wt_path.rstrip("/"))
        excluded = any(
            ex in (wt_path, basename, branch)
            for ex in excludes
        )

        if is_main:
            will_delete = False
            reason = "Ana repo"
        elif is_current:
            will_delete = False
            reason = "Aktif worktree"
        elif excluded:
            will_delete = False
            reason = "Hariç tutuldu"
        elif not exists:
            will_delete = True
            reason = "Diskte yok (prune)"
        elif (commit_ts < cutoff) and (last_mtime < cutoff):
            will_delete = True
            reason = f">{days:g} gün eski"
        else:
            will_delete = False
            reason = f"<{days:g} gün yeni"

        results.append(
            WorktreeInfo(
                index=idx,
                path=wt_path,
                branch=branch,
                exists=exists,
                dirty=dirty,
                commit_ts=commit_ts,
                commit_date=commit_date,
                last_mtime=last_mtime,
                mtime_date=mtime_date,
                size_bytes=size_bytes,
                is_main=is_main,
                is_current=is_current,
                will_delete=will_delete,
                reason=reason,
            )
        )
    return results


def print_table(items: list[WorktreeInfo]) -> None:
    print(
        "| # | Branch | Diskteki Konum | Son Dosya Değişikliği | Son Commit Tarihi | Git Durumu | Boyut | Silinecek mi? |"
    )
    print("|---:|---|---|---|---|---|---:|---|")
    for w in items:
        mark = f"**Evet** ({w.reason})" if w.will_delete else f"Hayır ({w.reason})"
        print(
            f"| {w.index} | `{w.branch}` | `{w.path}` | `{w.mtime_date}` | `{w.commit_date}` | `{w.dirty}` | {format_size(w.size_bytes)} | {mark} |"
        )
    total_del = sum(1 for w in items if w.will_delete)
    dirty_del = sum(1 for w in items if w.will_delete and w.dirty == "DIRTY")
    reclaimable = sum(w.size_bytes for w in items if w.will_delete)
    print()
    print(
        f"Özet: Toplam {len(items)} worktree | Silinecek: {total_del} ({dirty_del} DIRTY) | Tahmini kazanılacak alan: {format_size(reclaimable)} ({reclaimable:,} B)"
    )


def delete_worktrees(items: list[WorktreeInfo]) -> int:
    targets = [w for w in items if w.will_delete]
    if not targets:
        print("Silinecek worktree yok.")
        return 0

    reclaimed = 0
    for w in targets:
        if w.exists:
            res = subprocess.run(
                ["git", "worktree", "remove", "--force", w.path],
                capture_output=True,
                text=True,
            )
            if res.returncode == 0:
                reclaimed += w.size_bytes
                print(f"OK | {format_size(w.size_bytes)} | {w.path}")
            else:
                print(f"ERR | {w.path} | {res.stderr.strip()}", file=sys.stderr)
        else:
            print(f"MISSING (prune edilecek) | {w.path}")

    subprocess.run(["git", "worktree", "prune"], check=True)
    print(
        f"\nToplam kazanılan alan: {format_size(reclaimed)} ({reclaimed / 1e9:.2f} GB / {reclaimed:,} B)"
    )
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="Dry-run and cleanup old git worktrees.")
    parser.add_argument("--days", type=float, default=1.0, help="Age threshold in days (default: 1)")
    parser.add_argument(
        "--exclude",
        action="append",
        default=[],
        help="Branch name, folder name, or full path to exclude (repeatable)",
    )
    parser.add_argument(
        "--delete",
        action="store_true",
        help="Actually delete marked worktrees (default is dry-run)",
    )
    args = parser.parse_args()

    items = parse_worktrees(days=args.days, excludes=args.exclude)
    if args.delete:
        return delete_worktrees(items)
    print_table(items)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
