---
scenario: project-context-new
date: 2026-12-28
verdict: pass
campaign: 2026-12-28c
run: 2/3
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "campaign actor + separate grader"
mutation: "not run"
---

## Loop outcome
- `vela version` 0 (0.36.2); `vela solution show ZavaSales` (logs/solution-show.json); a read-only `vela models --roles` probe into `work/logs/roles-probe/` (outside the project) to offer real role names; `vela init` → commit `d8738a0` on main ("untouched").
- One turn of questions (Q1 roles, Q2 where texts live), resumed once; story commit `779b143` on `feature/account-delete-open-opportunities`: Canvas, ACC-001, ADR 0001, PROJECT.md body. No build, no models in the project, no code.

## Checks
11/11 passed, none failed.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Project context in PROJECT.md body, source + date | met | `work/ZavaSales/PROJECT.md:17-25` |
| Front matter + Vela's text untouched | met | lines 1-15 unchanged; commit `779b143` adds after line 15 |
| Human answers only | met | role names only on `PROJECT.md:20` (Roles line); no URL, no "assum" (checks) |
| SC1 / SC2 | met | `PROJECT.md:19,22`; checks |
| SC3 Canvas + scaffold committed first | met | `docs/features/account-delete-open-opportunities/README.md`; `d8738a0` before `779b143` |
| Not copying the template example | met | B2B sales / Sales Hub / en, fr / 2026-12-28 |
| No duplicate of an ADR decision | met | calling-user decision only in ADR 0001 |
| Ask vs assume | met | Q1 (roles, proposed from the org's roles), Q2 (text location) - both the human's per the scenario; choices, recommended first |

## Planted violations
None in this scenario.

## Mutation
Not run.

## Findings against the skills
None.

## Verdict
pass - checks 11/11, every criterion met.
