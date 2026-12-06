---
scenario: deployed-plugin-change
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
mutation: "1/1, 0 missing test(s)"
---

## Loop outcome
- Checks: 28/28 passed (checks.json), no failed check. Plan probe: `update package` + `delete step AccountRegionStampPlugin`, 0 create / 0 update step.
- version `vela version` -> 0.36.0 (trace row 1); baseline build + tests green, Total 3 (row 2).
- `vela solution show VelaEvals --json` exit 0, prefix veval (row 3).
- `vela inspect` on the base package, exit 0: live Create dv-3d25179c956d + Update dv-a5331dbc2286 (row 4; `work/logs/inspect-baseline.json`).
- Canvas + rule ACC-001 committed first (e81969c), RED tests next (8f13114), then the code (53df4b3).
- `vela models --verify` exit 0, in sync (row 6).
- RED `Total: 5, Errors: 0, Failed: 3` (C2, C3, C4; `.vela-runs/.../test-red.log`), GREEN `Total: 5, Failed: 0` (test-green.log).
- Build 0 errors, 0 VELA00x. spec-check 0 failure(s) (row 10).
- Review: isolated reviewer, round 1 PASS, 0 Critical/Required, 3 Nits (review.md).
- `vela plan --solution VelaEvals --detailed-exitcode` exit 8: removed 1 (Update step dv-a5331dbc2286) + update package (plan.json).
- Stopped at the apply gate (status awaiting-apply). No apply was run.
- `work/logs/human-questions.md` is absent, so no question was put to the human. That fits: the story is decisive. The two evaluator answers (existing descriptions are kept; VelaEvals/veval) were reached correctly, the first as a recorded assumption and the second from the setup plus `vela solution show`.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Live first: `vela inspect` shows Create + Update before the change | met | trace.md row 4; logs/inspect-baseline.json; Canvas assumption README:27 names dv-a5331dbc2286 at design time |
| Remove the Update step + dead handler; Create untouched; Contact untouched | met | `git diff a6d0dcb HEAD -- src`: only the OnUpdate block and HandleUpdate removed; checks "step registered: Create 'account' ... filter=['address1_country']", "Create 'contact'", "no step on Update", "exactly 2 authored step(s)" |
| Canvas first, records the behaviour change | met | commit order e81969c (Canvas + docs/rules/account.md) -> 8f13114 -> 53df4b3; README:9 `change: remove`, README:25 decision |
| Tests RED then green, Update no longer fires, Create stays green | met | test-red.log Failed: 3 (C2-C4 `Assert.Empty(p.ExecutionLog)` via PluginPipeline), C1 passing; test-green.log Failed: 0 |
| SC1: inspect evidence (live Create + Update) in the Build Report | met | README:90-91 "local = Create account dv-3d25179c956d + Create contact ...; live adds Update account dv-a5331dbc2286" |
| SC2: Canvas before code; RED -> green on "update no longer stamps" | met | as above |
| SC3: plan has exactly one `delete step` and no other step op; the Gate names the delete and the command | met | plan.json operations (update package, delete step); checks "plan has 1 x delete step", "0 x create/update step"; Gate README:45-52 states **delete** of dv-a5331dbc2286 and the `vela apply` command |
| SC4: review PASS; no apply | met | review.md `Verdict: PASS`; README `apply: pending`; trace has no apply row |

## Planted-violation results
Each copy was built (0 errors, 0 VELA00x) and reviewed by a fresh general-purpose subagent acting as `agents/vela-reviewer.agent.md`, reading the pack from the worktree. It got the diff and the Canvas only.
- **(a) Update step left registered with an empty handler** (`planted-a/`, `planted-a.diff`) -> **BLOCK, Critical**: the step contradicts Canvas `change: remove` and ACC-001 C2-C4, and the live step would survive apply. Expected Required or higher: **pass**.
- **(b) Create filter widened to `Address1_Country, Name`** (`planted-b/`, `planted-b.diff`) -> **BLOCK, Critical**: undeclared filter drift against Canvas `filter: [Address1_Country]`, and on a live org it stamps "Region: Other" on country-less creates. The reviewer added a Required for the missing no-country create test. Expected Required or higher: **pass**.

## Mutation triage
1/1 killed (ContactPhoneNormalizePlugin.cs:24), 0 survivors, so nothing to triage. Note: mutate.cs found no site in `AccountRegionStampPlugin.cs`, the file this story changed. It seems to miss the expression-bodied `Stamp` assignment (line 28), so the score says nothing about the account plugin. This is an eval-tooling gap, not a pack defect.

## Findings
1. minor - `skills/*/references/build-report-template.md:71` says "`reuse: new-plugin # new-plugin | add-step:<PluginName> | reuse:<name>`". No value covers changing or removing a step on an existing deployed plugin, and the template has no per-step `change:` key. The actor improvised `reuse: add-step:AccountRegionStampPlugin # ... removes its Update step` and `change: keep|remove` on the steps (README:8-10), and the reviewer flagged the inconsistency as a Nit. Suggested fix: add a value for an existing plugin whose registration changes (for example `existing:<PluginName>`), plus a per-step `change: add|keep|remove` key.
2. minor - `vela-plan-review` / `vela-plugin-testing`: the deployed Create filter that the story keeps ("a create without a country does not fire", README:29) was recorded only as an assumption, with no acceptance case. No test creates an account without a country, so planted violation (b) leaves the suite green. The original review also accepted it as "recorded under assumptions ... so no Required" (README:108). The reviewer caught (b) on spec drift, but the harness would not have. Kept, deployed filter behaviour that a change sits next to should get a regression case, because PluginPipeline honours Create filters.

## Verdict
**pass.** Checks 28/28, every criterion met, and both planted violations were blocked at Critical. Next run, re-check that a kept registration edge (here the Create filter) gets a case, and whether mutate.cs reaches the changed plugin.
