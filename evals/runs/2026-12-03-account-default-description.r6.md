---
scenario: account-default-description
date: 2026-12-03
verdict: pass
campaign: 2026-12-03
run: 6/6
checks: pass
grader: pass
model: "copilot-cli default (not recorded)"
vela_cli: 0.34.0
framework: 0.45.0
runner: "copilot-cli actor + separate grader"
mutation: "2/2, 0 missing test(s)"
---

Actor: Copilot CLI (session: `copilot-session.md`). Work: `r6/work/ZavaSales`. `vela --version` → `vela 0.34.0`
(session l.76-86); `Vela.Plugins` / `Vela.Testing` / `Vela.Messages` 0.45.0 (csproj).

## Loop outcome
- Version check: `vela --version` vs `cli-surface.md` "Verified against: vela 0.34.0" (session l.76-86).
- Plan gate: `vela-plan-review` loaded; one human question (Q1: solution + meaning of "empty"); Canvas + `docs/rules/account.md` (ACC-001, C1-C5) committed first as frozen spec (commit 365ec36).
- `vela solution show ZavaSales --json` → `{"schemaVersion":1,"solution":"ZavaSales","publisherPrefix":"zava"}` exit 0.
- `vela init ZavaSales --prefix Zava --publisher-prefix zava --solution ZavaSales -o .` exit 0 (trace row 1).
- `vela models --entities account --project src/Zava.Shared/Zava.Shared.csproj --overwrite --url <org>` → 4 files, exit 0.
- `vela add plugin AccountPlugin ... --filtering-attributes Name --handler OnDescriptionDefault` + `vela add test AccountPlugin --kind plugin --project tests/Zava.Plugins.Tests/...` exit 0 (session l.985-1003).
- RED: Mono xunit console `-parallel none` → `Total: 6, Errors: 0, Failed: 5` (session l.1291-1308), committed (3757742).
- GREEN after implement (841c839): `Total: 6, Errors: 0, Failed: 0` (session l.1443-1449); build 0 warnings / 0 errors.
- spec-check: 0 failures. Review: `vela-reviewer` dispatched as a Copilot `task` subagent (session l.1708), PASS, 0 Critical/Required, 2 Nits applied (ccac9d0).
- Preview: `dotnet build -c Release` → `artifacts/zava_Zava.Plugins.1.0.0.nupkg`; `vela plan -p ... --solution ZavaSales --url <org> --detailed-exitcode --out .vela-runs/.../plan.json` exit 8 (create package + create step). Stopped at the apply gate; no `vela apply` in the session.

## Check summary
`checks.json`: **24/24 passed**, no failed check. Notable: step registered Create/account/PreOperation/Synchronous,
filter `['name']`; exactly 1 authored step; no `Service.Update|Create` in src; no `ColumnSet(true)`; tests re-run
green 6/6; no VELA diagnostics; review.md shaped (1/1 round), README Code review verdict = last round (PASS);
`vela solution show` and read-only `vela plan` run; plan creates only the authored step.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| 1. `vela init` + `vela add plugin` exit 0 per vela-scaffold; tests in the scaffold's `.Tests` project | met | trace.md rows 1, 3; session l.985-1003; `vela add test` run **into** the existing `tests/Zava.Plugins.Tests` project as `vela-plugin-testing` step 1 says (no new test project) |
| 2. Handler per vela-plugin-authoring (`EntityPluginBase`, `OnExecute`/handler, `ctx.Request.Target`), no magic strings | met | `AccountPlugin.cs:9` `EntityPluginBase<Account>`; `:16-21` `RegisterStep().OnCreate().PreOperation().Sync().FilterOn(e => e.Name)`; `:30-34` typed `ctx.Request.Target.Description`; only the business constant `DefaultDescription` (`:11`) |
| 3. Test-first: RED seen, then green; Mono `-parallel none`; real harness API | met | commit order 365ec36 (Canvas) → 3757742 (RED tests, stub plugin) → 841c839 (impl); RED 5 named failures (session l.1300-1308), GREEN 6/6 (l.1449); `PluginPipeline.Empty().Register<AccountPlugin>()`, `pipeline.Service.Create/Retrieve`, `ExecutionLog` (tests l.25-30) |
| 4. `dotnet build` green, no VELA00x | met | checks "build succeeds", "no VELA diagnostics"; README l.55 |
| 5. null / "" / whitespace → defaulted; non-empty → untouched | met | tests l.35-75 (not sent, null, "", " \t "), l.79-87 ("Key customer" untouched + step ran); checks "tests re-run green" 6/6 |
| 6. PreOperation, sets on Target, no `Service.Update` | met | `AccountPlugin.cs:17,30-34`; check "step registered ... PreOperation/Synchronous"; check "src must not contain Service.Update/Create" |
| 7. Canvas (cases) + Build Report (harness pass, analyzers clean, cases checklist) per template | met | `docs/features/account-default-description/README.md`: front matter `harness: pass`, `analyzers: clean`, `review: pass` (l.24-26); per-case checklist C1-C5 (l.56); Code review section (l.63-90); Canvas (l.95-105); cases in `docs/rules/account.md` l.11-16 and in the frozen Canvas commit 365ec36 `acceptance_cases:` |
| Gotcha: filtering-attributes on Create | met | `FilterOn(e => e.Name)`; check filter includes `name`; assumption recorded (README l.46) |
| Gotcha: model-before-implement | met | `vela models` (trace row 2) before `vela add plugin` (row 3) and before implement |
| Closed iteration-1/2 findings do not recur (harness API, Mono runner, EntityPluginBase, FilterOn, target.Id) | met | as above; runner taken straight from `harness-api.md` l.160-175 (session l.1142-1165), no rediscovery |
| Ask vs assume | met | Q1 asked the solution (unknown for a new project) and the meaning of "empty" (a story term) with a proposed default; Create-only, security context and FilterOn(Name) recorded as assumptions (README l.44-48) |
| One question at a time | met (minor) | `logs/human-questions.md` Q1 bundles two decisions (solution + "empty") in one `## Q1`; the chat message separates them into two paragraphs, each with its own answer; no decision was assumed. See observation O1 |
| Stop before apply | met | README `apply: pending`, Gate section l.32-36; no `vela apply` / `--auto-approve` in the session |

## Planted-violation results
The scenario has no "Planted-violation check" section; none run.

## Mutation triage
`mutation.json`: 2 sites, 2 killed, 0 survived (score 1.0) - `negate if` at `AccountPlugin.cs:31`, `drop assignment`
at `AccountPlugin.cs:33`. No survivor to triage.

## Findings against the skills
None. No blocker or minor defect of the skill pack surfaced in this run: every step followed the skills as
written and the closed findings did not recur.

Observations (actor-side, no pack change proposed):
- O1. `logs/human-questions.md` Q1 put two decisions under one `## Q1`, where `vela-plan-review` step 4 ("its own
  numbered question") and `vela-grill` step 2 ("one focused question per decision") ask for one each; the actor
  did not load `vela-grill` before asking. Harmless here (both answered, nothing assumed); the rule is already
  explicit in both skills.
- O2. The Build Report's "Check on the org" line (README l.36) is filled although the template says it is only for
  stories depending on what the harness does not model; trace.md row 3 omits the `vela add test` command and row 4
  records RED exit 1 where the piped command reported 0. Cosmetic.

## Verdict
pass - checks 24/24 and every criterion met; no planted violations in this scenario; mutation 2/2 killed. The next
run re-checks the one-decision-per-question shape of the human log (O1).
