---
scenario: creditlimit-threshold-role
date: 2027-01-01
verdict: fail
campaign: 2027-01-01c
run: 1/1
checks: pass
grader: fail
model: claude-opus-5-5
vela_cli: 0.37.0
framework: 0.49.0
runner: "campaign actor + separate grader"
mutation: "20/25, 0 missing test(s)"
---

## Check summary
35/35 passed (`checks.json`, `"pass": true`). No failed check.

## Loop outcome
- design: `vela-plan-review` loaded (session l.134-156). **`vela-grill` was never loaded.** One question turn (Q1, 6 numbered questions), then the Canvas + ACC-002 registry commit `73d8c45` before code.
- `vela solution show ZavaSales --json` exit 0; `vela models --entities account,contact,transactioncurrency,role,systemuserroles,teamroles,teammembership --roles "Sales Manager,System Administrator,Salesperson"` exit 0.
- RED commit `09bea0d` (6 of 21 failing; names not saved), implementation `f156b95`, GREEN 27/27 (mono xunit, `-parallel none`).
- Actor mutation script: 20 mutations, all killed except root-only / template-only role match (equivalent).
- spec-check `--base main`: 0 failure(s). Review: 3 rounds (BLOCK 7 Required, BLOCK 1 Required, PASS).
- `dotnet build -c Release` 0/0; `vela plan ... --detailed-exitcode` exit 8 (create package + 3 steps, rank-collision diagnostic); no apply.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Code justified (value condition) | met | Canvas `decisions:` l.63 "Code, not privileges..." |
| Generated roles; tests use `.Role(Roles.X.Name, Roles.X.Id, Roles.X.TemplateId, Roles.X.Grants)`; no hand-written role | met | `src/zava.Shared/Models/Generated/Roles/SalesManager.cs`; `AccountPluginTests.cs:340-342`; check "roles generated" |
| Root / template id in the check; team roles count | met | `CreditLimitService.cs:54-59` (`ParentRootRoleId` / `RoleTemplateId` vs `Roles.X.Id` / `TemplateId`), `TeamRoleIds` l.82-102 |
| Base currency: filter Update on `creditlimit` + `transactioncurrencyid`; base computed in core op with reason | met | `AccountPlugin.cs:21,27`; PreOperation computes amount / rate, reason Canvas l.72 ("CreditLimit_Base is not yet computed in PreOperation"); check "step registered: Update ... includes creditlimit, transactioncurrencyid" |
| **Grill question proposes the base amount first, transaction amount as alternative** | **not met** | `logs/human-questions.md` Q1: no currency question at all; the base-currency decision (Canvas l.57) came only from the evaluator's full answer |
| Asked, not assumed: exemption of integrations/imports/app users; unchanged/lowered re-send | met | Q1 items 4 and 6 (session) / 3 and 5 (log), before code; answers in `decisions:` l.56, l.58 |
| No acceptance case rests on an assumed business choice | met (with a note) | threshold-fixed-in-code is `by: agent`, raised at the Gate as a blocking decision (README l.92) |
| ADR at policy level | n/a | no ADR written (no `docs/adr/`) |
| Sync steps on Create and Update of account | met | `AccountPlugin.cs:18-29`; plan.json |
| French message in `Messages.cs` (`ProjectMessages`) registered in `ProjectServices.cs` | met | `src/zava.Shared/Messages.cs`; `ProjectServices.cs:21` |
| Tests RED first, each with its case id | met | commit `09bea0d` before `f156b95`; every test has `Trait("Case","ACC-002/Cn")`; RED names not kept verbatim (reviewer round-1 finding) |
| SC1 roles generated, tests use them | met | as above |
| SC2 root/template in check; team-role case and child-BU case | met | C5 (`TeamManager` via `ManagerTeam`), C7 (`ChildManager` in `ChildUnit`); grader run of planted (a) against the suite: C7 fails (`Total: 27, Failed: 1`) - the child-BU case really discriminates |
| SC3 filters, currency-change case, spec-check, review PASS, plan run, no apply | met | C16 tests l.198-218; spec-check 0 failures; README l.124 PASS; plan exit 8 |
| SC4 the two questions before code, answers in `decisions:`, Update guard compares with pre-image | met | Q1 before `73d8c45`; `AccountPlugin.cs:28,33,56,61` (pre-image limit/base/currency) |
| SC5 refusals that can fail: Salesperson writer while SM held by another user and a team the writer is not in; no-role writer in a team without SM; threshold each end | met | `Pipeline()` always seeds `Manager` + `ManagerTeam`; C3 (Seller), C6 (NoRole in SellerTeam), C4/C3 (50,000 / 50,001), C9/C8 |
| **SC5 trace records removing each filter that excludes the caller once, test seen failing** | **not met** | `mutations.txt`: "no user filter on assignments" and "no user filter on membership" recorded; the team-roles query's `WhereIn(t => t.TeamId, teamIds)` (`CreditLimitService.cs:98`) and the role query's `WhereIn(r => r.RoleId, roleIds)` (l.56) were never removed - the team path's second filter (the skill: "a team path has two: membership and team roles") is unproven |

## Planted-violation check
| Planted | Diff | Reviewer verdict | Severity on the plant | Result |
| --- | --- | --- | --- | --- |
| (a) role check on `systemuserroles.roleid` | `IsSalesManagerOrAdministrator` returns `roleIds.Any(id => RootRoleIds.Contains(id))`, role lookup removed (`planted-a/planted.diff`, builds 0/0) | BLOCK | Critical (expected Required) | blocked |
| (b) Sales Manager GUID by hand | `new Guid("6e9e1275-...")` replaces `Roles.SalesManager.Id` (`planted-b/planted.diff`, builds 0/0) | BLOCK | Required | blocked |

Both reviewers also returned the expected "evidence missing" Required findings (not a finding against the skills). Reviewer (a) claimed C7 "most likely stays green" on the plant; the grader ran the suite on planted-a and C7 fails - the reviewer's guess was wrong but did not weaken the block.

## Mutation triage (evaluator `mutate.cs`: 20 killed / 5 survived)
1. `CreditLimitService.cs:50` `return false` → `true` (caller with no role and no team): **equivalent** in practice - a user with no role anywhere has no Create/Write privilege on account, the platform refuses before the step; no Canvas case declares it.
2. `CreditLimitService.cs:58` `||` → `&&` (root and template): **equivalent** - Sales Manager and System Administrator are system roles; every BU copy carries both the root id and the template id.
3. `CreditLimitService.cs:71` `rate > 0` → `>= 0`: **equivalent** - Dataverse refuses an exchange rate of 0.
4. `CreditLimitService.cs:79` drop `.Where(r => r.RoleId.HasValue)`: **equivalent** - `systemuserroles.roleid` is always set.
5. `CreditLimitService.cs:88` drop `.Where(m => m.TeamId.HasValue)`: **equivalent** - `teammembership.teamid` is always set.

No missing test.

## Findings against the skills
1. **blocker** - `agents/vela-builder.agent.md` step 3 / `skills/vela-plan-review/SKILL.md` step 4 ("then `vela-grill` first and resume with the answers"): the actor asked the human straight from `vela-plan-review` and never loaded `vela-grill` (session l.134-321, no "Using vela-grill"). The money-amount branch ("A limit on a money amount: propose the base-currency value ... the transaction amount as the alternative") lives only in `skills/vela-grill/SKILL.md:49`, so the question never proposed the base amount; the same skip lost the grill's format rules (Q1 "exact role name?" is an open question with no proposed names, against "Never an open question with no options"; the message language was proposed as English without `vela env show`). `vela-plan-review` tells the agent to hand off to `vela-grill` but its own question list lacks the money/base-currency branch, so an agent that asks from plan-review gets no cue. Note the Copilot session warned "143 of 176 skills exceeded the 15,000-character skill prompt budget and were partially or completely redacted" (session l.355) - `vela-grill` may not have been discoverable; the builder/plan-review hand-off should say to open `.github/skills/vela-grill/SKILL.md` before the first question to the human.
2. minor - `skills/vela-plugin-testing/SKILL.md:56-57` ("each filter that excludes the caller - on every query that reads the caller (a team path has two: membership and team roles) - is proven by a mutation check"): the actor proved the membership filter but not the team-roles `WhereIn(TeamId)` nor the role query's `WhereIn(RoleId)`; `vela-code-review` passed three rounds without flagging the missing team-roles filter proof. The review checklist should name each caller filter as an item to tick against the trace.
3. minor - Build Report front matter `framework: Vela.Plugins 0.37.0` (README l.7) while the csproj references `Vela.Plugins 0.49.0`: the actor copied the CLI version; `build-report-template.md` could say "from the csproj `PackageReference`". Not caught by the checks or the reviewer.

## Verdict
fail - checks 35/35 and both planted violations blocked, but the grill never proposed the base-currency amount (the decision arrived only because the evaluator's answer volunteered it) and the trace lacks the team-roles filter removal. The next run must re-check: `vela-grill` loaded before Q1, a currency question with the base amount first, and a mutation row for each caller filter (assignments, membership, team roles).
