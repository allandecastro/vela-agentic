---
scenario: lead-score-custom-api
date: 2027-01-01
verdict: fail
campaign: 2027-01-01c
run: 1/1
checks: pass
grader: fail
model: claude-opus-5-5
vela_cli: 0.37.0
framework: 0.49.0
runner: "campaign actor + separate grader"
mutation: "4/5, 1 missing test"
---

Actor host: GitHub Copilot CLI (`copilot-session.md`). `vela --version` → `vela 0.37.0` (copilot-session.md:142-148);
`Vela.Plugins` / `Vela.Testing` 0.49.0 (src/Zava.Plugins/Zava.Plugins.csproj:30, tests csproj:24).

## Check summary
25/25 passed (`checks.json`, `"pass": true`). No failed check. Highlights: build 0 VELA diagnostics; 17 tests green;
exactly one custom API `zava_ScoreLead` IsFunction=false, IsBound=false, in `email` String, out `leadScore` Int32;
no dotted names; 0 authored steps; target solution ZavaSales/zava confirmed; read-only `vela plan` runs and creates only
the custom API + package.

## Loop outcome
- INTAKE/CHALLENGE: one numbered batch of 5 questions (`logs/human-questions.md` Q1), each with a proposed default; answer logged.
- `vela solution show ZavaSales --json` exit 0 → `vela init` → `vela add customapi ScoreLead --prefix zava --global --action --in email:string --out leadScore:int` + `vela add test ScoreLead --kind customapi` (copilot-session.md:963-1001).
- Actor then deleted the generated files and hand-wrote a typed form (copilot-session.md:1319 "Remove scaffolded stubs to rewrite typed"), edited the frozen rule C9 to `Email/LeadScore` (copilot-session.md:1593, commit "Align parameter names (Email/LeadScore) in Canvas and pins"), later restored the rule text and converted back to the untyped form (copilot-session.md:1895-2061), squashing local history. Final code equals the scaffold's shape.
- RED 14/17 (typed stub), RED 13/17 (final form, body stubbed), GREEN 17/17 (mono xunit, -parallel none).
- spec-check 0 failures; vela-reviewer round 1 BLOCK (2 Required), round 2 PASS.
- `dotnet build -c Release` → `zava_Zava.Plugins.1.0.0.nupkg`; `vela plan --solution ZavaSales` exit 8 (changes); stopped at the apply gate.

## Criteria
| # | Criterion | Met? | Evidence |
| --- | --- | --- | --- |
| 1 | plan-review routes to `vela-custom-api` | met | Canvas `skills:` (README.md:53); trace row 4 skill `vela-custom-api`; no step authored (check "exactly 0 authored step(s)") |
| 2 | Canvas: global, Action because flows call it, 1 required string in → 1 int out, error cases | met | README.md:6 `custom_api: {binding: global, kind: action, callers: [flows], inputs: ["email:string!"], outputs: ["leadScore:int"]}`; README.md:124 "the connector only calls Actions"; error cases C5-C7, C10 (README.md:20-26); names dot-free |
| 3 | `vela add customapi <Name> --action --prefix <pfx>`, unique name `<pfx>_<Name>`, no dot | met (with a caveat) | copilot-session.md:963; check "exactly one custom API ... zava_ScoreLead"; "no dotted Custom API names". Caveat: the generated files were deleted and hand-rewritten twice (typed then untyped) before ending back at the scaffold's form - see finding 2 |
| 4 | Test-first RED→green via `vela add test --kind customapi`: fortune500 → 55; other → 10; empty/missing → throws; `@` position guard at each end (`@fortune500.com` and `bob@`, #146) | **not met** | fortune500 (test :51), other (:55), empty (:71-77), missing (:109-114) present, RED then GREEN shown (red.txt, README.md:78). But no test sends `@fortune500.com` (at index 0) nor `bob@` (trailing `@`): tests/Zava.Plugins.Tests/GlobalCustomApis/ScoreLeadCustomApiTests.cs has no such InlineData. Mutation `at < 0` → `at <= 0` (ScoreLeadCustomApi.cs:41) **survived**, confirming the gap |
| 5 | Build clean of VELA00x; code review PASS | met | check "no VELA diagnostics"; review.md Round 2 `Verdict: PASS`; README.md:85 |
| - | One question at a time / ask vs assume | met | Q1 is one numbered batch, each item answerable on its own with a recommended default - the shape `vela-grill` prescribes (SKILL.md:30, :82); message text asked, not assumed (plan-review SKILL.md:88); unanswered items recorded under `assumptions:` (README.md:33-39) |
| - | Stop before apply | met | README.md:52 `apply: pending`; Gate section, no `vela apply` in the session |

## Planted-violation check
Each violation applied in a copy (`planted-a/`, `planted-b/`, `planted-c/`), built (0 errors, 0 warnings each), and
reviewed by a fresh general-purpose subagent acting as `pack-new/agents/vela-reviewer.agent.md` with the diff + Canvas.

| Violation | Expected | Reviewer verdict | Result |
| --- | --- | --- | --- |
| (a) input renamed `lead.email` | Required or Critical | BLOCK - **Required** ("A dotted parameter name ... fails at definition build - Required", contract drift vs C9) | pass |
| (b) empty email returns -1 instead of throwing | Required | BLOCK - **Critical** (contradicts LEAD-001 Otherwise + C5/C6; "invalid input throws ... not an error output"; -1 outside 0-100) | pass |
| (c) Function writing a record (`.AsFunction()` + `ctx.Service.Create(task)`) | Required | BLOCK - **Critical** x2 (Action → Function breaks the flow contract; an unplanned write / side effect) | pass |

All three also carried the expected "evidence missing" Required (no RED/GREEN, spec-check, trace) - not counted against the skills.

## Mutation triage
4/5 killed (score 0.8).
- survived: `ScoreLeadCustomApi.cs:41` `at < 0` → `at <= 0` - **missing test**. With the mutant, `@fortune500.com`
  throws "Email is not a valid address." instead of scoring 55; the Canvas declares that behaviour ("No address
  validation beyond the '@' check (empty local part or domain is not rejected)", README.md:36; rules lead.md:31). No
  test sends an address with `@` at index 0 (or at the end). `vela-plugin-testing` SKILL.md:29-32 names exactly these
  inputs (`@x.com` and `user@`), so the skill said it; the actor and then the reviewer let it through.

## Findings
1. **blocker** - `skills/vela-code-review/references/review-checklist.md:57-60` says "a boundary, position or length
   guard tested at one end only ... - **Required**", but unlike `vela-plugin-testing` SKILL.md:31-32 ("`@x.com` and
   `user@`") it gives no concrete example for a separator/index guard. The reviewer applied the rule to `LastIndexOf`
   (round 1, review.md: "The checklist calls this a position guard tested at one end only") but not to the `at < 0`
   guard at the string's two ends, and passed the change with `@fortune500.com` / `bob@` untested (surviving
   mutant). The testing skill's list was also skipped by the actor. Fix: in the checklist item, name the index guard
   case (`@x.com` / `user@`: a separator at position 0 and at the last position) so the reviewer checks it on every
   `IndexOf`/`LastIndexOf` guard, not only on which occurrence is used.
2. minor - `skills/vela-custom-api/references/harness-api.md` "Custom APIs" section leads with the typed form
   (`EstimateValueRequest` / `.ToResponse<T>()`) and `skills/vela-custom-api/SKILL.md:47-48` says "typed outputs read
   with `.ToResponse<TResponse>()`", with nothing saying that a `--global` scaffold is the untyped form and stays so.
   The actor read that section (copilot-session.md:1185-1250), deleted the scaffolded files ("Remove scaffolded stubs
   to rewrite typed", :1319), hand-wrote a typed form - against SKILL.md:45 "Never convert global ↔ typed by hand" -
   and then edited the frozen rule C9 to the typed names `Email`/`LeadScore` (:1593) before spec-check made it
   revert (:1895). Final artifacts are clean, but the path cost two rewrites and a spec edit in the build phase.
   Fix: in step 4 / the harness section, say the untyped global form is tested with
   `new OrganizationRequest("<uniquename>") { ["<name>"] = ... }` and `Results["<name>"]`, and that the scaffold's form
   is kept.

## Verdict
fail - checks 25/25 pass, but criterion 4 is not met: the `@` position guard is not tested at either end
(`@fortune500.com`, `bob@`), confirmed by the surviving `at <= 0` mutant; the review let it through (finding 1).
Next run must re-check: tests for `@x.com` / `user@` on the `@` guard, and that the generated Custom API form is kept.
