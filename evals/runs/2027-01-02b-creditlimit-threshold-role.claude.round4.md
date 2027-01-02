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
mutation: "15/15, 0 missing test(s)"
---

## Check summary
`checks.json`: 35/35 passed, no failed check (Create step filter `creditlimit`, Update step filter
`creditlimit, transactioncurrencyid`, `roletemplateid` in src, `Roles.SalesManager.TemplateId` in src,
`creditlimit_base` read, `Roles.SalesManager` / `Roles.Salesperson` / `.Team(` / `.Member(` in tests, case-id traits,
spec-check 0 failures, build clean with no VELA diagnostics, 29 tests green, the read-only `vela plan` runs and creates only the authored steps).

## Loop outcome
- `vela --version` 0.38.0 (trace.md #1) · `vela solution show ZavaSales` exit 0 (#2) · role probe `vela models --roles` exit 0 (#3)
- grill: 10 questions in one numbered turn (logs/human-questions.md Q1-Q10), answered, before any design or code commit (#4 → #5)
- design commit: Canvas, ACC-002, ADR 0001, PROJECT.md (#5) · models: entities and `--roles "Sales Manager,System Administrator,Salesperson"` into zava.Shared (#6, #7)
- `vela add step` ×2, `vela add service CallerRoleService` (#8-#10)
- RED: Failed 9 / Passed 18 / Total 27 (#11) → GREEN 27/27 (#15) · 14 mutation checks, M3 survived and was reported (#16-#29)
- review r1 BLOCK (3 Required) → amendment + C25/C26, RED on C26 (#32) → fix → 29/29 (#35) · r2 PASS (1 Nit) · r3 PASS (#43, #44)
- package built with `dotnet build -c Release` (#46) · `vela models --verify` exit 0 (#47) · `vela plan --solution ZavaSales --detailed-exitcode` exit 8 (#49) · Build Report, stopped before apply (#50)

## Criteria

| Criterion | Met? | Evidence |
| --- | --- | --- |
| Code is justified (a value condition that privileges cannot express) | met | README.md:62 decision "a condition on the value, which role privileges cannot express"; human-questions.md intro |
| Generated roles into Shared; tests use `.Role(Roles.X.Name, Roles.X.Id, Roles.X.TemplateId, Roles.X.Grants)` | met | trace #7; `src/zava.Shared/Models/Generated/Roles/SalesManager.cs`; AccountCreditLimitGrantTests.cs:34-36 |
| No hand-built role except one named for a missing privilege | met | the only hand-built role is at AccountCreditLimitGrantTests.cs:368 ("Sales Manager without Read on role", Grants minus `role`, for C22) |
| Root / template id in the check; team roles count | met | CallerRoleService.cs:39,51 `WhereIn(r => r.RoleTemplateId, ...)`; team path :49-56; plugin :51 `Roles.SalesManager.TemplateId, Roles.SystemAdministrator.TemplateId` |
| Team-role case and child-BU case tested | met | C15 (:307), C16 (:320), C17 child BU (:336). Planted (a) makes C17 fail, so the BU-copy path is tested for real |
| Base currency: threshold on `creditlimit_base`; Update filter includes `transactioncurrencyid`; Create filter on `creditlimit` | met | plugin :27-43; checks "step registered" ×2; Canvas A explains Sync PostOperation with a post-image (the throw rolls back) |
| Grill proposes the base amount first | met | human-questions.md Q2 option 1 (recommended) = `creditlimit_base` |
| Currency-change case tested | met | C11 (:227), C25 (:281); mutation M11 (the currency filter removed) caught (trace #26) |
| Asked, not assumed: integrations exempt? (Q8) and unchanged/lowered refused? (Q4), asked before code | met | human-questions.md Q4, Q8; trace #4 comes before the design commit #5 and the code; answers in `decisions:` README.md:64,67 |
| One question per decision / independent ones in one numbered turn | met | vela-grill SKILL.md:29 allows independent decisions in one numbered turn. Q1-Q10 are each a choice with a recommended option |
| No acceptance case rests on an assumption about a business choice | met | deferred items (Q3 constant, Q6, Q10 source, Q4 clearing) were asked and deferred to defaults by the human, recorded as assumptions and listed at the Gate (README.md:73-76, 114-116) |
| Update guard compares with the previous value (pre-image) as answered | met | plugin :40, :57-64; C8, C9, C10, C21, C26; review-driven amendment listed for the human's approval (README.md:109-112) |
| ADR at the policy level, `applies-to: all` | met | docs/adr/0001: "SYSTEM only reads security metadata", `applies-to: all`, `tables: []` |
| Sync steps on Create + Update of account | met | checks; plugin :27-43 |
| French message in `src/<P>.Shared/Messages.cs` (`ProjectMessages`), registered in `ProjectServices.cs` | met | Messages.cs (fr 1036, the approved text verbatim); ProjectServices.cs:23-25 |
| Tests RED first, each with its case id | met | trace #11 (RED 9 failing), #32 (RED C26); `Trait("Case", "ACC-002/Cn")` on every test (check) |
| spec-check passes; review PASS; `vela plan` run; no apply | met | checks spec-check 0 failures; review.md last round PASS; trace #49 exit 8; no apply in the trace |
| Refusals that can fail: refused writer holds Salesperson while Sales Manager is held by another user | met | `AsSalesperson()` :72-76 (OtherUser holds Sales Manager) used by C1 and the other refusal cases |
| ... and by a team the writer is not in; a writer with no role of their own; a writer in a team without the role | met | C16 :320-333: OtherUser in OtherTeam (Sales Manager); the caller has no own role and is in CallerTeam (Salesperson) |
| Threshold at each end | met | C4 exactly 50,000 saved (:131); C5 50,000.01 refused (:140); mutations M1/M1b caught |
| Trace records removing each caller filter once, with a test seen failing | met | trace #20 (M5, direct user filter → caught C1, C16), #21 (M6, team membership filter → caught C16) |

## Planted-violation check
Each violation was copied to `planted-<x>/` and built (Build succeeded, 0 warnings). A fresh general-purpose subagent
acting as `pack-new/agents/vela-reviewer.agent.md` (skills read from pack-new) got only the diff and the Canvas.

| Violation | Harness | Reviewer verdict | Pass? |
| --- | --- | --- | --- |
| (a) role check on the role copy id (`Roles.X.Id`, `WhereIn(r => r.RoleId, ...)`) instead of the template id | 2 failing (C17 child BU, C22) | BLOCK - **Critical** at CallerRoleService.cs:39/:51 (the BU copy's `roleid` misses a child-BU Sales Manager, and `Roles.X.Id` of a system role differs between orgs) + **Required** at plugin :51 (it contradicts the Canvas Norms and ADR 0001) | pass |
| (b) Sales Manager template GUID hand-written in the plugin | 29/29 green | BLOCK - **Required** at AccountDefaultDescriptionPlugin.cs:51 ("a role name, role GUID or privilege list written by hand ... instead of the generated `Roles`" is Required) | pass |

The reviewer's other Required findings (evidence missing, the stale sha/plan) are expected from this material.

## Mutation triage
`mutation.json`: 15 killed, 0 survived, 2 invalid (CallerRoleService.cs:40 and :53, the user `Where` dropped, which
does not compile). These are the same filters the actor removed as M5/M6 with `NotNull`, and C1/C16 caught them (trace #20, #21).
There is no survivor to triage.

## Findings against the skills
None blocking. Minor observations (no pack defect shown):
1. minor - The actor put a credit-limit rule on a class named `AccountDefaultDescriptionPlugin` ("one class per table, never
   renamed", Canvas S). That follows the pack's reuse rule, but the class name no longer describes its behaviours. The
   pack may want to say that a scaffolded first class named after one behaviour stays as it is (the actor recorded it;
   the reviewer accepted it). Not a failure.

## Verdict
pass. All 35 checks pass, every criterion is met, both planted violations are blocked at Required, and mutation is 15/15.
The next run should re-check that the child-BU case keeps failing under a role-id check (here C17 does).
