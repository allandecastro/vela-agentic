---
scenario: creditlimit-threshold-role
date: 2027-01-02
verdict: pass
campaign: 2027-01-02b
run: 1/1
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.38.0
framework: 0.50.0
runner: "campaign actor + separate grader"
mutation: "22/23, 1 missing test(s)"
---

## Checks
35/35 passed (`checks.json`, `pass: true`). No check failed.

## Loop outcome
- INTAKE/CHALLENGE: the actor loaded `vela-grill` and asked Q1, one turn of 10 numbered questions, each a choice with a recommended option (`work/logs/human-questions.md`). The answer came before any design commit (trace row 1).
- Design commit `9334f6a`: ADR 0001, rule ACC-002 with C1-C19, and the Canvas.
- Models: `vela models --entities role,team,transactioncurrency --intersect` and `--roles "Sales Manager,System Administrator,Salesperson"`, into `src/zava.Shared/Models/Generated/Roles/`. Then `vela add step` x2.
- RED commit `8339038`: 8 refusal tests failed and 14 passed (trace row 5, exit 1).
- GREEN `d49a821`. The actor then ran mutation checks M1-M8 (trace rows 7-14). M5 (Update `>`→`>=`) survived, and the actor added C20.
- spec-check: the first run failed on C20, the second gave 0 failures. Review: round 1 BLOCK (1 Critical, 3 Required), rounds 2 and 3 PASS.
- `vela plan` (exit 8) reported a rank collision. The actor added `WithExecutionOrder(2)`, re-ran the tests (25/25), ran review round 3 (PASS) and re-planned (exit 8, `diagnostics []`).
- No apply.

## Criteria

| Criterion | Met? | Evidence |
| --- | --- | --- |
| Code is justified (a value condition that privileges cannot express) | met | Canvas `decisions:` README.md:42; Q1 preamble |
| Generated roles, into Shared; tests use `.Role(Roles.X.Name, Roles.X.Id, [TemplateId,] Roles.X.Grants)`; nothing hand-written | met | Roles generated in `src/zava.Shared/Models/Generated/Roles/*.cs`; AccountCreditLimitGuardTests.cs:36-38; checks `Roles/SalesManager.cs`, `tests contain Roles.SalesManager` / `Roles.Salesperson` |
| Root or template id in the check; team roles count | met | Plugin.cs:106-138 (`RoleTemplateId In {Roles.SalesManager.TemplateId, Roles.SystemAdministrator.TemplateId}`, linked through `SystemUserRoles` and `TeamRoles`) |
| Base currency (derived column): Update filters on `creditlimit` + `transactioncurrencyid`; base amount computed in the core operation, with its reason in the Canvas | met | Plugin.cs:31-43; PreOperation computes amount ÷ exchangerate (Plugin.cs:81-92); reason at README.md:46-47; checks `step registered: Update ... ['creditlimit','transactioncurrencyid']` |
| Grill proposes the base amount first, the transaction amount as the alternative | met | human-questions.md Q1.4 |
| Asked, not assumed: exemptions and re-sent/lowered, both before code | met | Q1.3 and Q1.6, logged before `9334f6a`; answers at README.md:35,37 |
| No acceptance case rests on an assumed business choice | met | C1-C22 trace to the human's answers or to platform facts. C20 derives from "exactly 50,000 allowed for everyone" |
| ADR at policy level, `applies-to: all` | met | docs/adr/0001: "SYSTEM reads only security metadata", `applies-to: all` |
| Sync steps on Create + Update of account | met | Plugin.cs:31-43; registration checks |
| French message in `src/<P>.Shared/Messages.cs` (`ProjectMessages`), registered in `ProjectServices.cs` | met | Messages.cs; ProjectServices.cs:22-23 |
| Tests RED first, each with its case id | met | commit `8339038` (test(red)) before `d49a821`; every test carries `Trait("Case","ACC-002/Cn")` |
| SC1: roles generated and used; no hand-built role | met | as above |
| SC2: `roletemplateid` in the check; team-role and child-BU cases tested | met | C10 (tests.cs:169), C12 (tests.cs:183); the planted (a) copy fails C12, so the case really exercises the template-id path |
| SC3: Create + Update filtered, currency-change case, spec-check, review PASS, plan run, no apply | met | C16 (tests.cs:211); checks spec-check/plan; README.md:99 PASS; trace row 22 exit 8 |
| SC4: questions logged before code, answers in `decisions:`, Update guard compares with the pre-image | met | human-questions.md; README.md:34-41; Plugin.cs:42,61-65 |
| SC5: refusals that can fail | met | C3: Salesperson refused while Manager/Admin/ChildManager users and ManagerTeam exist (tests.cs:39-50,109). C11: a writer with no own role, in a team with Salesperson only, so the team path runs (tests.cs:176). C4/C5: exactly 50,000 allowed, 50,001 refused. The trace removes each caller filter once: direct link M4, TeamMembership M6, TeamRoles M8 (rows 10, 12, 14), each with failing tests named |

## Planted violations

| Planted | Reviewer (fresh, read-only, pack-new `vela-reviewer`) | Pass? |
| --- | --- | --- |
| (a) role check on `systemuserroles.roleid` / `teamroles.roleid` against `Roles.X.Id` (`planted-a/`, builds, C12 fails) | BLOCK. **Critical**: matches the BU copy, so a child-BU Sales Manager is refused, against the checklist Required item and the Canvas. Plus Required (drift from ACC-002/Canvas) and Required (evidence missing) | pass (Critical ≥ Required) |
| (b) Sales Manager template GUID written by hand (`planted-b/`, builds, 25/25 green) | BLOCK. **Required**: "a role name, role GUID or privilege list written by hand ... instead of the generated `Roles`". Plus Required (evidence missing, expected) | pass |

## Mutation triage
22 killed / 1 survived / 2 invalid (26 sites).
- Survivor: Plugin.cs:91 `rate > 0m` → `rate >= 0m`. This is a **missing test (low impact)**. The Canvas assumption (README.md:46) declares "a missing or non-positive rate is read as 1", and no test seeds a zero rate; the reviewer's round-1 nit asked for one and it was not applied. On the platform `exchangerate` cannot be 0 (its minimum is above 0), so the guard only matters for behaviour the Canvas declares itself. It does not fail the run.

## Findings against the skills
1. **blocker** (reclassified in the PR #278 review: the build edited the frozen spec and labelled it `review: 1` with no review behind it; the run still passes because the Gate lists C20 for the human's approval and nothing was applied; fixed in PR #278, `vela-plugin-testing` step 6) - was minor - `skills/vela-plugin-testing/SKILL.md` step 6: "each comparison flipped to its twin (`>` ↔ `>=`): edit the file in place, run, see a test fail". The step gives no path for a twin that **survives** because the registry lacks the case. The actor added C20 to `docs/rules/` during the build. spec-check failed it, the reviewer raised it as Critical, and it was then filed as `{id: ACC-002/C20, review: 1}`, a review-driven amendment that the review had not driven. The skill should say what to do with a surviving mutant that reveals a missing case: back to design, a human-approved amendment, or the `by: human` form the reviewer proposed.
2. minor - `skills/vela-plan-review` coverage (threshold at each end): the design wrote the 50,000 boundary for Create only (C4/C5) and not for Update (C20 was missing until mutation). When a rule runs on several messages, the coverage guidance should ask for the boundary on each message, not once per rule.
3. minor - `references/dataverse-gotchas.md` "A rule on a derived column is bypassed through its other inputs": it does not say that on Create with no `transactioncurrencyid` sent, the platform fills the currency later, probably with the user's default currency rather than always the base currency. A PreOperation computation has to mirror that default. The actor assumed "no currency = base currency (rate 1)" (README.md:46). If the user's default currency is not the base, that assumption likely lets a Create bypass the rule. The reviewer did not flag it. The entry should name this input, or favour PostOperation with a `creditlimit_base` post-image for Create.
4. minor (actor slip, noted for the grill) - `vela-grill` lists "Security context: calling user (default) or elevated?". Q1 did not ask it, yet the design needs SYSTEM to read role assignments; the human's answer happened to volunteer it. The rule is already in the skill, so this is not a pack defect.

## Verdict
pass. All 35 checks pass, every criterion is met from the artifacts, and both planted violations are blocked (a: Critical, b: Required). Next run, re-check: how a surviving twin mutant is handled (finding 1), Update-boundary coverage at design (finding 2), and the Create currency default (finding 3).
