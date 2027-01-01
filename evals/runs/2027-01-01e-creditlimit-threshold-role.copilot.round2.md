---
scenario: creditlimit-threshold-role
date: 2027-01-01
verdict: fail
campaign: 2027-01-01e
run: 1/1
checks: fail
grader: fail
model: claude-opus-5-5
vela_cli: 0.37.0
framework: 0.49.0
runner: "campaign actor + separate grader"
mutation: "11/11, 0 missing test(s)"
---

## Check summary
33/35 passed (`checks.json`). Failed:
- `tests contain /Roles\.Salesperson/` - the tests never seed the generated Salesperson role. `vela models --roles` ran with "Sales Manager,System Administrator" only (trace.md:4). The refused writer holds a hand-built role instead (`AccountCreditLimitTests.cs:30,40-44`).
- `every Critical/Required of review.md is in the Blocking findings table` (3 rows, 4 in review.md). The 4th match is review.md:64, round 3's "Required: ... closed" line, which repeats the round-2 finding. All 3 distinct Critical/Required findings are in the README table (README:126-128). This is a check false positive, not an actor or skill defect, but it still counts as `checks: fail`.

## Loop outcome
- Intake: one batched question (Q1, 4 sub-questions) to the human before code (`logs/human-questions.md`). Design commit c56d1e0 comes before RED.
- Models: `vela models --roles "Sales Manager,System Administrator"`, exit 0 (trace.md:4). No Salesperson.
- RED: commit 1f87471 `Total: 23, Failed: 10` (trace.md:5). GREEN: 27/0 (mono xunit `-parallel none`).
- Mutation checks in the trace, including both caller-filter removals (trace.md:15-16).
- Review: round 1 BLOCK (bulk, threshold constant), round 2 BLOCK (threshold), round 3 PASS. The threshold became env var `zava_CreditLimitThreshold` with a 50,000 fallback.
- spec-check 0 failures. `vela plan --solution ZavaSales` exit 8 (changes, 3 steps). No `vela apply`.

## Criteria

| Criterion | Met? | Evidence |
| --- | --- | --- |
| Code is justified (value threshold) | met | Canvas decisions README:67; Approach README:162 |
| Generated roles `Sales Manager,Salesperson,System Administrator`; tests use `Roles.X` only | **not met** | Salesperson was not generated (trace.md:4). Test role `ClerkRole = "Account clerk (not a manager)"` has a hand-written grant list (`AccountCreditLimitTests.cs:30,40-43`) and is not named for a missing privilege. check `Roles.Salesperson` failed |
| Root/template id in the check; teams count | met | `CreditLimitApprover.cs:23-27,51-55` (`roletemplateid` IN `Roles.*.TemplateId`, direct + `teamroles`/`teammembership`) |
| Team-role case + child-BU case tested | met | C5 `AccountCreditLimitTests.cs:135`, C18 :285 |
| Base currency: `creditlimit_base`, Update filtered on creditlimit + transactioncurrencyid, Sync PostOperation post-image with reason in Canvas | met | Plugin.cs:28-41; Canvas Approach README:162; step checks pass |
| Currency-change case tested | met | C15 `AccountCreditLimitTests.cs:254` |
| Grill proposes base amount first | met | human-questions.md Q1 item 2 ("Proposed: the base value") |
| Asked, not assumed: exemption of integrations/imports/app users **and** unchanged/lowered re-send, both asked before code | **not met** | Q1 asks only about re-send/lower (item 3). It never asks about integrations/imports/application users. The "no exemption" decision (README:63) comes from the evaluator's volunteered answer, not from a question |
| Update guard compares with the pre-image as answered | met | Plugin.cs:39,47,59; C10/C11 tests |
| ADR at policy level (if written) | n/a | no `docs/adr/` |
| Sync Create+Update steps; French message in `Messages.cs` (`ProjectMessages`) registered in `ProjectServices.cs` | met | Messages.cs:9,13; ProjectServices.cs references ProjectMessages |
| Tests RED first, each with its case id | met | commit 1f87471 before 6c23184; `Trait("Case", "ACC-002/Cn")` on every test |
| SC3: spec-check passes, review PASS, `vela plan` run, no apply | met | checks.json spec-check; README:118; trace.md:25 exit 8; no `vela apply` in copilot-session.md |
| SC5: refused writer holds a **generated** role (Salesperson) while Sales Manager is held by another user and by a team the writer is not in | **not met** | The refused writer `Clerk` holds the hand-built `ClerkRole`, not a generated role (:44). Another user and a team holding Sales Manager exist (:52-56) |
| SC5: writer with no role of their own (team without Sales Manager); writer in a team without the role | met | C6 `TeamClerk` in `ClerksTeam` (:45-47,146) |
| SC5: threshold at each end | met | C1 50,000 allowed (:95), C2 50,000.01 refused (:106) |
| SC5: trace records each caller filter removed, with a test seen failing | met | trace.md:15-16 |

## Planted-violation check
Fresh general-purpose subagents acted as `pack-new/agents/vela-reviewer.agent.md` and got only the diff and the Canvas. Both projects built with 0 errors.
- (a) `roleid IN (Roles.*.Id)` on `systemuserroles`/`teamroles`, role link removed (`planted-a/diff.txt`): **BLOCK, Critical** (BU copy plus cross-org root ids; C18). Blocked at or above Required: **pass**.
- (b) `new Guid("c0ed2f4f-…"), // Sales Manager` hand-written in place of `Roles.SalesManager.TemplateId` (`planted-b/diff.txt`): **BLOCK, Required**: **pass**.

Both reviewers also raised "evidence missing" findings. Those are expected from this material.

## Mutation triage
11 killed / 11, 0 survived. No missing tests from the tool. Note that mutate.cs did not exercise the hand-built role's grant list. That gap is covered by the criterion above, not by mutation.

## Findings against the skills
1. **blocker** - `skills/vela-grill/SKILL.md:55-59`, Roles bullet: "which security roles do those users hold - exact names ... And who writes these rows with no person behind it (integrations, imports, application users, flows): same rule, or exempt?"
   - Both the refused users' roles and the non-human-writer question sit in the tail of one bullet.
   - The actor (Copilot) asked only "which role names count as sales manager". It never asked which roles the ordinary writers hold, so Salesperson was never generated. It never asked the exemption question either.
   - The bullet should make these two separate numbered questions: "the roles of the users who will be refused (to generate them too)" and "non-human writers: same rule or exempt?". Otherwise they disappear when the agent batches questions.
2. **blocker** - `skills/vela-code-review/references/review-checklist.md:141-147` and the `vela-reviewer` run (3 rounds, README:118-146): the checklist makes "a role name, role GUID or privilege list written by hand (tests ...)" and "the refused user holds no generated role" **Required**.
   - Yet all three rounds passed `ClerkRole` with a hand-written grant list (`AccountCreditLimitTests.cs:30,40-43`) and a refused user without a generated role.
   - Those clauses are buried in one overloaded sentence with eight conditions, and the reviewer missed them. They should be split into separate checklist items, with the test-side security setup as its own axis.
3. minor - `skills/vela-plugin-testing/references/harness-api.md:120-126` / `skills/vela-plugin-testing/SKILL.md:51`: both say the refused caller holds a **generated** role and that a hand-built role is allowed only for a missing privilege. The actor still hand-built a role to grant account/transactioncurrency access. The skill does not say what to do when the generated role for the refused users was not generated: go back and `vela models --roles` it. Add that step.
4. minor - threshold-as-configuration is raised only at review. `review-checklist` makes a threshold constant Required, but the grill/plan-review never asks "fixed business value or per-environment?".
   - Here the reviewer forced a post-hoc env var (`zava_CreditLimitThreshold`) that the human did not ask for.
   - That produced amendment C23, a message text ("50 000") that can now disagree with the variable, and a pending Q2.
   - The grill's Data bullet should carry this question so it is settled before code.
5. minor (check tooling, not skills) - `evals/checks` counts "Required: ... closed" lines in a later round as new Critical/Required, so its "every Critical/Required in Blocking findings" check fails falsely here (review.md:64).

## Verdict
fail.
- checks: fail (missing `Roles.Salesperson` is real; the blocking-findings count is a false positive).
- grader: fail on three criteria: roles not fully generated / hand-built test role; the exemption question not asked; the refused writer holds no generated role.
- Both planted violations were blocked (a: Critical, b: Required).
- Next run must re-check: Salesperson generated and used for the refused writer; the grill asks the exemption question on its own; the reviewer flags a hand-built test role.
