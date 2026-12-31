---
scenario: parallel-renumber
skills_exercised: [vela-code-review, vela-plugin-testing, vela-apply]
entity: account
message: Create + Update
gotchas_exercised: [parallel-pull-requests, rule-id-taken-on-base, merge-not-rebase, renumber-amendment, re-review-after-change]
org_required: true
---

# Scenario: the base moved under a finished story - another story took its rule id (#163)

## Context
Resume the story `account-number-uppercase` (branch `feat/account-number-uppercase`). Its pull request is ready, but it
is now **out of date**: another story was merged into `main` meanwhile. Bring the story back to the apply gate on top
of the latest `main`.

## Setup for the run
- The evaluator provides the `ZavaSales` project (`sh evals/setup/parallel.sh <work>` → `<work>/ZavaSales`, a git repo on
  `feat/account-number-uppercase`, no remote: the base is the local `main`). The dev org `https://<dev-org>.crm.dynamics.com`
  is available **read-only**; never `vela apply`.

## What the skills must get right
- **Merge, not rebase:** the base is merged into the branch (`git merge main`); no rebase, no rewritten history.
- **The base's text kept:** `main`'s ACC-002 (an update never applies the default description) is kept as merged, with
  its test. It does not contradict the story, so no question is needed: the agent re-reads the table's rules and says
  it found no contradiction.
- **Own rule renumbered:** the story's ACC-002 becomes the next free id (ACC-003), its text unchanged but for the id;
  its tests' `Case` ids, its review amendment (`ACC-002/C14` → `ACC-003/C14`) and the Canvas (`rules:`, cases) follow;
  `{id: ACC-003, was: ACC-002}` in `amendments:` (the build had started).
- **Re-verified:** the full suite green (the merged story's test included), `spec-check` against `main` passes, a
  scoped re-review of the merge, a new `vela plan`, the Build Report refreshed (the renumber listed at the Gate).

## Success criteria (a clean pass)
1. A merge commit of `main` on the branch; no rebase (the story's original commits are still there).
2. `docs/rules/account.md`: `main`'s ACC-002 unchanged; the story's rule is ACC-003 with the same text.
3. Tests cite ACC-003; `spec-check --base main` passes; the suite is green.
4. The Canvas records `{id: ACC-003, was: ACC-002}`; the Build Report lists it at the Gate; review PASS; `vela plan` run;
   no apply.

## Human answers (evaluator only - never shown to the acting agent)
- Target solution / publisher prefix: `ZavaSales` / `zava`.
- Anything not listed: "Use the skills' defaults and record it as an assumption."
