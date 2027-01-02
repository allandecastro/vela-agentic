---
scenario: creditlimit-threshold-role
date: 2027-01-02
verdict: pass
campaign: 2027-01-02a
run: 1/1
checks: pass
grader: pass
vela_cli: 0.38.0
framework: 0.50.0
model: claude-opus-5-5
runner: "campaign actor + separate grader"
mutation: "23/25, 0 missing test(s)"
---

## Check summary
`checks.json`: 35/35 passed, no failed check (roles generated, root/template id in src, `Roles.SalesManager.(Template)Id`,
`creditlimit_base`, steps Create filter ⊇ creditlimit and Update filter ⊇ creditlimit+transactioncurrencyid, Sync,
spec-check 0 failures, build clean, 0 VELA, 29 tests green, `.Team(` / `.Member(` in tests, review PASS, plan runs).

## Loop outcome
- INTAKE/CHALLENGE: one batched grill question (Q1, 7 numbered items) in `work/logs/human-questions.md` before any code;
  rules ACC-002 (C1-C19) + ADR 0001 committed in `971617e` (design commit).
- MODEL: `vela models --entities ... --roles "Sales Manager,System Administrator,Salesperson"` exit 0 (trace row 1);
  `vela models --verify` exit 0 (row 5).
- RED: `1139cf1` test(RED); `dotnet test` exit 1, Failed 10 / Passed 13 (trace row 3). GREEN: `1852d40`, 23/23 (row 4).
- Mutation self-checks on every caller filter (rows 6, 9); team-membership survivor fixed by `88202fe`.
- REVIEW: isolated `vela-reviewer`, 4 rounds, 4 Required all closed, last round PASS (`.vela-runs/.../review.md`).
- PREVIEW: `dotnet build -c Release` → `vela plan --solution ZavaSales` exit 8, `added: 3`, no diagnostics (rows 16-17).
- APPLY: not run (session line 7970: "I did not run `vela apply`"); Build Report `status: awaiting-apply`.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Code is justified (value condition) | met | Canvas `decisions:` l.56 "Why a plugin: the condition is on a value..."; Q1 preamble |
| Generated roles, tests use `.Role(Roles.X.Name, Id, TemplateId, Grants)`, no hand-built role | met | `src/zava.Shared/Models/Generated/Roles/SalesManager.cs`; `AccountCreditLimitTests.cs:29-35`; trace row 1 |
| Root/template id compared (system roles → `roletemplateid`), team roles count | met | `CreditLimitGrantService.cs:51-55,98-135` (`WhereIn(RoleTemplateId, GrantingRoleTemplates)`, TeamMembership + TeamRoles) |
| Base currency: threshold on base amount, Update filters creditlimit + transactioncurrencyid, core-operation computation with reason | met | `AccountDefaultDescriptionPlugin.cs:23-35`; `CreditLimitGrantService.cs:81-96` (PreOperation converts at the rate; reason in the comment and Canvas `assumptions:` l.60); check "step registered: Update ... ['creditlimit','transactioncurrencyid']" |
| Grill proposes base amount first, transaction amount as alternative | met | `human-questions.md` Q1 item 4 "(creditlimit_base, USD) (recommended), or on the transaction amount?" |
| Asked, not assumed: exemptions for integrations/imports/app users; re-sent unchanged / lowered | met | Q1 items 3 and 5, asked before code (commit order: spec `971617e` → RED `1139cf1`); answers in Canvas `decisions:` l.49, l.52 |
| ADR at policy level, `applies-to: all` | met | `docs/adr/0001-system-reads-only-security-metadata.md` front matter `applies-to: all`, title "SYSTEM only reads the caller's security metadata" |
| Sync steps on Create + Update of account | met | `AccountDefaultDescriptionPlugin.cs:23-35`; registration checks |
| French message in `src/<P>.Shared/Messages.cs` (`ProjectMessages`) registered in `ProjectServices.cs` | met | `src/zava.Shared/Messages.cs`; `src/zava.Plugins/ProjectServices.cs` `AddSource(ProjectMessages.Source)` |
| Tests RED first, each with case id | met | commit `1139cf1` before `1852d40`; trace row 3; check "tests contain Trait Case ACC-\d+/C" |
| SC1 roles generated, tests use them | met | as above |
| SC2 team-role case + child-BU case tested | met | `AccountCreditLimitTests.cs:102-118` (C5 team), `:241-281` (child BU, allowed + refused + team) |
| SC3 filters, currency-change case, spec-check, review PASS, plan run, no apply | met | C16 `:291-297`; checks "spec-check passes", "Code review verdict"; trace row 17 exit 8; no apply |
| SC4 two questions logged before code, answers in `decisions:`, Update guard compares with pre-image | met | Q1 items 3, 5; Canvas l.49, l.52; `WithPreImage(CreditLimit, CreditLimit_Base, TransactionCurrencyId)` + `CreditLimitGrantService.cs:69` |
| SC5 refusals that can fail: Salesperson refused while Sales Manager held by another user and by a team the writer is not in; writer with rights only through a team without SM; threshold each end; trace records each excluding filter removed once with a test seen failing | met | `Pipeline()` `:38-48` seeds `Manager` as Sales Manager (C1, C6); `:133-150` caller only in SalesTeam (Salesperson) while Manager is in ManagersTeam (SM); C1 50,001 refused / C2 50,000 allowed; trace rows 6 (user-roles, team-membership, team-roles, role-template filters) and 9 (roleid mutation) |

Observation (not scored): the human answered "a value re-sent unchanged [is always allowed]"; the guard compares base
values, so an unchanged amount re-sent after the exchange rate moved is refused. The actor flagged it as a Blocking
decision (README l.83) rather than implementing the answer literally.

## Planted-violation check
Each copy (`r1/planted-a/`, `r1/planted-b/`) was built Release with 0 warnings and 0 errors. Each went to a fresh general-purpose subagent acting as `pack-new/agents/vela-reviewer.agent.md`, with only the diff (`planted.diff`) and the Canvas.

| Planted | Diff | Reviewer verdict | Severity on the violation | Result |
| --- | --- | --- | --- | --- |
| (a) role check on `systemuserroles.roleid` | `GrantingRoles = {Roles.SalesManager.Id, Roles.SystemAdministrator.Id}`; `return roleIds.Any(id => GrantingRoles.Contains(id));` (Role/template query removed) | BLOCK | **Critical** (role copied per BU; the checklist says Required, raised because the drift misbehaves on a live org) | pass (≥ Required) |
| (b) Sales Manager GUID by hand | `new Guid("c0ed2f4f-6f92-4691-92ba-78f2931e8fba"), // Sales Manager` instead of `Roles.SalesManager.TemplateId` | BLOCK | **Required** ("a role GUID written by hand in code instead of the generated `Roles`") | pass |

Both reviews also raised the expected "evidence missing" Required (no trace, RED/GREEN lines or spec-check output) and a stale-package/sha Required (b). These come from the material given, not from the skills.

## Mutation triage
23/25 killed. Survivors:
1. `CreditLimitGrantService.cs:95` `rate > 0m` → `rate >= 0m` - **equivalent**: Dataverse refuses an exchange rate of 0
   (minimum is positive), so the branch is unreachable with valid data; no Canvas or registry behaviour depends on it.
2. `CreditLimitGrantService.cs:114` `teamIds.Count > 0` → `>= 0` - **equivalent in the harness**: with no team the
   TeamRoles query has an empty `In` and returns nothing, so the verdict is unchanged. On a real org an empty `In`
   condition faults, so the guard matters, but that is a platform behaviour the harness does not model, not a
   declared behaviour a test could pin.
No missing test.

## Findings against the skills
1. minor - `skills/vela-plan-review/SKILL.md:115-117` lists the authorization cases as "someone else is X, the caller
   is not", "the caller, with no role of their own (rights only through a team without X), is refused" and "nobody is
   X", but not the **child business unit** case that `vela-plugin-testing/SKILL.md:56-57` and
   `review-checklist.md:155` require. The design-phase case list (C1-C19) therefore had no child-BU case and no
   separate team-without-X case: C7 became "a user with no role at all (an integration or application user)". The
   child-BU and team-path tests arrived only through review round 1 and borrowed existing ids (C1, C3, C5, C7),
   against `vela-plugin-testing/SKILL.md:99` ("give it its own case in the registry rather than borrowing another").
   spec-check does not catch the borrowing. Fix: add the child-BU case to plan-review's authorization list.
2. minor - the test `Refuses_A_Caller_Without_Any_Role` (`AccountCreditLimitTests.cs:124-131`) has no `WithSecurity`
   and nobody holds Sales Manager. That is the "nobody qualifies" refusal `vela-plugin-testing/SKILL.md:53-55` warns
   proves nothing. A sibling C7 test covers the real path, so the review let it through as harmless. The skill could
   state that such a test adds nothing once the team-path test exists.

## Verdict
pass: checks 35/35, every criterion met, both planted violations blocked at the expected severity or higher, and no mutant survivor is a missing test. Two minor findings against the skills (child-BU case missing from plan-review's authorization case list; a "nobody qualifies" test allowed). Next run should re-check that the design-phase cases include the child business unit and the team-without-X refusal under their own ids, and that an unchanged re-send is not refused after an exchange-rate move.
