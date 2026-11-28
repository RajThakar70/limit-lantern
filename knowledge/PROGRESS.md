# Progress

## Goal
Limit Lantern: macOS menu bar app tracking Claude, Codex and Cursor usage and free resets.

## Now
App is feature-complete for a first share: themed popover, Dashboard and Settings, alerts (Mac and
ntfy phone push confirmed), DMG pipeline. 46 tests pass. Weekly summary, quiet hours, battery saving and local token counts added. Security findings fixed; renamed to Limit Lantern; MIT license.

## Next step
(Owner) sign out and back in once in the app, and try the DMG. Then task/TASKS.md "Public release".

## Open source
Published from one clean commit under MIT. Remaining items are in task/TASKS.md.

## Open questions
- The "expired during refresh" flash was not reproduced; now needs two rejections. Unconfirmed fix.
- Xcode not installed (deferred).
- "Limit Lantern" had no GitHub repository; trademarks and domain unchecked.
- Release bundle ID `dev.limitlantern.app` is a placeholder choice; change before the first public release
  if wanted (never after).
