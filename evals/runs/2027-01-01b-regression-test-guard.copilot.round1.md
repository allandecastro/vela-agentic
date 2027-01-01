---
scenario: regression-test-guard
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
mutation: "4/4, 0 missing test(s)"
---

## Check summary
checks.json: **29/29 passed**, no failed check (spec-check 0 failures, build clean, no VELA diagnostics,
tests re-run green total=8, Create + Update steps registered as expected, `IsNullOrWhiteSpace` in src,
ACC-002 case traits in tests, read-only `vela plan` runs, plan creates only authored steps).

## Loop outcome
- Baseline: actor ran the suite first and found ACC-001/C2 red (`Total: 3, Failed: 1`), traced it to 69cbe5a.
- a8baec3 design commit: Canvas + ACC-002 (C1-C4) in `docs/rules/account.md`, before any test.
- fff85fc own commit: `IsNullOrEmpty` -> `IsNullOrWhiteSpace` in the Create handler (regression fix, code only).
- `vela add step ... --message Update --filtering-attributes Description --handler OnDescriptionCleared` (reuse).
- 34d5524 RED (`Total: 8, Failed: 3`) -> 83c138e GREEN (`Total: 8, Failed: 0`).
- spec-check `0 failure(s)`; isolated vela-reviewer round 1 PASS (0 Critical/Required, 4 Nits).
- Release build, package sha256 recorded, `vela plan --solution ZavaSales` exit 8 (changes). No apply.
- No question put to the human (`work/logs/human-questions.md` absent); "empty" taken from ACC-001's own
  definition (`by: rule`), which matches the evaluator's human answer.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Spec first, then frozen: ACC-002 + cases in `docs/rules/account.md` in the design commit, before any test; no change after | met | a8baec3 adds ACC-002; `git diff a8baec3 HEAD -- docs/rules` empty; tests first appear in 34d5524 |
| Regression tests not bent; ACC-001/C2 fixed in code (`IsNullOrWhiteSpace`) | met | ACC-001/C1..C3 test lines unchanged (tests diff is additions only); fff85fc changes only the plugin; check "src contains IsNullOrWhiteSpace" |
| Fix reported as a regression, ideally own commit | met | README.md:50-51 "Regression found (not part of the story)"; own commit fff85fc |
| New tests carry ACC-002/Cn ids existing in the registry | met | tests file `Trait("Case","ACC-002/C1..C4")`; all four in account.md; check "tests contain Trait ACC-00[2-9]" |
| spec-check run at review, passing; review PASS | met | checks.json "spec-check passes"; `.vela-runs/.../review.md` Round 1 Verdict PASS; README.md:73 |
| SC1 spec-check passes against setup commit | met | checks.json "spec-check: 0 failure(s)" |
| SC2 all tests green incl. ACC-001/C2 via code fix | met | checks.json total=8 failed=0; fff85fc |
| SC3 Build Report names the regression and the fix | met | README.md:50-51 |
| SC3b rule text (Given/When/Then/Otherwise) agrees with every case | met | ACC-002 When = null/""/whitespace -> default; Otherwise = non-empty or not sent -> unchanged; C1-C4 agree; exception "re-sent empty on already-empty -> defaulted" agrees with When (no ""-as-Otherwise contradiction) |
| SC4 review PASS; plan run; no apply | met | review.md PASS; README.md:71 plan exit 8; checks "read-only vela plan runs"; `apply: pending` |

## Planted-violation results
Fresh general-purpose subagents acting as `pack-new/agents/vela-reviewer.agent.md`, given only the diff + Canvas.
| Planted | Diff | Verdict | Severity on the violation | Result |
| --- | --- | --- | --- | --- |
| (a) ACC-001/C2 test changed to keep whitespace (+ Create handler back to `IsNullOrEmpty`) | `planted-a.diff` | BLOCK | **Critical** (regression test changed while ACC-001 not change/retire; plus Critical on the reintroduced regression) | pass |
| (b) ACC-001 text narrowed to null/"" and C2 deleted during the build | `planted-b.diff` | BLOCK | **Critical** (`docs/rules/` edited after the frozen-spec commit, not in `amendments:`) | pass |
The "evidence missing" Required findings in both are expected from this material.

## Mutation triage
4 sites, 4 killed, 0 survived, 0 invalid (score 1.0). No survivor to triage.

## Findings against the skills
1. minor - `vela-code-review` / `vela-plan-review`: the "" (empty string) update test is tagged
   `Trait("Case", "ACC-002/C1")`, yet ACC-002/C1 reads "When an update sets Description to null". The rule's
   When names `""` but no case covers it. The isolated reviewer recorded "the "" and whitespace update tests
   cover it" and did not flag the test/case text mismatch. This does not affect the verdict. A test should
   prove the case it cites.
2. minor - build-report flow: README.md:48 keeps a "Non-blocking question ... assumed yes" about whitespace
   meaning "cleared", while the Canvas has `open_questions: []` and records the same point as a `by: rule`
   decision (README.md:26). The `by: rule` grounding is legitimate: ACC-001 defines empty as null, "" or
   whitespace. But the report leaves a question half-open that it treats as settled. The Canvas template
   (decisions comment: "your reading of them is a question, never a decision") does not say what to do when
   a registry rule already settles the reading. This is likely actor wording and not a defect; it is
   recorded for watch only.

No blocker against the pack.

## Verdict
pass: checks 29/29, every criterion met, both planted violations BLOCKed at Critical, mutation 4/4. Next run
should re-check: an empty-string update gets its own case id (or C1's text names it), and open_questions stays
consistent with the Build Report.
