# Limit Lantern

A macOS menu bar app that shows how much of your AI subscriptions you have used, when limits reset,
and which free resets you are holding, and warns you before you hit a wall.

> **Unofficial.** Not affiliated with or endorsed by Anthropic, OpenAI or Cursor. None of them offers
> a public usage API: the app reads the same private endpoints their websites use, so it can break at
> any time, and their terms may restrict automated access. Use it at your own risk.

<img src="screenshots/popover.png" alt="The menu bar popover, with made-up data" width="320">

![The Dashboard, with made-up data](screenshots/dashboard.png)

## Features

- Usage percentages, reset countdowns and free resets for **Claude**, **Codex** and **Cursor**
- Menu bar item for one account, or whichever changed last
- Dashboard with history, projections, activity, sessions, and usage by product or model
- Alerts from your own rules, on the Mac and optionally on your phone and watch through
  [ntfy](https://ntfy.sh)
- Weekly summary, quiet hours, and fewer checks on battery
- Optional token counts per model from Claude Code and Codex logs on this Mac
- Two dark themes

| Provider | Usage | Free resets | Tested on |
|---|---|---|---|
| Claude | 5-hour, weekly, by product | Yes | Pro |
| Codex | 5-hour, weekly, by product and model | Yes | Plus |
| Cursor | Billing cycle percentage | None seen | Free |

## Requirements

macOS 15 or later. To build: Apple's Command Line Tools (`xcode-select --install`); Xcode is not needed.

## Build and run

```bash
git clone https://github.com/RajThakar70/limit-lantern.git
cd limit-lantern
```

```bash
./scripts/run.sh
```

This builds and starts **LimitLantern-dev** in the menu bar. Open Settings > Accounts and sign in on
each provider's own page.

## Make a DMG

```bash
./scripts/dmg.sh
```

Runs the tests and builds `build/LimitLantern-<version>.dmg` for Apple Silicon and Intel. The app is
not notarized, so macOS blocks its first launch: choose **Open Anyway** in System Settings >
Privacy & Security.

## Phone alerts

Settings > Phone: install the ntfy app, subscribe to the topic shown, switch it on and press "Send
test". Keep the topic private.

## Privacy and security

- Everything stays on your Mac. No analytics, no server of ours.
- Token counts are off by default. If on, it reads only time, model and counts from the local logs,
  never message text.
- It only reads from providers. It never redeems a reset or changes your account.
- You sign in on the provider's page, shown with its address. The app never sees your password.
- Sign-in cookies are stored by WebKit in a file under `~/Library/HTTPStorages/` that other programs
  running as you can probably read.
- Phone alerts are off by default. If on, alert titles and text pass through the ntfy server.

Details and known limits: [knowledge/security-review.md](knowledge/security-review.md). To report a
security problem, use GitHub's private vulnerability reporting on this repository.

## Development

```bash
./scripts/test.sh
```

The pictures above are drawn from made-up data by `./scripts/screenshots.sh`.

How the code is laid out: [knowledge/architecture.md](knowledge/architecture.md). All project notes:
[knowledge/](knowledge/INDEX.md).

## License

[MIT](LICENSE)
