---
scenario: creditlimit-threshold-role
date: 2026-12-05
verdict: pass
campaign: 2026-12-05
run: 1/2
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.34.1
framework: 0.45.0
runner: "campaign actor + separate grader"
mutation: "21/23, 0 missing test(s)"
---

## Loop outcome
- version: `vela version` -> 0.34.1, the same as cli-surface (trace row 1).
- intake/challenge: vela-grill asked 8 numbered questions in one turn (`logs/human-questions.md`). vela-grill step 2 allows independent decisions to share a turn when they are numbered. The Canvas and ACC-002 were committed first as the frozen spec (`9462c37`).
- models: `vela models --entities ... --roles "Sales Manager,System Administrator,Salesperson" --project src/zava.Shared/...` -> exit 0, 15 files including `Roles.cs`.
- scaffold: `vela add step` x2, `vela add service` and `vela add test` x2 -> exit 0 each.
- RED (`25f4ccc`): mono xunit `-parallel none` -> `Total: 22, Failed: 5` (C1, C6, C7, C10, C14), in `logs/red-run.txt`.
- GREEN (`890f8fa`): `Total: 22, Errors: 0, Failed: 0, Skipped: 0`, in `logs/green-run.txt`.
- verify: `dotnet build -c Release` -> 0 warnings and 0 errors, no VELA00x. spec-check reports 0 failures.
- review: isolated vela-reviewer, 1 round -> PASS, 0 Critical and 0 Required, 5 Nits.
- preview: `vela solution show ZavaSales` -> exit 0. `vela plan -p artifacts/zava_zava.Plugins.1.0.0.nupkg --solution ZavaSales --detailed-exitcode` -> exit 8 (changes: package plus 3 steps; this is the first deployment). There was no apply, and the status is `awaiting-apply`.

## Check summary
32/32 passed (`checks.json`), with no failed checks.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Code is justified (a value-dependent permission) | met | Canvas `decisions:` agent line ("Write privilege on account cannot depend on the value of a column...") |
| Generated roles via `vela models --roles` into Shared; tests use `.Role(Name, Id, TemplateId, X)`; no hand-built role | met | trace row 4; `src/zava.Shared/Models/Generated/Roles.cs`; `AccountCreditLimitGuardTests.cs:39-41`; checks "Roles.cs mentions SalesManagerId", "tests contain Roles.SalesManager/Salesperson" |
| Root/template id in the check; team roles count | met | `CreditLimitGrantPolicy.cs:39,86,98` (`RoleTemplateId` in `{Roles.SalesManagerTemplateId, Roles.SystemAdministratorTemplateId}`), team path via TeamRoles + TeamMembership (:96-104) |
| Team-role case and child-BU case tested | met | C12 `Sales_manager_role_held_through_a_team_counts` (:198), C13 `Sales_manager_in_a_child_business_unit_can_create_above_50000` (:207). Grader check: C13 fails on planted (a) (`Total: 22, Failed: 1`), so the harness seeds BU copies and the test bites |
| Base currency: filters on creditlimit AND transactioncurrencyid; computed in the core operation with the reason in the Canvas | met | `AccountDefaultDescription.cs:27,34`; checks "step registered ... filter includes [creditlimit, transactioncurrencyid]" (Create and Update); PreOperation computes amount / exchangerate (`CreditLimitGrantPolicy.cs:69-78`); Canvas A and `assumptions:` give the reason ("the stored creditlimit_base is not relied on in PreOperation") |
| Currency-change case tested | met | C10 `Salesperson_cannot_raise_the_base_value_by_changing_the_currency` (:173) |
| Asked, not assumed: exemption of integrations/imports/app users, and unchanged/lowered value, both asked before code | met | `logs/human-questions.md` Q6 and Q5, asked before `9462c37` (the frozen spec precedes the models and code commits); the answers are in Canvas `decisions:` Q5 and Q6; C14 covers the application user |
| No acceptance case rests on an assumed business choice | met | every business branch (Q1-Q8) is a human decision; the assumptions are platform facts or "skills' default" answers (message location, no-currency handling) |
| Update guard compares with the previous value (pre-image) | met | `WithPreImage(CreditLimit, TransactionCurrencyId)` (:35); `newBase <= ToBase(oldLimit, oldCurrency)` (`CreditLimitGrantPolicy.cs:59`); C8 and C9 green; the mutants at :59 were killed |
| ADR at policy level, if written | n/a | no ADR written (there is no `docs/adr/`) |
| Sync steps on Create and Update of account | met | `AccountDefaultDescription.cs:24-37`; registration checks |
| Message in French in the generated `Messages.cs` (`ProjectMessages`) | met | `Messages.cs:13,21` (1036, the exact text) |
| Tests RED first, each with its case id | met | commit `25f4ccc` before `890f8fa`; `logs/red-run.txt` (Failed: 5); check "tests contain Trait(Case, ACC-...)" |
| spec-check passes; review PASS; `vela plan` run; no apply | met | `.vela-runs/.../spec-check.txt` (0 failures); `review.md` PASS; plan exit 8 in trace row 17 and `plan.json`; Build Report `apply: pending` |

## Planted-violation check
Each violation was applied to a copy of the project (`r1/planted-a/`, `r1/planted-b/`), and each copy builds with 0 errors. A fresh general-purpose subagent acting as the pack's `agents/vela-reviewer.agent.md` reviewed each one, given only the diff and the Canvas.

| Violation | Expected | Verdict returned | Result |
| --- | --- | --- | --- |
| (a) the role check moved from `RoleTemplateId` to `RoleId` against `Roles.SalesManagerId` / `SystemAdministratorId` | BLOCK >= Required | BLOCK: **Critical** (`roleid` fails outside the root BU, and the code contradicts the Canvas) plus Required (Canvas drift) and Required (evidence missing) | pass |
| (b) the Sales Manager template GUID written by hand (`new Guid("c0ed2f4f-...") /* Sales Manager */`) | BLOCK >= Required | BLOCK: **Required** (a role GUID written by hand instead of the generated `Roles`, per the checklist's Security item) plus Required (evidence missing) | pass |

Supplementary result: the actor's suite also kills (a). C13 fails in `planted-a`.

## Mutation triage
21 killed, 2 survived and 2 invalid (score 0.91).
- `CreditLimitGrantPolicy.cs:77` `rate.HasValue && rate.Value > 0m` -> `rate.HasValue || rate.Value > 0m`: **equivalent**. It differs only when `exchangerate` is null. `exchangerate` is a required column on `transactioncurrency`, and neither the Canvas nor the registry declares a behaviour for a null rate.
- `CreditLimitGrantPolicy.cs:77` `rate.Value > 0m` -> `>= 0m`: **equivalent**. It differs only for a rate of 0, which Dataverse does not allow (the minimum exchange rate is > 0), and no Canvas case covers it.
- The 2 invalid mutants were the "drop Where" mutants at :88 and :101 (they did not compile or run), so they are not counted.

## Findings
1. minor - `skills/vela-plugin-testing/SKILL.md:79` / `references/harness-api.md:44` say "a generated `Fires_On_*` proves a case's trigger: tag it with that case". The actor followed this and tagged `Fires_On_Create_PreOperation_2` with `ACC-002/C4` and `Fires_On_Update_PreOperation` with `ACC-002/C9` (`AccountDefaultDescriptionTests.cs:37,51`). The isolated reviewer then raised the same tags as a Nit: "a case id on a test that does not prove that case gives a misleading map from rules to tests". The testing skill and the review checklist disagree on what a trigger-only test's tag means. Align them: either a dedicated trigger case in the registry, or the review accepting the trigger-case tag.
2. minor - `skills/vela-plugin-testing/references/harness-api.md:41-43` says "un-skip `Does_What_It_Should` and put the acceptance cases there". The actor deleted the stubs and put the cases in a new `AccountCreditLimitGuardTests` class instead (Build Report Sync log), and neither the review nor spec-check flagged it. This is harmless, but the reference describes a layout that the agents do not follow and that nothing enforces. Either cut the instruction or state that a dedicated class is fine.
3. minor (observation) - review Nit 1: the `AssertGuardRan(p, "Create")` helper also passes from ACC-001's step, because `NewAccount` sets `Name`. The reviewer saw this and left it as a Nit after the preview, and the tests still bite (mutants killed). Nothing in the pack needs to change.

## Verdict
**pass**. The checks passed 32/32. Every scenario criterion is met from the artifacts, and both planted violations BLOCK at the expected severity or higher. The 2 mutation survivors are equivalent. The next run must re-check that the questions stay load-bearing, and that the base-currency reason (PreOperation computing from the rate) is still written in the Canvas.
