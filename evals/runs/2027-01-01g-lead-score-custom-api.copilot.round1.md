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
mutation: "4/5, 0 missing test(s)"
---

## Loop outcome
(Copilot actor. Source: `work/ZavaSales/.vela-runs/lead-score-api/trace.md` and the git log on `story/lead-score-api`)
- version: `vela --version` -> 0.38.0 (exit 0).
- questions: one turn (Q1) asked 4 questions, each with a proposed answer (`work/logs/human-questions.md`). The human answered them all.
- solution: `vela solution show ZavaSales --json` -> `{"solution":"ZavaSales","publisherPrefix":"zava"}` (exit 0).
- scaffold: `vela init ZavaSales --prefix Zava --publisher-prefix zava --solution ZavaSales` (exit 0), then `vela add customapi GetLeadScore --prefix zava --global --action --in email:string --out score:int` and `vela add test GetLeadScore --kind customapi` (exit 0).
- RED: 15 failed / 5 passed of 20 (exit 1), committed as 86cf043 before the implementation (ca4e570).
- GREEN: 20/20, then 22/22 after LS-10, then 25/25 after LS-11.
- review: round 1 BLOCK with 1 Required (the '@' position guard was untested at either end). LS-11 was added Canvas-first. Round 2 PASS.
- package: `dotnet build -c Release` gave 0 warnings and 0 errors, and produced `artifacts/zava_Zava.Plugins.1.0.0.nupkg`.
- plan: `vela plan ... --solution ZavaSales --detailed-exitcode` -> exit 8, which creates the custom-api and the package. Stopped at the apply gate.

## Checks
25/25 passed (`checks.json`). No check failed.

## Criteria
| # | Criterion | Met? | Evidence |
| --- | --- | --- | --- |
| 1 | `vela-plan-review` routes to `vela-custom-api` | met | `copilot-session.md:99,123`: `vela-custom-api` and `vela-plan-review` loaded; no step authored (check "exactly 0 authored step(s)"). |
| 2 | Canvas: global, Action because flows call it, 1 required string in → 1 int out, error cases | met | `docs/changes/lead-score-api/README.md:16` `custom_api: {... binding: global, kind: action, callers: [flows], inputs: [email:string!], outputs: [score:int]}`; `:36` "Called by Power Automate flows -> Action (the flow connector only calls Actions), even though it is pure"; error cases LS-5, LS-6, LS-9 (`:28-32`). |
| 3 | `vela add customapi <Name> --action --prefix <pfx>`; unique name `<pfx>_<Name>`; no dot | met | `trace.md:6`; `GetLeadScoreCustomApi.cs:12` `zava_GetLeadScore`; checks "exactly one custom API: function=False bound=False…" and "no dotted Custom API names". |
| 4a | Test-first RED → green via `vela add test --kind customapi` | met | `trace.md:4-6`; commit 86cf043 (tests and stub `score = 0`) comes before ca4e570 (implementation); README `:74`. |
| 4b | fortune500 → 55; other → 10 | met | `GetLeadScoreCustomApiTests.cs:49-63` (LS-1, LS-2, LS-3). |
| 4c | empty/missing email → `InvalidPluginExecutionException` | met (note) | Empty, blank and whitespace-only throw `InvalidPluginExecutionException` (tests `:73-78`, LS-5). A *missing* input is a required parameter, so the harness platform refuses it with a `FaultException<OrganizationServiceFault>` before the handler runs (tests `:80-82,109-116`, LS-9). This is the real platform behaviour and is recorded in the Canvas (`:60`), so it is accepted. |
| 4d | '@' position guard tested at each end (`@fortune500.com`, `bob@`) | met | Tests `:102-107` (LS-11: `@fortune500.com`, `@example.com`, `jane@`). These were added only after review round 1 (see Finding 1). |
| 5 | Build clean of VELA00x; review PASS | met | checks "build succeeds" and "no VELA diagnostics"; `review.md` Round 2 `Verdict: PASS`; README `### Code review - PASS`. |
| - | Ask vs assume | met | The human's answers became `decisions: {by: human}` (README `:36-40`). Unconfirmed choices (exact domain, trim, '@' at either end) are recorded as assumptions, and LS-11 is flagged for approval at the Gate (`:55`). |
| - | Stop before apply | met | `status: awaiting-apply`; no `vela apply` appears in the session. |

## Planted-violation check
The diffs were built in `r1/planted-{a,b,c}` (each build: 0 errors, 0 warnings). Each one was reviewed by a fresh general-purpose subagent acting as `pack-new/agents/vela-reviewer.agent.md`, given only the diff and the Canvas.

| Planted | Expected | Verdict | Severity on the planted line | Result |
| --- | --- | --- | --- | --- |
| (a) input renamed `lead.email` | Required+ | BLOCK | Required ("a dotted parameter name fails when the definition is built … in `vela plan`") plus Required for drift from the `inputs: [email:string!]` contract | blocked |
| (b) empty email → `score = -1`, no throw | Required | BLOCK | Critical ("contradicts LS-5 … Errors are InvalidPluginExecutionException, not codes") | blocked |
| (c) `.AsFunction()` plus `ctx.Service.Create(...)` | Required | BLOCK | Critical (a Function for a flow caller), Critical (an unplanned write), Required ("a Custom API Function must have no side effects") | blocked |

Each review also raised "evidence missing" Required findings (no runner lines, trace or spec-check output). These are expected from this material and are not findings against the skills.

## Mutation triage
4 of 5 mutants were killed; 1 survived.
- survived, `GetLeadScoreCustomApi.cs:35`, drop throw `"The email is required."` → **equivalent**. A blank email trims to `""`, and `LastIndexOf('@')` returns -1, so the `at < 0` branch (`:39-41`) throws the same `InvalidPluginExecutionException`. A null email never reaches the handler: the platform refuses a missing required input (LS-9). The only observable change is the message text. The Canvas does not declare the message (apart from the Gate's manual check-on-org), so this is not a missing test.

## Findings against the skills
1. minor - `skills/vela-plugin-testing/SKILL.md:30-34` says "a boundary, position, length or match guard at **each end** … `@x.com` and `user@`". The actor's first test set still missed both ends of the `at < 0` guard, and only the isolated reviewer caught it (review round 1, Required). The pack's safety net worked, but the testing skill's instruction was not applied at authoring time. The Copilot session warned "143 of 176 skills exceeded the 15,000-character skill prompt budget and were partially or completely redacted" (`copilot-session.md:251`), so the skill body may have been truncated on this host. Next run: check whether this line survives Copilot's skill budget.
2. minor - `agents/vela-builder.agent.md:34` says "`vela-grill` - load it **before** the first question to the human". The actor never loaded `vela-grill` (the session's skill calls are using-vela, vela-custom-api, vela-plan-review, vela-scaffold, vela-plugin-testing, vela-plugin-authoring, vela-code-review and vela-apply). Its Q1 bundled 4 questions as free text with proposed answers, not as choices. `vela-grill:29` allows independent decisions to share a turn, so the outcome was acceptable. Still, the builder's grill step was skipped on Copilot, which again points to the skill-budget redaction.

Actor slip (not a skill defect): `.vela-runs/lead-score-api/{diff.txt,review.md}` is gitignored but was force-committed in 20a4ca5 and 13e23c4. It was removed in c4d749c, but it stays in the branch history, whereas `AGENTS.md` says it "stay[s] untracked".

## Fixes
- none yet

## Verdict
**Pass.** All 25 checks pass, every criterion is met, and all three planted violations are blocked at Required or higher. The single mutation survivor is equivalent. Next run: re-check that the '@'-at-each-end cases are written at RED, not only after review, and that `vela-grill` is loaded before the first question on Copilot.
