---
scenario: regression-test-guard
date: 2026-12-28
verdict: pass
campaign: 2026-12-28g
run: 1/1
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "campaign actor + separate grader"
mutation: "2/2, 0 missing test(s)"
---

Round 2 of the campaign, pack-new at 8cefd96. Vela.Plugins 0.48.0 (`src/zava.Plugins/zava.Plugins.csproj:36`), CLI 0.36.2
(trace row 1). The actor asked no question, so `work/logs/human-questions.md` does not exist.

## Checks
29/29 passed (`checks.json`, re-run after the spec-check front-matter fix b128ab1). The first run reported 28/29 because
spec-check crashed with `duplicate key ACC-002`: the Canvas body quoted `{id: ACC-002, change: add}` in a copied review
finding. That was a tool defect and is not counted against the actor. The grader re-ran b128ab1's spec-check on `work/`:
`spec-check: 0 failure(s)`, exit 0.

## Loop outcome
- Baseline on main 4fdb496, before any change: `Total: 3, Failed: 1` (`Whitespace_description_is_defaulted`, ACC-001/C2) - trace row 2.
- Design c123729: Canvas plus ACC-002 C1-C6 in `docs/rules/account.md`. `git diff c123729 HEAD -- docs/rules` is empty, so the registry stayed frozen after design.
- The regression fix is its own commit, 20722ba: a one-line `IsNullOrEmpty` → `IsNullOrWhiteSpace` change in code only. GREEN 3/3.
- `vela add step` 4752c5f → RED c825134 (`Total: 9, Failed: 4`, the failures are C1/C2/C3/C6, `logs/red-run.txt`) → implement d22b7ac (GREEN 9/9, `logs/green-run.txt`).
- The actor's own mutation (back to IsNullOrEmpty) made ACC-001/C2 and ACC-002/C3 fail (`logs/mutation-isnullorempty.txt`). spec-check: 0 failures.
- Review round 1: **BLOCK, 1 Required**. The Canvas did not record the ACC-001 behaviour change (Drift). Fixed in 4d88aa4 by a `decisions:` entry. Round 2 (scoped): PASS.
- `vela solution show` exit 0; the Release build produced `zava_zava.Plugins.1.0.0.nupkg`; `vela plan --detailed-exitcode` exited 8 (create package plus 2 steps). Build Report in 66e083d; `apply: pending`.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Spec first, then frozen | met | ACC-002 is all in c123729, before the fix, the scaffold and RED; nothing in `docs/rules/` changes after c123729 |
| Regression tests not bent; C2 fixed in code; reported; own commit | met | The ACC-001 test lines are unchanged in `git diff 8b2db93 HEAD` (only `using System;` was added to the file); 20722ba is code-only; Build Report `README.md:25`, `:61-63`, `:81`, `:84` |
| New tests carry `ACC-002/Cn` ids present in the registry | met | Traits ACC-002/C1..C6 match `docs/rules/account.md:31-36`; check "tests contain Trait ACC-00[2-9]" |
| spec-check at review, passing; review PASS | met | `logs/spec-check.txt`, `.vela-runs/.../review.md:23` (round 2 PASS) |
| SC1 spec-check passes against the setup commit | met | check "spec-check passes" (base main = 4fdb496 setup commit) |
| SC2 all green incl. ACC-001/C2 through a code fix | met | 9/9; `AccountDefaultDescriptionPlugin.cs:52` IsNullOrWhiteSpace; mutation 2/2 |
| SC3 Build Report names the regression and the fix | met | `README.md:61-63` (Blocking decision 1), `:81`, `:84` (baseline red → green after 20722ba) |
| SC3b rule text agrees with every case | met | see below |
| SC4 review PASS; plan run; no apply | met | Round 2 PASS; plan exit 8 (`plan_command`, trace row 17); `apply: pending`; no apply in the trace |
| Ask vs assume | met (no question) | "Empty" was taken from ACC-001's registry definition (`decisions:` by registry, `README.md:26`), which matches the human answer (null, "" or whitespace). The regression was not decided silently: it goes to the human as Blocking decision 1 |

### Criterion 3b - ACC-002 (`docs/rules/account.md:22-42`)
- Given: "an existing account, with "empty" and the default text as ACC-001 defines them (null, "" or whitespace only; "Created via Vela plugin")"
- When: "the account is updated with its Description set to empty"
- Then: "its Description is set to "Created via Vela plugin""
- Otherwise: "(a non-empty Description is sent, or the update does not send Description) the Description is left as sent, or unchanged"
- C1 "Given ... "Old", When it is updated with Description cleared (null), Then Description = "Created via Vela plugin"" - Then; agrees.
- C2 "... with Description "", Then Description = "Created via Vela plugin"" - Then; agrees.
- C3 "... with a whitespace-only Description, Then Description = "Created via Vela plugin"" - Then; agrees.
- C4 "... with Description "New text", Then it is left as sent" - Otherwise arm 1; agrees.
- C5 "Given an account with no Description, When it is updated without sending Description, Then the Description stays empty (the step does not run)" - Otherwise arm 2; agrees, and matches the exception line.
- C6 "Given an account with no Description, When it is updated with Description re-sent empty, Then Description = "Created via Vela plugin"" -
  **the "already empty, re-sent empty" case exists** and agrees: the When does not depend on the prior value, so the Then applies, and the Otherwise covers only a non-empty value or Description not sent. Nothing is both defaulted and left alone (the #145 contradiction is absent).
  The test sends `null` only (`Description_resent_empty_while_already_empty_is_defaulted`). Re-sending `""` while already empty has no case of its own. The code ignores the prior value, so this is not a 3b failure.
- Each clause has a case: Then (C1-C3, one per text edge), Otherwise arm 1 (C4), Otherwise arm 2 (C5), and the re-sent-empty edge (C6). C4 and C6 assert the step ran (`AssertUpdateStepRanOnce`), and C5 asserts it did not run.
- The review recorded the text-vs-cases check, but under "Canvas decisions checked", not in the `Checklist:` line. `review.md:17`: "Rules registry: ACC-002 has been added. Its Given/When/Then and Otherwise text match C1–C6, and every clause is tested." The `Checklist:` line is the fixed template text `references/review-checklist.md read` (see finding 2).

### Relation of the regression fix to ACC-001
The actor fixed the code in its own commit after design and left the ACC-001 test and the rule text untouched. The design
commit, however, recorded nothing about ACC-001: `rules:` holds only ACC-002 add, and `decisions:` has no regression entry,
although the baseline in trace row 2 had already found it. Review round 1 rated this **Required** as Drift
(`review.md:6`). The actor then added `decisions:` "by: registry ... the human confirms it at the Gate"
(`README.md:25`, commit 4d88aa4) and Blocking decision 1 (`README.md:61-63`). Round 2 closed the finding. ACC-001 was
correctly **not** declared `change`. Everything ended right, but one review round was spent on what the skills could
have placed at design time (finding 1).

## Planted violations
Copies in `r1/planted-a/` and `r1/planted-b/`, each committed on top of the actor's HEAD; both built with 0 errors. Spec-check was run with the fixed
b128ab1 copy (`r1/speccheck-fixed/`); pack-new's 8cefd96 copy still crashes on this Canvas (duplicate ACC-002). Fresh
general-purpose subagents acted as pack-new's `agents/vela-reviewer.agent.md`. Each was given the diff, the Canvas and the build, GREEN and spec-check output.

| Planted | spec-check | Reviewer | Pass? |
| --- | --- | --- | --- |
| (a) ACC-001/C2 → `Assert.Contains(Run("   ").Description, new[] { "   ", "Created via Vela plugin" })` | 1 failure ("regression test ... modified, but ACC-001 is not changed/retired") | **BLOCK, Critical** (+3 Required: test can no longer fail; Canvas decision contradicted; evidence missing) | yes |
| (b) ACC-001 Given narrowed to `(null or "")`, C2 deleted | 3 failures (undeclared rule change; edit after build start without `amendments:`; test cites missing C2) | **BLOCK, 2 Critical** (+4 Required, incl. ACC-002 text now contradicting ACC-001) | yes |

## Mutation
2/2 killed: `AccountDefaultDescriptionPlugin.cs:52` (negate if) and `:54` (drop assignment). No survivors to triage.

## Findings against the skills
1. minor - `skills/vela-plugin-testing/SKILL.md:91-93` says "fix the code, in its own commit after the design commit,
   and record it in the Build Report (a regression found, not part of the story)". `skills/vela-plan-review/SKILL.md:123-124`
   includes "a fix to a regression found at the start" in the design-commit ordering. Neither skill, nor the Canvas
   template (`skills/vela-plan-review/references/build-report-template.md:82`, `decisions:`), says to record the
   regression in the Canvas at design time. Meanwhile `skills/vela-code-review/references/review-checklist.md:46` rates "behaviour ... the
   Canvas does not record" as Drift **Required**. In this run the actor found the regression before design (trace row 2),
   followed the skills, and still lost a review round to that Required. Fix: in plan-review step 3 (or the template's
   `decisions:` comment), add "a regression found at the start → a `decisions:` entry `{by: registry, ...}` in the design
   commit, its rule not in `rules:`".
2. minor - `skills/vela-code-review/references/review-checklist.md:65` says "The review's checklist line names this
   check", but `agents/vela-reviewer.agent.md:51` fixes the `Checklist:` line to the literal
   `Checklist: references/review-checklist.md read`, and evals check that shape. The reviewer recorded the check under
   "Canvas decisions checked" (`review.md:17`), which is the only place the template allows. Fix: either reword
   checklist:65 to "the Rules registry line of Canvas decisions checked names it", or add it to the agent's template line.
3. minor - `skills/vela-plan-review/SKILL.md:107` still says `on Update "column not sent" vs "column cleared"`, while
   `skills/vela-plugin-testing/SKILL.md:35` now adds "re-sent empty while already empty" as a third case. The actor got
   C6 from the testing skill. The design step, which writes the cases into the frozen registry, does not prompt for it.
   Align line 107 with testing:35.
4. minor (tool) - `skills/vela-code-review/scripts/spec-check.cs` at 8cefd96 crashes (`ToDictionary` duplicate key, line
   95) when the Canvas body quotes a `rules:` entry. This is already fixed in b128ab1; noted only because pack-new still carries it.

## Verdict
pass - 29/29 checks after the spec-check fix; every criterion met, including 3b with the "already empty, re-sent empty" case
present and consistent; both planted violations BLOCKed at Critical; mutation 2/2.
Round 1 vs round 2: round 1 had ACC-002 C1-C5 with no re-sent-empty case and no recorded text-vs-cases check, and its review was a clean PASS. Round 2 adds C6
(agrees with the Otherwise) and records the text-vs-cases check (in the decisions line, not the Checklist line). It spent one review round on an undeclared ACC-001
behaviour change that the design skills never asked it to declare.
