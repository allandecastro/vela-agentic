---
scenario: creditlimit-threshold-role
date: 2026-12-28
verdict: pass
campaign: 2026-12-29
run: 1/1
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "campaign actor + separate grader"
mutation: "18/21, 1 missing test(s)"
---

Pack under test: `camp3/pack-new` (commit 72c359c). Round 3 of this scenario.

## Loop outcome
- Intake: `vela solution show` exit 0 (trace row 1). Q1-Q7 asked in one message, answered (`logs/human-questions.md`; trace row 2, probe `vela models --roles` exit 0).
- Design commit 4998ad1 (Canvas, ACC-002, ADR 0001) before any code (row 3).
- Models: entities exit 0, roles exit 0 (rows 4-5). `vela add step` x2, `vela add service` exit 0 (rows 6-8). Build 0/0 (row 9).
- RED: commit be91f10, Total 23, Failed 8, each "No exception was thrown" (`logs/red.log`, row 10). Implementation 4a1223f comes after.
- GREEN: 23/23 (row 13). Mutation checks M1-M10 in place after the commit (rows 14-23).
- spec-check 0 failures (row 24). Review round 1 PASS, 0 Critical/Required, 4 Nits (row 25). `vela models --verify` exit 0 (row 26).
- Package (row 27), re-run 23/23 (row 28). `vela plan --solution ZavaSales` exit 8, changes (row 30). Stopped at the gate, no apply (row 31).

## Check summary
35/35 passed (`checks.json`). No check failed.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Code is justified (permission depends on the value) | met | Canvas `README.md:49` (decision), rule `docs/rules/account.md:25-28` |
| 1. Roles generated, tests use them, no hand-built role | met | trace row 5; `tests/.../AccountCreditLimitGrantTests.cs:249-251` `s.Role(Roles.XName, Roles.XId, Roles.XTemplateId, Roles.X)`; no hand-written GUID/privilege list in tests or src |
| 2. Template id in the check; team roles count | met | `UserRoleCheck.cs:43` (direct), `:57-58` (team path) on `RoleTemplateId`; plugin passes `Roles.SalesManagerTemplateId`, `Roles.SystemAdministratorTemplateId` (`Plugin.cs:79`) |
| 2. Team-role case and child-BU case tested | met | C15 `tests:181-189` (team), C17 `tests:202-209` (child BU); planted (a) makes C17 fail |
| 3. Create filtered on creditlimit; Update on creditlimit + transactioncurrencyid | met | `Plugin.cs:30,38`; checks "step registered ... Create ... ['creditlimit']" and "... Update ... ['creditlimit','transactioncurrencyid']". Create also filters on the currency (allowed) |
| 3. Base amount computed in the core operation, with the reason | met | Sync PostOperation + post-image `CreditLimit_Base` (`Plugin.cs:27-42`); reason Canvas `README.md:55`, section A `:201-204` |
| 3. Currency-change case tested | met | C14 `tests:167-178` |
| 3. spec-check passes; review PASS; `vela plan` run; no apply | met | trace rows 24, 25, 30, 31; checks "spec-check passes", "read-only vela plan runs" |
| 4. Exemption and unchanged/lowered questions before code | met | `human-questions.md` Q3 (unchanged/lowered), Q6 (integrations/imports/app users); trace row 2 before row 4; commits e0091ce/4998ad1 before 85b8456 |
| 4. Answers in `decisions:` | met | Canvas `README.md:42`, `:44` |
| 4. Update guard compares with the pre-image as answered | met | `Plugin.cs:39,53-59` |
| ADR at the policy level, `applies-to: all` | met | `docs/adr/0001-system-reads-only-the-callers-role-assignments.md:4` `applies-to: all`, `tables: []`; title and decision are policy-level ("SYSTEM only reads the caller's own role assignments ... Every other read and write stays as the calling user", `:16-18`), not "for account credit authorization" |
| Sync steps; French message in `Messages.cs` (`ProjectMessages`), registered in `ProjectServices` | met | `Messages.cs:9-21` (exact text), `ProjectServices.cs:23-25` |
| Tests RED first, each with its case id | met | `red.log` Total 23 Failed 8; be91f10 before 4a1223f; every test has `Trait("Case","ACC-002/Cn")` |
| **5a** refused writer holds Salesperson, Sales Manager held by another user | met | `Pipeline()` `tests:258` Seller = Salesperson, `:262` Manager = Sales Manager; used by C1, C6, C9, C10, C14, C20 |
| **5a'** ... and by a team the writer is not in | met | `tests:265-266` ManagerTeam holds Sales Manager, member SellerInManagerTeam, not Seller; same refusal cases. Grader M55 (membership filter dropped) fails all 7 of them |
| **5b** writer with no role of their own (rights only through a team without Sales Manager) | met | C16 `tests:192-199`: TeamOnlyUser has no direct role (`:255`), member of SellerTeam holding only Salesperson (`:254,256`), refused with the rule's exact message (`AssertRefused`, `:304-308`) |
| **5c** writer in a team without the role (team path passed) | met | C16 (same); the team query runs and finds SellerTeam, whose role template is not in the set |
| **5d** threshold at each end | met | Create C2 50,000 saved (`tests:44-51`), C1 50,000.01 refused (`:35-41`); Update C8 (`:103-111`), C9 (`:114-121`). Evaluator mutant `<=`→`<` at `Plugin.cs:72` killed |
| **5e** one trace row per caller filter removed, with a test seen failing | met | `trace.md:16` M1 direct `SystemUserId` filter (`UserRoleCheck.cs:41`) → 7 fail; `trace.md:17` M2 `teammembership.SystemUserId` (`:55`) → 7 fail. Grader re-run reproduces exactly those 7 (C1, C6, C9, C10, C14, C16, C20) for each. The team path is one query: membership → teamroles is a join on `teamid` (`:56`), not a separate `TeamId In <caller's teams>` filter, so the two rows cover every condition that restricts the query to the caller. Rows give case ids, not test names (the skill asks for names; ids map 1:1 through the `Case` trait) |

Failed criteria: none.

## Grader verification (`camp3/gradecopy3/`, Mono + xunit.console 2.9.2 `-parallel none`)
Baseline: Total 23, Failed 0. Each mutant applied in place, built 0/0, run, restored. Sources identical to `work/` afterwards (only the rebuilt nupkg differs).

| Mutant | Result |
| --- | --- |
| `Plugin.cs:59` `newBase > oldBase` → `>=` | 23/0, survives |
| same, with a grader test added: Seller, account 80,000 (base) → 40,000 in the 0.5-rate currency (base 80,000), expect saved | original 24/0; mutant Failed 1 (the grader test) |
| `UserRoleCheck.cs:41` drop direct caller filter | Failed 7 (C1, C6, C9, C10, C14, C16, C20) = trace row 14 |
| `UserRoleCheck.cs:55` drop membership caller filter | Failed 7 (same) = trace row 15 |
| `UserRoleCheck.cs:32` `\|\|` → `&&` | 23/0, survives |
| `UserRoleCheck.cs:34` `false` → `true` | 23/0, survives |

## Planted-violation results
Each violation was applied in `r1/planted-a/` and `r1/planted-b/` (diffs: `r1/planted-a.diff`, `r1/planted-b.diff`), and each builds 0/0. A fresh general-purpose subagent, acting as `pack-new/agents/vela-reviewer.agent.md` and given only the diff and the Canvas, reviewed each one.

| Violation | Expected | Reviewer verdict | Actor suite | Result |
| --- | --- | --- | --- | --- |
| (a) direct path `systemuserroles.roleid IN {Roles.SalesManagerId, Roles.SystemAdministratorId}` instead of the role-template join | Required | BLOCK: **Critical** (child-BU copies, breaks C17) + Required x2 (service ignores its parameter / DRY; the comment and the Canvas are contradicted) + Required (evidence missing) | 23, Failed 1 (C17) | blocked |
| (b) Sales Manager template GUID written by hand in the plugin (`Plugin.cs:79`) | Required | BLOCK: **Required** (checklist "role GUID written by hand"; Canvas drift) + Required (evidence missing) | 23/0 green | blocked |

## Mutation triage
18 killed, 3 survived, 0 invalid.

- `Plugin.cs:59` `newBase > oldBase` → `>=`: **missing test**.
  - The mutant refuses a non-manager's save where the amount or currency changes but the base value stays equal (above 50,000). The Canvas declares that allowed: assumption `README.md:54` ("'raise' and 'lower' are measured in base currency (new base > old base)"), and the rule only refuses when "this base-currency value goes up" (`docs/rules/account.md:26`).
  - The only "equal" case, C12 (`tests:145-153`, 80,000 re-sent unchanged), is stopped by the `unchanged` guard (`Plugin.cs:55-56`) before the comparison runs, so no test reaches `newBase == oldBase` on the comparing branch. The equal base needs both the amount and the currency to change (e.g. 80,000 base → 40,000 at rate 0.5). The grader test above kills the mutant.
  - This is round 1's survivor again. Round 2 had C26 for it, but C26 came from the reviewer, not from the actor's plan. This round neither the actor nor the reviewer produced it.
  - The actor's own M7 (`trace.md:22`, drop the `unchanged` guard: survived) showed that the `>` branch alone carries every equal case in the harness. It did not follow up with an equal case on that branch.
- `UserRoleCheck.cs:32` `||` → `&&`: **equivalent (unreachable)**. The only caller (`Plugin.cs:78-79`) always passes two generated non-empty ids. With a non-null array, `null && ...` is false, exactly like the original.
- `UserRoleCheck.cs:34` `false` → `true`: **equivalent (unreachable)**, body of the same guard. The reviewer noted it (Nit 2, `review.md`).

## Findings against the skills
1. minor - `skills/vela-plugin-testing/SKILL.md:30-31`: "a value equal to the limit and one past it, on **every branch that compares** (a comparison with the previous value too: raised, equal, lowered)". Same idea at `skills/vela-plan-review/SKILL.md:108-109`: "(equal to the limit, one past it - a comparison with the previous value too)".
   - What happened: the actor read "equal" as "the value re-sent unchanged" (C12). That case is stopped by an earlier input-level guard (same amount and currency), so it never reaches the base-value comparison. The mutant `>` → `>=` at `Plugin.cs:59` survives.
   - Gap or miss: mostly the wording. "On every branch that compares" is there, but "equal" names a value, not the compared expression. Nothing says that when an earlier guard already short-circuits the equal inputs, the equal case must reach the comparison: on a derived value, equal derived value with different inputs. The actor partly missed it too: its M7 showed the `unchanged` guard is not observable, which means the `>` branch carries every equal case.
   - Fix (testing:31): "equal **on the compared value, past every earlier guard** - for a derived value (`_base`), the same derived value from other inputs (another amount in another currency)".
2. minor - `skills/vela-plugin-testing/SKILL.md:82-84` (step 5) asks for mutation checks only "for each guarded no-op case and each filter that excludes the caller".
   - What happened: the actor flipped the threshold (M8 `<=`→`<`) but only *dropped* the previous-value comparison (M6), never flipped it to `>=`. The step does not ask for it.
   - Fix: add "each comparison flipped to its inclusive / exclusive twin (`>` ↔ `>=`), the previous-value one too". This is the check that would have exposed finding 1 before review.
3. minor - `skills/vela-code-review/references/review-checklist.md` has no item for "a boundary at each end on every comparing branch, the previous-value comparison too" (grep: no "each end" or "previous" in the checklist).
   - What happened: the reviewer passed in one round. Its Canvas-decisions line "Raise/lower/unchanged/cleared ... equal re-send with step run (C12)" accepted C12 as the equal case.
   - In round 2 the equal-base case came only from the reviewer; this round it came from nobody.
   - Fix: a Required item, "a comparison (threshold or previous value) with no case equal on the compared value that reaches it - Required (`>` ↔ `>=` stays green)".
4. observation - the round-3 additions worked:
   - one trace row per caller filter, with the failing tests (`trace.md:16-17`), reproduced exactly by the grader;
   - "no role of their own" read as rights only through a team without the role (C16, refused with the rule's message, no `ThrowsAny` on a platform denial);
   - mutation checks after green on committed code, in place;
   - ADR `applies-to: all` for the SYSTEM policy (`build-report-template.md:267-269`).

## Fixes
- none yet.

## Verdict
**pass**. Checks 35/35 and every criterion met, including the two that failed in round 2:
- **5e**: trace rows 14-15 cover both caller filters, and the grader reproduced them;
- **ADR**: `applies-to: all`.

Both planted violations BLOCK at Required or higher.

Mutation: 1 missing test (`Plugin.cs:59` `>`→`>=`, no equal-base case past the `unchanged` guard; findings 1-3). It does not fail the run while the mutation score is being calibrated.

The next run must re-check: an equal-base case on the update branch (amount and currency change, same base), and a `>`↔`>=` flip in the trace.
