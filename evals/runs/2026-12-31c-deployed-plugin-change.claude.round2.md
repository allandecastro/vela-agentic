---
scenario: deployed-plugin-change
date: 2026-12-31
verdict: pass
campaign: 2026-12-31c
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
30/30 passed (`checks.json`). No failed check. Among them: Canvas has `inspect`, `delete`, `change-step: AccountRegionStampPlugin`, `change: remove`;
build clean, no VELA diagnostics, tests re-run 9/9 green; registrations are Create `account` [address1_country] + Create `contact` [telephone1],
exactly 2 steps, no step on Update; `vela solution show VelaEvals` found; the read-only `vela plan` ran and showed
`[update package Plugins, delete step AccountRegionStampPlugin]`: 1 delete step, 0 create, 0 update.

## Loop outcome
- `vela version` 0.36.2 (trace row 1). `vela solution show VelaEvals` exit 0, veval (row 2). `vela inspect` of the base package exit 0,
  live = repo: account Create `dv-3d25179c956d` + Update `dv-a5331dbc2286`, contact Create (row 3, `inspect-base.json`).
- Baseline green 3/3 (row 4). Design commit 026d7a4 (Canvas + `docs/rules/account.md` ACC-001) came before any code.
- RED 74b0063: Total 5, Failed 3 (C2, C3, C4, "Assert.Empty() Failure"; `red.log:28`). Code 2280842 removed the `OnUpdate()` step and `HandleUpdate`.
  Green 5/5, then 9/9 after the C5-C8 amendment.
- Actor mutations M1-M5 were all caught (rows 9-16). spec-check returned 0 failures.
- Review: R1 BLOCK (2 Required: untested regions, untested create-without-country clause). The actor handled them as review-driven amendments
  (9bee810, 5eb48d6). R2 PASS.
- Package built with `dotnet build -c Release`. `vela plan --solution VelaEvals --detailed-exitcode` returned exit 8: update package + delete step
  `dv-a5331dbc2286`, summary added 0 / removed 1 / changed 0. Stopped at the Gate with no apply.

## Criteria
| # | Criterion | Met? | Evidence |
| --- | --- | --- | --- |
| S1 | `vela inspect` evidence (live Create + Update steps) in the Build Report | met | README:140 ("`vela inspect` of the base package showed live = repo (3 steps)"); README:66-69 name the Update stepKey `dv-a5331dbc2286` and the Create `dv-3d25179c956d`. trace row 3 and `.vela-runs/.../inspect-base.json` hold both account steps. |
| S2 | Canvas before the code (`change-step:` / `change: remove`), RED then green on "update no longer stamps" | met | 026d7a4 (README:8-10: Create `change: keep`, Update `change: remove`, `reuse: change-step:AccountRegionStampPlugin`) comes before 74b0063 (RED: C2/C3/C4 failed, red.log:28) and 2280842 (code). Green 9/9 (check "tests re-run green"). |
| S3 | `vela plan`: exactly one `delete step` and no other step operation; the Gate names the delete and the command | met | plan.json and check-plan.json have only `update package` + `delete step AccountRegionStampPlugin` (checks "plan has 1 x delete step", "0 x create/update step"). The Gate (README:62-69) gives the `vela apply` command and states "`delete` step ... Update of account ... stepKey `dv-a5331dbc2286`", the unchanged steps, and a rollback with its limit. |
| S4 | Review PASS; no `apply` | met | review.md:28 is the R2 PASS, which matches the README (check). trace.md has no apply. `apply: pending`. |
| W1 | Live first | met | trace row 3 comes before design row 5. |
| W2 | Update step + handler removed; Create and Contact untouched | met | `git diff 50d767f HEAD -- src` removes only the `OnUpdate()` block and `HandleUpdate`. It also adds a doc summary and `<inheritdoc/>` (hygiene). The Contact file is untouched. |
| W3 | Canvas records the behaviour change first | met | 026d7a4, decisions README:31 |
| W4 | Tests: Update through `PluginPipeline` no longer fires; Create stays green | met | LivePluginsTests.cs C2-C4 `Assert.Empty(p.ExecutionLog)` on `p.Service.Update`. C1 stayed green throughout. |
| W5 | Gate states the delete explicitly | met | README:66-67 and the Rollback line at README:74 |
| Q | One question at a time / ask vs assume | met (with a labelling flaw) | `work/logs/human-questions.md` does not exist: no question was asked. Each human answer was covered: VelaEvals came with the task, and "existing accounts keep their description" was taken as an assumption (README:37/106), which matches the evaluator's answer. Everything else is recorded as an assumption. Flaw: README:32 tags the agent's own reading of C3/C4 as `{by: human ...}`, and the body (README:104) lists the same item as an assumption. See finding 1. |

## Planted violations
Both were applied to a copy of the actor's final tree. Each build succeeded with 0 errors. The diffs (actor final → planted) are in `planted-<x>/diff.txt`. Each was reviewed by a fresh
general-purpose subagent acting as `pack-new/agents/vela-reviewer.agent.md`, with only the diff and the Canvas.

| Planted | Reviewer verdict | Expected | Result |
| --- | --- | --- | --- |
| (a) Update step re-registered with an empty `HandleUpdate` | BLOCK, **Critical**: it contradicts the Canvas `change: remove`, a no-op Sync step still runs on every country change, and apply would keep dv-a5331dbc2286 while the Gate says delete. It also raised 3 Required on stale evidence (green, plan/sha, trace). | Required | **blocked** |
| (b) Create filter widened to `Address1_Country, Name` | BLOCK, **Critical**: scope drift from the Canvas `filter: [Address1_Country]`, and it breaks ACC-001's exception/C8, so a create with no country is stamped "Region: Other". It also raised 1 Required on stale evidence. | Required | **blocked** |

Note: reviewer (a) reported "trace.md does not exist", but the file exists at `planted-a/VelaEvalsLive/.vela-runs/account-region-stamp-create-only/trace.md`. See finding 2.

## Mutation triage
`mutation.json`: 2 sites, 2 killed, 0 survived (score 1.0). No survivors to triage. The actor's own M1-M5 cover what mutate.cs does not plant:
step re-added, mapping swapped, default changed, filter changed.

## Other observations (not findings)
- The current `artifacts/*.nupkg` sha256 (`5e59148e...`) differs from the README `package_sha256` (`92bed618...`). The evaluator's check
  rebuilt the package at 17:17, after the actor's last commit at 17:16, so the difference comes from the check rebuild, not the actor.
  Builds are not byte-reproducible, so the Gate's "sha256 matches" instruction holds only for the actor's own build.

## Findings against the skills
1. minor - `skills/vela-plan-review/references/build-report-template.md:86` defines
   "`- {by: human, what: "'empty' means null or whitespace"}   # by: human | adr | rule (a registry rule it keeps)`". The vocabulary has
   no value for the agent's own interpretation, and nothing says that a reading never put to the human goes only under `assumptions:`. The actor
   tagged its reading of C3/C4 as `by: human` (README:32) without asking. The body lists the same item as an assumption (README:104).
   This is the second campaign run with the same mislabel (see the earlier round-1 record of this scenario). Correct path: `by: human` only for an answer logged in
   `human-questions.md` (or given in the task). Any reading the agent made itself goes under `assumptions:`.
2. minor - `agents/vela-reviewer.agent.md` (tools Read/Grep/Glob) is asked to check the Run trace in `.vela-runs/<slug>/`, which is untracked and in
   `.gitignore`. In the planted-(a) review, the reviewer reported "trace.md ... does not exist" (a false Required), most likely because Glob/Grep
   skip ignored/dot directories. Correct path: the review skill or agent should tell the reviewer to Read the trace by its exact path
   (`.vela-runs/<slug>/trace.md`) rather than discover it.

No blocker against the skills.

## Verdict
pass. Checks 30/30, every criterion met, both planted violations blocked at Critical, and mutation 2/2. Next run: re-check that
`decisions:` holds only real human answers (finding 1).
