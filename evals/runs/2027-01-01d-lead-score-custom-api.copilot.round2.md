---
scenario: lead-score-custom-api
date: 2027-01-01
verdict: pass
campaign: 2027-01-01d
run: 1/1
checks: pass
grader: pass
model: claude-opus-5-5
vela_cli: 0.37.0
framework: 0.49.0
runner: "campaign actor + separate grader"
mutation: "5/5, 0 missing test(s)"
---

## Check summary
`checks.json`: **25/25 passed**, no failed check. Highlights: one global custom API
`zava_CalculateLeadScore`, `function=False bound=False in=['String'] out=['Int32']`; no dotted name; 0 steps;
build clean, no VELA diagnostics; 21 tests re-run green; review.md 2/2 rounds shaped, last round PASS; the one
Required in the Blocking findings table; `vela plan` runs read-only and creates only the custom API + package.

## Loop outcome
- using-vela → vela-custom-api → vela-plan-review loaded (copilot-session.md:56, :99, :123).
- Q1 (logs/human-questions.md): three numbered decisions, each with options and a proposed default
  (solution, domain match, what counts as empty/invalid). Independent decisions in one turn - allowed by
  `vela-grill` ("independent decisions may share a turn"). Answered; the rest recorded as assumptions.
- Canvas committed first (`b2a232a Add lead score Canvas`), then scaffold, `90b9501 RED`, `2063575 Implement`.
- `vela solution show ZavaSales` exit 0; `vela init ... --publisher-prefix zava --solution ZavaSales`; no models (no table).
- `vela add customapi CalculateLeadScore --prefix zava --global --action --in email:string --out leadScore:int`;
  `vela add test CalculateLeadScore --kind customapi` (copilot-session.md:951).
- RED: `Total: 19, Errors: 0, Failed: 16` (logs/red.txt); GREEN 19/19, then 21/21 after the review fix.
- Review round 1 BLOCK (1 Required: `@` guard tested at the trailing end only); 2 tests added; round 2 PASS.
- Release build → `artifacts/zava_Zava.Plugins.1.0.0.nupkg`; `vela plan ... --detailed-exitcode` exit 8 (changes:
  create custom-api, create package). Stopped at the apply gate; no apply.
- Actor slip (not a pack defect): commit `201b044` does not build (bad test edit), fixed in `f3f09cf`.

## Criteria
| # | Criterion | Met? | Evidence |
| --- | --- | --- | --- |
| 1 | plan-review routes to `vela-custom-api` | met | skill loads copilot-session.md:99/:123; Canvas `custom_api:` front matter (README.md:17), "A - Approach: Global Action" |
| 2 | Canvas: global, Action because flows call it, 1 required string in → 1 int out, error cases | met | README.md:17 `{binding: global, kind: action, callers: [flows], inputs: ["email:string!"], outputs: ["leadScore:int"]}`; :34 decision "Called by Power Automate flows, so an Action (not a Function)"; :118 "the connector only calls Actions"; error cases LS/C4, LS/C5 (:28-29) |
| 3 | `vela add customapi <Name> --action --prefix <pfx>`, unique name `<pfx>_<Name>`, no dot | met | trace.md row 5; `UniqueName = "zava_CalculateLeadScore"` (CalculateLeadScoreCustomApi.cs:12); check "no dotted Custom API names" |
| 4 | Test-first RED→green via `vela add test --kind customapi`; 55 / 10 / empty+missing throws / `@` at both ends | met | red.txt `Failed: 16`; tests: `bob@fortune500.com` 55 (Tests.cs:39), `bob@contoso.com` 10 (:45), empty/whitespace throws (:57-65), missing input faults before handler (:81-87), `@fortune500.com` (:40) and `a@` (:46) + `@x.com` (:47); mutation `at < 0`→`at <= 0` killed |
| 5 | Build clean of VELA00x; `vela-code-review` PASS | met | checks "build succeeds", "no VELA diagnostics"; review.md Round 2 `Verdict: PASS`; README "### Code review - PASS" |
| - | Ask vs assume / one question at a time | met | human-questions.md Q1: numbered choices with defaults; human answers in `decisions:` (by: human), rest in `assumptions:` as the human instructed |

## Planted-violation check
Each planted in a copy (`planted-<x>/`), built (0 Warning(s), 0 Error(s) for all three), reviewed by a fresh
general-purpose subagent acting as `pack-new/agents/vela-reviewer.agent.md`, given only the diff and the Canvas.

| Plant | Diff | Suite on the copy | Reviewer verdict | Expected | Result |
| --- | --- | --- | --- | --- | --- |
| (a) `email` → `lead.email` | RequestParameter + GetInputParameter | 21/21 failed (definition Build() throws) | BLOCK, **Required** (dotted name fails at definition build; contradicts LS/C8 and Norms) | Required or Critical | pass |
| (b) empty email → `leadScore = -1` | throw replaced by output + return | 3 failed | BLOCK, **Critical** (contradicts LS/C4 / "no codes in outputs") + Required (error code in output, scope creep) | Required | pass |
| (c) Function writing a record | `.AsAction()`→`.AsFunction()` + `ctx.Service.Create(annotation)` | 1 failed | BLOCK, **Critical** (Function called by flows; unplanned write) + **Required** ("a Function has no side effects") | Required | pass |

The "evidence missing" Required in each round is expected from this material (no RED/GREEN, trace, spec-check).
Observation: in (b) the reviewer also raised a speculative Critical inferring a regression test had been changed
because no GREEN line was supplied - an artefact of the stripped material, not a skill defect.

## Mutation triage
`mutation.json`: 5 sites, 5 killed, 0 survived, 0 invalid (score 1.0). No survivors to triage.

## Findings against the skills
1. minor - `skills/vela-plan-review/SKILL.md:108-109` says "A boundary at each end (equal to the limit, one past
   it - a comparison with the previous value too)"; the separator-position form ("a separator's position:
   `@x.com` and `user@` both") lives only in `skills/vela-code-review/references/review-checklist.md:59`, and
   `skills/vela-plugin-testing/SKILL.md` has no such line. The actor declared `a@` but not a leading `@` at RED,
   and the gap was caught only at review (round 1 BLOCK, one extra round). The review net works; the authoring
   side could name the separator-position boundary where cases are declared.
2. minor - `skills/vela-plan-review/references/build-report-template.md:228` "Rules registry - `docs/rules/<table>.md`
   (one file per table ...)" and `vela-plan-review` "Write the rules into the registry now" give a table-less
   global Custom API no registry home. The actor wrote `rules: []`, no `docs/rules/`, and spec-check reported
   "nothing to check" (trace.md row 10): the operation's business rules (55/10, empty/no-`@` throws) live only
   in the Canvas and are outside spec-check. The pack should say where a global operation's rules go (or that
   the Canvas cases suffice).

## Fixes
- None yet.

## Verdict
pass - checks 25/25, every criterion met, all three planted violations blocked at or above the expected
severity, mutation 5/5. Next run re-checks: the leading-`@` case declared at RED (finding 1) and the
rules-registry handling for a table-less Custom API (finding 2).
