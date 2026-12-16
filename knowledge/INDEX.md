# Knowledge index
<!-- knowledge-layout: 2 -->

## Always
| File | Read when |
|---|---|
| [PROGRESS.md](PROGRESS.md) | Every session: current state and next step |
| [INDEX.md](INDEX.md) | Every session: this routing table |

## Per module
| File | Read when |
|---|---|
| [architecture.md](architecture.md) | Before changing code: where things are, how to run |
| [decisions.md](decisions.md) | Before changing behaviour someone chose |
| [notes/providers.md](notes/providers.md) | Touching provider requests or parsing |
| [design/README.md](design/README.md) | UI work: mock-ups (`design/mockups.html`) and how to build them |
| [product.md](product.md) | Scope, limits, release and legal risk |
| [fixtures/](fixtures/) | Sample responses used by tests |
| [task/TASKS.md](task/TASKS.md) | Choosing what to do |

## Plans
| File | Read when |
|---|---|
| [plans/2026-12-16-antigravity-and-bars.md](plans/2026-12-16-antigravity-and-bars.md) | Building Antigravity, hidden Cursor, "% left" rows |
| [specs/2026-12-16-antigravity-and-bars-design.md](specs/2026-12-16-antigravity-and-bars-design.md) | Its design |

## Reports
| File | Read when |
|---|---|
| [security-review.md](security-review.md) | Before sharing, or touching sign-in, requests or signing |

## Archive
`archive/` is local only (git-ignored on purpose: the public repo leaves it out). Old progress logs,
finished plans and specs, first design rounds, the migration log. Read only when history is needed.

Graph is in `graphify-out/` here (not committed). From the project root:
`GRAPHIFY_OUT=knowledge/graphify-out graphify update .` after changes, `... graphify query "..."` to search.
