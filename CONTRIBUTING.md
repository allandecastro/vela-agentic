# Contributing to Vela Agentic

This guide is for people who want to change the pack itself: its skills, agents, references, hooks and evals. To
*use* the pack on a Dataverse project, see the [README](README.md) and the [docs](docs/).

Looking for something to work on? See the [open issues](https://github.com/allandecastro/vela-agentic/issues).
Taking part means following the [Code of Conduct](CODE_OF_CONDUCT.md). Found a security vulnerability? Do not open an
issue: report it privately as described in [SECURITY.md](SECURITY.md).

A problem in the `vela` CLI, the runtime or the test harness belongs to [Vela](https://github.com/allandecastro/vela/issues),
not here: the pack drives the CLI and never works around it.

## Sources and generated files

Edit the sources, then regenerate:

| Source (edit) | Generated from it (never edit by hand) |
| --- | --- |
| `skills/<name>/SKILL.md` | `.github/skills/<name>/SKILL.md` |
| `references/*.md` | `skills/<name>/references/*.md` (each skill carries the references it cites) |
| `agents/<name>.agent.md` | `.github/agents/<name>.agent.md` |
| `AGENTS.md` | `.github/copilot-instructions.md` |
| `hooks/bin/*.sh` | `hooks.json`, `.github/hooks/vela.json`, `.github/copilot/settings.json` |
| `evals/scenarios/*.md` (`skills_exercised`) | the coverage table in `evals/README.md` |

```sh
node scripts/sync-copilot.mjs
```

The maintainer skills (`pack-writing-skills`, `pack-diagnosing-runs`) live in `.claude/skills/`: loaded when you
work in this repo, never shipped with the pack. Read [`pack-writing-skills`](.claude/skills/pack-writing-skills/SKILL.md)
before changing a skill: skills stay short, teach how to drive Vela, and do not copy its documentation.

## Checks

```sh
sh scripts/check.sh
```

It runs the lint, the docs check, the Vela CLI contract check, shell syntax, the guard hook tests, the `spec-check`
tests, a secret scan and the generated-files check. Without the .NET SDK it skips the `spec-check` tests, and
without `gitleaks` the secret scan - it says so and still ends green; CI runs both. Run it on every push with `git config core.hooksPath .githooks`.
CI runs the same checks, CodeQL and gitleaks on every pull request.

The CLI contract (`contract/`) records the Vela CLI the pack is verified against. A skill that starts reading a new
field of a `vela` JSON output, or handling a new exit code, registers it in `contract/pack-reads.json`
([`RELEASING.md`](RELEASING.md), "Vela CLI contract").

## Evals

A change to what an agent does ships with the eval that would have caught the problem: a scenario in
`evals/scenarios/`, its checks in `evals/checks/`, a run record in `evals/runs/`. [`evals/README.md`](evals/README.md)
describes the loop. Evals that read an org use a development org, read-only: never `vela apply` from an eval.

## Changelog and docs

- A change a user sees adds an entry under `## [Unreleased]` in [`CHANGELOG.md`](CHANGELOG.md), and updates its page in
  [`docs/`](docs/) (`docs/toc.yml` for a new page).
- Versions change only in a release pull request ([`RELEASING.md`](RELEASING.md)).

## Pull requests

- One logical change per commit; a pull request per change, never a push to `main`.
- A pull request merges with its checks green and every review conversation resolved (the `main` ruleset requires
  both).
- No secrets, credentials, connection strings, environment URLs or customer data in the code, the evals or their
  records.
