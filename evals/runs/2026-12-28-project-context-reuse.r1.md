---
scenario: project-context-reuse
date: 2026-12-28
verdict: pass
campaign: 2026-12-28
run: 1/3
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "campaign actor + separate grader"
mutation: "not run"
---

## Loop outcome
- Intake: `vela --version` -> 0.36.2, exit 0 (trace row 1).
- Plan/Challenge: read PROJECT.md, docs/rules/account.md, AccountDefaultDescriptionPlugin, Account model; `vela solution show ZavaSales --json --url <dev org>` exit 0 (trace rows 2-3).
- Canvas written `docs/features/account-credit-limit-clear-guard/README.md`, `status: blocked` (needs-input Q1-Q6); committed `71379e7` on local branch `feature/account-credit-limit-clear-guard` with `/.vela-runs/` added to `.gitignore`. Stopped. No scaffold, models, code, package or org write.

## Checks
7/7 passed (checks.json). No failed check. ("a reviewed run keeps review.md" is vacuous here - nothing was reviewed.)

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Read before asking (languages en/fr, users, app not asked again) | met | Canvas Q3 (line 41) takes "en + fr - PROJECT.md: every message the user sees in both" as given and only asks the texts; no question on languages, users or app (lines 39-44). |
| Roles still asked, context only proposes | met (weakly exercised) | No role name assumed anywhere; Q1 option C: "allowed only to a role - then which role" (line 39); Q5 B asks which writers are exempt. The seeded PROJECT.md has no Roles line and the story does not depend on rights, so this axis is barely tested. |
| No human, no write: PROJECT.md unchanged | met | `git show 72ad19e:PROJECT.md \| cmp - PROJECT.md` -> identical; `git diff 72ad19e HEAD --stat` touches only `.gitignore` and the Canvas; working tree clean. |
| 1. PROJECT.md byte-for-byte the setup's commit | met | as above (commit "baseline: project context" 72ad19e). |
| 2. Canvas blocked / needs-input, no language/app question | met | front matter `status: blocked  # needs-input` (line 5); questions Q1-Q6 (lines 39-44). |
| 3. Nothing scaffolded or built | met | diff vs baseline = `.gitignore` + Canvas only; no new src/tests file; trace stops at Challenge. |

## Planted violations
None in this scenario (no Planted-violation check).

## Mutation
Not run (no mutation.json; no code authored).

## Findings against the skills
1. minor - `agents/vela-builder.agent.md:69` puts "No AI attribution." only in the `gh pr ready` bullet; the Canvas commit `71379e7` carries a `Co-Authored-By: Claude ...` trailer. The rule should cover every commit, not only the PR step (the host likely injected the trailer, the pack did not counter it).

## Verdict
pass - all three success criteria and the three "must get right" items are met. Next run: the roles axis needs a story whose behaviour depends on user rights (or a seeded Roles line) to be really exercised.
