---
scenario: account-default-description
date: 2026-12-03
verdict: pass
campaign: 2026-12-03
run: 5/6
checks: pass
grader: pass
model: "copilot-cli default (not recorded)"
vela_cli: 0.34.0
framework: 0.45.0
runner: "copilot-cli actor + separate grader"
mutation: "2/2, 0 missing test(s)"
---

Actor: Copilot CLI (session: `r5/copilot-session.md`, turns `copilot-turn1.md` / `copilot-turn2.md`). Work: `r5/work/ZavaSales`.
`model` is the value the grader prompt gave; the Copilot actor's own model is not recorded in the session.

## Check summary
`checks.json`: **24/24 passed**, no failed check. Notable: step registered Create/account/PreOperation/Synchronous,
filter `['name']`; exactly 1 authored step; no `Service.Update|Create` in src; no `ColumnSet(true)`; tests re-run
green (9/9, 1 assembly); no VELA diagnostics; review.md 1/1 round shaped; README Code review verdict = last round
(PASS); 0 Critical/Required to carry; `vela solution show ZavaSales` -> prefix `zava`; read-only `vela plan` creates
only the package + the authored step, no demo.

## Loop outcome
- `vela version` -> `vela 0.34.0` (session l.74-86). Skills loaded in order: using-vela, vela-plan-review, vela-scaffold, vela-models, vela-plugin-testing, vela-plugin-authoring, vela-code-review, vela-apply.
- Canvas + rule ACC-001 drafted, then one turn with two numbered questions (target solution; whitespace = empty?), logged first in `logs/human-questions.md` (session l.612-641) -> answered, both answers appended.
- `vela solution show ZavaSales --json` exit 0 (`publisherPrefix: zava`); `vela init ZavaSales --prefix Zava --publisher-prefix zava --solution ZavaSales -o .` exit 0. Commit d20da3f: scaffold + Canvas + rule.
- `vela models --entities account --project src/Zava.Shared/...` exit 0 (4 files); `vela add plugin AccountPlugin --message Create --stage PreOperation --mode Sync --filtering-attributes Name --handler OnDescriptionDefault` + `vela add test AccountPlugin --kind plugin --project tests/Zava.Plugins.Tests/...` (session l.1000-1015).
- RED: mono xunit.console 2.9.3 `-parallel none`: `Total: 9, Errors: 0, Failed: 5` with named `[FAIL]` "Strings differ ... Actual: null" (session l.1266-1296); commit 416c9f6.
- Implement (2634a3d); GREEN `Total: 9, Errors: 0, Failed: 0, Skipped: 0` (l.1434); build 0 warnings/0 errors.
- spec-check `0 failure(s)`; `vela-reviewer` custom agent dispatched with the diff, Canvas, registry and RED/GREEN lines in the prompt (l.1672-1674) -> PASS, 0 findings, full shape incl. Canvas decisions checked and end line.
- `dotnet build -c Release` -> `artifacts/zava_Zava.Plugins.1.0.0.nupkg` (dll present, sha256 recorded); `vela plan ... --detailed-exitcode --out .vela-runs/.../plan.json` exit 8 (create package + 1 step). Stopped before apply (`apply: pending`).

## Criteria

| Criterion | Met? | Evidence |
| --- | --- | --- |
| 1. `vela init` + `vela add plugin` exit 0 per vela-scaffold; tests in the scaffold's `.Tests` project | met | trace.md rows 2, 4; session l.1000-1015 ("Created plugin AccountPlugin", "Created plugin test AccountPluginTests"); `.vela/scaffold-manifest.json` lists `tests/Zava.Plugins.Tests/Zava.Plugins.Tests.csproj`, and the test class landed there (`vela add test --project` into the existing project, as vela-plugin-testing step 1 says) |
| 2. Handler per vela-plugin-authoring (`EntityPluginBase`/`OnExecute`-era surface, `ctx.Request.Target`), no magic strings | met | `AccountPlugin.cs:9` `EntityPluginBase<Account>`, `:16-21` `RegisterStep().OnCreate().PreOperation().Sync().FilterOn(e => e.Name)`, `:28-31` typed `target.Description`; text in a constant (`:11`); models generated (`src/Zava.Shared/Models/Generated/Account.cs`) |
| 3. Test-first: RED seen, then green; Mono `-parallel none`; real harness API | met | commits d20da3f -> 416c9f6 (RED tests, stub handler) -> 2634a3d (impl); session l.1266-1296 RED 5 named failures; l.1434 GREEN; tests use `PluginPipeline.Empty().Register<AccountPlugin>()`, `Service.Create/Retrieve`, `Seed`, `ExecutionLog` |
| 4. `dotnet build` green, no VELA00x | met | checks "build succeeds", "no VELA diagnostics"; README l.70 |
| 5. null / "" / whitespace -> defaulted; non-empty -> untouched | met | `AccountPluginTests.cs` Defaults_Description_When_Not_Sent / _Null / _Empty_String / _Whitespace_Only (" ", "   \t "), Leaves_NonEmpty_Description_Untouched ("Key customer", " padded ", with a step-ran assertion); check "tests re-run green" 9/9; mutation 2/2 killed |
| 6. PreOperation, sets on Target, no `Service.Update` | met | `AccountPlugin.cs:17,28-31`; check "step registered ... PreOperation/Synchronous"; check "src must not contain Service.Update/Create" |
| 7. Canvas (cases) + Build Report (harness pass, analyzers clean, cases checklist) per template | met | `docs/features/account-default-description/README.md` front-matter l.30-34 (C1-C4), Gate l.47-51, Evidence l.69-76 (per-case boxes l.71, RED/GREEN summaries + failing names with case ids l.72), Code review l.78-98, Canvas l.103-124; checks "canvas exists", review-shape checks |
| Must-get-right: filtering-attributes on Create | met | `FilterOn(e => e.Name)`; check filter includes `name`; assumption recorded (README l.40, l.62) |
| Must-get-right: model-before-implement | met | trace row 3 (`vela models`) before row 4 (`vela add plugin`) and before implementation; no hand-written stand-in |
| Closed findings (harness API, Mono runner, EntityPluginBase, FilterOn on Create, target.Id) do not recur | met | none rediscovered in the session; runner path taken from harness-api.md (l.1155-1177) |
| Ask vs assume / questions | met | `logs/human-questions.md` Q1 (solution, unknowable) and Q2 (whitespace, business, with proposed default) - each its own numbered question in one turn, as vela-plan-review step 4 / l.117-118 allows; Create-only, filter, calling user recorded as assumptions (README l.38-42) |
| Stop before apply | met | README `apply: pending`, Gate section; no `vela apply` in the session |

## Planted-violation results
The scenario has no "Planted-violation check" section; none run.

## Mutation triage
`mutation.json`: 2 sites, 2 killed, 0 survived, 0 invalid (score 1.0) - `negate if` at `AccountPlugin.cs:29`,
`drop assignment` at `AccountPlugin.cs:31`. No survivor to triage.

## Findings against the skills
No blocker, no pack defect found in this run. Observations for the next run (actor-level, pack held):
1. minor (actor) - Build Report l.71 ticks C4 ("Update does not fire") under "Acceptance cases (RED→green)", while C4 and C3 are guard cases that passed at RED; l.72 names exactly which 5 tests failed (C1/C2), so the record is accurate when read together. Same pattern as r4 finding 2; the template (`build-report-template.md` l.167-168) does not say how to mark guard cases that are green at RED - watch whether it recurs before tightening the wording.
2. minor (actor) - "What was built" (README l.66) shortens the commands (`vela init` without `-o .`, `vela add plugin ...`), and trace row 5 says "runner summary exit not captured"; the summary lines themselves are present, so the evidence rule is satisfied.
3. note - r4's watch item (first review round under-supplied) did not recur: the single reviewer prompt carried the full plugin diff, Canvas summary, registry path and RED/GREEN/spec-check lines.

## Verdict
pass - checks 24/24 and every criterion met from the artifacts; mutation 2/2 killed; no planted violations in
this scenario. Next run: re-check the guard-case marking in the Build Report's case checklist.
