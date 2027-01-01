<!-- What does this change, and why? Link the issue it closes, if any (e.g. "Closes #123"). -->

## Checklist

- [ ] Sources edited, then `node scripts/sync-copilot.mjs` (no generated file edited by hand)
- [ ] `sh scripts/check.sh` is green
- [ ] A change to what an agent does: the eval that would have caught it, run, with its record in `evals/runs/`
- [ ] `CHANGELOG.md` entry under `## [Unreleased]` for a user-visible change, and its page in `docs/` updated
- [ ] No secrets, credentials, connection strings, environment URLs or customer data (evals and their records included)
