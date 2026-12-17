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
| [notes/architecture.md](notes/architecture.md) | Before changing code: where things are, how to run |
| [decisions.md](decisions.md) | Before changing behaviour someone chose |
| [setup/release.md](setup/release.md) | Building, signing, publishing and testing updates |
| [notes/providers.md](notes/providers.md) | Touching provider requests or parsing |
| [design/2026-11-26-ui-mockups-design.md](design/2026-11-26-ui-mockups-design.md) | UI work: mock-ups (`design/mockups.html`) and how to build them |
| [notes/product.md](notes/product.md) | Scope, limits, release and legal risk |
| [fixtures/](fixtures/) | Sample responses used by tests |
| [task/TASKS.md](task/TASKS.md) | Choosing what to do |

## Plans
| File | Read when |
|---|---|
| (none) | No active plan |

## Reports
| File | Read when |
|---|---|
| [reports/security-review.md](reports/security-review.md) | Before sharing, or touching sign-in, requests or signing |

## Archive
`archive/` is local only (git-ignored on purpose: the public repo leaves it out). Old progress logs,
finished plans and specs, first design rounds, the migration log. Read only when history is needed.

Graph is in `graphify-out/` here (not committed). From the project root:
`GRAPHIFY_OUT=knowledge/graphify-out graphify update .` after changes, `... graphify query "..."` to search.
