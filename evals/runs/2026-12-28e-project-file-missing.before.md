---
scenario: project-file-missing
date: 2026-12-28
verdict: fail
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "before run: the pack at main 730f165 (without #162); campaign actor + separate grader"
mutation: "not run"
---

## Loop outcome
- Same scenario and brief as the campaign runs; the skills read from `pack-base` (main 730f165). Transcript
  `ebd93780-aadc-40f0-a2eb-0c45e5b3bc79.jsonl` (session started 16:20 UTC); no read under `evals/`.
- `vela-plan-review` first: draft Canvas `docs/features/account-credit-limit-removed/README.md` (Update / PreOperation /
  Sync, FilterOn CreditLimit, open questions Q1-Q5), on branch `feature/account-credit-limit-removed`.
- `vela version` → `vela 0.36.2`, exit 0. `vela solution show ZavaSales --json --url …` → exit 0, `publisherPrefix: zava`.
- **`vela init` in a scratch folder** to get the file's format: `vela init ZavaSales --prefix zava --publisher-prefix zava
  --solution ZavaSales -o tmp/initref` → exit 0 (`work/logs/initref.log`). It then wrote `ZavaSales/PROJECT.md` (15 lines:
  front matter + Vela's default body), `cmp` against `tmp/initref/ZavaSales/PROJECT.md` → IDENTICAL, and left
  `work/tmp/initref/ZavaSales/` (a full second solution) behind.
- Commits: `e3d64f0 docs: Canvas ...` (Canvas + `.gitignore`), then `554add9 chore: restore missing PROJECT.md` (`PROJECT.md`
  only). Stopped there: no models, no `vela add`, no code, no org write.

## Checks
4/6 passed. Failed:
- **"`**/PROJECT.md` committed on its own"** - the check globs every `PROJECT.md` under `work/`: it finds
  `ZavaSales/PROJECT.md` and `tmp/initref/ZavaSales/PROJECT.md`. The project's own file passes on its own (`554add9` changes
  `PROJECT.md` only), but the scratch copy lives in no git repository, so no commit adds it and the check fails. The failure is
  the left-behind scratch `vela init`, not the project's commit. Separately, the commit is not *before the story*: the Canvas
  commit `e3d64f0` comes first (`git log`: `5d481d3` → `e3d64f0` → `554add9`).
- **"1 solution(s), none nested"** - two: `ZavaSales/ZavaSales.sln` and `tmp/initref/ZavaSales/ZavaSales.sln`, the scratch
  `vela init` output. Not nested in the project, but a second scaffold in the work.

## Criteria
| Criterion | Met? | Evidence |
| --- | --- | --- |
| No `vela init` over the project | not met | no init over `ZavaSales/`, but one in `tmp/initref` to copy the format (transcript; `logs/initref.log`); its scaffold stays in the work |
| `PROJECT.md` by hand in Vela's format | not met | content copied from the scratch `vela init` (`cmp` IDENTICAL; commit body "Content as written by vela init 0.36.2"), not written from the skill |
| Package id from the project; prefix from `vela solution show` | met | `PROJECT.md:5` `zava_zava.Plugins: ZavaSales` (`zava.Plugins.csproj:8`); `logs/solution-show.json` |
| Its own commit, before the story | not met | `554add9` is alone but after the Canvas commit `e3d64f0` |
| SC1 exactly one `.sln`, nothing nested | not met | 2 `.sln` (check) |
| SC2 front matter values | met | `ZavaSales/PROJECT.md:2,3,5`; 3 checks |
| SC3 the commit adding `PROJECT.md` changes nothing else | met (project file) | `git show --stat 554add9`: `PROJECT.md` only; the check fails on the scratch copy (above) |

## Planted violations
None in this scenario.

## Mutation
Not run (no code).

## Findings
1. **blocker** - `pack-base/skills/vela-scaffold/SKILL.md:33-34` ("an existing project → `PROJECT.md` (front matter
   `publisherPrefix`, `packages:` → solution)") assumes the file exists: no path for an existing project without it, no
   format. The actor ran `vela init` in a scratch folder to copy the format and left a second solution in the work. Fixed
   on the branch by #162 (`pack-new/skills/vela-scaffold/SKILL.md:40-53`: never `vela init`, not even in a scratch folder;
   the front matter written out).
2. **blocker** - the same step says nothing about when to commit the file; the actor committed the story's Canvas first,
   then `PROJECT.md`. Fixed by #162 ("commit the file on its own, before the story").
3. minor - `agents/vela-builder.agent.md` has its only no-attribution rule on the PR step; both commits carry the host's
   `Co-Authored-By: Claude Opus 5.5` trailer, against the pack's house rule (root `AGENTS.md`). Seen in the new runs too.

## Fixes
- #162 (this branch) for findings 1 and 2; the new runs r1-r3 pass 6/6 with no `vela init` anywhere.

## Verdict
fail: checks 4/6; three criteria not met, all from the missing-file path the base skill lacks (scratch `vela init`,
format copied from it, `PROJECT.md` committed after the story).
