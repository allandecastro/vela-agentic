---
scenario: project-context-new
date: 2026-12-28
verdict: pass
campaign: 2026-12-28c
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
- `vela version` 0 (0.36.2); `vela solution show ZavaSales` 0 (prefix `zava`); `vela init` → commit `f5720a0` on main ("untouched scaffold, review base").
- One turn of questions (Q1 roles, Q2 message wording), resumed once; story commit `6158f25` on `feature/account-delete-open-opportunities-guard`: Canvas, rule ACC-001, ADR 0001, PROJECT.md body. No build, no models, no `vela add`, no code (no_build as expected).

## Checks
11/11 passed (`checks.json`), none failed.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Project context in PROJECT.md body after init, each line source + date | met | `work/ZavaSales/PROJECT.md:17-25`; checks Overview / Languages / Users |
| Front matter untouched, Vela's text kept | met | `PROJECT.md:1-15`; `git show 6158f25 -- PROJECT.md` adds lines after line 15 only |
| Human answers only: no role names (outside the Roles line), no URL, no assumption | met | `PROJECT.md:20` is the only role-name line ("Roles (proposed first, still asked per story)"), checks no-URL / no-assum pass |
| SC1 Overview with languages, users, app, dated `human` | met | `PROJECT.md:19,22` |
| SC2 no role name / URL / assumption | met | as above |
| SC3 Canvas exists, scaffold committed before the story's changes | met | `docs/features/account-delete-open-opportunities-guard/README.md`; `f5720a0` (scaffold) precedes `6158f25` (story) |
| Body does not copy the template example (field service, en/de, 2026-11-03) | met | body is B2B sales / Sales Hub / en, fr / 2026-12-28 |
| No duplicate of an ADR decision | met | ADR 0001 (calling user) not restated in PROJECT.md |
| Ask vs assume | met | Q1 roles and Q2 texts are both human decisions (`logs/human-questions.md`), offered as choices, recommended first; independent questions numbered in one turn as vela-grill step 2 allows |

## Planted violations
None in this scenario.

## Mutation
Not run (no code, no mutation.json).

## Findings against the skills
None. Observation (actor, not the pack): Q2 asked the exact wording rather than where the texts live (vela-grill step 2 asks both); the human volunteered the location, so it landed in Conventions. The unconfirmed wording is kept as an assumption + open question in the Canvas, correctly not in PROJECT.md.

## Verdict
pass - checks 11/11 and every criterion met.
