# Antigravity, hide Cursor, "% left" bars (design, 2026-12-16)

## Why
The owner now pays for Antigravity and no longer uses Cursor. The menu bar should track the three
tools they pay for, and each limit should be quicker to read, in the style of T3 Code's usage bars.

## Goals
- Antigravity as a provider: 4 limits (Gemini 5-hour and Weekly; Claude & GPT 5-hour and Weekly),
  with the same alerts, history, charts, forecasts and trend marks as the others.
- Cursor hidden everywhere (popover, Dashboard, Settings, alert pickers, menu bar choice). Its code
  stays, so turning it back on is a one-line change.
- New limit row in the popover and the Dashboard, and "% left" wording everywhere.

## Non-goals and anti-goals
- No Google OAuth, no reading agy's or Google's credential files, no language-server/CSRF probing.
  Google says reusing tokens can get an account suspended.
- No change to what's stored: history, forecasts and alert thresholds keep "used" fractions.
- Never redeem or change anything on an account (unchanged rule).

## Approaches
- **A (picked): display-only flip.** Keep `usedFraction` in the model and show `1 − used` as "left".
  Antigravity runs `agy usage --json`. Cursor is filtered by one shared `ProviderID.visible` list.
- B: store "% left" everywhere. This rewrites history, forecasts and rules, and migrates saved data.
  Riskier, and the result looks the same.
- C: Antigravity through agy's status-line hook. It only updates during interactive agy sessions,
  so the numbers go stale.

## Antigravity provider
- Run `agy usage --json` with stdin closed, a temp working directory,
  `AGY_CLI_DISABLE_AUTO_UPDATE=true` and a 90 s timeout. Find `agy` on a fixed search path, because
  GUI apps get no shell PATH: `~/.local/bin`, `/opt/homebrew/bin`, `/usr/local/bin`. The app is not
  sandboxed.
- Parse `command.data.groups[].buckets[]`: `window` (`5h` or `weekly`), `remaining_fraction`
  (missing means unknown) and `reset_time` (ISO 8601, may be missing). Store `used = 1 − remaining`.
  Window names: "Gemini · 5-hour", "Gemini · Weekly", "Claude & GPT · 5-hour",
  "Claude & GPT · Weekly". Shorten "Gemini Models" and "Claude and GPT models"; any other group
  keeps its own name. The fixture comes from the real output (`knowledge/fixtures/agy-usage.json`).
- Cookies are ignored. Errors: agy not found gives "Install the Antigravity CLI (agy) and sign in".
  Non-zero exit or `status` not `SUCCESS` counts as signed out, with "Run `agy` once to sign in".
- Settings › Accounts row: shows "Uses your agy sign-in", with no sign-in or sign-out buttons.
- Own colour in both themes. Icon from `com.google.antigravity`, with a symbol fallback.
- Same polling as the others.
- Add it to the "unofficial, may break" disclosure (product.md and the onboarding task).

## Limit row (replaces LimitColumn in the popover and the Dashboard)
- One full-width row per limit:
  - left side: the name, then a big "91% left" with the trend mark;
  - right side: a thick rounded bar. The filled part is what's left, in the provider colour.
    The hatched part is what's used.
- Pace marker: a thin white line at the share of the window's time still to come
  (`(resetsAt − now) / windowLength`). If the fill sits left of the marker, the limit is being used
  faster than evenly. The window length comes from Codex's `limit_window_seconds` when present,
  otherwise from the name ("5-hour" is 5 h, "Weekly" is 7 days). If the length or reset is unknown,
  there is no marker.
- Countdown pill inside the right end of the bar ("↻ 3h 11m"). When the provider has banked free
  resets, it adds "· 🎟 N" using an SF Symbol ticket.
- The popover stacks the rows under each provider header. Its height grows, and the existing
  scroll handles overflow.
- The Dashboard limits section uses the same rows. The forecast line stays under each row.

## "% left" wording
- Popover, Dashboard and the menu bar icon text show "N% left". Menu bar bars fill by what's left.
- Charts of a limit over time plot "% left".
- Alert rules stay stored as used. The editor shows and edits "left" (stored = 100 − shown).
  "When Weekly crosses above 90%" becomes "When Weekly drops below 10% left". Notices change in
  the same way, e.g. "Weekly: 10% left".
- Trend marks follow the number shown: when "left" is falling (usage rising) the mark is ▼, and it
  still turns the warning colour when the limit is on course to fill. Stored trends don't change; only
  the glyph and its label flip.

## Left to the builder
Exact spacing, bar height (about 28 pt in the Dashboard, smaller in the popover), the hatch pattern
and the provider colours, as long as they follow the current Theme tokens. Check the look by
screenshot in both themes.
