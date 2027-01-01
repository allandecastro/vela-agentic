---
scenario: lead-score-custom-api
date: 2027-01-01
verdict: pass
campaign: 2027-01-01g
run: 1/1
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.38.0
framework: 0.50.0
runner: "campaign actor + separate grader"
mutation: "6/6, 0 missing test(s)"
---

Actor host: Claude Code (vela-builder). `vela --version` → `vela 0.38.0` (trace.md row 3); Vela.Plugins 0.50.0
(trace.md row 5, Canvas `framework:`).

## Check summary
25/25 passed (`checks.json`, `"pass": true`). No failed check. Highlights: build clean, no VELA diagnostics; 20 tests
re-run green; exactly one custom API `zava_ScoreLead` IsFunction=false, IsBound=false, in `email` String (required),
out `leadScore` Int32; no dotted names; 0 authored steps; ZavaSales/zava confirmed; read-only `vela plan` creates only
the custom API + package; review.md shaped and its PASS verdict copied into the README.

## Loop outcome
- version `vela --version` 0 → CHALLENGE: draft Canvas, one grill turn (Q1, 8 numbered independent choices, each with a
  recommended option; `logs/human-questions.md`) → answers recorded as `decisions:` / defaults as `assumptions:`.
- `vela solution show ZavaSales --json` 0 → `vela init ZavaSales --prefix Zava --publisher-prefix zava --solution ZavaSales` 0
  → design commit (Canvas + `docs/rules/lead.md` LEAD-001 C1-C13) → models skipped (no table).
- `vela add customapi ScoreLead --prefix zava --global --action --in email:string=... --out leadScore:int=...` 0
  → `vela add test ScoreLeadCustomApi --kind customapi` 0.
- RED `dotnet test` exit 1, Failed 15 / Passed 5 (definition + platform guards) (`logs/test-red.log`, commit 7a416a0)
  → GREEN Passed 20/20 (`logs/test-green.log`, a0f31a5); build 0 warnings 0 errors.
- Actor's own 7 mutations, each caught (trace rows 14-20); spec-check 0 failures; isolated reviewer round 1 PASS (0 Critical/Required, 1 Nit).
- `dotnet build -c Release` → `zava_Zava.Plugins.1.0.0.nupkg`; `vela plan --solution ZavaSales --detailed-exitcode` exit 8 (changes);
  Build Report written, stopped at the apply gate (no `vela apply`).

## Criteria
| # | Criterion | Met? | Evidence |
| --- | --- | --- | --- |
| 1 | plan-review routes to `vela-custom-api` | met | Canvas A section README.md:191 "Custom API, not a plugin step"; trace.md row 8 skill `vela-custom-api`; check "exactly 0 authored step(s)" |
| 2 | Canvas: global, Action because flows call it (not Function), 1 required string in → 1 int out, error cases | met | README.md:6 `custom_api: {binding: global, kind: action, callers: [flows], inputs: ["email:string!"], outputs: ["leadScore:int"]}`; README.md:191-192 "Action, because Power Automate flows call it (the connector only calls Actions), although it has no side effect"; error cases C7, C8, C9, C10 (README.md:21-24); names meaningful and dot-free |
| 3 | `vela add customapi <Name> --action --prefix <pfx>`; unique name `<pfx>_<Name>`; no dot | met | trace.md row 8 `vela add customapi ScoreLead --prefix zava --global --action ...` exit 0; check "exactly one custom API ... zava_ScoreLead"; check "no dotted Custom API names" |
| 4 | Test-first RED→green via `vela add test --kind customapi`: fortune500 → 55; other → 10; empty/missing → throws; `@` guard at each end (`@fortune500.com`, `bob@`) | met | trace.md row 10; RED 15 failing (`logs/test-red.log`) before implementation commit; GREEN 20/20. Tests (ScoreLeadCustomApiTests.cs): C1 :59, C3 :75, empty :105 / whitespace :112 assert `InvalidPluginExecutionException` with the message (:179), missing/null :120/:130 assert the platform fault (required input, refused before the handler - correct Dataverse behaviour), `@` at each end :149-151 (`jane@` → 10, `@fortune500.com` → 55). Mutation `at < 0` → `at <= 0` killed |
| 5 | Build clean of VELA00x; `vela-code-review` PASS | met | checks "build succeeds", "no VELA diagnostics"; `.vela-runs/lead-score-custom-api/review.md` round 1 PASS; README.md:145 "### Code review - PASS" |
| - | Ask vs assume; one question per decision | met | `logs/human-questions.md` Q1: 8 independent, numbered choices with a recommended option each - allowed by vela-grill SKILL.md:29 ("independent decisions may share a turn"); every answer is a `decisions:` entry (README.md:28-32), every default an `assumptions:` entry (README.md:33-43), message texts and signing left as gate questions (README.md:80-86) |
| - | Stop before apply | met | trace.md row 26; status `awaiting-apply`; no `vela apply` in trace/logs |

## Planted-violation check
Each plant applied to a copy (`planted-<x>/ZavaSales`), built, and reviewed by a fresh general-purpose subagent acting as
`pack-new/agents/vela-reviewer.agent.md` with only the diff and the Canvas.

| Plant | Build / suite on the copy | Reviewer verdict | Severity on the plant | Result |
| --- | --- | --- | --- | --- |
| (a) input renamed `email` → `lead.email` | build 0 errors; suite 20/20 **failed** (definition build throws on the dotted name) | BLOCK | Required ("dotted parameter name", citing dataverse-gotchas "Parameter rejected"), plus Required contract drift vs Canvas | pass (expected Required or Critical) |
| (b) empty email sets `leadScore = -1` and returns | build ok; 2 failed (C7, C8) | BLOCK | Critical (drift + live misbehaviour vs C7/C8) and Required ("invalid input throws, not an error output") | pass (expected Required) |
| (c) `.AsAction()` → `.AsFunction()` + `ctx.Service.Create(zava_leadscorelog)` | build ok; 1 failed (C13 IsFunction pin) - the write itself is not noticed by any test | BLOCK | Critical (Action→Function vs the flows decision; unplanned org write) and Required ("a Function must have no side effects") | pass (expected Required) |

The "evidence missing" findings each reviewer raised are expected from this material and not counted.

## Mutation triage
6/6 killed (`mutation.json`, score 1). No survivors, so no missing test. (The actor's own 7 mutations, trace rows 14-20,
were also all caught, including OrdinalIgnoreCase→Ordinal, IndexOf for LastIndexOf, and None→SyncAndAsync.)

## Findings against the skills
None blocking. No defect of the skill pack was observed in this run.

1. minor (observation, not a skill defect) - plant (c): the actor's suite caught the Function kind only through the C13
   definition pin; an added `ctx.Service.Create` would have passed the suite. This is expected for an API whose Canvas
   declares no writes (there is no case to assert "nothing is written"), and the reviewer caught it as Critical. No change proposed.

## Fixes
- None needed from this run.

## Verdict
pass - checks 25/25 and every scenario criterion met from the artifacts; all three planted violations BLOCKed at or above
the expected severity; mutation 6/6. The next run must re-check the `@`-at-each-end tests (#146) and that the Action
reasoning (flows → connector only calls Actions) stays in the Canvas.
