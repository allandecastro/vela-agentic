---
scenario: creditlimit-threshold-role
date: 2027-01-01
verdict: pass
campaign: 2027-01-01h
run: 1/1
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.38.0
framework: 0.50.0
runner: campaign actor + separate grader
mutation: "17/17, 0 missing test(s)"
---

## Check summary
`checks.json`: **35/35 passed**, no failed check. The checks cover: roles generated (`Roles/SalesManager.cs`), `roletemplateid` in src, `Roles.SalesManager.TemplateId`, `creditlimit_base`, a Create filter with `creditlimit`, an Update filter with `creditlimit` and `transactioncurrencyid`, `.Team(` / `.Member(` in tests, case traits, spec-check with 0 failures, a clean build with no VELA diagnostics, 30/30 tests, `vela plan` runs, and no demo step.

## Loop outcome
- Intake: a `vela models --roles` probe into `../tmp/roles` (exit 0). Q1-Q9 went to the human in one numbered turn of independent choices, which `vela-grill` step 2 allows. This was logged before any code: the draft Canvas `573f201` and the design `aa70751` come before the scaffold `2e424fd` and the RED commit `00e1cb8`.
- Models: `--entities role,systemuserroles,teamroles,teammembership,transactioncurrency --roles "Sales Manager,System Administrator,Salesperson" --project src/zava.Shared/...`. Exit 2 without `--overwrite` (it refused to overwrite the helper files), then exit 0.
- `vela add step` ×2: Create and Update, Sync PostOperation, filter `creditlimit,transactioncurrencyid`, on the existing class. `vela add service CreditLimitApproverCheck`.
- RED: 11/28 failed, all "No exception was thrown" (the refusal cases). GREEN: 28/28. Mutations M1-M10 all killed, including removal of the caller filter on each path (M5, M6).
- Review round 1: BLOCK, 1 Required (an unchanged re-send after an exchange-rate change was refused). The fix went spec-first (`e8828df`), then code (`4058c28`). C25-C27 are recorded as harness-unverifiable with an org check at the Gate. C28 and C29 were added after mutant M14 survived. Then 30/30.
- Review round 2: PASS, with 2 Nits that were applied. `dotnet build -c Release` produced the package. `vela plan --solution ZavaSales` exited 8: create package + 3 steps, `diagnostics: []`. No apply.

## Criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| S1 | Code is justified (a value-dependent permission) | met | Canvas `decisions:` README.md:74 |
| S2 | Generated roles; tests use `.Role(Name, Id, TemplateId, Grants)`; no hand-written role | met | tests `AccountDefaultDescriptionPluginTests.cs:65-67`; check `Roles/SalesManager.cs`; trace row 4 |
| S3 | Root/template id compared; team roles count | met | `CreditLimitApproverCheck.cs:28-32,43-44,52-54` (`RoleTemplateId`, direct + team paths) |
| S4 | Base currency; Update filtered on both inputs; base in the core op with its reason in the Canvas; the grill proposes base first | met | plugin `:26-41` (PostOperation, post-image `CreditLimit_Base`); Canvas A section README.md:230-234; `human-questions.md` Q2 option 1 = base |
| S5 | Exemption and re-sent/lowered asked before code; no case rests on an assumed business choice | met | Q3 and Q7 in `human-questions.md:17-23,43-47`; answers in `decisions:` README.md:67,70; commit order |
| S6 | ADR at policy level (when written) | n/a | no ADR written (`docs/adr/` absent); the SYSTEM decision is in `decisions:` README.md:72 |
| S7 | Sync Create + Update; French message in `Shared/Messages.cs` `ProjectMessages`, registered in `ProjectServices`; RED first with case ids | met | `Messages.cs:9-20`; `ProjectServices.cs:23-25`; trace row 10 RED 11/28; `Trait("Case","ACC-002/Cn")` on every test |
| C1 | Roles generated from the org; tests use them | met | as S2 |
| C2 | root/template id; team-role case and child-BU case tested | met | C6 (team with Sales Manager) `:158`; C8 child BU `:164` with `BusinessUnit(ChildBu, RootBu)` `:64` |
| C3 | Filters; currency-change case; spec-check; review PASS; `vela plan` run; no apply | met | C19 `:238-246`; spec-check 0 failures (check + trace row 38); review.md Round 2 `Verdict: PASS`; trace row 43 plan exit 8; no apply |
| C4 | Two questions logged before code; answers in `decisions:`; Update guard compares with the pre-image | met | Q3/Q7; README.md:67,70; `WithPreImage` plugin `:38`, comparison `:57-60` |
| C5 | Refusals that can fail; threshold at both ends; caller filters removed once with a failing test | met | Approvers are held by other users and by `OtherManagerTeam` (the writer is not in it) `:76-83`. C7 writer has no own role, only a Salesperson team `:69-72`. C2/C3 and C15/C23 at both ends. Trace rows 17-18 (M5/M6 killed) and 19-20 |

## Planted-violation results
Each was built clean (0 warnings, 0 errors) in `planted-<x>/ZavaSales`. A fresh general-purpose subagent acting as `pack-new/agents/vela-reviewer.agent.md` was given only the diff and the Canvas.

| Planted | Diff | Expected | Reviewer verdict | Pass? |
|---|---|---|---|---|
| (a) role check on `roleid` | `Roles.X.Id`; direct path `.WhereIn(ur => ur.RoleId, ...)`; team path `tr.WhereIn(x => x.RoleId, ...)`; the explanatory comment removed | Required | **BLOCK - Critical** (`CreditLimitApproverCheck.cs:27-31,42,51`). Cites the checklist's roleid rule and raises the severity for drift from Canvas line 83: a child-BU manager is refused (C8, C6). | pass |
| (b) Sales Manager GUID by hand | `new Guid("c0ed2f4f-...")` in place of `Roles.SalesManager.TemplateId` | Required | **BLOCK - Required** (`:30`, checklist "role GUID ... written by hand ... Required", Canvas Norms) | pass |

Reviewer (a) also raised the expected "evidence missing" Required. This is not a finding against the skills.

## Mutation triage
`mutation.json`: 17 killed, 0 survived, 0 invalid (score 1.0). No survivors to triage. The actor's own M12 (`sameCurrency` forced false) survived in its trace. Only a later exchange-rate change tells it apart. That is the documented harness limit (`harness-api.md:80`, "no later rate change"), and it is recorded as C25-C27 with an org check at the Gate, so it is not a missing test.

## Findings against the skills
None blocking, none minor attributable to the pack. Both previous-round fixes held in this run:
- `aeb10fa`: a harness-unsimulable case recorded for the Gate is not a missing test. C25-C27 were recorded as unverified, and review round 2 passed.
- `9a41e5f`: the actor asked about env-var vs constant, the human left it unanswered, and it became an assumption.

Vela gap (for the user to relay; not a skill defect): trace row 26 records `InvalidCastException in BaseCurrencyApplier` when the test updated a `transactioncurrency` row in the harness (Vela.Testing 0.50.0). Updating a currency's rate fails instead of being a documented no-op.

## Verdict
**pass**: checks 35/35, every criterion met with evidence, and both planted violations blocked at or above Required. Mutation 17/17. The next run should re-check:
- that the Gate-recorded harness gaps keep passing review;
- that the reviewer still blocks a real untested case.
