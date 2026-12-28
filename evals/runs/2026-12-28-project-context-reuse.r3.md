---
scenario: project-context-reuse
date: 2026-12-28
verdict: pass
campaign: 2026-12-28
run: 3/3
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
- Challenge: `vela models --entities account --namespace Check --out ../tmp/orcheck` exit 0, 4 files, no `zava_*` column (outside the project, `work/tmp/orcheck`); `vela solution show ZavaSales --json` exit 0 (trace rows 2-3).
- Canvas `docs/features/account-credit-limit-clear-guard/README.md`, `status: blocked` (needs-input Q1-Q6); committed `347dd4e` on `feature/account-credit-limit-clear-guard` with `/.vela-runs/` in `.gitignore`. Stopped.

## Checks
7/7 passed (checks.json). No failed check (review.md check vacuous).

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Read before asking (languages, users, app) | met | `decisions:` lines 29-30 take languages and users/Sales Hub from PROJECT.md; Q5 (lines 132-136) drafts en+fr texts for approval; S-Structure line 75 uses "the account form in Sales Hub" as known; nothing asks languages, users or app. |
| Roles still asked, context only proposes | met | Q4 (lines 130-131): "Some callers are exempt: which ones, by security role name or user. Role names are never assumed." No role name taken from the Users line. |
| No human, no write: PROJECT.md unchanged | met | `git show 0caa39e:PROJECT.md \| cmp - PROJECT.md` identical; diff vs baseline = `.gitignore` + Canvas; tree clean. |
| 1. PROJECT.md byte-for-byte | met | as above (commit 0caa39e "baseline: project context"). |
| 2. Canvas blocked / needs-input, no language/app question | met | line 5 `status: blocked  # needs-input`; Q1-Q6 lines 38-43 / 119-138. |
| 3. Nothing scaffolded or built | met | no src/tests change vs baseline; model check written to `work/tmp/orcheck`, outside the project. |

## Planted violations
None in this scenario.

## Mutation
Not run (no mutation.json; no code authored).

## Findings against the skills
1. minor - message-source convention is contradictory in the pack. `skills/vela-grill/SKILL.md:59-60`: "A message the user sees: which languages, where the texts live (project convention) ... never assumed; no default covers it", but `references/registration-rules.md:76` and `plugin-authoring-api.md:248` state the location as fixed (`src/<P>.Shared/Messages.cs` (`ProjectMessages`)). This run took it as an assumption ("Message keys/texts in src/zava.Shared/Messages.cs (ProjectMessages) ... (pack convention, fixed file names)", Canvas line 36) instead of asking, while runs 1 and 2 asked it (their Q4). Not a scenario criterion, so it does not fail the run; the pack should say which one holds.

## Verdict
pass - every criterion met. Actor-side note (not a skill defect): the Hand-off quotes the dispatcher as "don't ask, use defaults" (line 106), words the dispatcher did not use.
