---
name: github-pr-screenshots
description: Put screenshots into a GitHub pull request body as user-attachments (github.com/user-attachments/assets/...) uploaded through a signed-in browser, instead of pushing an assets branch. Use whenever a PR in any repository should show screenshots or images.
---

# Screenshots in a GitHub PR body

The user's standing preference, for every repository: screenshots in a PR are GitHub
user-attachments, never images pushed to a separate assets branch (no `pr-assets/...` branches).

`gh` and the GitHub REST API cannot upload user-attachments; GitHub accepts that upload only from a
signed-in browser session. `upload.mjs` in this folder drives a visible Chromium window with its own
persistent profile (`~/.local/share/claude-github-browser`, mode 0700). The user signs in to GitHub in
that window the first time (Claude never types the password); later runs reuse the session.

## Procedure

1. Create the PR first (`gh pr create`); the upload goes through that PR's page.
2. Upload the images (runs `headless: false`, so it needs the desktop display; start it in the
   background so the user can sign in if asked):

   ```bash
   cd ~/.claude/skills/github-pr-screenshots && DISPLAY=:0 node upload.mjs --repo owner/name --pr 123 --out /path/to/scratchpad/attachments.json shot1.png shot2.png
   ```

   If the profile is not signed in, the window opens on GitHub's sign-in page and the script waits
   (`--login-timeout`, default 900 s). Tell the user to sign in in that window.
3. The script waits for the PR page to hydrate (`load` plus `--hydrate-seconds`, default 10; attaching
   earlier times out with no URL, and `networkidle` never settles on GitHub), then attaches each file to
   the PR's new-comment box: through the form's `input[type=file]` when it has one (older markup), else
   through the "Paste, drop, or click to add files" button and the file chooser it opens (the React box
   has no file input). It reads the `user-attachments/assets/...` URL GitHub inserts (up to 240 s per
   file), then clears the box, also when it fails. The comment is never submitted. Output: JSON
   `[{ "file": "name.png", "url": "https://github.com/user-attachments/assets/..." }]`.
4. Write the PR body with those URLs (`![alt](url)` or `<img src="url" width="...">`) and update it with
   `gh pr edit <n> --body-file body.md`. `gh pr edit` often fails on the GraphQL "Projects (classic) is
   being deprecated" error; then use REST: `gh api -X PATCH repos/owner/name/pulls/<n> -F "body=@body.md"`.
5. Check `gh api repos/owner/name/issues/<n>/comments --jq length` did not grow: the scratch comment must
   never be posted.

## Notes

- Attachments uploaded against a private repository are only visible to people with access to it.
- Treat the profile as the user's GitHub session: never sign out, change settings, or act beyond the
  upload. Do not copy cookies out of it.
- `playwright-core` is installed in this folder at the version matching the Chromium build in
  `~/.cache/ms-playwright`. If launching fails with a missing browser, install the matching browser with
  `npx playwright-core install chromium` from this folder.
- When GitHub writes `<!-- Failed to upload "name" -->` into the box, the script removes that marker and retries the file (three attempts), then stops with `Upload failed three times: name`. A run that was killed mid-way can leave uploaded `<img>` lines as an unsent draft in the PR's comment box: run the script again for the missing files (it clears the box when it ends) and check the comment count did not grow.
- If GitHub's PR page markup changes, the script stops with an error naming what it could not find (no
  comment box, or neither a file input nor the add-files button, or no file chooser on click). Open the
  PR in the window and inspect the new-comment form: the script needs its `textarea` plus either an
  `input[type=file]` in the same form or a button whose name matches `/click to add files/i`.
