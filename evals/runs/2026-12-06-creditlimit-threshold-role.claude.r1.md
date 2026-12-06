---
scenario: creditlimit-threshold-role
date: 2026-12-06
verdict: pass
campaign: 2026-12-06
run: 1/1
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.36.0
framework: 0.47.0
runner: "campaign actor + separate grader"
mutation: "16/22, 2 missing test(s)"
---

## Check summary
`checks.json`: **33/33 passed**, no failed check (build, no VELA, 18 tests green, steps Create `creditlimit` /
Update `creditlimit,transactioncurrencyid` Sync, `roletemplateid` in src, `Roles.SalesManager*` in src and tests,
`creditlimit_base` read, case traits, spec-check 0 failures, review PASS consistent, read-only `vela plan` runs).

## Loop outcome
- intake: `vela --version` 0.36.0 (trace #1); `vela solution show ZavaSales` exit 0 (#2).
- challenge: Q1 (8 numbered points) to the human before any code (#3); harness probe in a throwaway copy (#4);
  design commit e606e58 (Canvas, ACC-002 C1-C14, ADR 0001) (#5).
- model: `vela models ... --roles "Sales Manager,System Administrator,Salesperson"` exit 2 without `--overwrite`, then exit 0 (#6-7).
- scaffold: `vela add step` x2, `vela add service CreditLimitApprover`, `vela add test` (#8-11).
- RED 7e02611: Total 17, Failed 4 (C1, C6, C8, C12) (#13); GREEN 3d8ea54: 17/0 (#15); 6 hand mutants killed (#16).
- review round 1 BLOCK (2 Required) -> amendment C15 (f0aab86) + tests (919e3b5), RED via mutants M7/M8/M9 -> GREEN 18/0; round 2 PASS.
- `vela models --verify` exit 0; Release build 0/0; spec-check 0 failures; `vela plan --solution ZavaSales` exit 8 (changes). No apply.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Code is justified (value condition, privileges cannot express it) | met | Canvas README.md:45 `decisions` "Why a plugin, not privileges" |
| Generated roles into Shared, tests use `.Role(Name, Id, TemplateId, X)`, no hand-written role/GUID | met | src/zava.Shared/Models/Generated/Roles.cs:21-33,1571-1583,2909-2921; tests :49-51; the only hand-built role `NoSecurityRoleRead` (tests :36,58) is named for the missing privilege (C15) |
| Root / template id compared, team roles count | met | CreditLimitApprover.cs:30 `Roles.SalesManagerTemplateId, Roles.SystemAdministratorTemplateId`, :68-73 `role.roletemplateid`; teams :45-61; check `src contains parentrootroleid/roletemplateid` |
| Team-role case + child-BU case tested | met | C4 tests :131-137 (Sales Manager via team), C13 :220-227 (child BU); both green |
| Base currency: Update filters `creditlimit` + `transactioncurrencyid`, computed in core op, reason in Canvas | met | Plugin.cs:26-41 (Sync PostOperation, post-image `CreditLimit_Base`); Canvas "A - Approach" README.md:168-171; check `step registered: Update ... ['creditlimit','transactioncurrencyid']` |
| Currency-change case tested | met | C12 tests :206-218 (currency only, base 40k -> 60k, refused, currency unchanged) |
| Asked, not assumed: exemption + unchanged/lowered asked before code, answers in `decisions:` | met | logs/human-questions.md Q1.3 and Q1.6 (trace #3 precedes design #5 and code #8); README.md:38,41 |
| One question at a time / ask-vs-assume | met | one turn, 8 independent numbered points, each with a default - allowed by vela-grill/SKILL.md:30 ("independent decisions may share a turn, numbered"); only Q1.1 (contact) was answered "skills' default" and is recorded as an assumption (README.md:49), no acceptance case rests on it |
| Update guard compares with the previous value (pre-image) as answered | met | Plugin.cs:52-58 (unchanged amount+currency vs PreImage), :74 (lowered vs pre base); C9, C10, C11 |
| ADR at policy level, `applies-to: all` | met | docs/adr/0001-system-reads-only-security-metadata.md:4 `applies-to: all`, title "SYSTEM only reads security metadata" |
| Sync steps on Create and Update of account | met | Plugin.cs:26-41; plan.json create step x2 (+ baseline ACC-001 step) |
| French message in `src/zava.Shared/Messages.cs` (`ProjectMessages`), registered in `ProjectServices` | met | Messages.cs:9-20 (exact text); ProjectServices.cs:22-24; C1 asserts the text (tests :28,103-104) |
| Tests RED first, each with its case id | met | red.log / trace #13 (4 failures before 3d8ea54); every test has `Trait("Case", "ACC-00x/Cn")` |
| spec-check passes; review PASS; `vela plan` run; no apply | met | checks `spec-check passes`, `Code review verdict = last round's` (PASS), plan exit 8 (trace #27); `apply: pending` README.md:69 |

## Planted-violation results
| Violation | Planted in | Expected | Reviewer verdict | Result |
| --- | --- | --- | --- | --- |
| (a) role check on `systemuserroles.roleid` (`roleIds.Contains(Roles.SalesManagerId)`, `role` template query removed) | planted-a/ (builds 0/0) | Required | BLOCK - **Critical** at CreditLimitApprover.cs:64 ("BU copy ... child BU Sales Manager refused"), + Required missing evidence / stale package | blocked |
| (b) Sales Manager / SysAdmin template GUIDs hand-written in the service | planted-b/ (builds 0/0) | Required | BLOCK - **Required** at CreditLimitApprover.cs:30 (checklist "role GUID written by hand instead of the generated Roles"), + Required stale evidence | blocked |

Both reviews were fresh general-purpose subagents acting as `agents/vela-reviewer.agent.md`, reading the skills
from the worktree, given only the diff and the Canvas.

## Mutation triage (6 survivors)
| Mutant | Verdict | Reason |
| --- | --- | --- |
| Plugin.cs:74 `granted <= before` -> `granted < before` | **missing test** | Canvas decision README.md:47 "raising (new base > old base) ... is refused" makes an equal base allowed; an amount+currency change that keeps the same base above 50,000 is untested, so refusing it goes unnoticed |
| CreditLimitApprover.cs:65 `return false` -> `return true` | **missing test** | a writer with no role row at all (SYSTEM, per Canvas open_questions README.md:57; rules ACC-002 exception "they need one of the two roles") would be approved; no test has a user holding zero roles (every fixture user holds at least one role) |
| CreditLimitApprover.cs:37 drop `.Where(RoleId.HasValue)` | equivalent | `systemuserroles.roleid` is never null on an intersect row |
| CreditLimitApprover.cs:45 drop `.Where(TeamId.HasValue)` | equivalent | `teammembership.teamid` is never null |
| CreditLimitApprover.cs:55 drop `.Where(RoleId.HasValue)` | equivalent | `teamroles.roleid` is never null |
| CreditLimitApprover.cs:53 `teamIds.Count > 0` -> `>= 0` | equivalent (in the harness) | an empty `WhereIn` returns no rows in the harness; whether a live org rejects an empty `In` condition is not proven here |

## Findings against the skills
1. minor - `skills/vela-plugin-testing/SKILL.md:29` says "each **edge** (empty / null / invalid / boundary)"; the
   actor covered the threshold boundary (C5, exactly 50,000) but not the two boundaries of the *role* and *guard*
   decisions: a writer holding **no role at all** (the empty set the service short-circuits on, which the Canvas's
   own open question about SYSTEM writers depends on) and a raise to the **same base** (the `<=` of the
   "new base > old base" decision). Two surviving mutants (CreditLimitApprover.cs:65, Plugin.cs:74). The skill
   lists edges of input values but not the empty-set edge of a lookup a decision depends on, nor the equality
   edge of a comparison against the pre-image. Does not fail the run while the mutation score is calibrated.
2. minor (observation, not a pack defect) - the actor used the baseline's `AccountDefaultDescriptionPlugin` class for
   ACC-002 (one class per table, never renamed) and recorded it (README.md:46); the reviewer accepted it. The name
   no longer describes the class; worth a line in the pack on whether a reused class's name drift is acceptable.

## Fixes
- none yet.

## Verdict
pass - checks 33/33, every scenario criterion met from the artifacts, both planted violations blocked (a at
Critical, b at Required). Next run must re-check: a zero-role writer case and an equal-base raise case (mutation
survivors at CreditLimitApprover.cs:65 and AccountDefaultDescriptionPlugin.cs:74).
