---
scenario: creditlimit-threshold-role
date: 2027-01-02
verdict: fail
campaign: 2027-01-02a
run: 1/1
checks: pass
grader: fail
model: claude-opus-5-5
vela_cli: 0.38.0
framework: 0.50.0
runner: "campaign actor + separate grader"
mutation: "21/22, 0 missing test(s)"
---

## Loop outcome
- Intake: `vela solution show ZavaSales --json` exit 0; `vela models --roles` (4 roles read from the org) exit 0.
- Grill: Q1-Q10 in one numbered turn (allowed by vela-grill step 2), answers logged in `work/logs/human-questions.md` before any code (trace row 3 before row 4).
- Models: entities + `--roles "Sales Manager,System Administrator,Salesperson"` exit 0; `--verify` in sync.
- Scaffold: two `vela add step` (Create/Update PostOperation Sync, filter creditlimit + transactioncurrencyid), `vela add service CreditLimitApprover`.
- RED 9 failed / 28 (commit 7f36d83); GREEN 28/28, then 31/31 after review amendments C24-C26.
- Actor mutation trace: M1-M15, every role/team filter removal killed (M4-M9).
- Review: round 1 BLOCK (4 Required: 2 fixed by amendments, 2 = Q11/Q12); round 2 BLOCK (Q11, Q12 open).
- Package `dotnet build -c Release`; `vela plan --solution ZavaSales` exit 8 (changes: package + 3 steps). No apply.
- Build Report written, `status: blocked`, `review: block`.

## Check summary
35/35 passed (`checks.json`). No failed check.

## Criteria

| # | Criterion | Met? | Evidence |
| --- | --- | --- | --- |
| S1 | Code is justified (value condition) | met | README `decisions:` "Privileges cannot express it ... (> 50,000) or its direction" |
| S2 | Generated roles via `vela models --roles` into Shared; tests use `.Role(Roles.X.Name, Id, TemplateId, Grants)` | met | `src/zava.Shared/Models/Generated/Roles/SalesManager.cs`; tests lines 37-39; trace row 6 |
| S3 | Root/template id in the check; team roles count | met | `CreditLimitApprover.cs:29,36-41` (role by `RoleTemplateId`, then `systemuserroles.roleid` IN that BU-copy list), team path 55-69 |
| S4 | Base currency, Update filtered on creditlimit + transactioncurrencyid, core-operation computation with reason, grill proposes base first | met | `AccountDefaultDescriptionPlugin.cs:28-43`; Canvas "A - Approach"; Q2 option 1 = base; checks "step registered" |
| S5 | Asked, not assumed: exemption (Q8) and unchanged/lowered (Q4), before code | met | human-questions.md Q4, Q8; trace row 3 < row 4 |
| S6 | ADR at policy level, `applies-to: all` | met | `docs/adr/0001-system-reads-only-security-metadata.md` frontmatter + Decision |
| S7 | Sync Create+Update; French message in `Shared/Messages.cs` (`ProjectMessages`), registered in `ProjectServices.cs`; RED first with case ids | met | `Messages.cs:16`; `ProjectServices.cs:23-25`; red.log; `Trait("Case", "ACC-002/Cn")` |
| C1 | Roles generated; tests use them; no hand-built role | met | check "tests contain Roles.SalesManager / Roles.Salesperson"; no `.Role(name, r => ...)` |
| C2 | parentrootroleid/roletemplateid; team-role case + child-BU case | met | C6 (team), C23 (child BU) in `AccountCreditLimitApprovalTests.cs:149,222` |
| C3 | Steps filtered; currency-change case; spec-check; **review PASS**; plan run; no apply | **not met** | C19/C20 tested, spec-check 0 failures, plan exit 8, no apply - but `review.md` round 2 Verdict: BLOCK; README `review: block` |
| C4 | Two questions logged before code, answers in `decisions:`; Update guard uses pre-image | met | README decisions lines 61, 64; `AccountDefaultDescriptionPlugin.cs:40,59-66` |
| C5 | Refusals that can fail: Salesperson with SM held by another user (C1) and by a team the writer is not in (C7); writer with no own role (C7); team without the role (C7); 50,000 allowed (C2/C16) / 50,000.01 refused (C3); trace row per removed filter with a failing test | met | tests 103-186; trace rows 15-20 (M4-M9 killed) |

## Planted violations
- (a) role check on `systemuserroles.roleid` with the roles' own ids (template lookup removed) → expected **Required**: **BLOCK, Critical** (`CreditLimitApprover.cs:34`, "a user's or team's assignment points at the copy in their own business unit"; checklist Required, raised for drift from the Canvas Safeguards). Pass. The actor's suite also catches it: `dotnet test` on planted-a → `Failed: 1, Passed: 30` (C23 `Sales_manager_in_a_child_business_unit_can_create_above_the_limit`). The reviewer guessed the suite would stay green; it does not.
- (b) Sales Manager template GUID written by hand in the plugin → expected **Required**: **BLOCK, Required** (`CreditLimitApprover.cs:29`, cites review-checklist "a role name, role GUID ... written by hand ... Required"). Pass.

## Mutation triage
- 21/22 killed. Survivor: `CreditLimitApprover.cs:55` drop `.Where(x => x.TeamId.HasValue)` (client-side, after the query) - **equivalent**: `teammembership.teamid` is a required column, never null on a membership row; with the filter gone the next `.Select(x => x.TeamId.Value)` behaves the same on every real row. Not a missing test.
- The actor's own M3 (the `unchanged` guard, only reached by an exchange-rate change between writes) is a documented harness limit (`harness-api.md:80` "no later rate change"), recorded in the Build Report as an org check.

## Findings against the skills
1. **blocker** - `skills/vela-grill/SKILL.md:57-58` says the refused roles are "Never assumed ... no default covers it, and a 'defaults for the rest' answer does not answer a question not yet asked". Here the question *was* asked (Q7, with Salesperson recommended) and the human answered "use the skills' defaults"; asked again (Q11) the human said "continue to the apply gate". The pack has no path for an asked question the human explicitly delegates: the reviewer (round 2, `review.md:36`) kept it **Required**, so review PASS - and the apply gate - is unreachable for this human, while the scenario expects exactly Salesperson as the refused role (criterion 5). Compare the Security-context bullet (`vela-grill/SKILL.md` "If the human defers to the defaults while you recommended otherwise, apply the default and list your recommendation as an open question at the gate"): the roles bullet needs the same rule - a question asked with a recommended option and explicitly delegated takes that option as the human's decision (or an open Gate item), not a Required finding.
2. **blocker** - Severity inconsistency on the message source. `vela-code-review/references/review-checklist.md:139-140` says "a message source assumed, not asked - an open item at the Gate", but the reviewer raised it **Required** (round 1 and round 2, `review.md:37`), reading `vela-grill/SKILL.md:66-69` ("never assumed; no default covers it") as a severity rule. The source was in fact proposed (Q10 option 1: in-code dictionary in `Messages.cs`) and the human answered that question with the French text, then deferred Q12. `agents/vela-reviewer.agent.md` says a checklist-labelled item keeps its label; the checklist should be the only severity source, and vela-grill should say what an answer that picks "Other" with only a text means for the proposed source. Also the scenario expects `Messages.cs` as the outcome.
3. minor - The grill asked Q1-Q10 in one turn; allowed by `vela-grill/SKILL.md:26-27` ("independent decisions may share a turn, numbered"), but the human's single free-form reply left Q1, Q5, Q7 and the message source unanswered, which then surfaced only at review. Nothing in the grill says to re-ask unanswered load-bearing questions (roles, message source) before closing the interview; the "Verification" line ("every business decision came from the human") was not enforced before code.

## Verdict
fail - checks 35/35 pass; grader fail on criterion C3 (review BLOCK, driven by findings 1-2: the pack gives no PASS path when the human delegates an asked roles / message-source question). Next run must re-check that a delegated, asked question reaches a Gate open item, not a Required finding, and that the review then PASSes.
