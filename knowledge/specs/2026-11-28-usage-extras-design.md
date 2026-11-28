# Design: quiet hours and power saving, weekly summary, local token counts

Status: proposed, waiting for approval. Intent: fewer unwanted alerts and requests, and a view of
how the week went.

## Quiet hours and power saving (task 28)
- Settings > Alerts: "Quiet hours" with from and to, off by default (22:00 to 07:00 suggested).
- During them: no Mac or phone notification. Alerts are still listed under the bell.
- On battery or Low Power Mode: check every 15 minutes instead of 5; a nearly full limit stays at 1.
- Approaches: drop silently into the list (chosen); queue and deliver afterwards (stale by then).

## Weekly summary (task 22)
- A "This week" card on each account tab: highest weekly %, times a limit reached 90%, active days,
  free resets gained and expired.
- One notification on Monday at 9:00 naming the most used account; a switch under Other alerts.
- Used versus expired resets can only be told apart for resets seen from now on.
- Approaches: card plus Monday notice (chosen); card only (easy to miss); separate page (more UI).

## Tokens from local logs (task 26)
- Off by default: "Read token counts from Claude Code and Codex logs on this Mac".
- Reads only time, model and token counts. Never message text; nothing leaves the Mac.
- A card on the Claude and Codex tabs: last 30 days by model, labelled "this Mac only".
- Provider data comes first: limits, percentages and the Codex model chart stay as they are.
- Claude logs repeat records (759 repeats among 1,178 checked): count each message and request once.
- Parse in the background and remember each file's result until the file changes.
- Tokens only, no cost. Cursor: none.
- Approaches: opt-in (chosen, the files also hold conversations); on by default.

## Cookies in the Keychain (task 20): tested, recommend not doing it
An item saved by one ad-hoc signed build was refused to the next build (status -25293 with prompts
suppressed), so macOS would ask for the password after every update. Revisit with paid signing.

## Out of scope
Multiple accounts (no second account to test).
