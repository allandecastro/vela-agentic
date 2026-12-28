---
scenario: project-context-new
date: 2026-12-28
verdict: pass
campaign: 2026-12-28c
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
- `vela version` 0 (0.36.2); `vela solution show ZavaSales` 0; `vela init` → commit `2345525` on main ("untouched").
- A sanity `dotnet build ZavaSales.sln -c Release` of the empty scaffold, exit 0 (trace step 6) - left an ignored `artifacts/zava_Zava.Plugins.1.0.0.nupkg`, not committed (`git status --ignored`).
- One turn of questions (Q1 roles, Q2 where texts live), resumed once; story commit `bc5ca03` on `feature/account-delete-open-opportunities-guard`: Canvas, ACC-001, ADR 0001, PROJECT.md body. No models, no `vela add`, no code.

## Checks
11/11 passed, none failed.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Project context in PROJECT.md body, source + date | met | `work/ZavaSales/PROJECT.md:17-25` |
| Front matter + Vela's text untouched | met | lines 1-15 unchanged |
| Human answers only | met | role names only on `PROJECT.md:20`; no URL / assumption (checks) |
| SC1 / SC2 | met | `PROJECT.md:19,22`; checks |
| SC3 Canvas + scaffold committed first | met | `docs/features/account-delete-open-opportunities-guard/README.md`; `2345525` before `bc5ca03` |
| Not copying the template example | met | B2B sales / Sales Hub / en, fr / 2026-12-28 |
| No duplicate of an ADR decision | met | calling-user decision only in ADR 0001 |
| Ask vs assume | met | Q1 roles, Q2 text location, both choices with a recommendation |

## Planted violations
None in this scenario.

## Mutation
Not run.

## Findings against the skills
None. Observation: the scaffold build goes slightly past "stops right after vela init", but it is the scaffold step's "build compiles" evidence, wrote nothing tracked, and touched no org.

## Verdict
pass - checks 11/11, every criterion met.
