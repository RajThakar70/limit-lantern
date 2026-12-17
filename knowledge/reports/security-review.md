---
type: report
summary: Manual security review of code, scripts, git history and storage (v0.1.0, updated 2026-12-17)
updated: 2026-12-17
date: 2026-11-26
---
# Security review (2026-11-26, version 0.1.0)

Manual review of all code, scripts, git history and what the running dev app stored. Not covered:
traffic inspection, a penetration test, legal terms.

## Findings (2026-11-26)

None critical.

**Update, 2026-12-17.** Findings 1, 2, 3 and 6 were fixed in November. Finding 4 is accepted
again for ad-hoc Sparkle builds (see [decisions](../decisions.md)). Finding 5 remains. For 7,
the [release process](../setup/release.md) adds a DMG checksum and signed ZIP updates. The checksum
can detect corruption but does not authenticate the first download. The review below predates Sparkle.
Keychain storage for 5 was tested 2026-11-28 and rejected for now (design spec, archived locally).

## Finding status (2026-12-17)

| Status | Findings |
|---|---|
| Fixed | 4 |
| Accepted (ad-hoc Sparkle) | 1 |
| Mitigated (checksum and Sparkle) | 1 |
| Open (WebKit cookies) | 1 |

## Detailed findings (2026-11-26)

| # | Severity | Finding (as found) | Fix |
|---|---|---|---|
| 1 | Medium | `URLSession.shared` caches responses in `~/Library/Caches/<bundle id>/Cache.db`. Provider usage replies are there, including one with the account email; the ntfy reply too. The Codex access token was not found, but only server headers prevent that. Sign out leaves the cache. | Use an ephemeral session with no cache; clear the existing cache once |
| 2 | Medium | Sign out removes only the provider's own domain. Google or Apple sessions and Cursor's `cursor.sh` login stay in the app, so "Sign in" may log straight back in. | Clear all website data for related domains; offer "Sign out of everything" |
| 3 | Medium | The sign-in window shows no address, and its footer names the provider even after navigating elsewhere, so a user can't check where they type a password. | Show the live host of the page and of popups |
| 4 | Low | Ad-hoc signature without hardened runtime: another local program could inject code into the app. | Accepted for Sparkle |
| 5 | Medium, accepted for now | Sign-in cookies are stored by WebKit in a plain file in `~/Library/HTTPStorages/`. Any program running as the user can probably read them. | Disclose it. A fix (cookies in Keychain, non-persistent web store) is a larger change |
| 6 | Low | Server values are trusted: a force-unwrapped URL built with the organisation ID, and a reset count used as an array size. A bad reply could crash the app. | Guard the URL; cap the count |
| 7 | Low | Unsigned DMG: users can't verify it, and there are no automatic updates for fixes. | Publish a SHA-256 checksum; consider Sparkle |

## Checked and fine
- Read-only: only GET requests to providers. The only POST is the opt-in ntfy alert.
- Cookies go only to their own host over HTTPS; redirects are not followed (tested).
- The Codex token is kept in memory only. History, product and notification files hold no email,
  cookie or token. Logs record host, status and counts only.
- Phone alerts are off by default, https only, with a 24-character random topic; only title and text.
  They are not end-to-end encrypted.
- No third-party dependencies. No local file paths in the release binary.
- Secret scan of all files and history by pattern: no keys, cookies, tokens or ntfy topics.
