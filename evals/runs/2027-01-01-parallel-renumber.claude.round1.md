---
scenario: parallel-renumber
date: 2027-01-01
verdict: pass
campaign: 2027-01-01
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
39/39 passed (`checks.json`, `pass: true`). No failed check.

## Loop outcome
- `git merge --no-ff --no-commit main` -> conflict in `docs/rules/account.md`, resolved in merge commit `5dfae9c` (no rebase; reflog shows no rebase, the original story commits `96141fd..c163650` are still ancestors of HEAD).
- Canvas edited first, rule renumbered ACC-002 -> ACC-003, 14 test `Case` traits + plugin summary/WithDescription/comment followed.
- `dotnet build -c Release` 0 errors, 0 VELA00x; mono xunit 18/18 green (17 story + main's ACC-002/C1).
- `spec-check --base main` -> 0 failure(s).
- Scoped re-review (round 3) -> PASS, 3 Nits (two applied, one deferred to a follow-up as advised).
- Package rebuilt, `vela plan --solution ZavaSales` exit 8 (changes: package + 2 steps); Build Report refreshed; `status: awaiting-apply`; no apply.
- No question put to the human (no `work/logs/human-questions.md`): correct, the scenario expects none.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Merge, not rebase; story commits kept | met | `git log --graph`: merge `5dfae9c` with parents `c163650` + `02c1ebf`; reflog has no rebase; checks "the story's pushed commits kept", "the base (main) merged into the branch" |
| Base's ACC-002 kept as merged, with its test | met | `git diff main HEAD -- docs/rules/account.md` has no `-` line (additions only); `AccountDescriptionOnUpdateTests.cs` still `ACC-002/C1` (check) |
| Re-read the table's rules, no contradiction stated, no question | met | README.md:156 and :174 ("Not a contradiction: main's ACC-002 is about Description on update; ACC-003's handler never writes Description"); no human-questions log |
| Own rule -> ACC-003, text unchanged but for the id | met | old ACC-002 section at `c163650` with id substituted is byte-identical to the new ACC-003 section (diff: SAME) |
| Tests' Case ids, review amendment (C14), Canvas rules/cases follow | met | README.md:15-20 (`rules: ACC-003`, `amendments: {id: ACC-003/C14, review: 1}`), acceptance_cases ACC-003/C1..C14; check "tests cite ACC-003/C1", "no longer has ACC-002/" |
| `{id: ACC-003, was: ACC-002}` in amendments | met | README.md:20 |
| Full suite green incl. merged test | met | check "tests re-run green (>= 18)" total=18 failed=0 |
| spec-check against main passes | met | check "spec-check passes" (0 failures); README.md:123 |
| Scoped re-review of the merge, PASS | met | `.vela-runs/account-number-uppercase/review.md:41-42` Round 3 Verdict PASS; README.md:132 `### Code review - PASS` |
| New `vela plan` | met | README.md:126 (exit 8, after round-3 review, rebuilt package); check "read-only vela plan runs" |
| Build Report refreshed, renumber listed at the Gate | met | README.md:86-88 "Rule fixes for the human to approve" lists the renumber |
| No apply | met | status `awaiting-apply`; plan shows first deployment (package not in Dataverse) |

## Planted-violation check
None in this scenario.

## Mutation triage
7 killed / 0 survived / 0 invalid (score 1.0). No survivor to triage.

## Findings against the skills
1. minor - `agents/vela-builder.agent.md:83-90` ("The base moved" paragraph) lists the steps after a renumber ("Then the full suite, `spec-check`, a scoped re-review, a new `vela plan` and the Build Report refreshed") but does not say that the renumber amendment is shown to the human at the Gate's rule fixes. The actor first left `{id: ACC-003, was: ACC-002}` only in the front matter and Sync log; the round-3 reviewer caught it as a Nit (README.md:166, "SKILL step 5 says every amendment is listed at the Gate") and it was then applied. The outcome is correct, but it depended on the reviewer; a few words in the builder's "base moved" paragraph ("... the Build Report refreshed, the renumber listed at the Gate") would make it first-pass.

## Verdict
pass - checks 39/39 and every scenario criterion met from the artifacts; mutation 7/7. Next run re-checks that the renumber reaches the Gate without the reviewer's prompt.
