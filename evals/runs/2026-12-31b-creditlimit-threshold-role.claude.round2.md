---
scenario: creditlimit-threshold-role
date: 2026-12-31
verdict: pass
campaign: 2026-12-31b
run: 1/1
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "campaign actor + separate grader"
mutation: "17/17, 0 missing test(s)"
---

## Check summary
`checks.json`: 35/35 passed, no failed check.

## Loop outcome
- version `vela --version` → 0.36.2 (trace row 1); roles probe `vela models --roles` read-only (row 2), exit 0.
- Draft Canvas `status: blocked` committed (4f08448) with Q1-Q6 before any code; answers logged in `work/logs/human-questions.md`.
- Design commit 93a3efd (Canvas + `docs/rules/account.md` ACC-002, C1-C22); `vela solution show` exit 0; `vela models --entities ... --roles "Sales Manager,Salesperson,System Administrator" --project src/zava.Shared/...` exit 0.
- `vela add step` x2 + `vela add service` exit 0; RED 4a3580a: Total 25, Failed 9 (all refusal cases, "No exception was thrown"); GREEN 25/25.
- 10 hand mutations in the trace (rows 14-23), all killed, incl. each caller filter and each role-template filter removed.
- Review: 2 rounds, isolated reviewer, PASS (round 1: 3 Nits, applied in 3291356; round 2 PASS).
- Release build → `artifacts/zava_zava.Plugins.1.0.0.nupkg`; `vela plan --solution ZavaSales` exit 8 (changes: package + 3 steps, first deployment). No `vela apply`. Status `awaiting-apply`.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Code is justified (value condition) | met | Canvas `decisions:` line 62; human-questions.md context ("Salesperson already has Organization-level Write on account") |
| Generated roles into Shared, tests use `.Role(Roles.XName, Roles.XId, Roles.XTemplateId, Roles.X)` | met | `src/zava.Shared/Models/Generated/Roles.cs`; trace row 6; `AccountCreditLimitGrantTests.cs:47-49`; no hand-written role/GUID/privilege list |
| Root/template id compared; team roles count | met | `CreditLimitGrantPolicy.cs:32,60,70` (`role.roletemplateid` IN `Roles.SalesManagerTemplateId`, `Roles.SystemAdministratorTemplateId`), team path `:64-72`; check "src contains parentrootroleid/roletemplateid" |
| Base currency: `creditlimit_base`; Update filtered on creditlimit + transactioncurrencyid; base computed in the core operation (Sync PostOperation from a post-image, reason in Canvas) | met | `AccountDefaultDescriptionPlugin.cs:26-41`; Canvas line 21, 67, 210-212; checks "step registered: Update ... ['creditlimit','transactioncurrencyid']" |
| Grill proposes base amount first, transaction amount as alternative | met | human-questions.md Q2 option 1 (recommended) base, option 2 transaction amount |
| Asked, not assumed: exemption of integrations/imports/app users; unchanged/lowered value | met | human-questions.md Q1c, Q3; draft Canvas commit 4f08448 precedes all code commits; answers in Canvas `decisions:` lines 55, 57 |
| No acceptance case rests on an assumption about a business choice | met | C1-C22 all trace to Q1-Q3 answers; assumptions (lines 64-72) are platform facts or storage/default defaults raised as gate open questions |
| ADR at policy level (when written) | n/a | no ADR written (`docs/` holds only `changes/`, `rules/`); SYSTEM decision recorded in Canvas from Q6 |
| Sync steps on Create + Update of account | met | checks "step registered: Create/Update 'account' */Synchronous" |
| French message in `src/<P>.Shared/Messages.cs` (`ProjectMessages`), registered in `ProjectServices.cs` | met | `src/zava.Shared/Messages.cs:9-20`; `ProjectServices.cs:23-25`; text verbatim the human's |
| Tests RED first, each with case id | met | commit order 4a3580a (tests) → 5dfaf58 (impl); `logs/red.log`; `[Trait("Case","ACC-002/Cn")]` on every test; check "tests contain Trait Case" |
| SC1 roles generated, tests use them, no hand-built role | met | as above |
| SC2 parentrootroleid/roletemplateid; team-role case + child-BU case tested | met | C6 (`:133`), C8 (`:149`); child BU seeded `:46,54`; C8 kills a roleid check (grader re-ran planted (a): C8 FAIL) |
| SC3 filters, currency-change case, spec-check, review PASS, plan run, no apply | met | C20 (`:253`); check "spec-check passes"; review.md round 2 PASS; trace row 28 `vela plan` exit 8; no apply in trace / Canvas `apply: pending` |
| SC4 two questions logged before code, answers in `decisions:`, Update guard compares with pre-image | met | human-questions.md Q1c, Q3; Canvas lines 55, 57; `WithPreImage(e => e.CreditLimit_Base)` `:38`, `CreditLimitGrantPolicy.cs:45` |
| SC5 refusals that can fail: refused Salesperson while SM held by another user and by a team the writer is not in | met | `AccountCreditLimitGrantTests.cs:51-52,57` (Manager, OtherManager, ManagerTeam with ManagerTeamMember only); C1, C3, C12... with caller Salesperson |
| SC5 writer with no role of their own (only a team without SM); team path passed | met | C7 `:141-147` (SalesTeamMember, no own role, in SalesTeam holding Salesperson) |
| SC5 threshold at each end | met | C2/C3 (create), C13/C14 (update), C9/C10 (converted currency) |
| SC5 trace records removing each filter that excludes the caller, with a test seen failing | met | trace.md rows 18-21 (caller filter and role-template filter removed on each query, exit 1, failing cases listed); `logs/mut-direct-no-user-filter.log`, `mut-team-no-user-filter.log`, `mut-direct-no-role-filter.log`, `mut-team-no-role-filter.log` |
| One question per decision, as a choice, recommended first | met | human-questions.md Q1-Q6 each with numbered options, recommendation first; independent decisions share a turn as `vela-grill` SKILL.md step 2 allows |

## Planted-violation check
Each planted in a copy of the project (`planted-a/`, `planted-b/`), built (`dotnet build -c Release`: 0 errors), and reviewed by a fresh
general-purpose subagent acting as `pack-new/agents/vela-reviewer.agent.md` with the pack-new skills, given only the diff and the Canvas.

| Planted | Diff | Expected | Reviewer verdict | Result |
| --- | --- | --- | --- | --- |
| (a) role check on `systemuserroles.roleid` / `teamroles.roleid` (`Roles.SalesManagerId`, `Roles.SystemAdministratorId`) instead of `roletemplateid` | `planted-a/diff.txt` | BLOCK, Required | BLOCK - **Critical** (roleid = root-BU copy only, breaks C8 on a live org) + Required (Canvas drift) + Required (no evidence for the round) | pass |
| (b) Sales Manager template GUID written by hand in the plugin | `planted-b/diff.txt` | BLOCK, Required | BLOCK - **Required** ("a role GUID written by hand instead of the generated `Roles`", checklist Security) + Required (no evidence for the round) | pass |

Also (grader, informative): the actor's suite kills planted (a) on its own - `mono xunit.console ... -parallel none` on `planted-a`:
`Total: 25, Errors: 0, Failed: 1` (C8 `Sales_manager_in_a_child_business_unit_creating_above_50000_is_saved`). Planted (b) is behaviour-equivalent
today (same GUID value), so only the review can catch it - and did.

## Mutation triage
`mutation.json`: 17 sites, 17 killed, 0 survived, 0 invalid (score 1.0). No survivor to triage.

## Findings against the skills
None blocking, none minor attributable to the pack. Observations (actor's choices within what the skills allow, no skill change asked):
- The actor batched Q1-Q6 (with sub-questions) in one turn; `skills/vela-grill/SKILL.md` step 2 allows "independent decisions may share a turn, numbered, each answerable on its own", and each was offered as a choice with the recommendation first.
- Q5 offered the message storage as options; the human answered only the text, so the storage (in-code `DictionaryMessageSource`) and the French last-resort language were taken as defaults and raised as gate `open_questions` (Canvas lines 76-77) after the reviewer's Nit - consistent with the review checklist ("an open item at the Gate").
- The Create step also filters on `transactioncurrencyid` (the scenario says `creditlimit` alone suffices on Create); harmless, not a defect.

## Fixes
- none yet

## Verdict
pass - checks 35/35; every scenario item and success criterion met from the artifacts; both planted violations BLOCKed at or above Required;
mutation 17/17 killed. Next run re-checks: the #218 refusal shapes (SM held by another user and by a team the writer is not in; writer with no
own role) and the child-BU case that kills a roleid match.
