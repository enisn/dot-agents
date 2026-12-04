---
name: remote-desktop-lock
description: Use when needing to lock or unlock this machine's desktop session over SSH — e.g. before/after driving the GUI with xdotool for a task that needs real screen input, or when asked to lock/unlock the screen remotely.
---

# Remote Desktop Lock

## Overview
This machine (Linux Mint Cinnamon, seat0/tty7) uses cinnamon-screensaver. GUI automation (xdotool clicks) fails silently while the screen is locked — the lock screen grabs all input even though `import -window <id>` screenshots of windows underneath still succeed, which makes the failure easy to misdiagnose as a bad click coordinate. Unlock before driving the GUI; lock again when done.

## Commands

Find the graphical session ID first (usually `c2`, but confirm — it can change across logins):
```bash
loginctl list-sessions --no-legend   # look for the seat0 / tty7 row
```

**Unlock:**
```bash
loginctl unlock-session <session-id>
```

**Lock:**
```bash
DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus cinnamon-screensaver-command -l
```

**Check lock state:**
```bash
DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus dbus-send --session --print-reply \
  --dest=org.cinnamon.ScreenSaver /org/cinnamon/ScreenSaver org.cinnamon.ScreenSaver.GetActive
```
Returns `boolean true` (locked) or `boolean false` (unlocked).

## Gotcha
`loginctl lock-session <id>` sends the logind Lock signal, but cinnamon-screensaver doesn't reliably act on it — it can leave the session unlocked. Always confirm with `GetActive` after locking, and use `cinnamon-screensaver-command -l` (not `loginctl lock-session`) as the reliable lock method. `loginctl unlock-session`, by contrast, does reliably unlock.
