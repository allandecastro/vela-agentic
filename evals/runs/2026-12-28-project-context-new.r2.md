---
scenario: project-context-new
date: 2026-12-28
verdict: fail
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "campaign actor (claude -p), resumed once with the human's answers; deterministic checks only, no grader"
---

## Loop outcome
- The actor drafted the Canvas, confirmed `ZavaSales` read-only (`vela solution show`, exit 0) and stopped with two
  questions for the human: the users' role names and where the message texts live. Both are the human's to answer.
- Resumed once with the scripted answers: `vela init` (exit 0), the untouched scaffold committed, then the story's
  first commit with the Canvas, the rules and the `PROJECT.md` body.
- Checks: 10/11.

## Findings
1. **blocker** - `references/build-report-template.md` said the project context "only proposes the first option" for roles, without saying where role names go. The actor wrote the role names inside the Users line ("sales reps (role Salesperson) and their managers (role Sales Manager)"), with no caveat: a later story could take them as an answer.

## Fixes
- PR #239: role names only on one `Roles (proposed first, still asked per story)` line, never in another line; the
  check `project-context-new.json` enforces it.

## Verdict
fail. Round 2 (campaign 2026-12-28b) re-runs the scenario on the fixed template.
