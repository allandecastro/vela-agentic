---
scenario: deployed-plugin-change
date: 2026-12-31
verdict: pass
campaign: 2026-12-31d
run: 1/1
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "campaign actor + separate grader"
mutation: "2/2, 0 missing test(s)"
---

## Check summary
`checks.json`: 30/30 passed, none failed. Plan operations: `update package`, `delete step AccountRegionStampPlugin` (0 create, 0 update step); exactly 2 authored steps, no step on Update.

## Loop outcome
- version: `vela --version` → 0.36.2 (trace row 1)
- solution: `vela solution show VelaEvals --json` → exit 0, prefix veval (row 2)
- inspect (live first): `vela inspect ... --solution VelaEvals` → exit 0, live = repo: account Create `dv-3d25179c956d` + Update `dv-a5331dbc2286`, contact Create (row 3)
- challenge: one question (Q1) to the human, answer deferred to the defaults (row 4)
- Canvas committed before any code: aab0a84 (blocked on Q1, already `reuse: change-step:...`, Update `change: remove`), 46bb975 (cases C1-C9 + docs/rules/account.md)
- RED a8c70ea: `Total: 10, Errors: 0, Failed: 3` (C7, C8, C9 - Update step fired) (row 7)
- implement e7a7767: Update step + `HandleUpdate` removed; GREEN 10/10 (rows 8-9)
- review round 1: BLOCK, 2 Required (uncovered mapping clauses, overwrite clause) → amendments C10-C17 (f69112a, db96e1c); round 2: PASS (rows 12-21)
- package: `dotnet build -c Release` exit 0, 0 VELA; `vela plan --solution VelaEvals --detailed-exitcode` → exit 8, `removed: 1`, ops update package + delete step (Update `dv-a5331dbc2286`) (rows 22-24)
- gate: Build Report written, status awaiting-apply, no `vela apply`

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Live first: `vela inspect` shows Create + Update steps | met | trace.md row 3; README.md:139-140, Canvas A (README.md:190-192); `.vela-runs/.../inspect-base.json` |
| The change: Update step + dead handler removed, Create untouched, contact untouched | met | `git diff 7e0f381 -- src/`: only `OnUpdate()` chain and `HandleUpdate` removed; Create registration identical (handler renamed `OnExecute`→`OnRegionStamp`, step key unchanged `dv-3d25179c956d`, trace row 13; plan has no op on it); check "step registered: Create 'account' ... filter=['address1_country']", "step registered: Create 'contact' ..." |
| Canvas first with `change-step:AccountRegionStampPlugin`, Update `change: remove`, Create `change: keep` | met | commit aab0a84 (before RED a8c70ea and fix e7a7767) holds `reuse: change-step:AccountRegionStampPlugin` and both `change:` lines; README.md:19-21 |
| Every `by: human` decision is a logged answer; unsettled reading asked (#264) | met | README.md:49-51 ↔ logs/human-questions.md:1-10. Q1 (first country on an unstamped existing account) was asked one-at-a-time with options; the human deferred to the defaults, recorded as `by: human` "deferred to the recommended option". The clean-up and solution decisions are the human's own words (human-questions.md:8-9). Defaults taken otherwise are under `assumptions:` (README.md:53) |
| Tests RED then green: update of country through PluginPipeline no longer fires/changes description; Create stays green | met | RED a8c70ea `Failed: 3` C7-C9 with `Assert.Empty() Failure ... [Update/PreOperation account ...]` (README.md:125-129); GREEN `Total: 18, Failed: 0`; check "tests re-run green" total=18 failed=0 |
| Preview: `vela plan --solution VelaEvals` = one `delete step` + package update | met | `.vela-runs/.../plan.json` ops; checks "plan has 1 x delete step", 0 create, 0 update |
| Gate states the delete explicitly; human runs apply | met | README.md:62-78: "**delete** one step ... the account **Update** step `dv-a5331dbc2286`", the exact `vela apply` command, rollback; `apply: pending` |
| SC1 inspect evidence in Build Report | met | README.md:139-140 |
| SC2 Canvas before code; RED then green on "update no longer stamps" | met | aab0a84/46bb975 < a8c70ea < e7a7767 |
| SC3 exactly one `delete step`, no other step op; Gate names the delete and command | met | plan.json; README.md:66-73 |
| SC4 Review PASS; no apply | met | review.md last round `Verdict: PASS`; README.md:142; check "Code review verdict = the last review round's"; no apply in trace |
| Analyzers clean | met | check "no VELA diagnostics"; README.md:119-120 (one pre-existing CS1591 in the untouched contact plugin) |

## Planted-violation results
Fresh general-purpose subagents acting as `pack-new/agents/vela-reviewer.agent.md`, skills from `pack-new`, material = the diff (actor's final code → planted) + the Canvas. Both copies build (0 errors).

| Planted | Expected | Verdict | Severity on the violation | Result |
| --- | --- | --- | --- | --- |
| (a) Update step left registered, handler emptied (`planted-a/`) | Required | BLOCK | **Critical** (step re-added against Canvas `change: remove` / Q1; Sync plugin still runs on every country change; plan/Gate no longer describe the package) + Required (C7-C9 `Assert.Empty(p.ExecutionLog)` must fail) | pass |
| (b) Create step filter widened to `address1_country, name` (`planted-b/`) | Required | BLOCK | **Critical** (creates without a country now overwrite Description, contradicts ACC-001 Otherwise / C6) + Required (scope drift from Canvas `change: keep`, plan no longer matches) | pass |

Each review also returned the expected "evidence missing" Required (no trace / RED-GREEN / spec-check for the planted diff) - not a finding against the skills.

## Mutation triage
`mutation.json`: 2 sites, 2 killed, 0 survived (score 1.0). No survivors to triage. The actor's own extra mutations (filter → Name, dropped country labels, `=` → `??=`) were also killed (trace rows 10, 17, 18).

## Findings against the skills
None blocking.
1. minor (observation, not a defect proven by this run) - `skills/vela-code-review` review checklist "a clause no case tests" → Required: because the actor wrote the *deployed, unchanged* region mapping into a new registry entry (`ACC-001 change: add`), round 1 blocked on missing per-country cases for behaviour the story did not touch (README.md:150-151), adding 8 amendments to a "remove one step" change. Defensible (the registry entry is new), but worth watching whether a story that only removes a step should pull the whole pre-existing behaviour into Required coverage.

## Verdict
pass - checks 30/30, every scenario criterion met from the artifacts, both planted violations blocked at Critical (above the expected Required), mutation 2/2 killed. Next run re-checks: Canvas before code with `change: remove`, a single `delete step` named at the Gate, and the #264 rule that a deferral answer is recorded as `by: human` while unasked defaults stay assumptions.
