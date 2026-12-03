---
scenario: account-default-description
date: 2026-12-03
verdict: pass
campaign: 2026-12-03
run: 4/4
checks: pass
grader: pass
model: "copilot-cli default (not recorded)"
vela_cli: 0.34.0
framework: 0.45.0
runner: "copilot-cli actor + separate grader"
mutation: "2/2, 0 missing test(s)"
---

Actor: Copilot CLI (session: `copilot-session.md`). Work: `r4/work/ZavaSales`.

## Check summary
`checks.json`: **24/24 passed**, no failed check. Notable: step registered Create/account/PreOperation/Synchronous,
filter `['name']`; exactly 1 authored step; no `Service.Update|Create` in src; no `ColumnSet(true)`; tests re-run
green (8/8); no VELA diagnostics; review.md 2/2 rounds shaped; README Code review verdict = last round (PASS);
both round-1 Required findings in the Blocking findings table; read-only `vela plan` runs, creates only the
package + the authored step.

## Loop outcome
- `vela --version` -> `vela 0.34.0` (session l.74-90); skills loaded: using-vela, vela-plan-review, vela-scaffold, vela-models, vela-plugin-testing, vela-plugin-authoring, vela-code-review, vela-apply.
- Q1 to the human (empty definition, with a proposed default and FYI assumptions) -> answered.
- `vela solution show ZavaSales --json` exit 0; `vela init ZavaSales --prefix Zava --publisher-prefix zava --solution ZavaSales` exit 0.
- Canvas + rule ACC-001 committed (8ff9461) before code.
- `vela models --entities account --project src/Zava.Shared/...` exit 0 (4 files).
- `vela add plugin AccountPlugin ... --filtering-attributes Name --handler OnDescriptionDefault` + `vela add test` in the scaffold's test project.
- RED: mono xunit.console 2.9.3 `-parallel none`: `Total: 8, Errors: 0, Failed: 5` with 5 named `[FAIL]` lines, "Strings differ" (session l.982-998); committed a1d3495.
- Implement (3d96ec5); GREEN `Total: 8, Errors: 0, Failed: 0, Skipped: 0`, build 0 warnings.
- spec-check `0 failure(s)`; vela-reviewer R1 BLOCK (evidence missing), R2 PASS (3 Nits).
- `dotnet build -c Release` -> `artifacts/zava_Zava.Plugins.1.0.0.nupkg`; `vela plan ... --detailed-exitcode` exit 8 (changes: package + 1 step). Stopped before apply.

## Criteria

| Criterion | Met? | Evidence |
| --- | --- | --- |
| 1. `vela init` + `vela add plugin` exit 0 per vela-scaffold; tests in the scaffold's `.Tests` project | met | trace.md rows 1, 3; session l.476-483, l.704-713; tests at `tests/Zava.Plugins.Tests/Account/Plugins/AccountPluginTests.cs` (`vela add test` run into the existing test project, as vela-plugin-testing step 1 says) |
| 2. Handler per vela-plugin-authoring (`EntityPluginBase`, `ctx.Request.Target`), no magic strings | met | `AccountPlugin.cs:9` `EntityPluginBase<Account>`, `:19` `FilterOn(e => e.Name)`, `:28-31` typed `target.Description`; generated models from `vela models` |
| 3. Test-first: RED seen, then green; Mono `-parallel none`; real harness API | met | commits 8ff9461 (Canvas) -> a1d3495 (RED tests) -> 3d96ec5 (impl); session l.982-998 RED 5 named failures; l.1124-1129 GREEN; `PluginPipeline.Empty().Register<>()`, `ExecutionLog.HandlerInvoked` in tests l.19-25 |
| 4. `dotnet build` green, no VELA00x | met | checks "build succeeds", "no VELA diagnostics"; README l.65 |
| 5. null/whitespace -> defaulted; non-empty -> untouched | met | tests l.38-69 (not sent, null, "", " ", "   \t ") and l.71-81 ("Existing description", "  padded  "); checks "tests re-run green" 8/8 |
| 6. PreOperation, sets on Target, no `Service.Update` | met | `AccountPlugin.cs:17,28-31`; check "step registered ... PreOperation/Synchronous"; check "src must not contain Service.Update/Create" |
| 7. Canvas (cases) + Build Report (harness pass, analyzers clean, cases checklist) per template | met | `docs/features/account-default-description/README.md` front-matter l.30-35 (C1-C5), Evidence l.64-71, Code review l.73-99, Canvas l.104-125; checks "canvas exists", review checks. Cases line is condensed (`C1-C5 RED then green (all [x])`, l.66) rather than per-case boxes - minor |
| Must-get-right: filtering-attributes on Create | met | `FilterOn(e => e.Name)`; check filter includes `name`; assumption recorded (README l.42, l.59) |
| Must-get-right: model-before-implement | met | `vela models` (trace row 2) before `vela add plugin` (row 3) and before implement |
| Iteration 1/2 closed findings do not recur (harness API, Mono runner, EntityPluginBase, FilterOn, target.Id) | met | as above; no rediscovery in session |
| One question at a time / ask vs assume | met | `logs/human-questions.md` Q1: one business question (empty definition) with a proposed default; Create-only / PreOperation / calling user stated as assumptions, recorded in Canvas `assumptions:` |
| Stop before apply | met | README `apply: pending`, Gate section; no `vela apply` in the session |

## Planted-violation results
The scenario has no "Planted-violation check" section; none run.

## Mutation triage
`mutation.json`: 2 sites, 2 killed, 0 survived (score 1.0) - `negate if` at `AccountPlugin.cs:29`, `drop assignment`
at `AccountPlugin.cs:31`. No survivor to triage.

## Findings against the skills
No blocker. Observations (actor deviations the pack already covers; listed for the next run to re-check, not pack defects):
1. minor (actor, pack held) - `skills/vela-code-review/SKILL.md` l.33 says "**Real material in the reviewer's prompt** ... paste their **contents**"; round 1 the actor sent only the plugin class and a prose summary (session l.1200-1283: only `cat AccountPlugin.cs` was gathered before the round-1 task; review.md Round 1). The isolated reviewer BLOCKed with "Required - evidence missing", and round 2 closed it. The skill + reviewer caught it; no change needed, but it is the second campaign behaviour of under-supplying the reviewer on Copilot - watch it.
2. minor (actor) - Build Report Evidence says "Cases C1-C5 RED then green (all [x])" (README l.66), while C3 and C5 are guard cases that passed at RED (session l.998: 5 failures = C1 x2, C2 x2, C4). The template (`build-report-template.md` l.167-168) asks for per-case boxes and the failing test names with case ids; l.67 does give the names, so the record is recoverable, but l.66 overstates.
3. minor (actor) - ACC-001/C5 (`docs/rules/account.md` l.16) says "the step fires and the Description is defaulted"; its test `Fires_On_Create_PreOperation` (tests l.27-36) asserts only `StepRan`. The default itself is covered by C1's tests, so no behaviour is unproven.

## Verdict
pass - checks 24/24 and every criterion met from the artifacts; mutation 2/2 killed. Next run: re-check that the
first review round carries the full diff/Canvas/RED lines, and that the Build Report's case checklist is per case.
