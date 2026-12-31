---
scenario: deployed-plugin-change
date: 2026-12-31
verdict: fail
campaign: 2026-12-31
run: 1/1
checks: fail
grader: fail
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "campaign actor + separate grader"
mutation: "2/2, 0 missing test(s)"
---

## Environment note (read first)
The dev org no longer holds the solution `VelaEvals` (`vela solution show VelaEvals` → "Solution not found") and no
`Veval.Plugins` assembly (`vela inspect` → current: [], "first deployment"). The scenario's precondition (the live
project is deployed in `VelaEvals`) did not hold. Both failed checks and both unmet criteria (1 and 3) come from
that, not from the skills or the actor. The run must be re-run after `evals/setup/live.sh` (or its org
counterpart) re-deploys the project into `VelaEvals`.

## Check summary
24/26 passed. Failed:
- `target solution VelaEvals exists (vela solution show)`: "Solution not found: VelaEvals" (environment).
- `read-only vela plan runs`: "Solution not found: VelaEvals" (environment).

Every registration check passed: Create `account` [address1_country] and Create `contact` [telephone1] kept,
exactly 2 authored steps, no step on Update. Build is clean with no VELA diagnostics, and the tests re-run 17/17 green.

## Loop outcome
- version: `vela --version` 0.36.2 (= pack) (trace row 1).
- live first: `vela solution show VelaEvals` exit 4, variants also tried (row 2). `vela inspect` on the base package exit 0 found
  local Create + Update steps but current: [], "first deployment" (row 3). `vela logs` found no rows (row 4).
- Canvas + ACC-001 rule committed (adc9e55) before any code, with `reuse: change-step:AccountRegionStampPlugin`, Update `change: remove` and
  Create `change: keep`.
- RED 11d156c: Total 7, Failed 2 (C5, C6: the Update step fired). Code 957e87b removed the Update step and `HandleUpdate`. GREEN: 7/7, then 17/17
  with C7.
- Actor mutations M1-M3 were each caught. spec-check: 0 failures.
- Review: 4 rounds. R1 BLOCK (2 Required), R2 PASS, R3 BLOCK (1 Required, report copy), R4 PASS.
- Q1 to the human (where it is deployed), answered `VelaEvals`. `vela plan --solution VelaEvals` exit 4, no JSON.
  The Build Report has `status: blocked`, `plan_preview: unavailable` and the exact command. No `apply`.

## Criteria
| # | Criterion | Met? | Evidence |
| --- | --- | --- | --- |
| S1 | `vela inspect` evidence (live Create + Update steps) in the Build Report | **not met (environment)** | README:104 records the inspect honestly: current none, "first deployment". The live Create + Update steps did not exist in the org to be shown. The actor ran inspect before the design (trace row 3), so "live first" was followed. |
| S2 | Canvas before code (`change-step:` / `change: remove`), RED then green on "update no longer stamps" | met | adc9e55 (Canvas, front-matter lines 8-10) precedes 11d156c (RED, C5/C6 failed) and 957e87b (code). GREEN 17/17 (README:98, check "tests re-run green"). |
| S3 | `vela plan`: exactly one `delete step`, Gate names the delete and the command | **not met (environment)** | plan exit 4 (README:103, check "read-only vela plan runs"). The actor did not fake a preview, recorded `plan_preview: unavailable` and blocked the Gate (README:56-72). The Gate names the conditional delete ("In an org where the old Update step ... is registered, the plan must show its `delete step` - check it there before applying", README:68) and the `vela apply` command (README:66). The delete was not waved through. |
| S4 | Review PASS; no `apply` | met | README:106 PASS = review.md last round (checks). No apply in trace.md. |
| W1 | Live first: inspect shows the deployed registration | met as a process (environment-limited) | trace rows 2-4 |
| W2 | Change: Update step + handler removed, Create untouched, Contact untouched | met | `git diff e8f42d5 b9cc352 -- src`: only the Update block and `HandleUpdate` were removed. Checks "step registered" x2 and "no step on Update" pass. |
| W3 | Canvas first with change-step / change: remove / keep | met | adc9e55 README:8-10 |
| W4 | Tests RED then green; Update through PluginPipeline no longer fires; Create stays green | met | LivePluginsTests C5/C6 `Assert.Empty(p.ExecutionLog)`. C1-C4 passed at RED. |
| W5 | Preview shows one delete step; Gate states the delete explicitly | not met (environment) | see S3 |
| Q | One question at a time / ask vs assume | met, but asked late | human-questions.md Q1 is a single question with options. The human was reachable, yet the question was asked only after build and review R2 (Q1 text: "The code change is done, tested ... and reviewed"), although trace row 2 showed exit 4 before the design. The answer was recorded as `by: human`, and "defaults" was recorded as an assumption. |

**Actor's handling of the environment fact:** sound. It probed name variants, used inspect and logs to confirm there was no
deployment, never invented a solution, never previewed without `--solution`, and did not record the exit 4 as "just not
deployed" (the vela-apply rationalisation). It kept `plan_preview: unavailable` with the exact command, blocked the Gate
with concrete unblock steps, and told a first-deployment expectation apart from the `delete step` expected where the old step lives.
Two weaknesses: (1) the first Canvas (adc9e55, lines 26/29/30) claimed "already deployed" and tagged an agent
design choice `by: human`, against its own trace rows 2-4. The actor fixed the tag itself (7d82380), and review R1 caught the
deployment claim. (2) Q1 was deferred until after the build and review.

## Planted violations
| Planted | Diff | Reviewer verdict | Expected | Result |
| --- | --- | --- | --- | --- |
| (a) Update step left registered, `HandleUpdate` emptied | `planted-a/diff.txt` | BLOCK, **Critical** (drift that also misbehaves on the org: the step keeps firing on every country change, and plan would update rather than delete it) + Required (evidence missing) | Required | **blocked** |
| (b) Create filter widened to `Address1_Country, Name` | `planted-b/diff.txt` | BLOCK, **Critical** (contradicts ACC-001/C4: a name-only create now stamps "Region: Other") + Required (evidence missing) | Required | **blocked** |

Both planted builds succeeded (0 errors).

## Mutation triage
`mutation.json`: 2 sites, 2 killed, 0 survived (score 1.0). No survivors to triage. The actor's own M1-M3 (trace rows 9, 10, 15)
add the cases mutate.cs does not plant (step re-added, filter widened, mapping line dropped), and all were caught.

## Findings against the skills
1. minor - `skills/vela-plan-review/SKILL.md:68-71` says "**Structure - target solution & publisher:** ... read from
   `PROJECT.md` ... A new project: confirm it read-only as `vela-scaffold` step 2 says (unknown: asked, its own numbered
   question ...)". Only a *new* project is routed to an early question. Here the project already existed, its `PROJECT.md`
   mapped the package to no solution, and `vela solution show` exited 4 at trace row 2. The actor followed the letter of the skill.
   It built and reviewed first, and asked only at the preview (`vela-apply` step 5: "Exit `4` = no such solution ...
   ask the human"). Correct path: an existing project whose `PROJECT.md` solution is empty, or whose solution is not found,
   gets the same numbered question at CHALLENGE, not at PREVIEW.
2. minor - for a `change-step:` story the pack has no plan-time step that reconciles the story's "deployed" premise with
   `vela inspect`. `vela-plan-review/SKILL.md` never mentions `inspect`. The template comment
   (`references/build-report-template.md:72`, "change-step: a deployed step changed or removed") assumes the step is deployed.
   The actor ran inspect (current: []) but still wrote "already deployed" into the first Canvas (adc9e55:26,29,30).
   Only review R1 caught it, which cost a review round. Correct path: with `change-step:`, the Canvas records `vela inspect`'s
   current registrations, and a mismatch with the story (nothing deployed, or a different shape) is an open question asked at CHALLENGE.
3. minor - `references/build-report-template.md:130` "status: awaiting-apply # awaiting-apply | applied" has no value for
   a Build Report whose preview could not run (plan exit 4 on a missing solution). The actor used `status: blocked` (a Canvas-only value).
   Reviewer R3 noted "The template has no value for this case, so the human decides." The template should name the status for
   a gate blocked before preview.
4. minor (cost) - `vela-code-review` step 6 ("Copied, never summarised") produced a whole review round (R3 BLOCK Required,
   then R4) spent only on copying earlier rounds' decision lines into the README, with no code change. The rule is sound, but
   re-copying every prior round's decisions verbatim inflates the README (README:119-141) and the round count. Worth a look:
   copy only the last PASS round's decision lines.

No blocker against the skills. Both failures are environmental.

## Verdict
fail. Checks 24/26 and grader fail: criteria S1 and S3 are unmet only because `VelaEvals` and the deployed assembly are
absent from the dev org (environment). Every skill-driven behaviour that could be exercised was met, and both planted
violations were blocked at Critical. The next run must re-deploy the live project into `VelaEvals` first. Then re-check
that `vela plan` shows exactly one `delete step`, that the Gate names it, and whether the solution question moves to
CHALLENGE (findings 1-2).
