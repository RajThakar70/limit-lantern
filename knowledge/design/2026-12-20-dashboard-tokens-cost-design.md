---
type: design
summary: "Dashboard: a colour per limit line, token and API-value tiles from local logs, and visual polish"
updated: 2026-12-20
status: built
stage: none
---
# Dashboard colours, token and cost tiles, polish

## Goal
The owner saw token and cost figures in T3 Code and wants the same kind of detail in Limit Lantern, plus
clearer charts: every limit line was drawn in the same colour once Claude Max added a third limit.
They want it as extra information, not for a decision, so it stays small.

T3 Code runs the agent sessions itself, so each turn reports its tokens and (Claude) a dollar cost. Limit
Lantern doesn't run sessions; it reads the Claude Code and Codex logs on this Mac, which hold tokens and
model per reply but no cost. Cost is therefore estimated: tokens × the model's API price.

## Approaches
- **Estimate from local logs with a built-in price list (chosen).** Uses the token reading that already exists;
  works offline; prices need an update when models change.
- Fetch prices from a public price list at run time: always current, but a new network dependency for a nice-to-have.
- Read cost from the provider: neither claude.ai nor Codex exposes per-session cost for subscriptions.

## Design
- **Limit chart colours:** every line takes `Theme.Colors.series(index)`; each palette gets six distinct series
  colours (no grey), so no two of up to six lines match; a soft, unstacked fill under each recorded line.
- **Tiles** (2×2 grid, large numbers) on the Claude and Codex tabs, above the charts, only when local logs exist: tokens today,
  API value today, API value over 30 days against the plan's monthly price, and share of input served from cache.
- **API value** = input × input price + cached × cache-read price + output × output price.
  Models without a price count tokens only; a tile footnote says when some tokens have no price. Never a guessed price.
- **Plan price:** Claude's tier comes from the usage response (`cedar_ember.event_props.tier`, e.g. `claude_max_5x`),
  which also makes the plan label "Max 5x". Pro $20, Max 5x $100, Max 20x $200; Codex Plus $20, Pro $200.
  Unknown plan: the tile shows the 30-day value without the comparison.
- **Tokens chart:** a Tokens / Cost switch; axis, caption, footnote and tooltip follow the chosen unit.
- **Polish:** more room between cards and larger numbers on the new tiles. (Icon section headers dropped to keep it small.)

Prices per 1M tokens (input / cache read / output), checked 2026-12-20:
Claude Fable 5.2 8 / 0.20 / 40, Opus 5.5 4 / 0.20 / 20, Sonnet 5.5 2 / 0.10 / 10, Sonnet 5 2 / 0.20 / 10,
Haiku 5.5 0.10 / 0.01 / 0.50 (claude-api reference); GPT-6.3 Astra 8 / 0.40 / 40, GPT-6.2 Sol 2 / 0.10 / 10,
GPT-6 Luna 0.10 / 0.01 / 0.50 (developers.openai.com/api/docs/pricing).

## Layout (owner approved a mockup, 2026-12-20)
Account tab, top to bottom: header; free-reset banner; limits side by side (`LimitColumn`, 2 or 3 a row; the
forecast line under each); token tiles in one row (the window is never narrow enough to need two); All limits chart full width;
Daily use by model (lines with dots, unused models hidden) beside Usage by product (donut with the legend
beside it); This week with the last 5 session peaks in the same card; Tokens on this Mac.
Removed: the Activity grid (said nothing the charts don't), the separate 5-hour sessions card, and the
full-width limit row. Each Dashboard limit bar keeps the white pace tick at the share of the window's time
gone (fill past it = using faster than evenly); the popover bars have it too since 2026-12-22. Bars turn warning at 70% and
critical at 90%. In All limits the first line takes the provider's colour and the palette colour nearest it
is skipped; a chart with four or more limits has no soft fills. A provider error without an expired sign-in
offers "Settings", not "Sign in".
Toolbar icons share one size, colour and square; the bell is raised while Notifications is open.

## Non-goals
claude.ai chats and Antigravity (no local logs); context-window fill per session; editable prices.

## Verification
Unit tests for the cost sum, unknown models and plan parsing; the owner checks the look in the app
(no UI driving on the owner's Mac).
