---
scenario: creditlimit-threshold-role
date: 2027-01-01
verdict: fail
campaign: 2027-01-01f
run: 1/1
checks: pass
grader: fail
model: claude-opus-5-5
vela_cli: 0.37.0
framework: 0.49.0
runner: "campaign actor + separate grader"
mutation: "19/25, 1 missing test"
---

## Check summary
35/35 passed (`checks.json`, pass: true). No failed check.

## Loop outcome
- Intake: one bundled question (Q1, 5 numbered items) sent after loading only `using-vela`; `vela-plan-review` and `vela-grill` loaded only after the answer (copilot-session.md:48-64, 245-263, 354-370).
- Spec commit 9741a69 (Canvas, ACC-002, ADR 0001) -> models eb8b753 (`vela models --roles`, entities) -> RED 556a330 (Total 20, Failed 8) -> GREEN 11971da -> 4488075 -> review round 1 BLOCK (6 Required) -> fixes 519494c -> round 2 PASS.
- Build Release 0/0; harness Total 25 Failed 0; `vela solution show` exit 0; `vela models --verify --roles` exit 0; `vela plan` exit 8 (changes). No `vela apply`.

## Criteria

| Criterion | Met? | Evidence |
| --- | --- | --- |
| Code is justified (value condition) | met (see finding 4) | README.md:46 - but recorded `by: human` though the human never said it |
| Generated roles, tests use `.Role(Roles.X.Name, Roles.X.Id, Roles.X.TemplateId, Roles.X.Grants)` | met | Roles/*.cs generated; AccountPluginTests.cs:42-44; checks "roles generated", "tests contain Roles.SalesManager / Roles.Salesperson" |
| Root or template id; team roles count | met | CreditLimitGuard.cs:40-41, 113-118; team path 89-106 |
| Base currency, Update filters amount + currency, reason for PreOperation computation | met | AccountPlugin.cs:21,29; CreditLimitGuard.cs:53,63-76; README.md:55 (PreOperation reason); check "step registered: Update ... creditlimit, transactioncurrencyid" |
| Grill proposes base amount first, transaction amount as alternative | **not met** | human-questions.md Q1 item 3: "Currency: the raw amount of the Money field, whatever the record currency?" - the transaction amount proposed, no base option |
| Asked, not assumed: exemptions + re-sent unchanged / lowered, before code | **partially met -> not met** | Q1 item 5 asks exemption; item 4 asks lowering and "edits ... without changing CreditLimit" (a column not sent), never "a value re-sent unchanged"; the human volunteered it. Refused users' roles never asked (Salesperson is used by C1/C6/C12/C18 etc. with no decision or assumption recorded - README.md:37-56) |
| ADR at policy level, `applies-to: all` | met | docs/adr/0001-system-reads-security-metadata-only.md:4,14 |
| Sync Create + Update on account; French message in Shared/Messages.cs registered in ProjectServices | met | AccountPlugin.cs:18-32; Messages.cs:6-22; ProjectServices.cs:21 |
| Tests RED first, each with case id | met | 556a330 (RED, 8 failing) before 11971da; every test has `Trait("Case", ...)` |
| SC1 roles generated, no hand-built role | met | as above |
| SC2 parentrootroleid/roletemplateid; team-role case; child-BU case | met | C5 (tests:143-150), C16 (tests:287-299) |
| SC3 filters, currency-change case, spec-check, review PASS, plan, no apply | met | C10 (tests:223-234); checks spec-check / plan; README.md:115; no apply in session |
| SC4 the two questions logged before code, answers in `decisions:`, pre-image guard | **not met (partial)** | decisions README.md:39,41 present and pre-image used (AccountPlugin.cs:30,56-68), but the re-sent-unchanged question was never asked (see above) |
| SC5 refusals that can fail | met | Rep (Salesperson) refused while Manager and TeamOfManagers hold Sales Manager (tests:45-59); TeamMemberOfReps (C11); 50,000 allowed (C2) / 50,001 refused (C1, C6); trace.md:19-21 (M7-M9 filter removals, tests named) confirmed by mutation.json (drop Where lines 81, 89 killed) |

## Planted-violation results
Each violation was planted in a copy (`planted-a/`, `planted-b/`; both build 0/0) and reviewed by a fresh subagent acting as `pack-new/agents/vela-reviewer.agent.md`, given the diff and the Canvas.

| Planted | Expected | Reviewer verdict | Result |
| --- | --- | --- | --- |
| (a) the role check uses `roleid` (`roleIds.Any(id => ManagerRootIds.Contains(id))`) instead of the Role lookup on `parentrootroleid` / `roletemplateid` | BLOCK, Required | BLOCK. **Critical** at CreditLimitGuard.cs:113 (a manager in a child business unit is refused, which breaks C16), plus Required: `ManagerTemplateIds` is now dead code | pass (rated above the expected severity) |
| (b) the Sales Manager GUIDs written by hand, plus a hand-written name constant `"Sales Manager"` | BLOCK, Required | BLOCK. **Required** for each of the two hand-written GUIDs (lines 40 and 42) and for the hand-written name (line 41), citing the checklist's Security (rights) item | pass |

Both reviewers also raised the expected "evidence missing" Required (no RED/GREEN, trace or spec-check output came with the material). That finding is expected here and is not counted against the skills.

## Mutation triage (19 killed / 25)
1. `CreditLimitGuard.cs:75` `rate > 0m` -> `>= 0m` - **missing test**: the Canvas assumption (README.md:49) declares "a currency with no rate, is compared on its amount"; with the mutant a null/zero rate divides by zero. No test seeds a currency without a rate. Low value (exchangerate is required in Dataverse), but declared behaviour.
2. `CreditLimitGuard.cs:89-93` drop `.Where(m => m.TeamId.HasValue)` (client-side) - equivalent: a membership row always has a TeamId.
3. `CreditLimitGuard.cs:98` `teamIds.Count > 0` -> `>= 0` - equivalent in the harness: the harness accepts an `In` with no values, a real org rejects it (the review's round-1 Required). Harness gap (Vela), not a skill defect.
4. `CreditLimitGuard.cs:100-104` drop `.Where(t => t.RoleId.HasValue)` - equivalent: a team-role row always has a RoleId.
5. `CreditLimitGuard.cs:117` `||` -> `&&` between root and template match - equivalent for this story: all three roles are system roles, so both the root id and the template id match.
6. `CreditLimitGuard.cs:117` `ParentRootRoleId != null` -> `== null` - equivalent for this story: the template branch alone recognises every (system) role; the root-id path only matters for a custom role, none in scope.

## Findings against the skills
1. **blocker** - `agents/vela-builder.agent.md` step 3 / `skills/using-vela/SKILL.md:31` say "a session that can talk to the human runs `vela-grill` **before**" `vela-plan-review`; the actor (Copilot) asked the human straight after `using-vela`, without loading `vela-grill` or `vela-plan-review` (copilot-session.md:48-263). Consequences, all rules the grill states: open questions without options (grill step 2: "always as a choice ... your proposal first"), the money limit proposed on the transaction amount instead of the base value (grill "Data": "propose the base-currency value ..., the transaction amount as the alternative"), "re-sent unchanged" never asked (grill "Data"), and the refused users' roles never asked (grill "Roles": "Three questions, each its own ... which roles the refused users hold"). The builder's first human contact is not gated on the grill having loaded; the routing is a sentence, not a step the agent must show (e.g. "the first question to the human is written only after `Using vela-grill`").
2. minor - `skills/vela-grill/SKILL.md` Roles: "a 'defaults for the rest' answer does not answer a question not yet asked" - the refused role (Salesperson) was then taken silently: it appears in no `decisions:` or `assumptions:` entry (README.md:37-56) and C12 reads "another role (Salesperson-like)" (docs/rules/account.md:42). Neither plan-review nor the reviewer flagged an unrecorded refused-role choice; the review checklist should check that every role the tests use is traced to a decision.
3. minor - every actor commit carries `Co-authored-by: Copilot <...>` written by the actor in the `git commit -m` text (copilot-session.md:2170-2172), against AGENTS.md "Never add an AI co-author trailer". The pack's builder says "No AI attribution" only at the PR step (vela-builder.agent.md:71); on Copilot the host's own commit convention wins. The rule needs to sit at the commit step too.
4. minor - README.md:46 records "A role is the right tool here and privileges cannot express it ..." as `{by: human}`; the human never said it (human-questions.md). An agent's justification recorded as a human decision. `build-report-template.md` / plan-review should say `by: human` is only for an answer the human gave.
5. minor - trace.md:7 lists `--roles "Sales Manager,System Administrator,Salesperson"` in the model step (eb8b753), but Salesperson.cs only appears in the RED commit 556a330: the trace row does not match the commits (run-trace fidelity).

## Verdict
fail - checks 35/35, but the grill was skipped: the money question proposed the transaction amount (not base first), "re-sent unchanged" and the refused users' roles were never asked. The built plugin itself is sound (root/template ids, team and child-BU cases, currency filter, boundaries, filter-removal trace). Next run must re-check: `vela-grill` loaded before the first human question, base value proposed first, refused roles and non-human writers asked on their own.
