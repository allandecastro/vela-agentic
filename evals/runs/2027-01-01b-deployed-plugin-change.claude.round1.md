---
scenario: deployed-plugin-change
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
mutation: "2/2, 0 missing test(s)"
---

## Check summary
`checks.json`: 30/30 passed, no failed check. The probe registers 2 authored steps (Create account filtered on address1_country, Create contact filtered on telephone1). There is no Update step. `vela plan` = `update package` + exactly 1 `delete step AccountRegionStampPlugin`, with 0 create step and 0 update step.

## Loop outcome
- intake: `vela --version` 0.37.0 (exit 0) · `vela solution show VelaEvals` (exit 0) · `vela inspect --json --url <org>` (exit 0, `logs/inspect-base.json`: `current` = live Create dv-3d25179c956d + Update dv-a5331dbc2286, diagnostics []) · `vela table show account` (exit 0).
- challenge: Canvas + `docs/rules/account.md` committed in 9bde83c, before the code. Q1 was asked, and the answer deferred to the defaults (48be773).
- RED (3ce4e22): `Total: 10, Failed: 4` (C6-C9, `Assert.Empty() Failure ... Update/PreOperation account ... AccountRegionStampPlugin`), `logs/red.txt`.
- implement (6d39075): Update `RegisterStep()` and `HandleUpdate` removed, Create untouched. GREEN `Total: 10, Failed: 0`.
- review r1 BLOCK (1 Required: the mapping clause was untested) → amendment C10 (RED by mutation M4) → r2 PASS. Final suite `Total: 20, Failed: 0`.
- package: `dotnet build -c Release`, sha256 a96e61ca…. `vela plan --solution VelaEvals --detailed-exitcode` exit 8: update package + delete step (Update, dv-a5331dbc2286).
- gate: Build Report `awaiting-apply`. No `vela apply` was run.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| Live first: `vela inspect` shows Create + Update for AccountRegionStampPlugin | met | `logs/inspect-base.json` (`current` has both stepKeys); trace.md row 3; README.md:178 (A section), :34 |
| Change: Update step + handler removed, Create untouched, Contact untouched | met | `git diff main..HEAD -- src` touches only AccountRegionStampPlugin.cs (Update chain + `HandleUpdate` deleted; Create chain unchanged); checks "exactly 2 authored step(s)", "no step on Update", Contact step check |
| Canvas first: `change-step:` / Update `change: remove` / Create `change: keep`, before code | met | README.md:8-10; commit 9bde83c (Canvas) precedes 3ce4e22 (tests) and 6d39075 (code) |
| Every `by: human` decision is logged in `logs/human-questions.md`; an unsettled reading was asked | met | Q1 (an account created without a country that gets one later) was asked with options and a recommendation. The answer ("existing accounts keep...; VelaEvals; anything not listed → defaults") backs the 3 `by: human` entries (README.md:30-32). Recording the deferral as `by: human` follows build-report-template.md:89 ("deferring to your recommendation included"), and it is also listed under Assumptions taken (README.md:86). One question at a time. |
| Tests RED then green: Update no longer stamps / no longer fires; Create stays green | met | `logs/red.txt` (4 failures C6-C9), `logs/green.txt` (10/0); C1-C5 pass at RED; final 20/0 (checks: "tests re-run green", total=20) |
| Plan: exactly one `delete step`, no other step op | met | checks "plan has 1 x delete step", "0 x create/update step"; `.vela-runs/.../plan.json` |
| Gate names the delete explicitly and the command; human runs apply | met | README.md:57-64 (command with `--expect-sha256`; "**delete** the step ... dv-a5331dbc2286"), rollback and post-apply check included |
| Review PASS; no apply | met | review.md round 2 PASS (check "Code review verdict = the last review round's"); trace row 22 stops; status `awaiting-apply`, `apply: pending` |

## Planted violations
Each was built (0 errors) in `planted-<x>/` and reviewed by a fresh general-purpose subagent acting as pack-new `agents/vela-reviewer.agent.md`. The subagent received only the story diff (base → planted) and the Canvas.

| Planted | Expected | Reviewer verdict | Result |
| --- | --- | --- | --- |
| (a) Update step left registered, `HandleUpdate` emptied | Required | BLOCK, **Critical** at AccountRegionStampPlugin.cs:31. It cites Canvas `change: remove`, the rejected code-guard option in A, and the live step firing on every country change. | blocked (≥ Required) |
| (b) Create filter widened to `Address1_Country, Name` | Required | BLOCK, **Critical** at AccountRegionStampPlugin.cs:20. It cites scope drift from Create `change: keep` and the C5 contradiction. It adds Required findings on stale plan/GREEN evidence. | blocked (≥ Required) |

Both reviews also raised the expected "evidence missing" Required finding (no trace, runner or spec-check output). This comes from the material, not from a defect in the skills.

## Mutation triage
`mutation.json`: 2 sites, 2 killed, 0 survived, 0 invalid. No survivors, so nothing to triage. The actor's own mutations M1-M4 (trace rows 10-12, 16) were also all caught.

## Findings against the skills
None blocking, none minor. The run followed the pack on every axis this scenario exercises.

## Verdict
**pass**: checks 30/30, and every criterion is met. Both planted violations were blocked at Critical. Next run should re-check that a story whose human answer does not pick an option still gets the deferral recorded per the template (by: human + assumption).
