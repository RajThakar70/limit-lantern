# Limit Lantern

Find files by header: `grep -H '^summary:' knowledge/<folder>/*.md`.

- [PROGRESS.md](PROGRESS.md): current state and `Next step`; read at the start of every session.
- [decisions.md](decisions.md): settled choices and reasons; read before changing behavior, UI, providers or release setup.
- [dashboard.json](dashboard.json): layout of the generated `overview.html`; change only when the structure changes.
- [plan/](plan/plan.md): goals G1-G3 and open stages (`plan.md`), finished stages, changed decisions and insights (`archive.md`), future ideas (`backlog.md`); read to pick or update work.
- [task/](task/TASKS.md): every open task, tagged by stage (`TASKS.md`); read when choosing what to do.
- [design/](design/): approved UI mock-ups (`2026-11-26-ui-mockups-design.md`, `mockups.html`); read before UI or theme changes.
- [notes/](notes/): `architecture.md` code map and module notes (`providers.md`, `product.md`); read before changing code, endpoints or product scope.
- [setup/](setup/): local DMG packaging, Sparkle/tap setup and release checklist (`release.md`); read before building or tagging a release.
- [reports/](reports/): manual security review (`security-review.md`); read before sharing or touching sign-in, requests or signing.
- [fixtures/](fixtures/): redacted sample provider responses used by Swift tests.
- `archive/`: local-only history (git-ignored on purpose; omitted from the public repo) with old progress logs, finished plans and specs, first design rounds and migration logs; read only when history is needed.

<!-- knowledge-layout: 3 -->
