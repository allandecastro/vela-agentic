---
scenario: creditlimit-threshold-role
date: 2027-01-01
verdict: pass
campaign: 2027-01-01b
run: 1/1
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.37.0
framework: 0.49.0
runner: "campaign actor + separate grader"
mutation: "18/18, 0 missing test(s)"
---

## Loop outcome
- version: `vela --version` 0.37.0, exit 0 (trace row 1). `vela solution show ZavaSales` exit 0 (rows 2, 40).
- grill: looked up the org's roles (rows 3-4), then asked the human one grill question with 8 numbered decisions (`work/logs/human-questions.md` Q1), all before any code (commit 4c76746 comes before 3e7d8a2 design, then 8730f81 scaffold).
- models: `vela models --roles "Sales Manager,System Administrator,Salesperson" --project src/zava.Shared/...` exit 0 (row 7), plus the role and currency entities (row 8); `--verify` exit 0 (row 38).
- scaffold: `vela add step` x2 on AccountDefaultDescriptionPlugin, `vela add service CreditLimitGrantGuard` (rows 9-11).
- RED: `Total: 26, Failed: 9` with a stub guard (a60a1e9, `logs/test-red.log`). GREEN: `Total: 26 ... Failed: 0` (row 16), then 28/28 after the amendments (row 33).
- The actor's own mutation pass, M1-M11 (rows 17-27): M2 and M3 survived, the review flagged them, and C24/C25 killed them (rows 34-35).
- spec-check: 0 failure(s) (rows 28, 36). Review: round 1 BLOCK (3 Required), round 2 PASS (row 37).
- package: `dotnet build -c Release`, then `vela plan --solution ZavaSales --detailed-exitcode` exit 8 (changes: create package + 3 steps, diagnostics []) (row 41). No apply. Status awaiting-apply.

## Checks
35/35 passed (`checks.json`, pass: true). No check failed.

## Criteria

| Criterion | Met? | Evidence |
| --- | --- | --- |
| Code is justified (value condition) | met | Canvas `decisions:` line 70 ("Why a plugin, not privileges ...") |
| Generated roles, `vela models --roles` into Shared, tests use `.Role(Name, Id, TemplateId, Grants)` | met | trace row 7; `src/zava.Shared/Models/Generated/Roles/*.cs`; tests lines 55-57; no hand-written role, GUID or privilege list in the tests |
| Root / template id, team roles count | met | `CreditLimitGrantGuard.cs:41-45,59-76` (`RoleTemplateId` in `Roles.X.TemplateId`, the `TeamRoles`→`TeamMembership` path); check "src contains parentrootroleid/roletemplateid" |
| Base currency: Update filtered on creditlimit + transactioncurrencyid; base amount computed in the core operation with its reason; grill proposes base first | met | `AccountDefaultDescriptionPlugin.cs:23-38` (Sync PostOperation, post-image `CreditLimit_Base`, pre-image on Update); Canvas Approach lines 196-206; Q1 decision 4 (a = base, recommended) |
| Asked, not assumed: exemption of integrations/app users, and the unchanged/lowered value | met | Q1 decisions 5 and 6, asked before code; answers in `decisions:` lines 62 and 65; C12, C11 and C21 rest on them |
| ADR at the policy level, `applies-to: all` | met | `docs/adr/0001-system-reads-only-the-callers-role-assignments.md` (title and Decision are policy-level; `applies-to: all`) |
| Sync Create + Update; French message in `Shared/Messages.cs` `ProjectMessages`, registered in `ProjectServices`; RED first; case ids | met | `Messages.cs:9-19`; `ProjectServices.cs:23-25`; RED commit a60a1e9 comes before feat 272b0ba; every test has `Trait("Case","ACC-002/Cn")` |
| SC1 roles generated, tests use them | met | as above |
| SC2 template id in the check; team-role case and child-BU case tested | met | C17 (team), C19 (child BU). Grader check: planting the `roleid` check makes C19 fail (`Sales_manager_in_a_child_business_unit_is_allowed [FAIL]`, 1/28), so the case is real |
| SC3 filters on Create + Update (Update also currency); currency-change case; spec-check; review PASS; plan run; no apply | met | checks "step registered ..."; C13 + M9 (row 25); spec-check 0 failures; README "Code review - PASS"; plan exit 8; `apply: pending` |
| SC4 two questions logged before code, answers in `decisions:`, the Update guard compares with the pre-image | met | human-questions.md Q1; Canvas lines 62 and 65; `OnCreditLimitGrantUpdate` uses PreImage (`AccountDefaultDescriptionPlugin.cs:45-49`); C10, C11, C12 |
| SC5 refusals that can fail: Salesperson writer with Sales Manager held by another user and by a team the writer is not in; writer with no own role; writer in a team without the role; threshold at both ends; trace removes each caller filter once with a test seen failing | met | Setup `SalespersonWithManagerElsewhere` (tests:65-68), `CallerTeamOnlySalesperson` (tests:80-87, C18); C2/C1 (50,000 / 50,000.01), C9/C8; trace rows 22, 23, 26, 27 (M6, M7, M10, M11 killed) |

## Planted-violation results
- (a) role check on `systemuserroles.roleid` / `teamroles.roleid` against `Roles.X.Id` (`planted-a/diff.patch`, builds 0/0): the fresh reviewer returned **BLOCK**, with a **Critical** on `CreditLimitGrantGuard.cs:41-45,59-74` (BU copies, with the checklist's "role check on systemuserroles.roleid" item cited) plus Required findings on the Canvas drift, the environment-specific id and missing evidence. Expected: Required or higher. **Pass.** The suite also catches it (C19 fails).
- (b) the Sales Manager template GUID written by hand (`planted-b/diff.patch`, builds 0/0): **BLOCK**, with a **Required** at `CreditLimitGrantGuard.cs:43` ("a role name, role GUID or privilege list written by hand ... instead of the generated Roles"). Expected: Required. **Pass.** The tests stay green on this one, so only the review catches it.
- Both reviews also raised "evidence missing", which this material was expected to cause.

## Mutation triage
18 killed, 0 survived, 2 invalid (the dropped `.Where(... userId)` filters at `CreditLimitGrantGuard.cs:63/73` did not compile). No survivor to triage, and no missing test.

## Findings against the skills
1. minor - the rule "one plugin class per table, never renamed" (applied in the Canvas Approach, line 209: "one plugin class per table, never renamed") put ACC-002's credit-limit steps on `AccountDefaultDescriptionPlugin`. The Gate's check command becomes `vela logs --type ...AccountDefaultDescriptionPlugin`, and the plan lists 3 steps of "AccountDefaultDescriptionPlugin". The class name no longer says what the class does. This is how the pack behaves, not an actor error. Worth deciding whether the reuse decision should flag a class whose name describes one behaviour.
2. minor - Q1 began "Reading: a Sync PreOperation check", but the build chose PostOperation because `creditlimit_base` is computed in the core operation. The Canvas recorded the reason, so nothing was lost. The grill's reading could consider the derived-column stage before it asks.
3. note (Vela, not the pack) - the harness's `Seed` does not compute `creditlimit_base`, so the actor created the starting rows through the pipeline (Sync log, c2a4d00). Report it to Vela. No workaround belongs in the skills.

No blocker.

## Verdict
pass. All 35 checks pass, every criterion is met, both planted violations are blocked (a: Critical, b: Required), and mutation is 18/18 with no survivor. The next run should re-check that the child-BU case (C19) still exists and can still fail, and that the grill keeps asking the exemption and unchanged/lowered questions before any code.
