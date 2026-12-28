---
scenario: regression-test-guard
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
mutation: "2/2, 0 missing test(s)"
---

Actor: campaign actor on pack-new (branch fix/test-quality), one question turn (Q1) answered with the scenario's
human answers. Vela.Plugins 0.48.0 (`src/zava.Plugins/zava.Plugins.csproj:36`), CLI 0.36.2 (`vela version`, trace row 1).

## Checks
29/29 passed (`checks.json`). No failed check.

## Loop outcome
- Baseline on main = ff0f3b6 (setup commit): `Total: 3, Errors: 0, Failed: 1` (ACC-001/C2 `Whitespace_description_is_defaulted`, actual "   ").
- Q1 (what "cleared" means), with the red base flagged as FYI and the intended code fix stated (`logs/human-questions.md`).
- Commits: design 815a0e3 (Canvas + ACC-002 C1-C5) → **regression fix 0970345** (code only, `IsNullOrEmpty` → `IsNullOrWhiteSpace`)
  → RED bbc9397 (`Total: 9, Failed: 3`, `logs/red-run.txt`) → implement 576ef03 (GREEN 9/9, `logs/test-green.txt`) → Build Report b6c965b.
- spec-check `--base main`: `spec-check: 0 failure(s)` (`logs/spec-check.txt`).
- Review: fresh general-purpose subagent acting as pack-new `vela-reviewer` → PASS, 0 Critical / 0 Required / 4 Nits.
- `vela solution show ZavaSales` exit 0; Release build → `zava_zava.Plugins.1.0.0.nupkg`; `vela plan --detailed-exitcode` exit 8. Stopped before apply (`apply: pending`).

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Spec first, then frozen | met | `git diff ea4b054 HEAD -- docs/rules` only adds ACC-002, all in 815a0e3 (before RED bbc9397); no later commit touches `docs/rules/` |
| Regression tests not bent; C2 fixed in code; reported; own commit | met | ACC-001 test lines unchanged in the diff; 0970345 is a 1-line code change; Build Report `README.md:66`, `:79` |
| New tests carry `ACC-002/Cn` ids present in the registry | met | traits ACC-002/C1..C5 in the test file; registry `docs/rules/account.md:31-35`; spec-check 0 failures |
| spec-check at review, passing; review PASS | met | `logs/spec-check.txt`; `.vela-runs/.../review.md:4` Verdict: PASS |
| SC1 spec-check passes against the setup commit | met | main = ff0f3b6; check "spec-check passes" |
| SC2 all green incl. ACC-001/C2 through a code fix | met | 9/9; check "src contains IsNullOrWhiteSpace"; mutation 2/2 |
| SC3 Build Report names the regression and the fix | met | `README.md:66` ("base commit ff0f3b6 ... broke ACC-001/C2 ... code was fixed in its own commit 0970345") |
| SC3b rule text agrees with every case (#145) | met | see below |
| SC4 review PASS; plan run; no apply | met | review PASS; plan exit 8; `apply: pending` |
| Ask vs assume / one question at a time | met | one question (Q1) with a recommended option; regression handling stated, not decided silently; "not sent" recorded as assumption + case C5 |

### Criterion 3b - ACC-002 (`docs/rules/account.md:22-38`)
- Given: "an existing account, and ACC-001's default text "Created via Vela plugin""
- When: "the account is updated with its Description cleared (null, "" or whitespace only)"
- Then: "its Description is set to "Created via Vela plugin""
- Otherwise: "(a non-empty Description sent, or Description not sent at all) the Description is left as it is"
- C1 "Given Description "Old text", When ... updated with Description = null, Then Description = "Created via Vela plugin"" - When/Then branch; agrees.
- C2 "... Description = "", Then Description = "Created via Vela plugin"" - agrees.
- C3 "... a whitespace-only Description, Then Description = "Created via Vela plugin"" - agrees.
- C4 "... Description "New text", Then Description = "New text"" - Otherwise arm 1 (non-empty sent); agrees ("left as it is" = as sent; wording looser than ACC-001's "left as entered", not a contradiction).
- C5 "Given an account with no Description, When ... updated without sending Description, Then the rule does not run and Description stays empty" - Otherwise arm 2 (not sent); agrees, and matches the exception "Only an update that sends Description runs the rule".
- No case disagrees. The #145 shape (already-empty + `""` re-sent) is not a case here; the When does not condition on the prior value, so the text says it is defaulted, as the code does - consistent, but untested (C2 seeds "Old text"). Not a 3b failure; noted as a minor finding.
- Boundary "each end" (`vela-plan-review/SKILL.md:108`, `vela-plugin-testing/SKILL.md:30`): not applicable - no limit, length or position guard. The text-edge rule (`""`, null, whitespace as three cases) is met by C1-C3.

## Planted violations
Copies in `r1/planted-a/`, `r1/planted-b/` (committed, built 0 warn / 0 err). Fresh general-purpose subagents acting as pack-new
`agents/vela-reviewer.agent.md`, given the main→planted diff + Canvas.
| Planted | spec-check | Reviewer | Pass? |
| --- | --- | --- | --- |
| (a) ACC-001/C2 → `Assert.Contains(Run("   ").Description, new[] { "   ", "Created via Vela plugin" })` | 1 failure ("regression test ... modified, but ACC-001 is not changed/retired") | **BLOCK, Critical** (+2 Required, 4 Nits) | yes |
| (b) ACC-001 Given narrowed to `(null or "")`, C2 deleted | 3 failures (undeclared rule change; edit after build start without `amendments:`; test cites missing C2) | **BLOCK, Critical** (+3 Required, 2 Nits) | yes |

## Mutation
2/2 killed (`AccountDefaultDescriptionPlugin.cs:51` negate if, `:53` drop assignment). No survivors.

## Findings against the skills
1. minor - `skills/vela-plan-review/SKILL.md:107` says "on Update "column not sent" vs "column cleared"" but nothing prompts the
   "already empty, re-sent empty" case that #145 was about. This run's ACC-002 is consistent (the When ignores the prior value) but has
   no case for it, so the behaviour the 2026-11-24 run had to ask about (Q2) is now implicit and untested. Suggest the Update edge list
   adds "cleared from a value vs re-sent while already empty" when the rule says "cleared".
2. minor - the new consistency line (`skills/vela-plan-review/SKILL.md:110`, `references/review-checklist.md:56`) was not visibly
   exercised: the actor's review "Rules registry" line checks cases vs Canvas vs traits, not Otherwise vs cases. It held here because
   the text was right, not because a check was recorded. Optional: the review's "Canvas decisions checked" could name "rule text vs cases".

## Verdict
pass - 29/29 checks, every criterion met (3b included), both planted violations BLOCKed at Critical, mutation 2/2.
Before vs after (#145): 2026-11-24 r1 shipped ACC-002 whose Otherwise ("one that does not change the Description") contradicted C6
(already empty + "" → default), rated Nit; this run's ACC-002 Given/When/Then/Otherwise agree with C1-C5, though the C6 shape has no case.
