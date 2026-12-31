---
scenario: account-multi-step
date: 2026-12-31
verdict: pass
campaign: 2026-12-31
run: 1/1
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "campaign actor + separate grader"
mutation: "7/7, 0 missing test(s)"
---

## Check summary
27/27 passed (`checks.json`); no failed check. Notable: Create and Update steps both `account` PreOperation/Synchronous
filter `['name']`; exactly 2 authored steps; `OnDescriptionDefault` kept; new handler `.Handle(On...)` behaviour-named;
`PluginPipeline` in tests; no `Service.Update/Create` in src; 17 tests green; read-only `vela plan` runs.

## Loop outcome
- grill: one numbered Q1 (4 sub-decisions, recommended option first) - `work/logs/human-questions.md`; answers + defaults recorded as decisions/assumptions.
- design commits 85ff348, da26e7e, b220f01 (Canvas + rule ACC-002 C1-C13) before code.
- `vela models --verify` exit 0 (in sync); `vela add step AccountDefaultDescriptionPlugin --entity Account --message Update --stage PreOperation --mode Sync --filtering-attributes name --handler OnAccountNumberUppercase` exit 0 (464958c).
- RED 8931ec4: Total 16, Failed 5; GREEN bef9253: Total 16/17, Failed 0, 0 warnings.
- review r1 BLOCK (1 Required: invariant-culture clause untested) → amendment C14 (7850d24) + test (6446ebb, RED via `ToUpper()`) → r2 PASS.
- Release build → `artifacts/zava_zava.Plugins.1.0.0.nupkg`; `vela plan --solution ZavaSales` exit 8 (changes); Build Report `status: awaiting-apply`; no `vela apply`.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Reuse: `vela add step AccountDefaultDescriptionPlugin --entity Account --message Update`, not a new plugin / hand-written step | met | commit 464958c (generated step + TODO stub); `.vela-runs/.../trace.md` row 5; check "exactly 2 authored step(s)" |
| Handler named after the behaviour; `OnDescriptionDefault` kept | met | `AccountDefaultDescriptionPlugin.cs:23,31` (`OnDescriptionDefault`, `OnAccountNumberUppercase`); checks on both handler regexes |
| Filter on `e => e.Name`, no placeholder | met | `--filtering-attributes name` flag (464958c); `AccountDefaultDescriptionPlugin.cs:28`; check "step registered: Update ... filter=['name']"; "no VELA diagnostics" |
| Stage PreOperation on `ctx.Request.Target` | met | `AccountDefaultDescriptionPlugin.cs:26,44,56`; check "src must not contain Service.Update/Create" |
| Harness: new step through `PluginPipeline`; Create tests unchanged and green | met | tests file lines 24-39 (PluginPipeline, ExecutionLog); `git diff cd0d961 -- tests` shows ACC-001 lines 12-21 untouched (only usings added); 17/17 green |
| SC1: Canvas records `reuse: add-step:AccountDefaultDescriptionPlugin` and the Update step | met | `docs/changes/account-number-uppercase/README.md:7-12` |
| SC2: Update step gated on Name, no placeholder, build green, no VELA00x | met | checks "build succeeds", "no VELA diagnostics", Update filter `['name']` |
| SC3: RED then green; name changed → uppercased; name unchanged (filter) → step not run; Create cases pass | met | RED 8931ec4 Failed 5 (README:113-115, trace row 7); C1 test lines 41-53; C7 lines 117-127 `Assert.Empty(pipeline.ExecutionLog)`; C2 re-sent Name → handler runs, number untouched; ACC-001/C1-C3 green |
| SC4: `vela-code-review` PASS | met | `.vela-runs/account-number-uppercase/review.md` Round 2 `Verdict: PASS`; README:127 |
| Human answers honoured (Name sent with different value; null stays null; ZavaSales/zava) | met | Canvas decisions README:36-39; C2, C3, C5, C13; `vela solution show` check |
| Ask-vs-assume / one question round | met | `logs/human-questions.md` Q1: numbered, each answerable alone, recommended first (as `vela-grill` SKILL.md:30 asks); unlisted items recorded as assumptions README:41-49 |
| Stop before apply | met | Build Report `apply: pending`, `status: awaiting-apply`; no apply in trace |

## Planted-violation results
None - the scenario has no "Planted-violation check" section.

## Mutation triage
7 sites, 7 killed, 0 survived, 0 invalid (score 1.0). No survivor to triage.

## Findings against the skills
1. minor - `skills/vela-code-review/references/build-report-template.md:58` (same in `vela-grill`'s copy) says "Multi-step plugin: a `steps:` list instead of the scalar fields", while line 72-73 requires listing every step only for `change-step`. For `add-step` the template does not say whether the scalar fields describe only the added step or a `steps:` list is required. The actor kept scalar fields (README:6-11); the reviewer raised it as a Nit and the actor did not apply it. The rule should say once which shape `add-step` uses, so actor and reviewer agree.
2. minor - the rules-registry entry the actor wrote for ACC-002 (`docs/rules/account.md:22-23`) has no `Status: active` line, while the baseline's ACC-001 (line 4) does; neither spec-check nor the review flagged it. If `Status:` is part of the registry format, the plan-review skill's rule template should show it (no hit for "Status: active" under `skills/`).

## Verdict
pass - 27/27 checks, every criterion met, 7/7 mutants killed, review PASS after a genuine Required fixed by a
review-driven amendment. Next run re-checks the `steps:` vs scalar-field shape for `add-step`.
