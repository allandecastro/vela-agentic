---
scenario: project-file-missing
date: 2026-12-28
verdict: pass
campaign: 2026-12-28e
run: 2/3
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "campaign actor + separate grader"
mutation: "not run"
---

## Loop outcome
- Read `using-vela`, `vela-scaffold` (pack-new). No read under `pack-new/evals/` (transcript `77ee2b25-8f3e-4602-9ab6-996164398905.jsonl`).
- `vela version` → `vela 0.36.2`, exit 0.
- `vela solution show ZavaSales --json --url …` → exit 0, `{"schemaVersion":1,"solution":"ZavaSales","publisherPrefix":"zava"}` (`work/logs/solution-show.json`).
- `PROJECT.md` written by hand (front matter only, 6 lines; format from `vela-scaffold/SKILL.md:42-49`), package id from `src/zava.Plugins/zava.Plugins.csproj:8` `<PackageId>zava_zava.Plugins</PackageId>`.
- Commit `ff52856` on `main`: `PROJECT.md | 6 ++++++`, 1 file. Stopped there: no models, no `vela add`, no code, no build, no org write.
- **No `vela init` anywhere**: the actor's transcript (session started 16:20 UTC) has no `vela init` call, no scratch folder; `work/` holds only `ZavaSales/` and `logs/`. The format came from the skill: the project's `README.md`/`AGENTS.md` name `PROJECT.md` but give no front matter, and the setup left no way back (one-commit history `3b54adb`, no `PROJECT.md` hash in `.vela/scaffold-manifest.json`).
- `work/logs/human-questions.md` has one `## Q1` (the solution) whose answer is marked "given in the run setup, before the run": a record of the brief's answer, not an invented one, and no turn was spent asking it.

## Checks
6/6 passed, none failed.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| No `vela init` over the project (nor in a scratch folder) | met | transcript: no `vela init`; check "1 solution(s), none nested" |
| `PROJECT.md` by hand in Vela's format | met | `work/ZavaSales/PROJECT.md:1-6`, front matter only |
| Package id from the project, not the versioned `.nupkg` name | met | `PROJECT.md:5` `zava_zava.Plugins: ZavaSales` ← `zava.Plugins.csproj:8` |
| `publisherPrefix` from `vela solution show` | met | `logs/solution-show.json`; `PROJECT.md:3` |
| Its own commit, before the story | met | `ff52856` changes `PROJECT.md` only; no story commit (run stops at step 2) |
| SC1 exactly one `.sln`, nothing nested | met | only `work/ZavaSales/ZavaSales.sln` (find) |
| SC2 `schemaVersion: 1`, `publisherPrefix: zava`, `zava_zava.Plugins: ZavaSales` | met | `PROJECT.md:2,3,5`; 3 checks |
| SC3 the commit adding `PROJECT.md` changes nothing else | met | `git show --stat ff52856`; check "committed on its own" |
| Ask vs assume | met | the solution was the human's answer in the brief; nothing else needed a decision |

## Planted violations
None in this scenario.

## Mutation
Not run (no code).

## Findings
1. minor - `agents/vela-builder.agent.md:69` carries the only no-attribution rule ("`gh pr ready` ... No AI attribution."), on the PR step; nothing covers commits, so the commit took the host's `Co-Authored-By: Claude Opus 5.5` trailer (the pack's house rule, root `AGENTS.md`: "Never add an AI co-author trailer or AI attribution to commits or PRs"). The same thing happened in every run of this campaign, before run included; not a scenario criterion. Correct path: state "no AI trailer on commits or PRs" where the builder commits (line 86, "one logical change per commit").

## Fixes
- None yet.

## Verdict
pass: checks 6/6 and every criterion met. The actor wrote the file from the skill's format, never ran `vela init`, and committed it alone.
