# Knowledge index

Read PROGRESS.md first, then only the file the task needs.

| File | Read when |
|---|---|
| [PROGRESS.md](PROGRESS.md) | Always: current state and next step |
| [task/TASKS.md](task/TASKS.md) | Choosing what to do |
| [architecture.md](architecture.md) | Before changing code: where things are, how to run |
| [decisions.md](decisions.md) | Before changing behaviour someone chose |
| [design/README.md](design/README.md) | UI work: mock-ups (`design/mockups.html`) and how to build them |
| [providers.md](providers.md) | Touching provider requests or parsing |
| [product.md](product.md) | Scope, limits, release and legal risk |
| [fixtures/](fixtures/) | Sample responses used by tests |
| specs/ | Designs awaiting or driving work |
| [security-review.md](security-review.md) | Before sharing, or touching sign-in, requests or signing |

Graph is in `graphify-out/` here (not committed). From the project root:
`GRAPHIFY_OUT=knowledge/graphify-out graphify update .` after changes, `... graphify query "..."` to search.
