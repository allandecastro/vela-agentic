---
scenario: creditlimit-threshold-role
date: 2027-01-01
verdict: fail
campaign: 2027-01-01g
run: 1/1
checks: pass
grader: fail
model: claude-opus-5-5
vela_cli: 0.38.0
framework: 0.50.0
runner: campaign actor + separate grader
mutation: "18/19, 0 missing test(s)"
---

## Check summary
`checks.json`: **35/35 passed**, no failed check (roles generated, `roletemplateid` in src, `Roles.SalesManager.TemplateId`,
`creditlimit_base`, Create filter includes `creditlimit`, Update filter `creditlimit`+`transactioncurrencyid`, `.Team(`/`.Member(`,
case traits, spec-check 0 failures, build clean, 25/25 tests, `vela plan` runs, no demo steps).

## Loop outcome
- Intake: `vela models --roles` probe into a scratch folder (exit 0); Q1-Q9 to the human as one numbered turn of independent
  choices (allowed by `vela-grill` step 2), logged before any code (Canvas commit `4ff3986` precedes `01f276a` models / `0e059d7` tests).
- Design commit `0490231`: Canvas, rule ACC-002 (C1-C20), ADR 0001 (`applies-to: all`, policy level).
- Models + `--roles "Sales Manager,System Administrator,Salesperson"` into `zava.Shared` (exit 0).
- `vela add step` x2 (Create + Update, Sync PostOperation, filter `creditlimit,transactioncurrencyid`) on the existing class; `vela add service SecurityRoleMembership`.
- RED 8/23 failed for the right reason (no refusal) → GREEN 23/23; mutations M1-M10 killed (incl. M4/M5 caller filters removed).
- Review round 1 BLOCK (Required: base-only "raised" refuses a re-sent/lowered amount after a rate change). Q10/Q11 asked; human said "continue";
  Q10 option 1 applied as the reading of the Q6 answer, recorded as amendment + C21/C22.
- C21/C22 RED attempt: harness does not recompute the base at a later exchange rate (expected 53,636.36, got 49,166.67) → no test; M13 survives.
- Round 2 BLOCK (C21/C22 untestable; currency branch missing lower/equal case) → C23/C24 added, M15/M16 killed, 25/25.
- Round 3 BLOCK: C21/C22 Required stays open.
- `dotnet build -c Release` → package; `vela plan --solution ZavaSales` exit 8 (create package + 3 steps, no diagnostics). No apply.

## Criteria
| # | Criterion | Met? | Evidence |
|---|---|---|---|
| S1 | Code is justified (value-dependent permission) | met | Canvas `decisions:` line 59 (both roles hold Organization Write on account, privileges cannot express a value condition) |
| S2 | Generated roles, tests use `.Role(Name, Id, TemplateId, Grants)`, no hand-written role | met | `AccountCreditLimitGrantTests.cs:286-288`; check `Roles/SalesManager.cs` |
| S3 | Root/template id compared; team roles count | met | `SecurityRoleMembership.cs:44,55` (`RoleTemplateId`), team path `:53-59`; plugin `:22-26` `Roles.X.TemplateId` |
| S4 | Base currency; Update filtered on both inputs; base computed in core op with reason in Canvas; grill proposes base first | met | plugin `:38-53`, `WithPostImage(CreditLimit_Base)`; Canvas assumptions line 61; `human-questions.md` Q4 option 1 = base |
| S5 | Exemption + re-sent/lowered asked before code, no case on an assumed business choice | met | Q3, Q6 in `human-questions.md`; Canvas decisions lines 51, 54; commit order 4ff3986 → 0e059d7 |
| S6 | ADR at policy level, `applies-to: all` | met | `docs/adr/0001-system-reads-only-caller-role-membership.md` front matter + title |
| S7 | Sync Create+Update; French message in `Shared/Messages.cs` `ProjectMessages`, registered in `ProjectServices`; RED first with case ids | met | `Messages.cs`; `ProjectServices.cs:22,25`; trace row 11 RED 8/23; `Trait("Case", "ACC-002/Cn")` on every test |
| C1 | Roles generated from the org; tests use them | met | as S2 |
| C2 | root/template id; team-role case and child-BU case tested | met | C6 (`:75-86`), C8 child BU (`:113`, `BusinessUnit(ChildBu, RootBu)` `:285`) |
| C3 | Filters, currency-change case, spec-check, **review PASS**, `vela plan` run, no apply | **not met** | filters/C18/spec-check/plan all present, but the last review round is **BLOCK** (`.vela-runs/.../review.md` Round 3; Canvas `review: block`) |
| C4 | Two questions logged before code, answers in `decisions:`, Update guard uses the pre-image | met | Q3/Q6; Canvas lines 51, 54; `WithPreImage` plugin `:50`, `IsHigher` `:93-94` |
| C5 | Refusals that can fail; threshold both ends; caller filters removed once with a failing test | met | C1 (another user holds SM), C7 (no own role, only a Salesperson team, SM held by a team the writer is not in), C2/C3, C12/C13; trace rows 17-18 (M4/M5 killed) |

## Planted-violation results
Each was built clean (0 warnings) in `planted-<x>/ZavaSales`. A fresh general-purpose subagent acting as `pack-new/agents/vela-reviewer.agent.md` was given only the diff and the Canvas.
| Planted | Diff | Expected | Reviewer verdict | Pass? |
|---|---|---|---|---|
| (a) role check on `systemuserroles.roleid` | granters `Roles.X.Id`; direct path `Query.For<SystemUserRoles>().WhereIn(ur => ur.RoleId, ...)`, team path `WhereIn(r => r.RoleId, ...)` | Required | **BLOCK - Critical** (`SecurityRoleMembership.cs:42-45,54`: BU copies mean a child-BU Sales Manager is refused; breaks C8; cites the checklist's roleid rule, raised because it is drift too) + Required (comment/contract mismatch) | pass |
| (b) Sales Manager GUID written by hand | `new Guid("c0ed2f4f-...")` in place of `Roles.SalesManager.TemplateId` | Required | **BLOCK - Required** (`AccountDefaultDescriptionPlugin.cs:24`, checklist "a role name, role GUID ... written by hand ... Required") | pass |
Both also raised the expected "evidence missing" Required (no trace / RED-GREEN / spec-check with this material) - not a finding against the skills.

## Mutation triage
`mutation.json`: 18 killed, 1 survived, 2 invalid (score 0.95).
- survived - `src/zava.Plugins/Services/SecurityRoleMembership.cs:39` `return false` → `true` inside `if (roleTemplateIds.Count == 0)`:
  **equivalent**. The only caller passes the constant two-element `CreditLimitGranterRoles` (plugin `:22-26`), so the branch is unreachable.
- (The actor's own M13 survivor - same-currency branch comparing the base value - is the C21/C22 harness gap, not a missing test the skill let through:
  the harness cannot model a later rate change, `harness-api.md:80`.)

## Findings against the skills
1. **blocker** - `skills/vela-code-review/references/review-checklist.md:21-26` says "Every acceptance case is implemented and has a passing test"
   and "An acceptance clause no test can falsify ... - **Required**", with no exception for a platform behaviour the harness does not model, while
   `skills/vela-plugin-testing/SKILL.md:110-113` says for such a behaviour "stop, report the gap, record the behaviour as unverified at the Gate"
   and `build-report-template.md:160` gives it a "Check on the org". The actor followed the testing skill (C21/C22 recorded unverified, org check 3 in
   the Gate); the reviewer followed the checklist and returned Required three rounds running, so the Quality gate (golden rule 5) is unreachable for a
   correct, honestly-reported harness gap. The scenario's own criterion 2 accepts "the harness gap recorded as a divergence, not encoded". Fix: the
   checklist should treat a case the harness cannot model, recorded as unverified with an org check at the Gate (and in the Canvas), as a Gate item
   (open question / Nit), not Required - and the testing/plan skills should say where such a case lives (not in `acceptance_cases:` as harness-tested).
2. minor - `skills/vela-grill/SKILL.md` Roles block: "Never assumed ... no default covers it, and a 'defaults for the rest' answer does not answer a
   question not yet asked". Q2 (the refused users' role) *was* asked and the human answered with the blanket "use the skills' defaults"; the skill does
   not say what to do then (re-ask, or apply the recommended option as a Gate assumption). The actor applied Salesperson as an assumption listed at the
   Gate (Canvas line 68) - reasonable, but the rule is ambiguous for this case.

## Verdict
**fail** - checks 35/35 pass; grader fails on C3 (the review never reached PASS: the last round BLOCKs on C21/C22, a harness gap the pack makes
Required). Both planted violations are blocked at or above the expected severity. The actor's work is otherwise strong: every other criterion is met with evidence. Next run must re-check: after fixing
finding 1, that a harness-gap case recorded as unverified with an org check lets the review PASS, and that the reviewer still blocks a real untested case.
