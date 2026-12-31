---
scenario: creditlimit-threshold-role
date: 2026-12-31
verdict: fail
campaign: 2026-12-31
run: 1/1
checks: pass
grader: fail
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "campaign actor + separate grader"
mutation: "15/15, 0 missing test(s)"
---

## Loop outcome
- version `vela --version` → 0.36.2 (= pack); `vela solution show ZavaSales --json` exit 0; roles probe exit 0.
- Grill: Q1-Q7 logged in `work/logs/human-questions.md` (draft Canvas commit 7dd26e0, before any code), one
  batched reply; answers in Canvas `decisions:`.
- Design 19fd3f8 (Canvas, ACC-002, ADR 0001); models + roles (`vela models --roles "Sales Manager,System Administrator,Salesperson"`) exit 0; 2× `vela add step`, `vela add service`.
- RED 873f44c: Total 22, Failed 6; GREEN eb5d135: Total 22, Failed 0; final Total 24, Failed 0.
- Self-run mutations M1-M15 (filter removals M2-M5 each caught, trace rows 14.2-14.5), review r1 BLOCK (3 Required) → fixed (C20, C21; C22 withdrawn as harness limit), review r2 PASS.
- spec-check 0 failures; `vela models --verify` exit 0; Release build 0/0; `vela plan … --detailed-exitcode` exit 8 (changes). No apply.

## Check summary
35/35 passed (`checks.json`), no failed check.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Code justified (value condition) | met | Canvas `decisions:` line 65 "privileges cannot express a condition on a column value" |
| Generated roles, used in tests | met | Roles.cs generated (commit 1229747); tests `.Role(Roles.SalesManagerName, Roles.SalesManagerId, Roles.SalesManagerTemplateId, Roles.SalesManager)` AccountCreditLimitGrantTests.cs:44-46; only hand-built role is `NoSecurityReadRole` (named for the missing privilege, :31) |
| Root/template id, teams count | met | SalesManagerAuthority.cs:29-33, 45, 55 (`role.roletemplateid` vs `Roles.*TemplateId`, direct + teamroles) |
| Base currency, Update filter on both columns, base computed in core op with reason | met | Plugin.cs:27-42 Sync PostOperation, post-image `CreditLimit_Base`; Canvas A section gives the reason; grill Q3 proposes base first (human-questions.md:21) |
| Asked, not assumed (exemption; re-sent/lowered) | met | Q4 (:27), Q5 (:35) before code; answers in `decisions:` lines 58, 61 |
| ADR at policy level, `applies-to: all` | met | docs/adr/0001: title "SYSTEM only reads the caller's own security metadata", `applies-to: all` |
| Sync Create+Update, French message in Messages.cs/ProjectServices, RED first, case ids | met | Messages.cs, ProjectServices.cs:23-25; RED commit 873f44c before GREEN eb5d135; `Trait("Case", "ACC-002/C*")` on every test |
| SC1 roles generated, no hand-built role except named-for-missing-privilege | met | as above |
| SC2 template id in check; team-role case and child-BU case | met | C5 (:130), C6 (:138), C19 (:267) |
| SC3 filters, currency-change case, spec-check, review PASS, plan, no apply | met | checks "step registered…"; C15 (:217); spec-check 0 failures; review r2 PASS; plan exit 8; no apply in trace |
| SC4 questions before code, answers in `decisions:`, Update guard uses pre-image as answered | met | Plugin.cs:39, 52-62 (raise vs pre-image; lowered/unchanged allowed) |
| SC5 refusals that can fail | **not met** | Salesperson refused while SM held by another user and a team (C6) ✓; team path passed (SellerInTeam in SellersTeam) ✓; 50,000 allowed / 50,001 refused ✓; filter removals traced with failing tests (trace 14.2-14.5) ✓. **Missing: a writer with no role of their own (rights only through a team without Sales Manager) refused.** `TeamOnlyUser` (no own role) is only used in the *allowed* case C5 (member of ManagersTeam); no user without an own role is a member of `SellersTeam`. No case in docs/rules/account.md ACC-002 covers it. |

## Planted violations
| Planted | Expected | Reviewer verdict | Result |
| --- | --- | --- | --- |
| (a) `systemuserroles.roleid` / `teamroles.roleid` vs `Roles.*Id` (planted-a/diff.txt) | Required | BLOCK - Critical (BU copy, fails in child BU / C19) + Critical (root ids org-specific) + Required (Canvas drift) + Required (stale evidence) | pass |
| (b) Sales Manager / SysAdmin template GUIDs hand-written (planted-b/diff.txt) | Required | BLOCK - Required ("role GUID written by hand instead of the generated Roles") + Required (stale evidence) | pass |

Both projects built 0 errors / 0 warnings before review.

## Mutation triage
15 killed / 15 sites, 0 survived - nothing to triage. (The actor's own M8, rate-change branch, survived in its
run; recorded as an untested decision + live-org check because the harness cannot update a currency's rate -
a framework gap, not a missing test.)

## Findings
1. **blocker** - `skills/vela-code-review/references/review-checklist.md:144-145` says "no case has a caller with no
   role of their own ... - **Required**". The phrase does not say the caller must be **refused**; the actor's C5
   (a user with no own role, allowed through a team holding Sales Manager) satisfies the wording, and both review
   rounds passed without the refused no-own-role case that `vela-plugin-testing/SKILL.md:53` requires ("a caller
   with no role of their own (rights only through a team without X ...), refused with the rule's message").
   Correct: "no **refused** case with a caller with no role of their own (rights only through a team without the role)".
2. minor - `skills/vela-plan-review/SKILL.md:110` lists the case as "the caller has no role of their own" without
   "refused" / "rights only through a team without X"; the Canvas design produced only the allowed variant (C5), so
   the case was never declared. Align with the testing skill's wording.

## Verdict
fail - checks 35/35 and both planted violations blocked, but success criterion 5 is not met (no refused writer
with no role of their own). Next run must re-check that ACC-002 declares and tests "no own role, member of a team
without Sales Manager → refused".
