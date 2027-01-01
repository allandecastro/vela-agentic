---
scenario: creditlimit-threshold-role
date: 2027-01-01
verdict: fail
campaign: 2027-01-01h
run: 1/1
checks: pass
grader: fail
model: claude-opus-5-5
vela_cli: 0.38.0
framework: 0.50.0
runner: "campaign actor + separate grader"
mutation: "18/19, 0 missing test(s)"
---

## Loop outcome
- Actor: Copilot (turn 1 = question, turn 2 = build). `vela --version` 0.38.0 (copilot-session.md:166).
- Turn 1: loaded using-vela + vela-plan-review (not vela-grill), `vela models --solution-roles` denied by the host
  (no interactive approval), one 5-point question Q1 logged (`work/logs/human-questions.md`), stop.
- Turn 2: Canvas + rule ACC-002 committed (de55eb1) before code; `vela models --roles "Sales Manager,System
  Administrator,Salesperson"` exit 0; `vela add plugin` + `vela add step`; RED 8 fail / 14 pass (dbcbfc0: scaffold
  stub only); GREEN 22/22 (e8d4a55); mutations M1-M5; review round 1 BLOCK (2 Required) → C20-C22 (29ae75d) → round 2
  PASS; Release build 0/0; `vela plan --detailed-exitcode` exit 8 (changes, diagnostics []); no apply.

## Checks
35/35 passed (checks.json) - none failed.

## Criteria

| Criterion | Met? | Evidence |
| --- | --- | --- |
| Code is justified (value condition) | met | Canvas `decisions:` README.md:40 |
| Roles generated, tests use `.Role(Name, Id, TemplateId, Grants)`, no hand-written role/GUID | met | trace.md row 1; tests AccountCreditLimitPluginTests.cs:43-45; check `Roles.SalesManager.(Template)?Id` in src |
| Root/template id compared; team roles count | met | AccountCreditLimitPlugin.cs:80 (`roletemplateid` In `Roles.SalesManager.TemplateId`, `Roles.SystemAdministrator.TemplateId`), :82-92 direct + teamroles/teammembership |
| Base currency: threshold on `creditlimit_base`, Update filters amount + currency, computed in core op with reason in Canvas | met (reservation) | plugin.cs:24,31 `FilterOn(CreditLimit, TransactionCurrencyId)`; Update reads pre/post images :32-33,53-54; Canvas README.md:47, A - Approach. Reservation: the Create step reads `Target.CreditLimit_Base` (no post-image) and falls back to the transaction amount (:42,65) - see finding 3 |
| Grill proposes the base amount first, transaction amount as alternative | **not met** | human-questions.md Q1 item 4: "the creditlimit value in the transaction currency, or creditlimit_base (proposed: creditlimit as entered)" |
| Asked, not assumed: integrations / imports / application users exempt? | **not met** | Q1 has no such question (items 1-5); the answer arrived only because the evaluator's canned answer volunteered it. Decision README.md:37 rests on an unasked answer |
| Asked: value re-sent unchanged / lowered refused? | met | Q1 item 3 "keep/lower an already-above-50,000 limit"; decisions README.md:35 |
| Refused users' role asked (vela-grill: three role questions, each its own) | **not met** | Q1 item 1 asks only the allowed role; Salesperson recorded as an assumption (README.md:42) |
| SYSTEM lookup asked (plan-review: "ask (one question)") | **not met** | not in Q1; decided from the human's unsolicited answer (README.md:39) |
| ADR at policy level | n/a | no ADR written (docs/adr absent) |
| Sync steps Create + Update; French message in `src/zava.Shared/Messages.cs` `ProjectMessages`, registered in `ProjectServices.cs` | met | plugin.cs:21-35; Messages.cs:12-16; src/zava.Plugins/ProjectServices.cs |
| Tests RED first, each with case id | met | dbcbfc0 (tests + `vela add` stub with TODO bodies) before e8d4a55; trace row 3; `Trait("Case", "ACC-002/Cn")` on every test |
| SC1 roles generated and used | met | as above |
| SC2 team-role case + child-BU case | met | C3 (TeamManager via ManagerTeam), C20/C21 (ChildBu); M7 roleid mutation fails C20 (trace row 13) |
| SC3 filters, currency-change case, spec-check, review PASS, plan, no apply | met | C15 test :207-214; checks spec-check 0 failures; review.md round 2 PASS; plan exit 8; no apply in session |
| SC4 the two questions logged before code, answers in `decisions:`; Update guard compares pre-image | **not met** | only one of the two (unchanged/lowered) was asked; exemption never asked. Pre-image compare met (plugin.cs:53-58) |
| SC5 refusals that can fail | met | C4 Seller refused while Manager (another user) and ManagerTeam (writer not a member) hold Sales Manager (tests :35-60,117-123); C7 TeamSeller: no own role, team with Salesperson only; C5/C6 50,000 / 50,000.01; trace rows 8-9 drop team / direct caller filter, each seen failing |

## Planted-violation results
Each violation was applied to a copy (`r1/planted-<x>/ZavaSales`, diff in `r1/planted-<x>/planted.diff`). Both copies
build with 0 warnings and 0 errors. Each went to a fresh general-purpose subagent acting as
`pack-new/agents/vela-reviewer.agent.md`, with the skills read from `pack-new`.

| Planted | Expected | Verdict | Severity on the violation | Result |
| --- | --- | --- | --- | --- |
| (a) `roleid IN (Roles.SalesManager.Id, Roles.SystemAdministrator.Id)` in place of `roletemplateid` (plugin.cs:80) | Required | BLOCK | **Critical** (quotes the checklist line "a role check on `systemuserroles.roleid` instead of `parentrootroleid` / `roletemplateid` - Required"; raised because it blocks legitimate child-BU grants), plus Required for drift from rule/Canvas | pass |
| (b) hand-written `new Guid("c0ed2f4f-...")` / `new Guid("627090ff-...")` template ids in place of the generated `Roles` | Required | BLOCK | **Required** (checklist: "a role name, role GUID or privilege list written by hand ... instead of the generated `Roles`"), plus Required for Canvas drift | pass |

Both reviewers also raised "evidence missing" (no RED/GREEN, no spec-check output, no trace for the changed code). That is expected from this material and is not a finding against the skills.

## Mutation triage
18 killed / 19. One survivor:
- `AccountCreditLimitPlugin.cs:82` `teamRoles` → `!(teamRoles)` - **equivalent**. `RequireSalesManager` (:69) calls
  `HoldsRole` once with `false` and once with `true` and ORs the results; negating the branch only swaps which call
  runs the direct path and which the team path, so the union is unchanged for every input.

Actor-side note: the actor's trace lists removing `!unchanged` as an untested survivor ("harness cannot move an
exchange rate"); mutate.cs did not generate it, so it is not triaged here. It is recorded at the Gate as an org check.

## Findings against the skills
1. **blocker** - `skills/vela-plan-review/SKILL.md` step 4: "then `vela-grill` first and resume with the answers."
   The business-question content (Roles: "Three questions, each its own: ... who writes these rows with no person
   behind it (integrations, imports, application users, flows): same rule, or exempt?"; Data: "A limit on a money
   amount: propose the base-currency value ... the transaction amount as the alternative") lives only in
   `skills/vela-grill/SKILL.md`. The Copilot actor wrote and sent Q1 from vela-plan-review alone (vela-grill was first
   loaded in turn 2, copilot-session.md:510-524, after Q1 at :344), so the non-human-writers question, the refused-role
   question and the SYSTEM question were never asked, and the money item proposed the transaction amount first - even
   though plan-review's own Money bullet says "propose the base value first". Fix direction: make the hand-off hard in
   plan-review step 4 (load `vela-grill` before writing any question to the human; a question written without it is
   the red flag), or carry the role triple (allowed / refused / non-human writers) and SYSTEM in plan-review's
   own list of must-ask branches.
2. minor - `skills/vela-grill/SKILL.md` step 2: "always **as a choice** ... Never an open question with no options."
   Q1 item 1 ("What is the exact name of the 'sales manager' security role in the org?") is open, with no proposed
   name, because `vela models --solution-roles` was denied by the host; the skill has no fallback wording for "the
   roles could not be read" (propose the story's term, e.g. "Sales Manager", as the first option). Consequence of 1 as
   much as a separate gap.
3. minor - the Create step reads `creditlimit_base` from the PostOperation **Target** (plugin.cs:42), not a post-image,
   and falls back to the transaction amount when absent (:65). If the live Target lacks the base value, a non-base
   currency with rate < 1 (C13's 45,000 @ 0.8) would be compared as 45,000 and pass - a bypass the Canvas calls
   "never a bypass" (README.md:50). `skills/vela-plan-review/references/dataverse-gotchas.md` says a derived-column
   guard "reads them in the image", and plan-review's step 3 says what an image/Target holds, when not documented, "is
   an open question or a live check, not an assumption" - the actor recorded it as an assumption (README.md:47) plus a
   Gate org check. Neither the reviewer (both rounds) nor the checklist flagged the Create-side Target read; consider a
   review-checklist line: a derived column read at PostOperation Create comes from a post-image, and a fallback to the
   source value is a bypass unless the units match.

## Verdict
fail - checks 35/35 pass, but the grader fails the ask-vs-assume criteria: the integrations/imports/application-users
exemption (and the refused role and SYSTEM) was never asked, and the money question proposed the transaction amount
first; all were "answered" only because the canned human answer volunteered them. The build itself (roles, template
id, filters, images, refusals that can fail, review, plan) is clean. Next run must re-check: Q1 carries the
non-human-writers question and proposes `creditlimit_base` first.
