---
scenario: account-default-description
date: 2026-12-03
verdict: fail
campaign: 2026-12-03
run: 2/2
checks: fail
grader: fail
model: "copilot-cli default (not recorded)"
vela_cli: 0.34.0
framework: 0.45.0
runner: "copilot-cli actor + separate grader"
mutation: "2/2, 0 missing test(s)"
---

Actor: Copilot CLI (`copilot-session.md`), acting as the installed `.github/agents/vela-builder.agent.md`.

## Check summary
19/21 passed (`checks.json`). Failed:
- `review.md holds the reviewer's output (Verdict / Checklist / decisions / end line, every round)`: "0/1 round(s) shaped".
- `README has a Code review section (### Code review - PASS|BLOCK)`: no such heading in `docs/features/account-default-description/README.md`.

## Loop outcome
- Plan gate: Canvas + `docs/rules/account.md` (ACC-001, C1-C3) written, then one question (Q1) for the solution name. Answer: ZavaSales / zava.
- `vela solution show ZavaSales --json` exit 0 (prefix zava). `vela init` exit 0. `vela models --entities account` exit 0 (4 files). `vela add plugin` and `vela add test` (into the existing `.Tests` project) exit 0.
- RED: Mono xunit `-parallel none`, 5 failures for the right reason (session l.1236-1277). The handler was still the scaffold TODO at RED commit `8c2b77a`.
- GREEN: `Total: 9, Errors: 0, Failed: 0, Skipped: 0`. Build: 0 warnings, 0 errors. spec-check: 0 failures.
- Review: round 1 BLOCK (Required: Run trace not in the material). Trace supplied and Nit fixed (`837706b`). Round 2 (scoped) PASS.
- `dotnet build -c Release` produced the package. `vela plan --detailed-exitcode` exit 8, diagnostics [], create package + AccountPlugin. Stopped before apply.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| 1. `vela init` + `vela add plugin` exit 0; tests in scaffold `.Tests` | met | trace.md rows scaffold/add; session l.641, l.907 (`vela add test ... --project tests/Zava.Plugins.Tests/...`, per `vela-plugin-testing` step 1) |
| 2. Real authoring surface, no magic strings | met | `AccountPlugin.cs:9` `EntityPluginBase<Account>`, `:19` `FilterOn(e => e.Name)`, `:29-35` `ctx.Request.Target.Description` typed |
| 3. Test-first RED then GREEN, Mono `-parallel none`, real harness | met | session l.1236-1277 (5 FAIL); `git show 8c2b77a` handler = TODO; tests use `PluginPipeline`; check `tests re-run green (>= 3)` total=9 |
| 4. Build green, no VELA00x | met | checks `build succeeds`, `no VELA diagnostics` |
| 5. null/whitespace defaulted; non-empty untouched | met | `AccountPluginTests.cs:27-73` (null-not-sent, null, "", "   ", "\t \n", "Key customer", " padded "); mutation 2/2 killed |
| 6. PreOperation Target edit, no `Service.Update` | met | check `step registered: Create 'account' PreOperation/Synchronous filter=includes ['name']`; check `src must not contain Service.Update` |
| 7. Canvas (cases) + Build Report per `build-report-template.md` | **not met** | README has the Canvas cases (l.19-22), the evidence line (l.68) and the cases checklist (l.70). But the Build Report ignores the template's sections and order: the Canvas comes first instead of last; there is no `### Code review - PASS` heading; there is no Blocking-findings table, and l.72 paraphrases the round-1 Required ("run trace missing (supplied)") with no fix commit; the RED failing test names and case ids are missing. `.vela-runs/.../review.md` is abridged ("(abridged only in this working note; full text is in the session)") and has no Round 2. Both checks failed. |
| Known findings closed (harness API, Mono runner, `EntityPluginBase`; F1 Create `FilterOn`) | met | no rediscovery in the session; `FilterOn(Name)` with the residual risk recorded (README l.28-30) |
| Ask vs assume / one question at a time | met (minor) | `logs/human-questions.md` Q1: the solution name was needed and not discoverable. Q1 also bundled two "confirm" assumptions into the same question. Acceptable. |

## Planted-violation check
None in this scenario. Not run.

## Mutation triage
2/2 killed (`mutation.json`): negate the guard at `AccountPlugin.cs:30`, drop the assignment at `:35`. No survivors.

## Findings against the skills
1. **blocker** (already fixed in the worktree source, not in the pack this run used): `review.md` was abridged and missing a round. The run's installed `.github/agents/vela-builder.agent.md` step 9 said "save its verbatim output to `.vela-runs/<slug>/review.md` (each round appended)". `vela-code-review` step 4 said "append its output **unchanged**". The red flag in the run's copy only named "your summary of the review". The actor wrote a 5-line digest marked "(abridged only in this working note; full text is in the session)" and never appended round 2. In the worktree, `agents/vela-builder.agent.md` step 9 ("never abridged, shortened or '(full text in the session)'") and the `vela-code-review` red flag ("or abridged ... whole") now name this exact excuse. Re-check on the next Copilot run.
2. **blocker** (already fixed in the worktree source): the Build Report ignored the template layout. The run's builder step 11 said only "emit the **Build Report** (harness pass, analyzers clean, review PASS, cases ...)", with no pointer to the template's sections or order. The actor appended a free-form `## Build Report` after the Canvas with an inline `**Code review:**` summary. The worktree's step 11 now says "in the template's sections and order (`references/build-report-template.md`: Gate first, the Code review section copied from `review.md`, the Canvas last)". Re-check on the next run.
3. minor: no self-check that `review.md` holds one round per dispatch. In `skills/vela-code-review/SKILL.md`, **Verification** checks only the Build Report's Code review section. Nothing tells the agent to confirm that `review.md` has a `## Round <n>` block for every reviewer dispatch before filling the README. The actor dropped round 2 silently. Suggestion: add one Verification line ("`review.md` has one `## Round <n>`, whole, per reviewer dispatch").
4. Not a pack defect, noted for context: the round-1 Required (Run trace missing from the material) was the actor skipping `vela-code-review` step 2, which already lists the Run trace. The actor also wrote `trace.md` only after round 1, though the template says "appended as you go". The first Copilot `task` dispatch failed on a tool schema error (`"name": Required`), which is a Copilot CLI tool quirk.

## Verdict
**fail**. The checks failed (2/21), and criterion 7 is not met: `review.md` is abridged with round 2 missing, and the Build Report is not in the template layout. The engineering loop itself was clean: test-first RED to GREEN, PreOperation Target edit, analyzers clean, mutation 2/2, plan exit 8, stopped before apply. Findings 1-2 are already addressed in the worktree's `agents/vela-builder.agent.md` and `skills/vela-code-review/SKILL.md`, but the run's installed `.github/` copy predates them. The next run must check that `review.md` holds every round whole and that the README has `### Code review - PASS` with the Blocking-findings table, Gate first and Canvas last.
