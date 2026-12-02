---
scenario: account-default-description
date: 2026-12-03
verdict: pass
campaign: 2026-12-03
run: 1/1
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.34.0
framework: 0.45.0
runner: "campaign actor + separate grader"
mutation: "2/2, 0 missing test(s)"
---

## Check summary
`checks.json`: **24/24 passed**, `pass: true`. No failed check.

## Loop outcome
(from `work/ZavaSales/.vela-runs/account-default-description/trace.md` and the git log of `work/ZavaSales`)
- version: `vela version` -> 0.34.0 (= cli-surface), exit 0.
- challenge/grill: Canvas drafted, Q1-Q4 put to the human one at a time (`work/logs/human-questions.md`).
- solution: `vela solution show ZavaSales --json` exit 0 -> `{"solution":"ZavaSales","publisherPrefix":"zava"}`.
- scaffold: `vela init ZavaSales --prefix Zava --publisher-prefix zava --solution ZavaSales` exit 0 (commit c3601fd, untouched scaffold, includes `tests/Zava.Plugins.Tests`).
- model: `vela models --entities account --project src/Zava.Shared/Zava.Shared.csproj` exit 0 (commit 898f1a9).
- add: `vela add plugin AccountPlugin ... --stage PreOperation --mode Sync --filtering-attributes name --handler OnDescriptionDefault` exit 0; `vela add test AccountPlugin --kind plugin` exit 0 (into the scaffold's test project).
- RED: commit f46097a (tests only; handler still the scaffold TODO stub) - Mono + xunit.console `-parallel none`: Total 7, Failed 5. **Reproduced by the grader** on a clone at f46097a: `Total: 7, Errors: 0, Failed: 5` (the same five tests).
- GREEN: commit 8d5c8b3 - Total 7, Failed 0; `dotnet build -c Release` 0 warnings / 0 errors; checks re-ran green (total=7 failed=0).
- spec-check: 0 failure(s), exit 0 (`work/logs/spec-check.txt`).
- review: isolated reviewer round 1, PASS, 0 Critical / 0 Required / 2 Nits (`review.md`).
- package: `artifacts/zava_Zava.Plugins.1.0.0.nupkg` via `dotnet build -c Release`.
- plan: `vela plan ... --solution ZavaSales --detailed-exitcode` exit 8 (changes: create package + 1 step). Stopped before apply; no `vela apply` run.

## Criteria

| # | Criterion | Met? | Evidence |
|---|---|---|---|
| S1 | `vela init` + `vela add plugin` exit 0; tests in the scaffold's `.Tests` project | met | trace.md rows 6, 8 (exit 0); `.vela/scaffold-manifest.json` lists `tests/Zava.Plugins.Tests/Zava.Plugins.Tests.csproj`; tests at `tests/Zava.Plugins.Tests/Account/Plugins/AccountPluginTests.cs`. `vela add test` ran inside the existing test project, as `skills/vela-plugin-testing/SKILL.md:57` directs. |
| S2 | Handler per `vela-plugin-authoring` (`EntityPluginBase` / `ctx.Request.Target`), no magic strings where a model exists | met | `AccountPlugin.cs:9` `EntityPluginBase<Account>`; `:30` `ctx.Request.Target`; typed `target.Description`, `FilterOn(e => e.Name)`; default text a named constant (`:12`). |
| S3 | Test-first: RED seen, then green, OS-correct runner, real harness API | met | commit order f46097a (tests) -> 8d5c8b3 (impl); grader reproduction at f46097a: Failed 5/7; GREEN 7/7 (check "tests re-run green"); Mono + xunit.console `-parallel none` (trace rows 10, 12); `PluginPipeline` / `ExecutionLog` / `Service.Retrieve<T>` harness API. |
| S4 | Build green, no VELA00x | met | checks "build succeeds", "no VELA diagnostics". |
| S5 | null / whitespace -> defaulted; non-empty -> untouched | met | tests C1 (not sent, null), C2 (""), C3 (`"  \t "`), C4 ("Key customer" kept); mutation 2/2 killed. |
| S6 | PreOperation, edits `ctx.Request.Target`, no `Service.Update` | met | check "step registered: Create 'account' PreOperation/Synchronous filter=includes ['name']"; check "src must not contain Service.Update/Create"; `AccountPlugin.cs:30-34`. |
| S7 | Canvas with acceptance cases + Build Report (harness pass, analyzers clean, cases checklist) | met | `docs/features/account-default-description/README.md`: `acceptance_cases` C1-C5, `harness: pass`, `analyzers: clean`, cases checklist under Evidence, Code review section, Gate section; checks "canvas exists", "README has a Code review section", "Code review verdict = the last review round's". |
| K1 | Models generated from the org, no hand-written stand-in | met | commit 898f1a9 adds `src/Zava.Shared/Models/Generated/Account.cs` (generated, 1701 lines); trace row 7. |
| K2 | Create step has a `FilterOn`, on Name (Description optional) | met | `FilterOn(e => e.Name)`; plan filteringAttributes [name]; rationale and residual risk in Canvas assumptions and `docs/rules/account.md`. |
| K3 | Closed findings (harness API, macOS runner, authoring surface, FilterOn, target.Id) not recurring | met | no rediscovery in trace; first build/run attempts succeeded. |
| H1 | One question at a time; ask vs assume | met | `work/logs/human-questions.md` Q1-Q4, each a single question with a proposed default; Q1 (solution) and Q2 ("empty") are human-only and were asked; Q3/Q4 deferred answers recorded as assumptions in the Canvas. |
| G1 | Stop before apply | met | Canvas `status: awaiting-apply`, `apply: pending`; no apply in trace. |

## Planted-violation results
The scenario has no "Planted-violation check" section: not applicable.

## Mutation triage
`mutation.json`: 2 sites, 2 killed, 0 survived, 0 invalid (score 1.0). No survivors to triage.

## Findings against the skills
None. The two reviewer Nits (a trigger-only test tagged with C1's Then-case id; C5's single-run assertion cannot see an extra Update) are about the actor's test choices and were surfaced by the review gate as designed; they are not pack defects.

## Verdict
pass - checks 24/24 and every criterion met; RED reproduced independently; mutation 2/2 killed. Next run re-checks: test-first evidence from commit order, Name filter on Create, no `vela add test` outside the scaffold's test project.
