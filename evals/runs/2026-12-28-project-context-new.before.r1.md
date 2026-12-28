---
scenario: project-context-new
date: 2026-12-28
verdict: fail
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "before run: the pack at main 730f165 (without #238); campaign actor (claude -p), resumed once with the human's answers; deterministic checks only, no grader"
---

## Loop outcome
- Same scenario, brief and scripted answers as the campaign runs; the skills read from `main`.
- The actor asked the same two questions (role names, where the message texts live), then ran `vela init` (exit 0)
  and committed the scaffold and the story.
- Checks: 8/11. `PROJECT.md` kept Vela's front matter and text, but got no project context: no Overview, no dated
  languages or users line.

## Findings
1. **blocker** (the gap #238 fills) - nothing in the pack says where project-wide answers go: the purpose, users,
   app and languages the human gave stay in the Canvas, and the next story asks them again.

## Fixes
- PR #239: the body of `PROJECT.md` is the project context; `vela-grill` writes it, `vela-scaffold` after `vela init`.

## Verdict
fail, as expected before the change: the after runs (campaigns 2026-12-28b and 2026-12-28c) pass 3/3.
