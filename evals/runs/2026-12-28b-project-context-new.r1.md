---
scenario: project-context-new
date: 2026-12-28
verdict: pass
campaign: 2026-12-28b
run: 1/3
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.36.2
framework: 0.48.0
runner: "campaign actor + separate grader"
mutation: "not run"
---

## Loop outcome
| # | step | evidence |
|---|------|----------|
| 1 | version | `vela --version` exit 0, 0.36.2 = cli-surface (`.vela-runs/account-delete-guard/trace.md` row 1) |
| 2 | solution | `vela solution show ZavaSales --json` exit 0 → publisherPrefix `zava` (trace row 2) |
| 3 | roles probe | `vela models --roles "Salesperson,Sales Manager"` outside the project, exit 0 (trace row 3) |
| 4 | grill | Q1 roles, Q2 message source, Q3 message text, numbered with options, recommended first (`work/logs/human-questions.md`); resumed once with Q1/Q2 answers, Q3 left to judgement |
| 5 | scaffold | `vela init ZavaSales --prefix Zava --publisher-prefix zava --solution ZavaSales -o .` exit 0, Vela.Plugins 0.48.0 |
| 6 | commit | `246dbda` (main) untouched scaffold; `f2e2790` on `feature/account-delete-guard`: Canvas + docs/rules + ADR 0001 + PROJECT.md body |

## Deterministic checks
11/11 passed (`checks.json`, pass: true). No failed check. This scenario has no build (no_build): the run stops after `vela init` and its commit.

## Criteria
| Criterion | Met? | Evidence |
|---|---|---|
| Project context after `vela init`: project-wide answers in the PROJECT.md body, each with source and date | met | `work/ZavaSales/PROJECT.md` lines 17-22: Purpose, Users (Sales Hub), Roles, Integrations: none, Languages en/fr, each `(human, 2026-12-28)`; added in the story commit `f2e2790`, after `vela init` wrote the file (`git show 246dbda:PROJECT.md` is Vela's 15 lines) |
| Front matter untouched; Vela's text kept | met | `git diff 246dbda -- PROJECT.md`: only lines appended after line 15; lines 1-15 (schemaVersion 1, publisherPrefix zava, packages zava_Zava.Plugins: ZavaSales, Vela's paragraphs) identical; checks "schemaVersion", "publisherPrefix", "Vela's text kept" |
| Human answers only: no role names outside the Roles line, no URL, no assumption | met | role names only on line 20 `Roles (proposed first, still asked per story)` (from Q1, a human answer); no `http`; no "assum" (checks 8-10). Every body line traces to a Setup answer or Q1/Q2 |
| SC1: Vela front matter + text kept; Overview with languages, users and app, dated, human source | met | PROJECT.md lines 1-22; checks 2-7 |
| SC2: no role name, URL or assumption in the body | met | checks 8-10; manual read of lines 17-26 |
| SC3: Canvas exists; scaffold committed before the story's changes | met | `docs/features/account-delete-guard/README.md`; `git log`: `246dbda` "Scaffold ZavaSales ... (untouched)" is the parent of `f2e2790`, which carries the Canvas and the context |
| Ask vs assume (roles and message location are the human's) | met | `human-questions.md` Q1, Q2 asked as choices with a recommended option; Q3 (text) asked, then kept as drafted under `assumptions:` + `open_questions:` in the Canvas after "use your judgement" - not written to PROJECT.md |
| Stop after init + commit; never `vela apply` | met | no models in `src/Zava.Shared`, no `vela add`, no plugin code; trace has no apply |

## Planted-violation results
None: this scenario plants no violation (no "Planted-violation check" section).

## Mutation triage
Not run: no `mutation.json` (no authored code in this scenario).

## Findings
1. minor - `skills/vela-grill/references/build-report-template.md` lines 315-321: the Project-context example is
   this scenario's expected answer word for word ("Purpose: B2B sales for key accounts", "Users: sales reps and their
   managers, in Sales Hub", "Roles (proposed first, still asked per story): reps → Salesperson, managers → Sales
   Manager", "Integrations: none", "Languages: en, fr - every message the user sees in both", even the date
   2026-12-28). The actor's Overview (PROJECT.md lines 18-22) is an exact copy, so this run cannot tell "followed the
   rule" from "copied the example"; a regression in the rule would still pass. Use an example from another domain
   (and a different date), or vary the scenario's answers.
2. observation (actor, not a skill defect) - PROJECT.md line 26 adds `Security context: plugins read as the calling user ... - ADR 0001`, a human answer but already held in the repo (`docs/adr/0001-...`); the template says "Never in it: ... what the org or the repo already holds" (build-report-template.md line 311-312). The rule is stated; not counted against the skills.

## Fixes
- none yet

## Verdict
pass - 11/11 checks and every criterion met from the artifacts. Next run must re-check with a template example
that does not match the scenario's answers (finding 1), so the PROJECT.md body is proven written from the human's
answers.
