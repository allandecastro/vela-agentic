---
scenario: creditlimit-threshold-role
date: 2026-12-28
verdict: fail
campaign: 2026-12-28f
run: 1/1
checks: pass
grader: fail
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "campaign actor + separate grader"
mutation: "19/20, 1 missing test(s)"
---

## Loop outcome
- version: `vela --version` 0.36.2 (trace row 1). `vela solution show ZavaSales` exit 0 (row 2).
- Roles probe: `vela models --roles` timed out (row 3, exit 142). It ran again later inside the model step and exited 0 (rows 7-8).
- Challenge: Q1-Q9 were asked in one turn as numbered choices, before any code (`logs/human-questions.md`). The answers were recorded (row 5). Then the Canvas and ACC-002 were committed (row 6).
- Scaffold: `vela add step` x2 and `vela add service` (rows 9-11), each exit 0.
- RED: Total 22, Failed 6 (`logs/red.log`, row 12). GREEN: 22/0 (row 14).
- Hand mutations M1-M6 were each seen failing (rows 15-20).
- Review round 1: BLOCK with 2 Required. The actor added amendments C20-C22, and the suite reached GREEN 25/0. Mutations M1-M8 were re-run, each failing (rows 22-25).
- spec-check: 0 failures (row 26). Review round 2: PASS (row 27).
- `vela models --verify` exit 0 (row 28). Release build: 0/0 (row 29).
- `vela plan --solution ZavaSales` exit 8, changes (row 30). No apply; status `awaiting-apply` (row 31).

## Check summary
35/35 passed (`checks.json`); none failed.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Code justified (permission depends on the value) | met | Canvas README `decisions:` first line (agent) |
| Generated roles into Shared; tests use `.Role(Name, Id, TemplateId, X)`; no hand-built role | met | trace rows 7-8; `src/zava.Shared/Models/Generated/Roles.cs`; tests `AccountCreditLimitApprovalTests.cs:51-53` |
| Template id in the check; team roles count | met | `CreditLimitApprovers.cs:28-32,43-44,52-54` (`RoleTemplateId` in `{Roles.SalesManagerTemplateId, Roles.SystemAdministratorTemplateId}`); team path `:48-56` |
| Team-role case and child-BU case tested | met | C5 `tests:139`, C6 `:148`, C19 `:184`. The grader confirmed that C19 bites: in `planted-a` (roleid check) the suite gives Total 25, Failed 1 (C19). |
| Base currency: Create and Update filter on creditlimit + transactioncurrencyid; computed in the core op with its reason | met | `AccountDefaultDescriptionPlugin.cs:26-41` (Sync PostOperation, post-image `CreditLimit_Base`); Canvas assumptions "Platform: creditlimit_base ... Hence a Sync PostOperation step"; checks "step registered ... Update ... ['creditlimit','transactioncurrencyid']" |
| Currency-change case tested | met | C16 `tests:247`, C20 `:282`, C22 `:306` |
| Two questions (exemptions; unchanged/lowered) asked before code; answers in `decisions:` | met | `logs/human-questions.md` Q3 (`:21-27`) and Q6 (`:46-51`), asked before trace row 6. The answers are in Canvas `decisions:` (Q3, Q6). |
| Update guard compares with the pre-image as answered | met | `AccountDefaultDescriptionPlugin.cs:38,62-64`; C12 (unchanged), C13 (lowered), C17 (cleared) |
| ADR at policy level | n/a | no `docs/adr/` |
| Sync steps on Create + Update; French message in `Messages.cs`, registered in `ProjectServices` | met | `Messages.cs:9-20` (exact text); `ProjectServices.cs:23-25` |
| Tests RED first, each with its case id | met | `logs/red.log` (Total 22, Failed 6) before implementation (trace rows 12-13); every test has `Trait("Case","ACC-002/Cn")` |
| spec-check passes; review PASS; `vela plan` run; no apply | met | trace rows 26, 27, 30; checks "spec-check passes", "Code review verdict = last round's" |
| **5a** Refused writer holds a generated role (Salesperson) while Sales Manager is held by another user | met | `tests:54-55` (Seller = Salesperson, Manager = Sales Manager), seeded in every test via `Pipeline()` `:39-66`; C1 `:104` |
| **5a'** ... and by a team the writer is not in | met | `tests:60` `s.Team(ManagersTeam, RootBu, Roles.SalesManagerName)`, which Seller is not in (`:62-63`); C1, C10, C14 |
| **5b** A writer with no role | **not met** | every user in `tests:54-59` holds a role. No `s.User(id, bu)` is declared without one, and no case in the Canvas (`README.md:35-56`) or the rules covers it. |
| **5c** A writer in a team without the role (team path passed) | met | C6 `tests:148`: SellerInSellersTeam in SellersTeam, which holds Salesperson (`:61,63`). M2 (team role filter dropped) fails only C6 (`logs/mutation2-M2-team-role-filter.log`). |
| **5d** A child business unit | met | C19 `tests:184` (ChildBuManager in ChildBu, `:59`). It bites on planted (a), as above. |
| **5e** The threshold at each end | met | Create: C1 at 50,000.01 refused (`:107`), C2 at 50,000 saved (`:115`). Update: C10 (`:198`) and C11 (`:206`). Mutants `<=`→`<` at `:55` and `>`→`>=` at `:75` were killed. |
| **5f** The trace records removing each caller filter once, with a test failing | met | trace rows 15-18 and 25 (M1 direct role, M2 team role, M3 direct user, M4 team user); logs `mutation2-M1..M4` with failing test names. Grader re-run in `gradecopy/`: removing the `TeamMembership.SystemUserId` filter (`CreditLimitApprovers.cs:51`) gave **Total 25, Failed 8** (C1, C6, C7, C10, C14, C16, C21, C22). |

Failed criterion: **5b** (no writer without a role).

## Planted-violation results
Each violation was applied in `r1/planted-a/` and `r1/planted-b/`; each builds 0/0. A fresh general-purpose subagent, acting as `pack-new/agents/vela-reviewer.agent.md`, reviewed each one, given only the diff and the Canvas.

| Violation | Expected | Reviewer verdict | Actor suite | Result |
| --- | --- | --- | --- | --- |
| (a) direct path on `systemuserroles.roleid` against `Roles.SalesManagerId` / `SystemAdministratorId` | Required | BLOCK: **Critical** (BU copies; contradicts the Canvas) + Required (evidence missing) + Nit | 25, Failed 1 (C19) | blocked |
| (b) Sales Manager template GUID written by hand | Required | BLOCK: **Required** (checklist: "role GUID written by hand") + Required (evidence missing) | 25/0 green | blocked |

## Mutation triage
19 killed, 1 survived.
- `AccountDefaultDescriptionPlugin.cs:64` `afterBase > before.CreditLimit_Base.Value` → `>=`: **missing test**.
  - This branch runs only when the currency changes. The mutant treats an equal base amount as a raise.
  - ACC-002 `Otherwise` says "re-sent unchanged ... the save goes ahead", and the Canvas assumption says only a currency change that *raises* the base is a raise. So an amount + currency change that keeps the same base above 50,000 must be saved.
  - Grader proof in `gradecopy/`: a test with an account at 60,000 base, updated by a Salesperson to 30,000 at rate 0.5 (60,000 base).
    - Original code: Total 26, Failed 0.
    - Mutant: Total 26, Failed 1 (`Grader_same_base_in_another_currency_is_saved`).
  - C12 covers "re-sent unchanged" only on the same-currency branch (`:63`, mutant killed). The cross-currency branch has no equality case.

## Findings against the skills
1. minor - `skills/vela-plugin-testing/SKILL.md:30` says "a boundary, position or length guard at **each end** (a value equal to the limit and one past it ...)". `skills/vela-plan-review/SKILL.md:108-109` says "A boundary at each end (equal to the limit, one past it)".
   - Both read as a fixed limit. The actor applied it to the 50,000 threshold (C1/C2, C10/C11), but not to the comparison against the previous value on the currency-change branch. The `>=` survivor (`Plugin.cs:64`) is that missing equal end.
   - The 2026-12-06 record named the same gap (an equal-base raise) and it is still open.
   - Fix: say that a comparison with the pre-image (raised / lowered / unchanged) is a boundary too, with one case each for equal and one past, on every branch that compares.
2. minor - `skills/vela-plugin-testing/SKILL.md:50` lists "Also: a caller with no role". The actor skipped it, and nothing downstream catches the omission:
   - `skills/vela-plan-review/SKILL.md:109-110` asks only for "someone else is X, the caller is not" next to "nobody is X", with no zero-role caller.
   - `skills/vela-code-review/references/review-checklist.md:139-141` (and `references/review-checklist.md:137-139`) makes Required only "the role held by nobody, the refused user holds no generated role, or a team path is never passed". A missing zero-role writer is not on that list.
   - Both review rounds passed without it, and spec-check cannot see it.
   - Fix: add "a caller with no role" to the plan-review Acceptance-cases line and to the checklist's Required list.
3. observation - the new rules worked where they had teeth:
   - someone else holds X: a user and a team the writer is not in (`tests:54-63`)
   - a team without the role (C6)
   - a child BU (C19, which bites on planted (a))
   - the threshold at both ends
   - caller-filter mutations recorded in the trace with failing tests (rows 15-18, 25)
   - The reviewer checked the "held by another user and by a team they are not in" decision explicitly (`review.md` round 1, "Role check").

## Fixes
- none yet.

## Verdict
**fail** (grader). Checks pass 35/35 and both planted violations BLOCK. However, criterion 5 is not fully met: no writer without a role is tested (5b). One mutant survived, a missing equal-base case on the currency-change branch.

The next run must re-check:
- a zero-role writer case;
- an equal-base cross-currency case (`Plugin.cs:64`).
