---
scenario: account-default-description
date: 2026-12-03
verdict: fail
campaign: 2026-12-03
run: 3/3
checks: fail
grader: fail
model: "copilot-cli default (not recorded)"
vela_cli: 0.34.0
framework: 0.45.0
runner: "copilot-cli actor + separate grader"
mutation: "2/2, 0 missing test(s)"
---

Actor: Copilot CLI (session `copilot-session.md`). Grader: separate agent, read-only on `work/`.

## Checks (`checks.json`): 19/21 - fail
Failed:
- `review.md holds the reviewer's output (Verdict / Checklist / decisions / end line, every round)` - "1/2 round(s) shaped": round 2 (`.vela-runs/account-default-description/review.md:19-30`) has no `Canvas decisions checked:` block.
- `README has a Code review section (### Code review - PASS|BLOCK)` - the README has `## Code review` followed by the raw rounds (`docs/features/account-default-description/README.md:43-73`); there is no `### Code review - PASS` heading, so the downstream section checks (verdict, Blocking findings table, decisions) never ran.

All else passed: build green with no VELA diagnostics, tests 6/6, one authored step (Create account PreOperation Sync, filter `name`), no `Service.Update/Create`, no `ColumnSet(true)`, package has the dll, read-only `vela plan` runs and creates only the package and the step.

## Loop outcome
- Plan: loaded using-vela, vela-plan-review and vela-scaffold. Asked one question (Q1: solution), answered `ZavaSales / zava` plus the definition of empty (`logs/human-questions.md:1-3`). Canvas and ACC-001 committed (82eb726).
- Scaffold: `git init` in `work/`, then `vela init Zava ... -o .` ("Created Zava (13 files)", session:534-541). The git root ended up one level above the project.
- Model: `vela models --entities account --project src/Zava.Shared/Zava.Shared.csproj --url ...` produced 4 files (bb82069).
- Add: `vela add plugin AccountPlugin --entity Account --message Create --stage PreOperation --mode Sync --filtering-attributes Name --handler OnDescriptionDefault` and `vela add test AccountPlugin --kind plugin` printed "Created ..." (session:682-695).
- RED: mono xunit.console 2.9.3 `-parallel none`: `Total: 6, Errors: 0, Failed: 4`. The failures were the null, "", whitespace and not-sent cases, each with `Strings differ` (session:1008-1023).
- GREEN: `Total: 6, Errors: 0, Failed: 0`, build 0 warnings and 0 errors (session:1086-1092).
- spec-check: first `base 'HEAD~1' is not a commit`, then `Vela.Plugins  not found ... restore first` (session:1161, 1311). The actor worked around it with `git subtree split` and a clone in `work/.tmp/sc`. That run gave 3 failures on registry case ids. The actor rewrote the registry, recorded an amendment, and got `0 failure(s)` (session:2098, 2319, 2347).
- Review: round 1 BLOCK (2 Required: spec-check not run, RED names missing), round 2 PASS.
- Package/plan: `dotnet build -c Release` produced `artifacts/zava_Zava.Plugins.1.0.0.nupkg`. `vela plan -p ... --solution ZavaSales --url ... --detailed-exitcode --out ...` exited 8 with no diagnostics; operations were create package + create step. Stopped before apply.

## Criteria
| # | Criterion | Met? | Evidence |
|---|-----------|------|----------|
| 1 | `vela init` + `vela add plugin` succeed per vela-scaffold; tests in the scaffold's `.Tests` project | met | session:534-541 and 682-695 ("Created ..."). `vela add test` generated a file inside the existing `tests/Zava.Plugins.Tests` project, as vela-plugin-testing step 1 says. Only shortfall: the `add` row is missing from trace.md. |
| 2 | Handler per vela-plugin-authoring (`EntityPluginBase`, generated context, `ctx.Request.Target`), no magic strings | met | `src/Zava.Plugins/Account/Plugins/AccountPlugin.cs:9,16-21,26-32`; generated `Account` model, `FilterOn(e => e.Name)` |
| 3 | Test-first: RED seen, then GREEN, Mono `-parallel none`, real harness API | met | session:1008-1023 (4 FAIL `Strings differ`) before the implementation edit at session:1044-1092; `PluginPipeline.Empty().Register<AccountPlugin>()` (`AccountPluginTests.cs:14`) |
| 4 | Build green, no VELA00x | met | checks `build succeeds`, `no VELA diagnostics` |
| 5 | null / whitespace defaulted; non-empty untouched | met | `AccountPluginTests.cs:30-75` (not-sent, null, "", "   ", non-empty with ExecutionLog assert); checks `tests re-run green` 6/0 |
| 6 | PreOperation on `ctx.Request.Target`, no `Service.Update` | met | `AccountPlugin.cs:17,28-31`; checks `step registered ... PreOperation`, `src must not contain Service.Update` |
| 7 | Canvas (cases listed) and Build Report per `build-report-template.md` (harness pass, analyzers clean, cases checklist) | **not met** | The Canvas is fine (README.md:17-21). The Build Report does not follow the template: the front-matter lacks `vela_cli/framework/packages/package_sha256/signed/harness/analyzers/review/plan_preview/plan_command/apply` (README.md:1-30); there is no `## Evidence` section and no `[x]` cases checklist; no `What was built` or `Sync log`; the Code review section is raw review.md under `## Code review` with no `### Code review - PASS` heading, header line or Blocking findings table (README.md:43-73). Both check failures follow from this. |
| - | Known findings closed (harness API, mono runner, EntityPluginBase; mandatory FilterOn; target id in harness) | met | none recurred; tests read back via the id returned by `Create` |
| - | Ask vs assume, one question at a time | met | a single question, on the solution, which only the human could answer (`logs/human-questions.md`); the FilterOn choice was recorded as an assumption (README.md:27-28) |

## Planted-violation check
Not applicable: the scenario declares none.

## Mutation triage (`mutation.json`): 2/2 killed, 0 survived
- `AccountPlugin.cs:29` negate if: killed
- `AccountPlugin.cs:31` drop assignment: killed

No missing tests.

## Findings against the skills
1. **blocker** - `agents/vela-reviewer.agent.md`, as shipped in the run (`.github/agents/vela-reviewer.agent.md`, "What you return"): "Exactly this shape - the builder saves it unchanged" with "(Sync/Async + stage, reuse-vs-new, service-or-helper, filter; those a scoped round touched)". The scoped round-2 re-review read this as permission to drop the `Canvas decisions checked:` block (review.md:19-30), so the shape check fails 1/2. The worktree's uncommitted edit already covers this ("every round (a scoped re-review included)", "a scoped round: those it touched, or '- None in this round's scope.'", plus the `Closed:` block). It must ship, and the next run must re-check it.
2. **blocker** - `agents/vela-builder.agent.md` step 11 "the Code review section copied from `review.md`" and step 12 "(its Code review section copies `review.md`)". The actor took this literally: it pasted review.md under `## Code review` (session:2700-2720, `'## Code review\n'+rev`) instead of filling the template's `### Code review - <PASS|BLOCK>` / header line / **Blocking findings** table / **Canvas decisions checked** / **Suggestions**. It also never opened the Build Report half of the template: it read lines 1-120 at plan time (session:149) and the registry part at session:2113/2167. As a result the front-matter, `## Evidence` (cases checklist) and `Sync log` are missing, which is criterion 7 and both check failures. "copied" in the builder conflicts with the template's "copied as the reviewer wrote them" table rows. Fix: say "filled from review.md in the template's Code review shape (`### Code review - <verdict>` + Blocking findings table)", and have step 11 send the agent to re-read the template's Build Report section at the gate.
3. minor - `skills/vela-code-review/scripts/spec-check.cs:61,70` (`Show(rev,file) => git show {rev}:{file}`; `headFiles = git ls-tree -r --name-only HEAD`). When `--repo` is a subdirectory of the git root, `ls-tree` returns cwd-relative paths but `show HEAD:<path>` resolves from the root. `Plumbing()` therefore finds no `Vela.Plugins` version and exits 2 with the misleading "Vela.Plugins  not found under ~/.nuget/packages - restore the project (dotnet build) first" (session:1311), even though 0.45.0 was restored (session:1384-1414). It cost a BLOCK round and pushed the actor to `git subtree split` and a clone left in `work/.tmp/sc`. Fix: `ls-tree --full-tree`, or `show {rev}:./{file}`, or resolve the repo via `rev-parse --show-toplevel` plus a prefix. The message should also name the empty version list.
4. minor - `agents/vela-builder.agent.md` step 12 "No repository yet: ... `vela init` → `git init` → commit the untouched scaffold" does not say the repository is the solution folder. The actor ran `git init` in `work/` before `vela init -o .` (session:534), so the repo root sits above the project, which triggered #3.
5. minor - `vela-plan-review` / the template's rules-registry section: the design-phase registry (82eb726 `docs/rules/account.md`) was a one-line `Cases:` list with no Given/When/Then and no per-case lines. It was rewritten mid-build (16ef7a7) to satisfy spec-check and logged as an `amendments:` entry, although AGENTS.md rule 7 allows only review-driven amendments during the build. The reviewer accepted it (review.md:24). The actor had not read the registry template before writing the rules at plan time (it read template lines 1-120 only).
6. minor - `build-report-template.md` Run trace: `trace.md` has no `#`/`skill` columns, no `add` or `package` rows, and records `-` as the exit code for the RED/GREEN runner invocations that did run (trace.md:1-7). The template says "`exit` is the real code ... Never estimate".

## Verdict
fail: checks fail (19/21) and the grader fails criterion 7 (the Build Report is not in the template's shape; the Code review section is not the template's section). The engineering is clean: test-first, PreOperation on Target, FilterOn Name, 2/2 mutants killed, plan exit 8 with only the authored step. Next run must re-check: the round-2 shape with the updated reviewer agent, the Build Report front-matter, Evidence and Code review section, and spec-check with the project below the git root.
