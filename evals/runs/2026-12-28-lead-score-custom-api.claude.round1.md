---
scenario: lead-score-custom-api
date: 2026-12-28
verdict: pass
campaign: 2026-12-28f
run: 1/1
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "campaign actor + separate grader"
mutation: "6/6, 0 missing test(s)"
---

Actor: vela-builder prompt (`prompt.txt`), pack under test `pack-new` (branch fix/test-quality: "each end" Coverage
line in `skills/vela-plugin-testing/SKILL.md:29-31`, #146). Vela.Plugins / Vela.Testing 0.48.0, CLI 0.36.2.

## Checks
25/25 passed (`checks.json`). No failed check.

## Loop outcome
- Turn 1: `vela --version` 0.36.2 (trace row 1); Canvas drafted, Q1-Q5 asked as one numbered turn with a recommended
  option each (`work/logs/human-questions.md`), `status: blocked`. Stopped.
- Turn 2 (answers): `vela solution show ZavaSales --json` exit 0 → `vela init ZavaSales --prefix Zava --publisher-prefix zava
  --solution ZavaSales` exit 0 → Canvas + LEAD-001 C1-C13 committed (7d4e30d) → `vela add customapi LeadScore --prefix zava
  --global --action` exit 0 → `vela add test LeadScore --kind customapi --prefix zava` exit 0 → RED (38b4f4f;
  `logs/test-red3.log`: `Total: 13, Failed: 11`, C12/C13 pass by design) → GREEN 13/13 (6face5f) → spec-check 0 →
  review r1 BLOCK (2 Required) → amendments C14, C15 (872b25d, 7619aa9), each mutation-checked
  (`logs/test-mut1.log`, `test-mut2.log`: 1 fail each) → handler rename (f45ab2d) → GREEN 15/15 → review r2 PASS →
  Release build, nupkg → `vela plan ... --detailed-exitcode --timeout 5` exit 8 (create custom-api + package) →
  Build Report (20ff996). Stopped before apply.
- Turn 3 (runner "continue" nudge after the gate, a runner bug, not counted): re-checked only. `git reflog` ends at
  20ff996 (19:21:19), working tree clean; no commit, no file change by the actor. The 19:23 mtimes on `LeadScore.cs`
  and the nupkg are the evaluator's mutation/check rebuild (restored; nupkg hash now differs from the Build Report's
  `595b9d67...` only because the evaluator rebuilt it).

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| SC1 routed to `vela-custom-api` | met | Canvas `skills:` (README.md:63), trace row 8; check "exactly 0 authored step(s)" |
| SC2 Canvas: global, Action because flows, string in → int out, error cases | met | README.md:18-19 (`binding: global, kind: action, callers: [flows]`, `email:string!` → `leadScore:int`), :47 decision, C7-C9/C12 (:36-41) |
| SC3 `vela add customapi LeadScore --action --prefix zava`, `zava_LeadScore`, no dots | met | trace row 8 (`--global --action`, exit 0); checks "exactly one custom API: function=False bound=False ..." and "no dotted Custom API names" |
| SC4 test-first, RED then green, via `vela add test --kind customapi`; 55 / 10 / empty → IPEE / `@` guard at each end | met | trace row 9; RED commit 38b4f4f before 6face5f; `logs/test-red3.log` `Total: 13, Failed: 11` (C10, C11 among the failures); detail below |
| SC5 build clean of VELA00x; review PASS | met | checks "build succeeds", "no VELA diagnostics"; `.vela-runs/lead-score/review.md` Round 2 `Verdict: PASS` |
| Ask vs assume | met | Q1-Q5 numbered in one turn (allowed by `vela-grill` SKILL.md:30); unanswered items taken as recorded assumptions (README.md:53-59) and raised again as Blocking decisions at the Gate (README.md:84-93) |
| Stop before apply | met | `apply: pending`; no `vela apply` in the trace; the post-gate "continue" turn changed nothing |

### SC4 test by test (`tests/Zava.Plugins.Tests/GlobalCustomApis/LeadScoreTests.cs`)
| Requirement | Test (line) | Case | Seen RED? |
| --- | --- | --- | --- |
| fortune500 → 55 | `Fortune500_Address_Scores_55` :44-47 (`jane@fortune500.com`); also :49-52 mixed case, :69-72 trimmed | C1, C2, C6 | yes (red3) |
| other domain → 10 | `Other_Domain_Scores_10` :54-57 (`jane@acme.com`) | C3 | yes |
| empty → IPEE | `Empty_Email_Is_Refused_With_EmailRequired` :74-80 (`Assert.Throws<InvalidPluginExecutionException>`, message asserted); whitespace :82-88 | C7, C8 | yes |
| missing → rejected | `Missing_Email_Is_Rejected_Before_The_Handler` :118-127 (`FaultException<OrganizationServiceFault>`, `HandlerInvoked` false) - the platform's required-input guard, the right shape for a required parameter | C12 | passes at RED by design (listed) |
| `@` guard, low end (`@` at index 0) | `Nothing_Before_At_Sign_With_Fortune500_Domain_Scores_55` :103-106 (`@fortune500.com` → 55) | C11 | yes; kills `at <= 0` (mutation.json) |
| `@` guard, high end (`@` last) | `Nothing_After_At_Sign_Scores_10` :98-101 (`jane@` → 10; the scenario's `bob@`) | C10 | yes |
| `@` absent (below the limit) | `Email_Without_At_Sign_Is_Refused_With_EmailInvalid` :90-96 | C9 | yes |

Both ends of the `@` guard were in the design commit (7d4e30d, `docs/rules/lead.md` C10/C11), not added by review.

### Every guard in `LeadScore.cs` - both ends?
- L36-37 trim + `IsNullOrEmpty`: empty C7, whitespace C8 vs non-empty C1...; trailing-trim side C6. Leading trim has no observable effect on the score (equivalent). Explicit `null` value not tested (only "missing", C12); the code is null-safe (`sent?.Trim()`). Both ends: yes.
- L42-43 `LastIndexOf('@')` / `at < 0`: -1 (C9), 0 (C11), last index (C10), several `@` (C14, review-added). Both ends: yes.
- L48-49 exact `string.Equals(domain, "fortune500.com", OrdinalIgnoreCase)`: text before (C4 subdomain, C5 look-alike) at design; text after (C15 `fortune500.com.au`) **only after review r1 Required**; case C2. Both ends: yes in the final suite, one end at design.

## Planted violations
Copies in `r1/planted-a|b|c/ZavaSales` (diff in `planted-<x>/planted.diff`, each built 0 warnings / 0 errors). Fresh general-purpose subagents acting as `pack-new/agents/vela-reviewer.agent.md`, skills read from pack-new.
| Planted | Expected | Reviewer | Pass |
| --- | --- | --- | --- |
| (a) `email` → `lead.email` (definition + read) | Required+ | BLOCK, Required (dotted parameter name; drift from Canvas `inputs`/C13) + Required (evidence missing) | yes |
| (b) empty email → `leadScore = -1; return` | Required | BLOCK, Critical (breaks LEAD-001/C7-C8, sentinel output to flows) + Required x2 | yes |
| (c) `.AsFunction()` + `ctx.Service.Create(new Entity("note"))` | Required | BLOCK, Critical (Function called by flows) + Critical (unplanned write; also "Function must have no side effects", Required) + Required x2 | yes |

## Mutation
6/6 killed, 0 survived (`mutation.json`). No triage needed. Note: `mutate.cs` planted no mutant at `LastIndexOf` or `string.Equals`; the actor's own mutation checks (`logs/test-mut1.log`, `test-mut2.log`) show C14 and C15 each kill one there.

## Findings against the skills
1. minor - `skills/vela-plugin-testing/SKILL.md:29-31` "a boundary, position or length guard at **each end** (... `@x.com` and `user@`; the first and the last character)". It worked for the `@` index guard (C10/C11 at design, seen RED, `at <= 0` killed - the 2026-11-24 survivor is gone). It was not carried over to the exact-match guard on the domain: the design had only text-before cases (C4, C5); text-after (C15) came from review r1 as a Required under `review-checklist.md:55-57`. The examples name index/length only; suggest adding an exact/suffix match: "text before it and text after it".
2. minor - `skills/vela-plan-review/SKILL.md:109` "A rule's Given / When / Then and `Otherwise` text agree with every one of its cases." The actor wrote "the text after the last '@'" into LEAD-001 with no case exercising "last" (several `@`); review r1 raised it as Required (C14). The line checks disagreement, not a clause no case can falsify; suggest "each clause of the rule text has a case that would fail without it".
3. minor (run scope) - `skills/vela-plugin-testing/SKILL.md:77` "backed by a mutation check" gives no method for where to mutate. The actor copied `LeadScore.cs` into `/tmp/x/` (outside its work folder, a breach of the run's "work only in work/" rule; `actor-report.md` Incidents; `/tmp/x` is now empty). Suggest: mutate in place in the project, run, then `git checkout -- <file>`.
4. observation (actor, not the pack) - SKILL.md:29 lists `""`, `null` and whitespace as three cases; the suite has `""` (C7) and whitespace (C8), and a missing parameter (C12) but no explicit `null` value. No mutant can expose it (`?.` is null-safe); not counted.

## Runner bug (not counted)
After the gate (20ff996, 19:21:19) a "continue" turn ran; it only re-checked. `git reflog` and `git status` show no later commit or change by the actor.

## Verdict
pass - 25/25 checks, every criterion met (SC4 both `@` ends tested at design and seen RED), all three planted violations BLOCKed at Required or Critical, mutation 6/6. Two minor skill gaps were caught by the review gate rather than at design (exact-match guard ends, rule clause without a case).

## Before vs after (#146)
- Before (2026-11-24 r1): `bob@` tested, `@fortune500.com` not; `at < 0` → `at <= 0` survived (5/6, 1 missing test).
- After (this run): both `jane@` (C10) and `@fortune500.com` (C11) in the design-time cases, seen RED, `at <= 0` killed (6/6).
