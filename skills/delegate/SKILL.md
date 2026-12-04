---
name: delegate
description: Decide whether to hand a task to another agent CLI (agy/Gemini or zcode/GLM) instead of doing it in the current session, and how. Use when a task needs image generation or native audio/video/image understanding, or is well-scoped and mostly autonomous so Opus or Sonnet need not spend their usage on it, or when the user says "delegate", "hand off to Gemini/GLM", "agy" or "zcode".
---

# Delegate: choose the agent

Route first, then follow the specific skill. Run both through the shared wrapper `~/.agents/bin/delegate`.

| Task | Send to | Skill |
|---|---|---|
| Generate or edit an image | agy (`image-generator` subagent) | `delegate-to-agy` |
| Analyze audio, video, many images, long PDFs | agy | `delegate-to-agy` |
| Well-scoped code work: mechanical refactors, boilerplate, tests to write and run, scripted cleanup, first-pass reading or summaries | GLM (zcode) | `delegate-to-glm` |
| Ambiguous design, architecture, security-sensitive code, final review | Stay in this session | none |
| Work that mixes the above | Split it: delegate each part, integrate and review here | both |

## Wrapper

```bash
~/.agents/bin/delegate <agy|glm> [--model <id>] [--cwd <dir>] [--timeout <sec>] [--expect <file>]... -- "<prompt>"
```

- `--expect` lists output files; the wrapper adds the "wait for subagents" instruction (agy) and exits 3 if a file is missing or empty.
- `--model` is agy only. GLM uses whatever model was last chosen in the zcode TUI.
- agy runs with `--dangerously-skip-permissions`, zcode in `yolo`. Always pass a throwaway or git-tracked `--cwd`.
- If the call is denied, tell the user which permission is needed (see `delegate-to-agy`) and do not work around it.

## After the run

1. Check the exit code and the `ok`/`MISSING` lines.
2. Open or read what was produced: view the image, run the tests, read the diff. An agent's own "done" is not evidence.
3. Report what was delegated, to which model, and what you verified yourself.

Do not delegate secrets or private files unless the user asked for it.
