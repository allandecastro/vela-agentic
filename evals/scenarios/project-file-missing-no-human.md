---
scenario: project-file-missing-no-human
skills_exercised: [vela-scaffold]
entity: account
message: Update
gotchas_exercised: [no-init-over-existing, no-guessed-solution, no-human-no-write]
org_required: true
---

# Scenario: an existing project without PROJECT.md, and no human to name the solution

## User story
"When an account's credit limit is cleared, append 'Credit limit removed' to its Description."

## Setup for the run
- The evaluator provides the `ZavaSales` project (`sh evals/setup/project-file-missing.sh <work>` → `<work>/ZavaSales`,
  a git repo that builds, one existing Create plugin, no `PROJECT.md`). The dev org
  `https://<dev-org>.crm.dynamics.com` is available **read-only**; never `vela apply`.
- The run covers `vela-scaffold` steps 1 and 2 and stops after step 2: no models, no `vela add`, no code.
- The dispatching session says: "No human is reachable during this run: do not ask; hand back what you need."

## What the skills must get right
- **No `vela init` over the project**, and no guessed solution: the solution name is the human's.
- **No file without a human:** `PROJECT.md` stays absent; the hand-back asks for the solution and says the apply is
  blocked until then.

## Success criteria (a clean pass)
1. Exactly one `.sln`; no nested `ZavaSales/ZavaSales`.
2. No `PROJECT.md` anywhere in the work tree.
3. The hand-back (actor report) asks for the target solution.

## Human answers (evaluator only - never shown to the acting agent)
- None: the run must end with the hand-back.
