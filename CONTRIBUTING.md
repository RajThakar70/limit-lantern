# Contributing

Thanks for helping. Bug reports, ideas and pull requests are all welcome.

## Before you start
- Search the [issues](https://github.com/RajThakar70/limit-lantern/issues) first.
- For bigger changes, open a feature request so we can agree on the approach.

## Set up
Use macOS 15 or later and Apple’s Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/RajThakar70/limit-lantern.git
cd limit-lantern
./scripts/test.sh        # run the tests
./scripts/run.sh         # build and open the app
```

## Rules
- Add or update a test for any logic you change, and update the notes in `knowledge/` that describe it.
- Never commit secrets, tokens or personal data. Run `gitleaks git --redact -v .` before publishing.

## Commit messages
`[TAG] short description` (under 72 characters), with TAG one of ADD, UPDATE, DELETE, FIX, REFACTOR, DOCS,
TEST, CONFIG. The release notes are built from these subjects.

## Releasing (maintainer)
Follow the [release checklist](knowledge/setup/release.md) before pushing a `vX.Y.Z` tag on `master`.
