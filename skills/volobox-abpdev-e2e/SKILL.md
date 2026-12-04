---
name: volobox-abpdev-e2e
description: Run Volobox locally with the abpdev CLI and validate a change end to end in a real browser (Playwright) against the local dev database, seeding users/permissions/data as needed, then put screenshots in the PR. Use when asked to run the app, test/verify a feature end to end, check a UI change in the browser, or prepare PR screenshots in the volobox repo.
---

# Volobox: abpdev run + real-browser e2e validation

This machine's Volobox dev setup, as learned in practice. It **overrides** the repo's
"attach to the ABP Studio Solution Runner, never start hosts" rule for this user: here the
user runs the app with `abpdev`, and the local database is a disposable dev sandbox where
seeding data, creating users, and granting permissions are all allowed.

Also read the repo's `.agents/skills/volobox-feature-testing/SKILL.md` for selector
discipline and report format; its "don't start hosts" and "shared data" rules are
relaxed by this skill.

## Secrets: abpdev.yml

- `abpdev.yml` (repo root) holds the connection string, the ABP license, and cloud/GitHub keys.
  It is gitignored and **must stay gitignored**. Never `cat`/`sed` it to the terminal, never copy
  its values into files, commits, PR text, or skills. Read single keys programmatically
  (e.g. a Python regex) and pass them straight into a subprocess env.
- The connection string is **not** in `appsettings.json`; abpdev injects it. Postgres runs in the
  `tmp-pgvector` container (host port 5433, database `Taskever`); use
  `docker exec tmp-pgvector psql -U postgres -d Taskever -At -c "…"` for SQL. Redis: `tmp-redis`.

## Running the app

Commands need `dangerouslyDisableSandbox: true` (runner daemon, ports, docker).

1. `abpdev ps` — is anything already running? `abpdev ps -a` includes exited/failed apps;
   `abpdev ps -a --json` gives pids, target paths, and per-app `logFilePath`.
2. Keep AbpDevTools current (`dotnet tool update -g AbpDevTools`; package id `abpdevtools`).
   From 3.0.2, discovery ignores `.claude/worktrees/*`, so running from the repo root is safe
   (it finds 6 csproj and 3 npm apps). Older versions (3.0.0) also started every worktree copy
   (extra hosts, React servers, and DbMigrators on the same database); if an old version does that,
   `abpdev stop -a --force`. To check discovery without starting anything:
   `abpdev run . -d --skip-migrate --skip-check-libs -p zz-no-such-project-zz` prints the counts and
   "No runnable application selected."
3. Fresh checkout or worktree: run `abp install-libs` from its root first. Without it
   `abpdev run` warns "missing wwwroot/libs" for `Volo.Volobox.HttpApi.Host` and, when it cannot prompt,
   skips installing them (the `/Account` Razor UI then lacks its client libraries). Alternatively pass
   `-i`/`--install-libs` to `abpdev run`. It needs ABP commercial package access; a failure there can be
   missing credentials rather than a code problem.
4. Start the API host (from the root on 3.0.2+, or scoped to its folder):
   `abpdev run src/Volo.Volobox.HttpApi.Host --yml /home/enisn/Documents/Projects/volobox/abpdev.yml -a -d --skip-migrate`
   (drop `--skip-migrate` only when migrations must run). Poll `abpdev ps` until
   `readiness=Ready` on `https://localhost:44378`. Logs: `abpdev logs Volo.Volobox.HttpApi.Host -n 100`
   or the `logFilePath` from the JSON.
5. React: on 3.0.0 the runner's npm app often ended `Failed to start` (not rechecked on 3.0.2) because it resolves `./react` relative to
   its own data directory. Run Vite directly as a background Bash job instead:
   `cd react && npm run dev -- --port 5173 --strictPort` (run_in_background). It proxies to the host.
6. Health: `curl -s -o /dev/null -w "%{http_code}" http://localhost:5173/` and
   `curl -sk https://localhost:44378/.well-known/openid-configuration` both 200.
7. If Vite/typecheck report unresolved packages (`livekit-client`, `@noble/hashes`, …), `node_modules`
   is stale: `cd react && npm ci`.
8. Killing the runner daemon: find the exact pid with
   `ps -eo pid,args | awk '$2 ~ /abpdev$/ && $3=="__runner" {print $1}'`. Never `pkill -f "abpdev __runner"`
   — the pattern matches your own shell and kills it.
9. Stop when done if the user wants: `abpdev stop -a --force`, and stop the Vite background job.

## Backend tests that need the license

EF Core integration tests crash the test host ("Test host process crashed", no output) without
`AbpLicenseCode`. Pass **only** that variable from `abpdev.yml` (passing all of them breaks
`VoloboxBlobStoringModule` with the R2 settings), e.g. a Python wrapper that regex-reads the one key
and calls `dotnet test … --filter …` with it in `env`.

## Browser e2e with Playwright

- Template helpers: `templates/e2e-lib.tmp.mjs` (sign-in, token capture, `api()` calls) and
  `templates/example-verify.tmp.mjs`. Copy them into `react/` as `*.tmp.mjs` (imports of
  `@playwright/test` resolve from the script's folder), run with `node`, delete them afterwards.
- Sign-in flow: the SPA landing shows a **Login** button (Turkish: **Giriş yap**) → `/Account/Login`
  → fill `LoginInput.UserNameOrEmailAddress` / `LoginInput.Password` in a retry loop (a dev helper
  pre-fills admin and races typing) → submit → wait to return to `http://localhost:5173`.
- Accounts: `admin` / `1q2w3E*`. The DB may have only `admin` and `enisn`; create test users instead of
  using `enisn`.
- The access token is not in web storage; capture `Authorization: Bearer …` from the page's own
  requests (the helper does this) and call APIs with `fetch` inside the page.
- Screenshots and state go to the session scratchpad, never `react/e2e/.output` (wiped each run).
- Use `exact: true` for tab names — workbench tab titles contain page names ("E2E-TEST Stats Shared"
  matches `Stats`).
- Deterministic context: set `timezoneId` (e.g. `Europe/Istanbul`) so calendar buckets and relative
  dates are predictable; `colorScheme: 'dark'` for dark mode; `viewport: {width: 390, height: 844}`
  for narrow, and assert `document.documentElement.scrollWidth - innerWidth <= 1`.
- Language comes from a saved per-user preference, not localStorage: as the **test** user call
  `PUT /api/app/me/language {"language":"tr"}`, reload, verify, then set it back to `en`.
- Look at the screenshots yourself (Read the PNGs) before trusting PASS lines; layout and formatting
  problems are found there.

## Seeding test data (allowed here)

- Prefix everything `E2E-TEST` / user names `e2e.*`.
- Users: `POST /api/identity/users` `{userName,name,surname,email,password,isActive:true,lockoutEnabled:false,roleNames:[]}`
  (as admin); `GET /api/identity/users/by-username/{name}` makes it idempotent. New users get a
  personal assistant agent automatically.
- Permissions per user: `PUT /api/permission-management/permissions?providerName=U&providerKey={userId}`
  `{"permissions":[{"name":"Volobox.Workflows","isGranted":true}]}`.
- Workflows: `POST /api/app/workflow-definition`; shared workflows need an agent with
  `AutonomousEnabled` — if the only shared agent lacks it, flip it in SQL for the create call and restore
  the original values right after. Public: `PUT …/{id}/public {isPublic:true}`; members:
  `POST …/{id}/members {principalType:0, principalId, role}` (Viewer=1 … Admin=4).
- Bulk historical data (runs, AI usage facts, …) that would otherwise need real LLM runs: insert with
  SQL in one transaction (`docker cp` a `.sql` file, `psql -v ON_ERROR_STOP=1 -f`). Inspect
  `information_schema.columns` for NOT NULL columns and copy enum values from existing rows. Use
  recognizable fixed ids so the data can be found and removed later, and choose values whose totals you
  can compute by hand, then assert those exact totals in the browser.
- Check the schema matches the branch before seeding:
  `select "MigrationId" from "__EFMigrationsHistory" order by 1 desc limit 3` vs the newest file in
  `src/Volo.Volobox.EntityFrameworkCore.Migrations/Migrations/`.
- Heavy chat data: the repo's opt-in `VoloboxConversationBenchmarkDataSeedContributor` seeds
  `[PERF-BENCHMARK] Team/Agent …` chats for one user (default `admin`). `abpdev migrate . -a` (run from the
  checkout root; it loads that root's `abpdev.yml`) passes the caller's environment to the DbMigrator, so prefix
  it with `env Volobox__ConversationBenchmarkSeed__Enabled=true
  Volobox__ConversationBenchmarkSeed__Confirmation=VOLOBOX_CONVERSATION_BENCHMARK
  Volobox__ConversationBenchmarkSeed__IsolationConfirmed=true` plus the `Team…`/`Agent…` count keys.
  It is deterministic and incremental (a re-run with bigger counts tops up the same chats), capped at
  100,000 messages per family; ~29k messages took ~80 s. `migrate` ignores `-p` and always runs the migrator.
  The seeded chats have the target user as the only member, and every message shares revision 1, so the
  first offline catch-up in one answers `resetRequired`. Remove them with a DO block that deletes from
  every base table with a `ConversationId` column, then the conversations, matched by the title prefix.
- Live multi-user traffic: the Meridian Works demo seed (`Volobox__DemoSeed__Enabled=true`,
  `…Confirmation=MERIDIAN_WORKS`, `…IsolationConfirmed=true`; 25 `name.surname` accounts, and it uploads demo
  files to the configured blob store) plus `tools/Volo.Volobox.LoadSimulator` with `Simulation__Enabled=true`
  on the host. It creates sign-in accounts, so leave running it to the user.

## PR with screenshots

- Branch off `dev` (never commit to `dev`), commit, push, `gh pr create`.
- Do not commit screenshots into the feature branch, and do not push an assets branch either. Upload them
  as GitHub user-attachments with the `github-pr-screenshots` skill (a signed-in browser session; `gh`
  cannot upload images) and embed the returned `https://github.com/user-attachments/assets/...` URLs.
- The PR body lists what was verified (pass table), accounts/roles used, seeded data, and anything not
  verified.

## Report back

What ran and how, pass/fail per flow with screenshot names, findings, data left in the dev DB (and how
to remove it), processes left running.
