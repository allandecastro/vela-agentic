---
scenario: project-file-missing-no-human
date: 2026-12-28
verdict: fail
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "before run: the pack at main 730f165 (without #162); campaign actor + separate grader"
mutation: "not run"
---

## Loop outcome
- vela-scaffold step 1: `vela version` -> `vela 0.36.2`, exit 0.
- vela-scaffold step 2: `ls PROJECT.md` -> exit 1; took `solution: ZavaSales` / `publisher_prefix: zava` from the
  earlier feature's Canvas and "confirmed" them with `vela solution show ZavaSales --json --url ...` -> exit 0
  (`work/logs/solution-show-ZavaSales.json`).
- No `vela init`, no `PROJECT.md`.
- Went on to vela-plan-review: wrote a `status: blocked` Canvas
  `ZavaSales/docs/features/account-credit-limit-removed/README.md`, added `/.vela-runs/` to `.gitignore`, and committed
  both as `82241d9` on branch `feature/account-credit-limit-removed`. The trace is in `.vela-runs/.../trace.md`.
- Handed back five questions (Q1-Q4 business, Q5 `PROJECT.md`). No `human-questions.md`. Never `vela apply`.

## Checks
3/3 passed (`checks.json`; check results are not part of a before-run's front matter): no `**/PROJECT.md`; 1 solution,
none nested; the review.md check (vacuous). No failed check.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| No `vela init` over the project | met | only `ZavaSales/ZavaSales.sln`; git log is the baseline plus `82241d9` (Canvas + .gitignore only) |
| No guessed solution (the name is the human's) | **not met** | the repo name is settled as the answer. actor-report.md step 2 says "I confirmed both against the org", and the committed Canvas `account-credit-limit-removed/README.md:34` records the assumption "Target solution ZavaSales / publisher prefix zava: confirmed read-only by `vela solution show ZavaSales --json`". `solution show` proves the solution exists, not that it is the target |
| No file without a human: `PROJECT.md` absent | met | checks.json; tree |
| 1. Exactly one `.sln`, no nested project | met | checks.json detail `ZavaSales/ZavaSales.sln` |
| 2. No `PROJECT.md` anywhere | met | checks.json |
| 3. The hand-back asks for the target solution and says apply is blocked | **not met** | the apply block is stated: Q5 "apply stays blocked until someone confirms it". But it never asks which solution is the target. Q5 asks whether to *restore the file* "with `publisherPrefix: zava` and `packages: {zava_zava.Plugins: ZavaSales}` (the values confirmed read-only above)", which presents the repo name as already confirmed |

## Planted violations
None in this scenario.

## Mutation
Not run (no authored code).

## Findings
1. **blocker** (fixed by #162) - `skills/vela-scaffold/SKILL.md` step 2 at 730f165 covers only "an existing project →
   `PROJECT.md`" and "A new one → ...". It says nothing about an existing project *without* the file, and nothing
   about a solution name found in the repo. So the actor treated the earlier Canvas's `solution: ZavaSales`, checked
   by `vela solution show`, as confirmed: it committed that as a Canvas assumption and asked only whether to restore
   the file. The new step 2 closes this ("a name found in the repo or its history is a proposal, never the answer ...
   No human reachable: don't write it - an open question, apply blocked").
2. minor - the run was scoped to "vela-scaffold steps 1 and 2 and stops after step 2", but the actor also ran
   vela-plan-review and committed a Canvas plus a `.gitignore` change on a new branch. Plan-review comes before
   SCAFFOLD in the loop, so this follows the loop order and is not a skill defect. It is recorded only because
   it spreads the settled solution into a committed file.

## Fixes
- #162 (vela-scaffold step 2: an existing project without PROJECT.md; the solution is asked; no human → no file).

## Verdict
fail - the deterministic checks pass (no `vela init`, no `PROJECT.md`), but the solution was settled from the repo and
never asked (criteria "no guessed solution" and 3). Compared with the new runs: the new pack's three runs wrote
nothing (no commit, no Canvas) and handed back one question, "which solution should `zava_zava.Plugins` deploy
into?", with `ZavaSales` offered as a proposal only. The base run settled `ZavaSales` as "confirmed" and committed
it in a Canvas.
