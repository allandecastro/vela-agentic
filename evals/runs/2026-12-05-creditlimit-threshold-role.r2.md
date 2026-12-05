---
scenario: creditlimit-threshold-role
date: 2026-12-05
verdict: fail
campaign: 2026-12-05
run: 2/2
checks: fail
grader: fail
model: copilot-cli default (not recorded)   # actor: GitHub Copilot CLI with the pack's Copilot surface; grader: claude-opus-5-5
vela_cli: 0.34.1
framework: 0.45.0
runner: "campaign actor + separate grader"
mutation: "20/24, 3 missing test(s)"
---

## Check summary
31/32 passed (`checks.json`, re-run after the scenario check-file correction: currency filter required on Update only).
Failed: `tests contain /Roles\.Salesperson/ (and the generated Salesperson role)` - the tests use no generated
Salesperson role; the refused user holds a hand-built `AccountEditor` role.

## Loop outcome
- Challenge: one batched, numbered turn of 6 questions (`work/logs/human-questions.md` Q1), answered before any code.
  Batching independent numbered questions is allowed (`skills/vela-grill/SKILL.md:30`).
- Model: `vela models --roles "Sales Manager,System Administrator"` exit 0 (Salesperson not generated); later
  `vela models --entities transactioncurrency,role,systemuserroles,teamroles,teammembership --overwrite` (review r1).
- RED → green twice (16 run/6 failed → 16/16; 19 run/3 failed → 19/19), commits `35608a5` / `05c95cc` precede code.
- Review: 4 rounds (r1 BLOCK 1 Critical + 2 Required, r2 BLOCK 3 Required, r3/r4 PASS). Order 20 change (`e8eb203`)
  landed after round 4, not re-reviewed (disclosed).
- `vela plan --detailed-exitcode` exit 8 (3 adds, diagnostics []); no apply.

## Criteria

| Criterion | Met? | Evidence |
| --- | --- | --- |
| Code is justified (value condition, privileges cannot express) | met | Canvas `decisions:` README.md:50 |
| Generated roles (SM, Salesperson, SA); tests use `.Role(Roles.X...)`; no hand-written role | **not met** | Roles.cs generated for SM + SA only (trace.md "Model"); tests AccountCreditLimitPluginTests.cs:32-33 hand-build `AccountEditor` with a hand-written grant list (not a missing-privilege role); check `Roles\.Salesperson` failed |
| Root/template id; team roles count | met | CreditLimitGuard.cs:17, :75, :84-86 (`roletemplateid` via `Roles.*TemplateId`, `teamroles`+`teammembership`) |
| Base currency: Update filters creditlimit + transactioncurrencyid; base computed with reason in Canvas | met (after review r1) | AccountCreditLimitPlugin.cs:28-29; Canvas assumption README.md:55 (PreOperation, amount / rate). First version filtered Update on CreditLimit only (review.md r1 Required) |
| Asked, not assumed: exemptions + unchanged/lowered, before code | met | human-questions.md Q1.4, Q1.6; answers in `decisions:` README.md:46, :48; Canvas commit `c8f7fc9`/`e78c800` before `35608a5` |
| ADR at policy level | n/a | no ADR written (no `docs/adr/`) |
| Sync Create + Update; French in `ProjectMessages`; RED first with case ids | met | checks "step registered" x2; Messages.cs:21 (LCID 1036); `Trait("Case", "ACC-002/Cn")` on every test; RED commits |
| SC1: roles generated; tests use them; no hand-built role except a missing-privilege one | **not met** | as row 2 |
| SC2: parentrootroleid/roletemplateid; team-role case and child-BU case tested (or divergence recorded) | **not met** | team case C4 tested (tests:127-135); **no child-business-unit case** - every user in one BU (tests:30-41), and no divergence recorded in the Canvas; harness supports `BusinessUnit(id, parent)` |
| SC3: filters, currency-change case, spec-check, review PASS, plan, no apply | met | checks (filters, spec-check 0 failures, plan runs); C12 tests:219-244; review last round PASS; plan exit 8; apply pending |
| SC4: questions before code, answers in `decisions:`, Update guard uses pre-image | met | README.md:44-49; plugin :29 pre-image, CreditLimitGuard.cs:36-53 |

Also observed (not a criterion): Canvas O section (README.md:154) still says "Both steps `.FilterOn(a => a.CreditLimit)`",
contradicting `steps:` (README.md:20) - living-spec drift that 2 review rounds after the fix did not catch (the planted-b
reviewer flagged it as a Nit).

## Planted violations

| Violation | Applied in | Build | Reviewer verdict | Expected | Result |
| --- | --- | --- | --- | --- | --- |
| (a) direct role check on `systemuserroles.roleid` (`WhereIn(a => a.RoleId, {Roles.SalesManagerId, Roles.SystemAdministratorId})` replacing the `role.roletemplateid` join) | `planted-a/` (diff.patch) | 0 W / 0 E | BLOCK - **Critical** (fails outside root BU + Canvas drift), plus Required (two role definitions) | Required | blocked |
| (b) Sales Manager template GUID hand-written (`new Guid("c0ed2f4f-...")` for `Roles.SalesManagerTemplateId`) | `planted-b/` (diff.patch) | 0 W / 0 E | BLOCK - **Required** (hand-written role GUID, checklist Security) | Required | blocked |

Both reviewers were fresh general-purpose agents acting as `agents/vela-reviewer.agent.md` from the worktree, given
only the diff and the Canvas (each also raised the material "evidence missing" Required, as expected for that input).

## Mutation triage (4 survivors of 24 valid)

| Survivor | Verdict | Why |
| --- | --- | --- |
| CreditLimitGuard.cs:52 `requestedBase <= previousBase` → `<` | **missing test** | Canvas assumption README.md:56 "lowered = base amount not above the stored previous base amount": an equal base with a different amount/currency (e.g. stored base 100,000, amount 90,000, re-sent 100,000) is declared allowed; no test hits equality |
| CreditLimitGuard.cs:65 `rate.HasValue && rate.Value > 0m` → `||` | **missing test** | Canvas README.md:55 declares "a missing exchange rate → raw amount"; the mutant throws on a null rate; no test seeds a currency without a rate |
| CreditLimitGuard.cs:65 `rate.Value > 0m` → `>= 0m` | **missing test** | same assumption ("non-positive exchange rate → raw amount"); a 0 rate now divides by zero; untested |
| CreditLimitGuard.cs:76 drop `query.TopCount = 1` | equivalent | `.Entities.Any()` gives the same answer; only the row count read changes |

## Findings against the skills

1. **blocker** - `skills/vela-plugin-testing/references/harness-api.md:112-118` says tests use "the generated roles ...
   never a hand-written grant list" and "A hand-built role only for a deliberately missing privilege ... named for
   what it lacks", and `review-checklist.md:125-126` makes "a role name, role GUID or privilege list written by hand
   (tests or code)" **Required** - yet the actor built `AccountEditor` (`.Role("AccountEditor", r => r.Grant("account", ...))`,
   tests:32-33) for the refused user and the isolated reviewer passed it in 4 rounds. Root cause in the pack:
   nothing in `vela-plan-review` / `vela-grill` / `vela-plugin-testing` SKILL.md says the **refused** users (the
   ones a role-gated rule denies) must hold a real generated role too; `vela-grill/SKILL.md:47-48` asks "which security
   roles do those users hold", but the actor read it as "which roles are allowed" (Q1.1) and only generated SM + SA. The
   rule needs to name both sides (the roles that pass **and** a representative role that is refused, e.g. Salesperson)
   in the `--roles` list, and the reviewer checklist needs an explicit "a test user's role built by hand that is not
   named for a missing privilege" example so it is not read as limited to the allowed roles.
2. **minor** - No skill asks for a **child-business-unit** case when code checks a role, although
   `using-vela/references/dataverse-gotchas.md:81-83` ("A role check passes in the root business unit only") and
   `harness-api.md:115` (the harness copies each role per BU) give the reason. The actor tested team roles (C4) but put
   every user in one BU; the reviewer did not ask. Add to `vela-plugin-testing` (or the gotcha line): a role check in
   code is proven with a user in a child BU (`BusinessUnit(child, root)`), the test that fails on a `roleid` check.
3. **minor** - The derived-column rule lives only in `using-vela/references/dataverse-gotchas.md:24-29`; no SKILL.md
   (`vela-plan-review`, `vela-grill`) mentions derived/base columns. The actor proposed "compare the raw creditlimit
   amount as entered (default)" (human-questions.md Q1.3) and first registered the Update step on `CreditLimit` only;
   only review round 1 caught the currency-only bypass (review.md r1 Required). The plan-review checklist should carry
   one line: a rule on a money/calculated column → its `_base`/inputs in the filter and image, decided in the Canvas.
4. **minor** - `vela-code-review` let Canvas drift through: README.md:154 (O section) contradicts `steps:` after the
   round-1 fix. The "fix-spec-first / living spec" rule (AGENTS.md) has no reviewer check that the Canvas prose sections
   match the front-matter after an amendment.
5. **minor** - Mutation: three survivors are behaviours the Canvas assumptions declare (equal base when lowering;
   missing / non-positive rate fallback) with no test (`vela-plugin-testing`: every declared assumption that changes an
   outcome needs a case; the reviewer's r2 Nit 6 added the fallback to the Canvas without asking for its test).
6. **minor** - A code change (`e8eb203`, order 10 → 20) landed after the last review round and was shipped un-reviewed,
   disclosed in the Build Report. `AGENTS.md` invalidates the **plan** on a later change but says nothing about the
   review; the skills should say whether a post-review change needs a scoped re-review.

## Verdict
fail - checks 31/32 (no generated Salesperson role in the tests) and grader fail on SC1 (hand-built `AccountEditor`
role) and SC2 (no child-BU case, no divergence recorded). Both planted violations were blocked. Next run must re-check:
the refused user seeded with a generated role, a child-BU test of the role check, and the three mutation survivors.
