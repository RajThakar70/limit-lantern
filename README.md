<img src="Resources/icon.png" width="128" alt="Limit Lantern icon">

# Limit Lantern

A macOS menu bar app that shows how much of your AI subscriptions you have used, when limits reset,
and which free resets you are holding, and warns you before you hit a wall.

[![test](https://github.com/RajThakar70/limit-lantern/actions/workflows/test.yml/badge.svg)](https://github.com/RajThakar70/limit-lantern/actions/workflows/test.yml)
[![Latest release](https://img.shields.io/github/v/release/RajThakar70/limit-lantern)](https://github.com/RajThakar70/limit-lantern/releases/latest)
[![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

> **Unofficial.** Limit Lantern is independent of Anthropic, OpenAI and Google. Claude and Codex
> usage comes from private web endpoints. Antigravity usage comes from the local `agy` CLI.
> These interfaces can change, and provider terms may restrict automated access.

<img src="screenshots/popover.png" alt="The menu bar popover, with made-up data" width="320">

![The Dashboard, with made-up data](screenshots/dashboard.png)

## Features

- Usage percentages and reset countdowns for **Claude**, **Codex** and **Antigravity**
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
| Antigravity | 5-hour and weekly, by model group | No | `agy usage --json` |

## Download

Requires macOS 15 or later. Download `LimitLantern-<version>.zip` or the DMG from
[Releases](https://github.com/RajThakar70/limit-lantern/releases/latest).
Unzip the archive or open the disk image, then drag **Limit Lantern** to Applications.
To check the DMG, download the matching `.dmg.sha256` alongside it and run
`shasum -a 256 -c LimitLantern-<version>.dmg.sha256` in that folder, replacing `<version>`.

### Homebrew

```bash
brew trust --cask rajthakar70/tap/limit-lantern   # Homebrew 7+ asks you to trust third-party taps once
brew install --cask rajthakar70/tap/limit-lantern
```

### First launch

Limit Lantern is free, ad-hoc signed and not notarized by Apple. Try opening it once.
If macOS blocks it and you trust the download, go to **System Settings > Privacy & Security**.
Find Limit Lantern, click **Open Anyway**, then confirm **Open**.
[Apple explains the warning](https://support.apple.com/en-us/102445).

Open **Settings > Accounts** to sign in to Claude and Codex. For Antigravity, install and
sign in to the Antigravity CLI. Check that `agy usage --json` works in Terminal.

## Updates

Release builds use Sparkle to check GitHub for updates and verify each ZIP against the
app’s built-in public key. Choose **Check for Updates…** at the bottom of the menu bar
popover to check now. Homebrew users can also run
`brew upgrade --cask --greedy-auto-updates limit-lantern`.

## Build and run

Install Apple’s Command Line Tools with `xcode-select --install`. SwiftPM downloads Sparkle
on the first build.

```bash
git clone https://github.com/RajThakar70/limit-lantern.git
cd limit-lantern
```

```bash
./scripts/run.sh
```

This starts **LimitLantern-dev** with separate sign-ins and updates disabled.

## Make a DMG

```bash
./scripts/dmg.sh
```

Runs the tests and builds a universal DMG and checksum in `build/` for Apple Silicon and Intel.
The local version defaults to `0.0.0`. See [release packaging](knowledge/setup/release.md).

## Phone alerts

Settings > Phone: install the ntfy app, subscribe to the topic shown, switch it on and press "Send
test". Keep the topic private.

## Privacy and security

- Usage history stays on your Mac. No analytics or Limit Lantern server. Update checks contact GitHub.
- Token counts are off by default. If on, it reads only time, model and counts from the local logs,
  never message text.
- It only reads from providers. It never redeems a reset or changes your account.
- For Claude and Codex you sign in on the provider's page, shown with its address. The app never sees your password.
- Sign-in cookies are stored by WebKit in a file under `~/Library/HTTPStorages/` that other programs
  running as you can probably read.
- Phone alerts are off by default. If on, alert titles and text pass through the ntfy server.

Read the [security review](knowledge/reports/security-review.md) and
[report vulnerabilities privately](SECURITY.md).

[Report a bug](https://github.com/RajThakar70/limit-lantern/issues/new?template=bug_report.yml) ·
[Request a feature](https://github.com/RajThakar70/limit-lantern/issues/new?template=feature_request.yml) ·
[Contribute](CONTRIBUTING.md)

## Development

```bash
./scripts/test.sh
```

The pictures above are drawn from made-up data by `./scripts/screenshots.sh`.

How the code is laid out: [knowledge/notes/architecture.md](knowledge/notes/architecture.md). All project notes:
[knowledge/](knowledge/INDEX.md).

## License

[MIT](LICENSE)
