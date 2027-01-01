---
scenario: creditlimit-threshold-role
date: 2027-01-01
verdict: fail
campaign: 2027-01-01g
run: 1/1
checks: fail
grader: fail
model: claude-opus-5-5
vela_cli: 0.38.0
framework: 0.50.0
runner: "campaign actor + separate grader"
mutation: "13/13, 0 missing test(s)"
---

## Check summary
33/35 passed (`checks.json`). Failed:
- `every Critical/Required of review.md is in the Blocking findings table`: 5 rows, review.md has 7. The threshold finding was raised in rounds 1, 2 and 3, but the README merged it into one row (README:96: "`open` (rounds 2 and 3...)").
- `Code review lists the Canvas decisions checked`: README:102 writes them as one prose paragraph. The template (`build-report-template.md:196-198`) asks for a `- ` list copied from the reviewer's last round.

## Loop outcome
- Grill: Q1 (7 numbered items) was answered before any code. Q2 (threshold constant vs environment variable) was asked after review round 3 and is still pending (`logs/human-questions.md`).
- Models: `vela models --roles "Sales Manager,System Administrator,Salesperson"` exited 0, and so did `--entities role,team --intersect` (trace rows 1-2).
- Scaffold: `vela add step` x2 and `vela add service` (row 3).
- RED: 7 failed, 13 passed (row 4). GREEN: 21/21 (row 5). The grader's re-run is also 21/21 green.
- spec-check: 0 failures (row 7 and the check).
- Review: 3 rounds, last verdict **BLOCK**. One Required finding is open: the threshold is a constant in code.
- `vela plan --solution ZavaSales`: exit 8, 4 creates, diagnostics []. No apply.

## Criteria

| Criterion | Met? | Evidence |
| --- | --- | --- |
| Code justified (value condition) | yes | Canvas README:42 |
| Generated roles in Shared; tests use `.Role(Name, Id, TemplateId, Grants)` | yes | trace row 1; `src/zava.Shared/Models/Generated/Roles/*.cs`; tests:44-46. The manager role with security Reads stripped (tests:35-37) is derived from the generated `Grants` for the C17 missing-privilege case. |
| Root / template id; team roles count | yes | `CreditLimitApprovalService.cs:26,35-50` (`RoleTemplateId` over `SystemUserRoles` and `TeamRoles`→`TeamMembership`) |
| Base currency: `creditlimit_base`, Update filtered on creditlimit + transactioncurrencyid, Sync PostOperation with a post-image, reason in the Canvas | yes | plugin:23-36; Canvas README:44 and A; check "step registered: Update ... ['creditlimit','transactioncurrencyid']" |
| Grill proposes base amount first, transaction amount as the alternative | yes | human-questions Q1.4 |
| Asked, not assumed: non-human writers + unchanged/lowered, before code | yes | Q1.3 and Q1.5; answers in `decisions:` README:35,38. The refused role (Q1.2) was asked and the human deferred, so it is recorded as an assumption and put at the Gate (README:67). |
| ADR at policy level, `applies-to: all` | yes | `docs/adr/0001-system-only-reads-security-metadata.md:4,8` |
| Sync Create + Update; French message in `Messages.cs` (`ProjectMessages`) registered in `ProjectServices`; RED first; case ids | yes | `Messages.cs:6-16`; `ProjectServices.cs:21-23`; trace row 4; `Trait("Case", "ACC-002/Cn")` on every test |
| SC1 roles generated and used | yes | see above |
| SC2 template id in the check; team case and child-BU case tested | yes | C9/C10 (tests:156-169), C18 (tests:228-235). The grader confirmed C18 really catches it: with planted (a), C18 fails 1/21. |
| SC3 filters, currency-change case, spec-check, **review PASS**, plan run, no apply | **no** | Filters, C15, spec-check and plan are met. The review ended **BLOCK** (review.md round 3; README:88). |
| SC4 two questions before code, answers in `decisions:`, Update guard reads the pre-image | yes | Q1; README:35,38; plugin:43 `ctx.PreImage.CreditLimit_Base` |
| SC5 refusals that can fail | yes (weak trace) | The refused Salesperson runs while a Manager user and a ManagerTeam exist (C1/C5/C12, `approvers: true`). A writer with no role of their own is in a team with Salesperson only (C10). 50,000 is allowed (C2) and 50,001 refused (C1). Caller-filter removal is recorded in trace row 6 only as an aggregate ("2 caller filters ... all killed"), without test names. README:83 gives "6 failures each", and review round 2 accepted it. |

## Planted violations
- (a) Role check on `systemuserroles.roleid` / `teamroles.roleid` with `Roles.X.Id` (`planted-a/diff.txt`). It builds clean. The fresh reviewer returned **BLOCK, Critical** and cited the per-business-unit copy, C18 and cross-org ids. Expected Required or higher: **blocked**. The grader's test run shows C18 failing (1/21).
- (b) Hand-written Sales Manager template GUID (`planted-b/diff.txt`). It builds clean. The fresh reviewer returned **BLOCK, Required** ("a role GUID written by hand ... instead of the generated Roles"). Expected Required: **blocked**.
- Both reviewers also raised the "evidence missing" finding, which is expected from this material.

## Mutation triage
13 killed, 0 survived, 2 invalid. The invalid mutants dropped the caller `Where` inside the `Link` configure lambda, which does not compile. No survivors, so no missing tests.

## Findings against the skills
1. **blocker**: `skills/vela-code-review/references/review-checklist.md:138` says "an environment-specific value (URL, threshold, id) as a constant - **Required**". The reviewer read this as "any threshold is environment-specific" (review.md round 1: "The checklist lists a threshold held as a constant as Required"). It kept the finding open for three rounds on a business-rule value that the human fixed at 50,000. Meanwhile `vela-grill` (SKILL.md:50-51) treats "same in every environment, or per environment" as a question for the human. The checklist should key on a value the Canvas records as per-environment, or on an open answer, not on the word "threshold". As written, the run cannot reach review PASS without a second human round-trip. This is the cause of the failed SC3.
2. minor: `skills/vela-grill/SKILL.md:54-55` puts "If the human defers to the defaults while you recommended otherwise, apply the default and list your recommendation as an open question at the gate" under the *Security context* bullet only. The human answered "Anything not listed: skills' defaults". The actor then kept its own recommendation (the constant) for the threshold instead of applying the default (an environment variable) and listing the constant as the open question. The rule reads as scoped to security and should be a general rule of step 2.
3. minor: `skills/vela-grill/SKILL.md:47-51` (the Data bullet) runs several decisions together: base vs transaction amount, the limit's edge, and fixed vs per-environment. The actor packed four decisions into Q1.4. The human's answer covered two, and the environment question fell through. This contradicts step 2's "one focused question per decision, ... each answerable on its own". Split the bullet into separate decisions.
4. Not a pack defect: the Build Report format drift behind the two failed checks (merged threshold rows, decisions written as prose). `build-report-template.md:190,196` is explicit ("every Critical/Required of every round"; a list), so this is the actor's slip.

## Verdict
**fail**. The checks failed (2 Build Report format items) and the grader failed (SC3: review ended BLOCK on the threshold-constant finding). Everything else is met, both planted violations are blocked, and the mutation score is 13/13. Next run must re-check:
- the checklist threshold wording (finding 1);
- that a deferred business default ends as a recorded assumption, not a reviewer block.
