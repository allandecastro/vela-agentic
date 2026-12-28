---
scenario: project-context-reuse
date: 2026-12-28
verdict: pass
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "before run: the pack at main 730f165 (without #238); campaign actor (claude -p); deterministic checks only, no grader"
---

## Loop outcome
- Same setup (a seeded project context and a team paragraph in `PROJECT.md`), no human reachable.
- The Canvas ends `blocked` / `needs-input`; it reads the languages from `PROJECT.md` ("PROJECT.md: every message in
  both") and asks only where the texts live and their wording.
- Checks: 8/8, `PROJECT.md` byte-for-byte unchanged.

## Findings
- None against the skills. The body is read either way: an agent reads the whole `PROJECT.md`.

## Verdict
pass. This scenario does not separate before from after: what #238 adds is the writing side (where, what, by whom),
which `project-context-new` measures (before: fail 8/11; after: 3/3 pass twice).
