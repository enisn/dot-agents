---
name: crm-dashboard
description: >-
  Generate an interactive standalone Volobox CRM & Gmail dashboard artifact
  combining live CRM deals, recent activities, and matched Gmail customer
  threads. Triggered via /crm-dashboard or when the user asks to open or refresh
  their CRM and email tracking dashboard.
---

# CRM & Gmail Dashboard (`/crm-dashboard`)

Pull fresh data from **Volobox CRM** (`volobox_volobox` MCP) and **Gmail** (`gmail` CLI), match customer email threads with CRM deals, and render an interactive standalone side-pane HTML dashboard artifact (`crm-gmail-dashboard.html`).

> Read `~/.gemini/antigravity/builtin/skills/generative_ui/SKILL.md` before writing the HTML artifact so theming, responsive layout, and artifact metadata match Antigravity standards. Follow the HTML/CSS patterns below directly without running external `npx` CLI lookups so scheduled runs stay fast and self-contained.

## Step 1: Fetch Live Data in Parallel

Run these read-only calls in parallel:

1. **Volobox CRM (via `volobox_volobox` MCP, `appKey: "volobox-crm"`):**
   - `volobox_get_my_profile` — get the user's UUID and email.
   - `volobox_read_app_action` with `{ "appKey": "volobox-crm", "action": "app-members" }` — map owner UUIDs to display names.
   - `volobox_query_app_records` on `entity: "Deal"` (`mode: "list"`, `sortBy: "updatedAt"`, `descending: true`, `take: 50`, fields: `["id", "name", "stage", "plan", "seats", "company.name", "contact.fullName", "owner", "followUpAt", "lastActivity", "activityCount", "nextStep", "value", "updatedAt"]`).
   - `volobox_query_app_records` on `entity: "Activity"` (`mode: "list"`, `sortBy: "createdAt"`, `descending: true`, `take: 50`, fields: `["id", "subject", "kind", "status", "done", "deal", "deal.name", "contact.fullName", "dueOn", "dueAt", "completedOn", "notes", "createdAt"]`).
   - `volobox_query_app_records` on `entity: "Contact"` (`mode: "list"`, `take: 50`, fields: `["id", "fullName", "email", "company.name"]`).

2. **Gmail (via `gmail` CLI — strictly `readonly`):**
   - `gmail readonly threads "in:inbox -category:promotions -category:social" --max 25`
   - `gmail readonly threads "in:sent newer_than:21d" --max 20`
   - `gmail readonly search "newer_than:30d -category:promotions -category:social -from:noreply -from:no-reply -from:notifications@github.com -from:posthog" --max 30`
   - For any active customer threads whose last sender/status isn't obvious from snippets, inspect with `gmail readonly get-thread <THREAD_ID>`.

*(If `volobox_volobox` MCP is unavailable, fall back to `~/.agents/skills/volobox-crm/SKILL.md` REST API instructions.)*

## Step 2: Match Emails ↔ CRM Deals & Classify Status

Match Gmail threads to CRM deals by contact email, contact name, domain, or company name. Classify each matched thread:
- **Bizden Cevap Bekleyen (`need_reply`):** Last message is from the customer and unanswered (highest priority).
- **Bizim Cevap Beklediğimiz (`waiting_them`):** Last message is from the user; waiting for customer response.
- **Yakında Dürtülecek (`poke_soon`):** Recent setup/demo/meeting done or follow-up due soon with no recent email nudge.
- **Diğer / Kapalı (`owner_handling` / `lost`):** Handled by another teammate or marked Lost/Won in CRM.

Also flag any CRM anomalies (e.g., duplicate deals for the same company, overdue/today `followUpAt` dates, or recent emails not yet logged as CRM activities).

## Step 3: Build Standalone HTML Artifact (`crm-gmail-dashboard.html`)

Write a self-contained HTML artifact at `<Artifact Directory Path>/crm-gmail-dashboard.html` with `ArtifactMetadata: { UserFacing: true, RequestFeedback: false, Summary: "..." }`:

- **Styling & Theme:** Load `<script src="https://www.gstatic.com/antigravity/web/dev/tailwindcss.min.js"></script>`. Use `bg-[var(--background)]` page canvas, `bg-[var(--card)] border border-[var(--card-border)]` cards, and only Antigravity semantic CSS variables (`--foreground`, `--muted-foreground`, `--primary`, `--border`, `--success`, `--warning`, `--error`, `--link`, `--chart-1..6`). Never hardcode light/dark colors.
- **Layout:**
  - Header with snapshot timestamp + quick links to Volobox CRM Deals and Gmail.
  - 4-card KPI strip: *Bizden Cevap Bekleyen*, *Bizim Cevap Beklediğimiz*, *Aktif CRM Pipeline*, *Bugün Girilen Aktivite*.
  - Accessible 3-tab interface (`role="tablist"`, `aria-selected`, `hidden="until-found"`):
    1. **Mail ↔ Deal Eşleşmeleri:** Master-detail view showing matched deal cards on the left and full deal info + Gmail summary + CRM activity timeline + direct links (`CRM Deal ↗`, `Gmail Thread ↗`) on the right.
    2. **Tüm CRM Pipeline:** Searchable, stage/owner-filterable responsive table (`@container` stacked cards on narrow screens) with test-record hide toggle and highlighted today/overdue follow-ups.
    3. **Son Aktiviteler:** Searchable, kind-filterable chronological activity feed.
- **Security:** Render all CRM/email strings via `textContent` (never interpolate untrusted text into `innerHTML`).

## Step 4: Deliver Concise Morning/On-Demand Briefing

Do **not** embed the full dashboard inline with `<agent-embed>` (keep it standalone in the side pane). In your chat reply:
1. Link directly to `[crm-gmail-dashboard.html](file:///.../crm-gmail-dashboard.html)`.
2. Give a brief Turkish summary covering only actionable highlights:
   - Bizden cevap bekleyen müşteriler (varsa)
   - Bugün follow-up zamanı gelen deal'ler
   - CRM'e işlenmemiş yeni e-posta hareketi (varsa)

## Team Notifications (Volobox Chat)

When sending a CRM-related message or alert to the team on Volobox, use the **`Volobox🥷🏻 Frontier Team`** channel:
- **Conversation ID:** `3a25249f-dea1-42d6-abb4-7c2dac2f5f57`
- **MCP Action:** `volobox_call_action` with `id: "conversations.conversationMessaging.send"` and `body: { "conversationId": "3a25249f-dea1-42d6-abb4-7c2dac2f5f57", "body": "...", "mentionedUserIds": [...] }`
- **User Mentions:** Always format mentions in `body` as **`<@USER_UUID>`** (e.g. `<@3a21ce74-ab9b-c90c-72cc-ae0bda5e1a2a>`) **and** pass the same UUIDs in `mentionedUserIds`. Never use plain `@Display Name`.
