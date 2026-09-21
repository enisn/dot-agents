---
name: gui-sudo
description: Use when apt/dpkg/systemctl/modprobe or other root commands need a password and the agent has no TTY for sudo. Triggers on sudo password, pkexec, GUI auth, elevate privileges, install packages as root, or "şifre sor" / graphical password prompts.
---

# GUI sudo (pkexec)

When `sudo` fails with `a terminal is required to read the password` or
`a password is required`, do **not** ask the user to paste long commands.
Use a graphical polkit prompt instead.

## Preferred pattern

```bash
pkexec bash -c 'export DEBIAN_FRONTEND=noninteractive; <root-commands>'
```

- `pkexec` opens the desktop password dialog (works from opencode/agent TTY-less shells).
- Keep the inner script non-interactive: `DEBIAN_FRONTEND=noninteractive`, apt `-y`.
- Quote carefully: outer single quotes for `bash -c '...'`; use `'"'"'` if you need a single quote inside.
- Set a generous Bash tool timeout (e.g. 300000–600000 ms); the user may take time to type the password.
- Tell the user briefly: a password window will appear — enter their login password.

## Fallbacks

1. **zenity + sudo -S** (if pkexec missing or policy blocks):

```bash
PASS=$(zenity --password --title='Authentication required') && echo "$PASS" | sudo -S -k true && echo "$PASS" | sudo -S bash -c '<cmds>'
unset PASS
```

Never log or echo the password. Prefer pkexec so the password never enters the shell.

2. If neither GUI works, give the user one short command to run in their own terminal.

## Good practices

- Batch related root work into **one** `pkexec` call (update + install + configure).
- Avoid removing large meta-packages unless intentional; prefer `apt-get install -y` fixes.
- After package changes that touch display managers/drivers, warn that a session restart may occur.
- Verify with non-root checks afterward (`dpkg -l`, `which`, etc.).

## Do not

- Pipe secrets into logs or chat.
- Use `sudo -S` with a password the user typed into the agent chat.
- Hang on interactive `apt`/`dpkg` conffile prompts — always noninteractive or pre-seed.
