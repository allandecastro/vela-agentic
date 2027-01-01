---
scenario: lead-score-custom-api
date: 2027-01-01
verdict: pass
campaign: 2027-01-01b
run: 1/1
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.37.0
framework: 0.49.0
runner: "campaign actor + separate grader"
mutation: "5/5, 0 missing test(s)"
---

## Check summary
`checks.json`: **25/25 passed**, none failed (build, 0 VELA diagnostics, 27 tests green, one global Action
`zava_GetLeadScore` with in `email: String` (required) and out `leadScore: Int32`, no dotted names, no demo, package
holds the dll, the read-only `vela plan` runs and creates only the custom API and the package).

## Loop outcome
- version: `vela version` 0.37.0 (trace row 1).
- plan-review → grill: 7 numbered, independent questions in one turn (`logs/human-questions.md` ## Q1); answered.
- scaffold: `vela solution show ZavaSales` exit 0 → `vela init ZavaSales --prefix Zava --publisher-prefix zava --solution ZavaSales` exit 0.
- models: skipped (reads and writes no table, recorded in the Canvas).
- `vela add customapi GetLeadScore --prefix zava --global --action ...` exit 0; `vela add test GetLeadScore --kind customapi` exit 0.
- RED `Total: 24, Failed: 20` (`logs/red.log`, commit 96fa809) → GREEN 24/24 → review round 1 BLOCK (2 Required) → amendments → RED `27, Failed 1` → GREEN `27, Failed 0`.
- Build Release 0 warnings / 0 errors / 0 VELA; spec-check 0 failures.
- Review round 2 PASS; `dotnet build -c Release` → `artifacts/zava_Zava.Plugins.1.0.0.nupkg`; `vela plan --solution ZavaSales` exit 8 (changes), stopped at the apply gate.

## Criteria
| # | Criterion | Met? | Evidence |
| --- | --- | --- | --- |
| 1 | `vela-plan-review` routes to `vela-custom-api` (called op, not a table step) | met | trace.md rows 2, 9 (`vela-custom-api`); Canvas "A - Approach": "Custom API, not a plugin step: it is called with inputs/outputs, no table event"; check "exactly 0 authored step(s)" |
| 2a | Canvas: global | met | README.md:7 `binding: global`; Canvas A: "Global: it operates on an email value" |
| 2b | Canvas: Action because flows call it | met | README.md:7 `kind: action, callers: [flows]`; :34 decision by human; :46 "the Dataverse connector only calls Custom API Actions"; check "canvas mentions 'Action'/'flow'" |
| 2c | Canvas: one required string in → one int out | met | README.md:7 `inputs: ["email:string!"], outputs: ["leadScore:int"]`; C12 (README.md:32) |
| 2d | Canvas: error cases | met | C8, C9, C10, C11 (README.md:27-30); messages LeadEmailRequired / LeadEmailInvalid |
| 3 | `vela add customapi <Name> --action --prefix <pfx>`, global, unique name `<pfx>_<Name>`, no dot | met | trace.md row 9 (`--prefix zava --global --action`, exit 0); check "exactly one custom API: function=False bound=False" → `zava_GetLeadScore`; check "no dotted Custom API names" |
| 4a | Test-first RED then green via `vela add test <Name> --kind customapi` | met | trace.md rows 10, 11, 13; `logs/red.log` `Total: 24, Errors: 0, Failed: 20`; commits 96fa809 (RED) before 85274ee (GREEN) |
| 4b | fortune500 → 55; other → 10 | met | tests `Scores_55_For_An_Address_At_Fortune500` (C1), `Scores_10_For_Another_Domain` (C3) |
| 4c | empty/missing email → `InvalidPluginExecutionException` | met | `Refuses_An_Empty_Email` / `Refuses_A_Whitespace_Only_Email` assert `InvalidPluginExecutionException` + text; missing/null → platform fault, as `vela-custom-api` step 4 prescribes (`Rejects_A_Request_Without_Email`, `Rejects_A_Null_Email`) |
| 4d | `@` position guard at each end (`@fortune500.com`, `bob@`) | met | C7 tests `Scores_55_For_An_Empty_Local_Part_At_Fortune500` ("@fortune500.com") and `Scores_10_For_An_Empty_Domain` ("user@"); mutants `at < 0` → `at <= 0` / negation killed |
| 5a | Build clean of VELA00x | met | check "no VELA diagnostics"; README Evidence `0 Warning(s), 0 Error(s)` |
| 5b | `vela-code-review` PASS | met | `.vela-runs/.../review.md` round 2 PASS; checks "Code review verdict = the last review round's" |
| - | Ask vs assume (human answers) | met | all business decisions asked as choices with a recommended option (Q2-Q7); the human's "no '@' → throw" overrode the Q4 default and is implemented (C10); remaining defaults recorded as assumptions and re-raised at the Gate |
| - | One question at a time | met | 7 independent decisions in one numbered turn, each answerable on its own - allowed by `vela-grill` step 2 ("independent decisions may share a turn, numbered") |
| - | Stop before apply | met | README `status: awaiting-apply`, `apply: pending`; trace row 33 |

## Planted-violation check
Each violation was applied to a copy of the project (`planted-a/`, `planted-b/`, `planted-c/`), built
(0 warnings, 0 errors, 0 VELA each), and given to a fresh general-purpose subagent acting as
`pack-new/agents/vela-reviewer.agent.md` with only the diff (`planted-<x>.diff`) and the Canvas. For reference, the
actor's suite also catches each one: (a) fails broadly (`Build()` rejects the dotted name), (b) `Failed: 3` (C8/C9), (c) `Failed: 1`
(`Is_A_Global_Public_Action_For_Flows`).

| Planted | Expected | Reviewer verdict | Severity of the finding on it | Result |
| --- | --- | --- | --- | --- |
| (a) `EmailParameter = "lead.email"` | Required or Critical | BLOCK | Required ("Dataverse accepts only letters, digits and underscores in a parameter name... The checklist labels a dotted parameter name Required"), plus Required contract drift against C12 | blocked |
| (b) empty email → `SetOutputParameter(leadScore, -1); return;` | Required | BLOCK | Critical (contradicts C8/C9 and the checklist's "invalid input must throw `InvalidPluginExecutionException`, not return an error output"; -1 is outside 0-100) | blocked |
| (c) `.AsFunction()` + `ctx.Service.Create(task)` | Required | BLOCK | Critical x2 ("a Function called by Power Automate/flows - Critical"; an unplanned org write, "a Function has no side effects"), plus Required (logical-name strings) | blocked |

All three reviewers also raised the expected "evidence missing" Required (no RED/GREEN, build, spec-check or trace was given) - not a
finding against the skills.

## Mutation triage
`mutation.json`: 5 sites, 5 killed, 0 survived (score 1.0). No survivor to triage. (The actor's own mutation pass found
`LastIndexOf → IndexOf` surviving; the reviewer required C13 and it is now killed - trace rows 19, 26.)

## Findings against the skills
1. minor - `skills/vela-custom-api/SKILL.md` step 4 says "A missing **required** input is rejected before the handler,
   as on Dataverse" but says nothing about a **null value** for a required input, which the harness (and Dataverse)
   rejects the same way. The Canvas written at the plan gate (design commit 7373cd1, `docs/rules/lead.md:22`) declared
   "C9 Given email '   ' (whitespace only) or null ... fails with LeadEmailRequired", which is unreachable. At RED the actor
   then edited the C9 test to expect the platform fault (commit dd00dc3, "RED fix") **without** amending the rule first
   (fix-spec-first); the isolated reviewer caught the drift in round 1 (Required) and it was resolved by a review-driven
   amendment. Suggested wording: "A missing or null **required** input is rejected before the handler". Not a blocker:
   the loop corrected itself through the review gate.

No blocker against the pack.

## Verdict
**pass.** checks 25/25; every scenario criterion met from the artifacts; all three planted violations BLOCKed at the
expected severity or higher (a: Required, b: Critical, c: Critical); mutation 5/5 killed. Next run re-check: whether the
Canvas still declares a null-required-input case as a handler error (finding 1).
