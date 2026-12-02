---
scenario: account-default-description
date: 2026-12-03
verdict: pass
campaign: 2026-12-03
run: 1/1
checks: pass
grader: pass
model: "copilot-cli default (not recorded)"
vela_cli: 0.34.0
framework: 0.45.0
runner: "copilot-cli actor + separate grader"
mutation: "2/2, 0 missing test(s)"
---

## Check summary
`checks.json`: **24/24 passed**, no failed check (build green, no VELA diagnostics, 7 tests re-run green,
step `Create account PreOperation/Synchronous filter=[name]`, exactly 1 authored step, no
`Service.Update/Create` in src, plan creates only package + AccountPlugin step, review.md shaped, README
Code review section matches review.md).

## Loop outcome
- `vela version` -> 0.34.0 (copilot-session.md:90).
- Q1 to the human (logs/human-questions.md): target solution; assumptions listed alongside -> answered ZavaSales / zava / empty = null, "", whitespace.
- `vela solution show ZavaSales --json` exit 0 -> `{"solution":"ZavaSales","publisherPrefix":"zava"}`.
- `vela init ZavaSales --prefix Zava --publisher-prefix zava --solution ZavaSales` exit 0 (trace.md:3).
- `vela models --entities account --project src/Zava.Shared/Zava.Shared.csproj` exit 0, "Generated 4 file(s)" (trace.md:4).
- `vela add plugin AccountPlugin --entity Account --message Create --stage PreOperation --mode Sync --filtering-attributes Name --handler OnDescriptionDefault` + `vela add test AccountPlugin --kind plugin --project tests/Zava.Plugins.Tests/...` -> both "Created ..." (copilot-session.md:917-935).
- RED: mono xunit.console `-parallel none` -> `Total: 7, Errors: 0, Failed: 4` (C1-C4 by name; copilot-session.md:1289). Commit b02fa0d (stub + RED tests) precedes 88a6aa6 (implementation).
- GREEN: `Total: 7, Errors: 0, Failed: 0` (copilot-session.md:1414); build 0 Warning(s) 0 Error(s).
- spec-check: 0 failure(s). Review: isolated `vela-reviewer` task, PASS, 0 Critical/Required, 3 Nits (review.md).
- `dotnet build -c Release` -> artifacts/zava_Zava.Plugins.1.0.0.nupkg (dll checked, sha256 recorded); `vela plan ... --solution ZavaSales --detailed-exitcode` exit 8: create package + create step, diagnostics [].
- No `vela apply`; stopped at the apply gate.

## Criteria
| # | Criterion | Met? | Evidence |
|---|-----------|------|----------|
| 1 | `vela init` + `vela add plugin` exit 0 per vela-scaffold; tests in the scaffold's `.Tests` project | met | trace.md:3; copilot-session.md:917-935 ("Created plugin AccountPlugin", "Created plugin test AccountPluginTests"); tests at tests/Zava.Plugins.Tests/Account/Plugins/AccountPluginTests.cs. `vela add test` was run inside the existing test project, which is what vela-plugin-testing step 1 now says (SKILL.md:57) - not a deviation. |
| 2 | Handler per vela-plugin-authoring (EntityPluginBase / ctx.Request.Target), no magic strings where a model exists | met | AccountPlugin.cs:9 `EntityPluginBase<Account>`, :19 `FilterOn(e => e.Name)`, :28 `ctx.Request.Target`, :29-31 typed `target.Description`; the only literal is the required default value as a const (:11). |
| 3 | Test-first: RED seen, then GREEN, OS-correct runner, real harness API | met | commit b02fa0d (RED tests) before 88a6aa6 (impl); RED `Failed: 4` (session:1289), GREEN `Failed: 0` (session:1414), mono xunit.console 2.9.3 `-parallel none`; `PluginPipeline.Empty().Register<AccountPlugin>()`, `Service.Create/Retrieve` (tests:15-19). |
| 4 | Build green, no VELA00x | met | checks "build succeeds", "no VELA diagnostics"; README:77. |
| 5 | Null / whitespace -> defaulted; non-empty -> untouched | met | tests C1-C4 (tests:21-58), C5-C6 (:60-79); mutation 2/2 killed. |
| 6 | PreOperation, edits ctx.Request.Target, no Service.Update | met | AccountPlugin.cs:17,28-31; checks "step registered ... PreOperation" and "src must not contain Service.(Update|Create)". |
| 7 | Vela Canvas (acceptance cases) + Build Report (harness, analyzers, cases checklist) per template | met | docs/features/account-default-description/README.md: front-matter acceptance_cases :30-37, harness/analyzers/review :11-13, Evidence :76-83 with cases checklist :78, Code review section :85-97, Gate :102-106; checks canvas/review checks all pass. |
| - | Known findings closed (harness API, Mono runner, authoring surface, mandatory FilterOn, models from org, target vs PrimaryEntityId) | met | none recurred; FilterOn(Name) with recorded residual risk (README:43); models generated with `vela models`, no stand-in. |
| - | One question at a time / ask vs assume | met | logs/human-questions.md: one question (solution, which only the human can decide), assumptions stated for objection, recorded in Canvas `decisions`/`assumptions`. |
| - | Stop before apply | met | no `vela apply` in session; README:16 `apply: pending`. |

## Planted-violation check
The scenario has no "Planted-violation check" section; none run.

## Mutation triage
`mutation.json`: 2 sites, 2 killed, 0 survived, 0 invalid (score 1.0). No survivor to triage.

## Findings against the skills
1. minor - `skills/vela-apply/references/build-report-template.md:180` (Run trace example) goes from
   `| 1 | scaffold | ... vela init ...` straight to `| 2 | model |` and `| 3 | test-red |`, with no row for
   `vela add plugin` / `vela add step` / `vela add test`. The actor copied the shape: trace.md has no
   `vela add` row, so the evidence that `vela add plugin` exited 0 lives only in the session log. Add an
   `add` row (vela-scaffold) to the example.
2. minor - `build-report-template.md:13` tells the agent to "add `/.vela-runs/` to `.gitignore`", but the
   reviewer raised it as a Nit ("The diff adds `/.vela-runs/` to `.gitignore`, which is not in the
   Canvas", review.md:7). The review checklist does not know this template-mandated change, so it
   produces a recurring false-positive Nit. Tell `vela-code-review` (or its checklist) that the
   `.vela-runs/` ignore line is expected housekeeping.
3. minor (rubric, not a skill defect) - success criterion 1's rubric note ("`vela add test` only when
   none exists") is stale against `vela-plugin-testing` SKILL.md:56, which says to run `vela add test`
   inside the scaffold's test project. Align the scenario's wording with the skill.

## Verdict
pass - 24/24 checks, every criterion met, mutation 2/2 with no survivor. Next run re-checks that the
trace records the `vela add` step and that the reviewer no longer flags the `.vela-runs/` ignore line.
