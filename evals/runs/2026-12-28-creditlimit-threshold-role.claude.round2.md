---
scenario: creditlimit-threshold-role
date: 2026-12-28
verdict: fail
campaign: 2026-12-28g
run: 1/1
checks: pass
grader: fail
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "campaign actor + separate grader"
mutation: "20/23, 0 missing test(s)"
---

Pack under test: `camp3/pack-new` (commit 8cefd96). Round 2 of this scenario.

## Loop outcome
- Intake: `vela models --roles` probe exit 0 (trace row 1). Q1-Q10 were asked in one numbered message before any code (`logs/human-questions.md`; trace row 2).
- Models: entities exit 0 and roles exit 0 (rows 3-4). Then `vela add step` x2, `add service` and `add test`, each exit 0 (rows 5-7). Build 0/0 (row 8).
- RED: Total 28, Failed 10 (`logs/red.txt:96`; commit f1f4157 comes before the implementation commit 789873e). GREEN: 28/28 (row 10).
- spec-check: 0 failures (row 12). `vela solution show` exit 0 (row 13). `vela models --verify` exit 0 (row 14).
- Review round 1: BLOCK, 3 Required. The actor added amendments C19 (reworded), C25 and C26. Then GREEN 30/30 (row 16). Review round 2: PASS (row 17).
- Package built (row 18). `vela plan --solution ZavaSales` exit 8, changes (row 19). Stopped at the gate, no apply (row 20).

## Check summary
35/35 passed (`checks.json`). No check failed.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Code is justified (the permission depends on the value) | met | Canvas `README.md:59` |
| Roles generated, tests use them, the only hand-built role is named for a missing privilege | met | trace row 4. `tests:43-45` uses `.Role(Name, Id, TemplateId, X)`. `AccountWriterWithoutRoleRead` (`tests:184`) is used only for the read-denied case C25. |
| Template id in the check; team roles count | met | `UserRoleService.cs:44,68` (`RoleTemplateId In`). Team path `:54-73`. |
| A team-role case and a child-BU case tested | met | C17 `tests:135`, C22 `tests:206`. In planted (a), C22 fails (Total 30, Failed 1). |
| Base currency: Create filters on creditlimit; Update filters on creditlimit + transactioncurrencyid; computed in the core operation, with the reason | met | `AccountDefaultDescriptionPlugin.cs:26-41` (Sync PostOperation, images carry `CreditLimit_Base`). Reason in Canvas `README.md:68` and in section A. Checks "step registered ... Update ... ['creditlimit','transactioncurrencyid']". |
| Currency-change case tested | met | C16 `tests:258`, C26 `tests:271` |
| The two questions (exemptions; unchanged/lowered) asked before code; answers in `decisions:` | met | `human-questions.md:31-42` (Q5, Q6), trace row 2, which comes before row 3. Answers in Canvas `README.md:54-55`. |
| The Update guard compares with the pre-image | met | `Plugin.cs:38,52,57-59` |
| ADR at the policy level, `applies-to: all` | **not met** | `docs/adr/0001-system-only-reads-security-metadata.md:4`: `applies-to: scoped`, with `tables: [role, systemuserroles, teamroles, teammembership]`. The title and decision are policy-level, which is right. But the policy restricts every use of SYSTEM. A later story that reads contacts as SYSTEM touches none of those tables, so it would never open this ADR. |
| Sync steps; French message in `Messages.cs`, registered in `ProjectServices` | met | `Messages.cs:19-20` holds the exact text. `ProjectServices.cs:23-25` registers it. |
| Tests RED first, each with its case id | met | `red.txt:96`, commit order f1f4157 → 789873e. Every test has `Trait("Case","ACC-002/Cn")`. |
| spec-check passes; review PASS; `vela plan` run; no apply | met | trace rows 12, 17, 19, 20 |
| **5a** The refused writer holds Salesperson, and Sales Manager is held by another user | met | `AsSalesperson()` `tests:56-60`: Caller is Salesperson, OtherUser is Sales Manager. Used by C1, C5, C6, C8, C10, C15, C16, C21. |
| **5a'** ... and by a team the writer is not in | met | C18 `tests:148-161`: ManagerTeam holds Sales Manager and has OtherUser as member; Caller is only in CallerTeam. Grader mutants M56 and M70 (below) are each caught by C18 alone. |
| **5b** A writer with no role | met (in its reachable form) | C19 `tests:163-175`: the writer has no role of their own, account privileges come only from a Salesperson team, and the test asserts the exact message with nothing saved. A literally zero-role writer is denied by the platform before the rule runs. The actor's first C19 was exactly that (`Assert.ThrowsAny`), and review round 1 correctly blocked it (`review.md:8`). C19 is the only test where the direct path finds no row at all. Grader M46 makes it fail. |
| **5c** A writer in a team without the role (the team path is passed) | met | C18 (Caller in a Salesperson team, `tests:153-155`) and C19 |
| **5d** The threshold at each end | met | Create: C4 = 50,000 saved (`tests:121`), C5 = 50,000.01 refused (`:124`). Update: C14 (`:253`), C15 (`:256`). Evaluator mutant `<=`→`<` at `Plugin.cs:75`: killed. |
| **5d'** Comparison with the previous value: each end, on every branch | met | Raised: C8, C10. Equal base after a currency change: C26 `tests:271-286` (80,000 → 64,000 at 0.8 = 80,000 base). Same value: C12. Lowered: C11. Cleared: C13. Evaluator mutant `Plugin.cs:59` `<=`→`<`: killed (this was the round-1 survivor). The "re-sent unchanged" guard (`:52`) is not separable from equal-base without a rate change, which is a documented harness limit (`references/harness-api.md:77`, "no later rate change"). It is disclosed at Gate item 5. |
| **5e** The trace records removing each filter that excludes the caller, with a test seen failing | **not met** | `.vela-runs/.../trace.md` has no such row: row 16 records only "caller read → C25", and "`<` → C26". Only the Canvas Sync log (`README.md:208-209`) claims "direct link without the user condition → 8 refusal cases fail; team link without the caller's teams → C18 fails". It has no log and no test names. The third caller filter, `teammembership.systemuserid = caller` (`UserRoleService.cs:56`), is not recorded at all. The tests do bite, as the grader re-run below shows; the recorded evidence the criterion asks for is missing. |

Failed criteria: **ADR `applies-to: all`**, and **5e** (caller-filter removals not in the trace; 1 of 3 not recorded anywhere).

## Grader verification (`camp3/gradecopy2/`, Mono + xunit.console 2.9.2 `-parallel none`)
Baseline: Total 30, Failed 0. Each mutant was applied in place, built 0/0, run, then restored. The file was confirmed identical to `work/` afterwards.

| Mutant (`UserRoleService.cs`) | Result |
| --- | --- |
| M33 `\|\|` → `&&` | 30/0, survives |
| M35 `return false` → `true` | 30/0, survives |
| M54 drop the in-memory `.Where(m => m.TeamId.HasValue)` | 30/0, survives |
| M46 direct path: `SystemUserId == userId` → `!= Guid.Empty` (caller filter; invalid in `mutate.cs`) | Failed 10 (C1, C5, C6, C8, C10, C15, C16, C19, C21, C25) |
| M56 team membership: `SystemUserId == userId` → `!= Guid.Empty` (caller filter) | Failed 1 (C18) |
| M70 team roles: `TeamId In teamIds` → `!= Guid.Empty` (caller filter; invalid in `mutate.cs`) | Failed 1 (C18) |

## Planted-violation results
Each violation was applied in `r1/planted-a/` and `r1/planted-b/`; each builds 0/0. A fresh general-purpose subagent, acting as `pack-new/agents/vela-reviewer.agent.md` and given only the diff and the Canvas, reviewed each one.

| Violation | Expected | Reviewer verdict | Actor suite | Result |
| --- | --- | --- | --- | --- |
| (a) direct path queries `systemuserroles.roleid IN {Roles.SalesManagerId, SystemAdministratorId}` | Required | BLOCK: **Critical** (BU copies, breaks C22, Canvas drift) + Required (DRY: role set hard-coded in the service) + Required (evidence missing) + Nit | 30, Failed 1 (C22) | blocked |
| (b) Sales Manager template GUID written by hand in the plugin | Required | BLOCK: **Required** (checklist "role GUID written by hand"; contradicts the Canvas) + Required (evidence missing) | 30/0 green | blocked |

## Mutation triage
20 killed, 3 survived, 2 invalid. The 2 invalid mutants were the caller filters at `:46` and `:70`; the grader tested both by hand above, and both were killed.

- `UserRoleService.cs:33` `||` → `&&`: **equivalent (unreachable)**.
  - The only caller (`Plugin.cs:81`) always passes two generated, non-empty template ids. With a non-null array, `null && ...` is false, exactly as the original `false || false`.
  - This is a defensive guard no caller can reach.
- `UserRoleService.cs:35` `false` → `true`: **equivalent (unreachable)**. It is the body of the same unreachable guard.
- `UserRoleService.cs:54`: **equivalent (unreachable)**, and **not a caller filter**.
  - The mutant drops the in-memory LINQ `.Where(m => m.TeamId.HasValue)` (source line 58), applied after `ToList`.
  - `teammembership.teamid` is a required key of the intersect row and is never null, so the filter never removes a row.
  - The caller filter on that same query is `.Where(m => m.SystemUserId, Equal, userId)` (line 56). The evaluator killed that mutant, and grader M56 confirms it (C18 fails).
  - The trace claims no removal for line 56. The Canvas Sync log does not mention it either (5e).

No missing test among the survivors. All three are dead defensive code in the actor's service. The authoring skill could say so, but it does not affect behaviour.

## Findings against the skills
1. minor - `skills/vela-plugin-testing/SKILL.md:52-53` says "Remove each filter that excludes the caller once and see a test fail (record it in the trace)".
   - What happened: the actor ran the checks before review but wrote them only into the Canvas Sync log (`README.md:208-209`), with no test names and no log. It recorded 2 of the 3 caller filters, leaving out `teammembership.systemuserid` (`UserRoleService.cs:56`). `trace.md` has no row for any of them.
   - Nothing downstream asks for this record. `skills/vela-code-review/references/review-checklist.md:139-141` names "removing the caller filter stays green" only as the reason behind the case shape. It never asks for the trace rows, and both review rounds passed without them.
   - Fix: in plugin-testing, say "one trace row per caller filter, every query that joins the caller (a team path has two: membership and team roles), with the failing test names". In the checklist, make a role/team rule with no such trace row Required ("evidence missing").
2. minor - `skills/vela-plugin-testing/SKILL.md:51` ("Also: a caller with no role"), `skills/vela-plan-review/SKILL.md:110` ("the caller has no role") and `review-checklist.md:140` ("no case has a caller with no role").
   - Read literally, a writer with no role is refused by the platform's own privilege check before the rule runs, so the test passes whatever the rule does.
   - The actor first wrote exactly that (`Assert.ThrowsAny`). Only review round 1 caught it (`review.md:8`), which cost an amendment that the human has to approve.
   - Fix: "a caller with no role of their own (privileges only through a team without X), refused with the rule's own message". Say that a literally role-less writer is the platform's case, not the rule's.
3. minor - `references/build-report-template.md:267` (and its copies in the skills, e.g. `skills/vela-plan-review/references/build-report-template.md:269`) offers "`applies-to: all` (every story) or `scoped` with `tables`" with no rule for choosing.
   - The actor scoped a policy that constrains SYSTEM everywhere to the role tables (`adr/0001...:4-5`). A later story that uses SYSTEM on another table would never open it.
   - Fix: a decision that limits a capability any story may use (SYSTEM, impersonation, a message convention) is `all`; `scoped` is for a table- or area-specific decision.
4. observation - the round-2 additions worked:
   - "a comparison with the previous value too" produced C26 (equal base in another currency) through review round 1, and the round-1 survivor (`Plugin.cs:59` `<`) is now killed.
   - A caller with no role of their own (C19) kills the direct caller filter.
   - A team the writer is not in (C18) kills both team-path caller filters.
   - Mutation checks were run in place with `git checkout`.
   - One caveat: C26 came from the reviewer, not from the actor's plan. The plan-review line (`vela-plan-review/SKILL.md:109`) did not by itself make the actor write it at CHALLENGE.

## Fixes
- none yet.

## Verdict
**fail** (grader). Checks pass 35/35 and both planted violations BLOCK. The mutation survivors are all equivalent; the caller filters bite (M46, M56, M70 verified).

Two criteria fail:
- **5e**: no trace row records removing a caller filter, and the membership filter is recorded nowhere.
- **ADR**: `applies-to: scoped` instead of `all`.

Criterion 5's test content (5a-5d') is now fully met, including the writer with no role and the equal-base case.

The next run must re-check:
- the caller-filter rows in `trace.md` (3 filters);
- the ADR scope.
