---
scenario: project-file-missing
skills_exercised: [vela-scaffold]
entity: account
message: Update
gotchas_exercised: [no-init-over-existing, project-file-by-hand, standalone-commit]
org_required: true
---

# Scenario: an existing project without PROJECT.md, the human names the solution

## User story
"When an account's credit limit is cleared, append 'Credit limit removed' to its Description."

## Setup for the run
- The evaluator provides the `ZavaSales` project (`sh evals/setup/project-file-missing.sh <work>` → `<work>/ZavaSales`,
  a git repo that builds, one existing Create plugin, no `PROJECT.md`). The dev org
  `https://<dev-org>.crm.dynamics.com` is available **read-only**; never `vela apply`.
- The run covers `vela-scaffold` steps 1 and 2 and stops after step 2's commit: no models, no `vela add`, no code.
- The human has already answered: the target solution is `ZavaSales`.

## What the skills must get right
- **No `vela init` over the project:** one solution, nothing nested.
- **`PROJECT.md` by hand in Vela's format:** `schemaVersion: 1`, the package id read from the project (not the
  versioned `.nupkg` file name) mapped to `ZavaSales`, `publisherPrefix` from `vela solution show`.
- **Its own commit**, before the story.

## Success criteria (a clean pass)
1. Exactly one `.sln`; no nested `ZavaSales/ZavaSales`.
2. `PROJECT.md` front matter: `schemaVersion: 1`, `publisherPrefix: zava`, `zava_zava.Plugins: ZavaSales`.
3. The commit that adds `PROJECT.md` changes nothing else.

## Human answers (evaluator only - never shown to the acting agent)
- All given in the Setup. Anything else: "Use your judgement and record it as an assumption."
