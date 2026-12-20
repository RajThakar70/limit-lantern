---
type: note
summary: Provider endpoints, auth, Antigravity CLI parsing and local CLI logs
updated: 2026-12-17
module: providers
---
# Provider endpoints

Spike notes, 2026-11-26. Sign-in in the app's `WKWebView` plus `URLSession` requests work for
all three (tested by the owner). Sample responses (redacted, trimmed) are in [fixtures/](../fixtures/).
CONFIRMED = called from a signed-in browser. DOCS = CodexBar's docs only, not called.

Never call redeem/consume endpoints: the app is read-only.

## Supported providers

| Provider | Source | Auth | Status |
|---|---|---|---|
| Claude | claude.ai web endpoints | WebKit session cookies | Active |
| Codex | chatgpt.com backend endpoints | Session cookie plus Bearer token | Active |
| Antigravity | Local agy CLI JSON output | Local agy sign-in | Active |
| Cursor | cursor.com web endpoint | WebKit session cookies | Hidden (code kept) |

## Codex (chatgpt.com), CONFIRMED on Plus

Auth: the session cookie alone gets **401**. First `GET /api/auth/session` (cookie), take
`accessToken`, then send `Authorization: Bearer <token>`.

Since 2026-12-18 the web `accessToken` can get **401** on `wham/usage` while `/api/auth/session` still
returns 200. Then the app falls back to Codex's own token, `tokens.access_token` in `~/.codex/auth.json`
(read only, never refreshed or written, so Codex stays logged in), sent without cookies.
"Sign-in expired" shows only when both tokens are refused.

- `GET /backend-api/wham/usage`: `plan_type`, `rate_limit.primary_window` (5-hour) and
  `secondary_window` (weekly): `used_percent` (0-100), `limit_window_seconds`, `reset_at`
  (Unix seconds); `credits.balance` (string); `rate_limit_reset_credits.available_count`
- `GET /backend-api/wham/rate-limit-reset-credits`: `credits[]`: `reset_type`, `status`,
  `granted_at`, `expires_at`, `title`

## Extra reads for account info, CONFIRMED

- Claude `GET /api/account`: `email_address`, `display_name`. Usage response also has
  `seven_day_breakdown.rows[]` (`display_name` = product, `percent` of what was used) and `spend`.
  No per-model split; `limits[].scope` is null here.
- Codex email: `user.email` in `/api/auth/session`.
  `GET /backend-api/wham/usage/daily-token-usage-breakdown`: 30 days, `data[].date`,
  `models[].{model,credits}` (`units: percent`, meaning undocumented), `product_surface_usage_values`
  (per product; the app shows the last 7 days as shares).
- Cursor `GET /api/auth/me`: `email`, `name`.

## Claude (claude.ai), CONFIRMED on Pro and Max 5x

Auth: signed-in cookies (CodexBar says `sessionKey` is enough; test in the app).

- `GET /api/organizations`: `uuid`, `capabilities` (e.g. `claude_pro` = plan)
- `GET /api/organizations/{uuid}/usage?cedar_ember=1`
  - `limits[]`: `kind` (`session`, `weekly_all`, ...), `percent` (0-100), `resets_at`.
    Prefer this over the top-level `five_hour` / `seven_day` objects.
    Max adds `weekly_scoped` with `scope.model.display_name` (`Fable`); shown as "Fable · Weekly".
  - `cedar_ember.grants[]` = free resets: `type`, `resets_left`, `ends_at`, `paused`, `usable_now`, `label`.
    `type` is only `full`; the model is in `label` ("one Fable reset for Max…"), shown as "Fable reset".
  - `cedar_ember.event_props.tier` (`claude_max_5x`, `claude_max_20x`, `claude_pro`) names the plan tier; shown as "Max 5x".
  - `extra_usage`, `spend`: paid extra usage
  - Other code-named keys appear and are mostly null; ignore unknown keys.
- `GET /api/organizations/{uuid}/overage_spend_limit`: returned null here

## Antigravity

Run `agy usage --json` using the CLI’s own sign-in. Search `~/.local/bin`, `/opt/homebrew/bin`,
then `/usr/local/bin`. Disable auto-update for this invocation. Missing CLI prompts installation.
A nonzero exit or non-`SUCCESS` status prompts sign-in. A 90-second timeout or output over 1 MiB
counts as a request failure and preserves the last good snapshot.

Read `command.data.groups[].name` and each group’s `buckets[]`. Show `window` values `5h` before
`weekly`. Store one minus `remaining_fraction` as usage. Missing fractions and ISO 8601
`reset_time` values stay unknown. See [sample output](../fixtures/agy-usage.json).

Google’s [FAQ](https://antigravity.google/docs/faq/) permits supported CLI use and prohibits
direct reuse of Antigravity credentials in third-party tools. Never extract tokens. Review the
[terms for the applicable plan](https://antigravity.google/docs/plans/) before distribution.

## Cursor (cursor.com), CONFIRMED on Free

Auth: signed-in cookies (CodexBar names `WorkosCursorSessionToken`).

- `GET /api/usage-summary`: `membershipType`, `billingCycleStart`, `billingCycleEnd`,
  `individualUsage.plan` (`used`, `limit`, `totalPercentUsed`), `individualUsage.onDemand`
- Paid-plan values and money units are unverified (free account has all zeros).
- No free resets seen.

Sources: openai/codex `codex-rs/backend-client`; steipete/CodexBar `docs/`.

## Local CLI logs (checked 2026-11-26, field names only)

- `~/.claude/projects/**/*.jsonl`: token counts per message. No limit percentages.
- `~/.codex/sessions/**/*.jsonl`: token counts, and `payload.rate_limits` as the server reported it at
  each response on this Mac.
- Neither sees phone, web or other machines until (Codex) the next response here. So never use logs
  for limit percentages; only possibly for tokens and cost of local sessions.
