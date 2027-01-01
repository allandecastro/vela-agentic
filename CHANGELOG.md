# Changelog

All notable changes to Vela Agentic are documented here. The format is based on
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## Versioning policy

- A **release** is a minor version `vX.Y.0`, tagged and published as a GitHub release whose notes are its section
  below. How to cut one: [`RELEASING.md`](RELEASING.md).
- Versions change only in a release pull request (`node scripts/release.mjs vX.Y.Z`): a patch for fixes and docs,
  a minor for new behaviour. Skills and hook scripts carry their own patch versions, bumped in that pull request.
- The pack is pre-1.0 (public preview): a minor release may break compatibility, a patch does not. `1.0.0` waits for
  Vela 1.0, the public CLI contract the pack drives.
- The Vela version a release is verified against is recorded in
  [`references/cli-surface.md`](references/cli-surface.md).

## [Unreleased]

### Added

- `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`, issue templates and a pull request template (#234).
- **Parallel pull requests:** when another story merged meanwhile, the resumed builder merges the base into its branch,
  renumbers its own rule if the base took its id (`{id: <NEW>, was: <OLD>}` in the Canvas `amendments:`) and asks the
  human about a rule merged meanwhile that contradicts its own (`{id: <RULE>, by: human}`). `spec-check` counts only
  what a merge's resolution changed and accepts a renumber whose text is unchanged; [spec-check](docs/spec-check.md)
  asks for "up to date before merging" in CI. (#163)
- **`vela table show` and `vela env show`:** the plan reads what already runs on the table (every assembly's steps,
  classic workflows, business rules, cloud flows, bound Custom APIs, columns an update cannot set) instead of leaving
  it as an open question; the grill proposes the provisioned languages and the base currency. (#260, #261)
- **`vela apply --expect-sha256`:** the Build Report records the plan's `packages[].sha256` and the apply command
  refuses any other package. (#248)

### Changed

- `vela-plan-review`: a question to the human comes from `vela-grill`, loaded before the first one is drafted (its
  branches are the self-grill); `vela-grill` proposes the story's words when the org's roles cannot be read (#273).

- **Vela CLI 0.38.0 / framework 0.50.0 (#274, #190).** Tests run with `dotnet test` on any OS: the test project
  `vela init` scaffolds targets `net10.0` and compiles the plugin sources (a reference added to the plugin project goes
  to the test project too; strings compared ordinally; a .NET Framework-only API is tested on the earlier layout).
  Mono is only for a test project from an earlier `vela init` on macOS/Linux. The eval checks and `mutate` run both
  layouts.

- The Build Report has no `applied` status and no `apply:` field any more (#206): `awaiting-apply` is the story
  file's last state, nobody edits it after a deployment. The deployment is recorded where it runs (the `vela apply`
  output, a pipeline run) and in the org (`vela inspect`); `package_sha256` links them.
- The builder loads `vela-grill` before its first question to the human; the grill asks the allowed users' roles,
  the refused users' roles and the non-human writers as separate questions, and whether a limit is set per
  environment; `vela-plan-review` routes a money limit to it (base value first) (Copilot eval).
- No AI attribution in commits as well as the pull request, unless a `PROJECT.md` Conventions line says otherwise (#242).
- The review checklist lists each role-rule item, a role built in a test included; a refused role missing from
  `Roles` is regenerated with `vela models --roles`.
- **Vela CLI 0.37.0 / framework 0.49.0.** Generated roles are one file per role (`Roles.X.Name`, `.Id`,
  `.TemplateId`, `.Grants`; `vela models --verify` exits 5 on an older single-file `Roles.cs`: regenerate). (#236)
- Custom APIs are scaffolded with their contract (`--description`, `--in`, `--out`), named `<Name>CustomApi`, tested
  with the generated `Declares_Its_Parameters` and typed responses. (#254, #250)
- Rank collisions: only those involving your steps are reported, with managed steps as `info`. (#241, #257)
- Gotchas: a deep insert runs the parent first; related rows on an update fault; an empty `In` faults (use the typed
  `WhereIn`); an unsupported image fails the build with CS0619 and the reason; VELA016 is fixed with one handler per
  step, not `ILocalPluginContext`; the UI language is cached 5 minutes in tests. (#246, #251, #252, #249, #244, #250)

## [0.18.0] - 2026-12-31

A deployed step changed or removed (`change-step`); the base currency proposed for a money limit; a caller with no role of their own is refused; `by: human` only for the human's answer.

### Changed

- A Canvas `decisions:` entry `by: human` is the human's answer (a deferral to the agent's recommendation included);
  the story's own words need no entry, and the agent's reading of them, where they do not settle a case, is a
  question. `vela-grill` takes a platform default only for a business value that changes no acceptance case. (#264)
- `vela-grill` proposes a limit on a money amount in the base currency (`<column>_base`, so a currency change cannot
  bypass it), the transaction amount as the alternative. (#183)
- The review checks the Canvas's Approach and Operations text against its own steps and filters; a generated
  `Fires_On_*` test tagged with the case whose trigger it proves is not a finding. (#183)
- Acceptance cases may live in `Does_What_It_Should` or in tests of their own (the stub then deleted): the `Case`
  trait is what counts. (#183)
- The Canvas `reuse:` takes `change-step:<PluginName>` for a deployed step changed or removed (read with
  `vela inspect`), listing every step of the plugin with `change: keep | add | change | remove`. (#183)
- A role rule's case with a caller with no role of their own (rights only through a team without the role) is a
  refusal: `vela-plan-review` declares it and the review requires it. (#183)

### Fixed

- `evals/tools/mutate.cs` mutates a member assignment in a void method's expression body (`void M() => x.Y = ...;`).
  (#183)

## [0.17.0] - 2026-12-29

A change's folder is `docs/changes/<slug>/` and its Build Report `kind: report` (breaking: rename `docs/features/` and `kind: feature` in a project that has them); a Glossary in the project context.

### Added

- A **Glossary** section in the project context (the body of `PROJECT.md`): what a business term means in Dataverse,
  with the table when the word is ambiguous. `vela-grill` never asks a term it answers and records a confirmed
  meaning there; `vela-plan-review` treats a story that uses a term against it as a question; `vela-code-review`
  flags a Canvas mapping that contradicts it. (#227)

### Changed

- **Breaking:** a change's folder is `docs/changes/<slug>/` (was `docs/features/<slug>/`), and its Build Report is
  `kind: report` (was `kind: feature`). Each folder is one change - a story, a fix, a refactor - and `docs/rules/` holds
  the current behaviour. The hooks, `spec-check`'s documented command and the CI snippet in
  [spec-check](docs/spec-check.md) follow. (#176)

## [0.16.0] - 2026-12-29

Tests that can fail: each end of a boundary, role refusals with the role held by someone else, mutation checks after green; the rule text agrees with its cases; `spec-check` fixes (a project below the git root, amendments, renames, a quoted declaration).

### Changed

- Tests that can fail: a boundary, position, length or match guard is tested at each end, on every branch that
  compares, a comparison with the previous value included (#146); on Update, "re-sent empty while already empty" is
  its own case (#145); a role or team rule's
  refusal runs with the role held by someone else, the refused user holding a generated role, each early exit passed
  and a child business unit, and each caller filter is removed once to see a test fail (#218, #183); a registration
  edge the story keeps is a case (#183); an equal case reaches each comparison past the earlier guards; after
  green, on committed code, mutation checks (each guarded no-op, each caller filter, each comparison flipped),
  restored with git, one trace row each. `vela-plan-review`
  writes these cases (a caller with no role of their own among them), and a rule's text, `Otherwise` included, agrees
  with every case and has a case per clause (#145); a regression found at the start is a Canvas decision citing the
  rule it keeps; `vela-code-review` flags each gap as Required. An ADR that limits what any story may do (SYSTEM,
  impersonation, an outbound call) is `applies-to: all`.

### Fixed

- `spec-check` reads the Canvas `rules:` from its front matter only, comments dropped: a review finding that
  quoted a declaration in the body crashed it. A rule declared twice with two different changes fails.
- `spec-check`: a project one folder below the git root is read from the repository root; it reported "Vela.Plugins
  not found - restore first" and checked nothing. (#173)
- `spec-check`: a `# comment` after `amendments:` or between its items no longer hides the list (the Canvas
  template writes that comment), so the amendments it lists are read. (#159)
- Review: a finding on a rule's text may be fixed in the build as a review-driven amendment (Canvas `amendments:`
  with its round), and every amendment is listed at the gate for the human to approve; `vela-code-review` said such a
  finding was never fixed in the build. (#160)

## [0.15.0] - 2026-12-28

The project context lives in the body of `PROJECT.md`; the builder reuses the steps a table already has; a project without `PROJECT.md` gets it by hand, never `vela init`.

### Added

- Project context: the body of `PROJECT.md` (Vela owns its front matter, allandecastro/vela#774) holds what is true
  for the whole project and the agent cannot read elsewhere: Overview, Conventions, Delivery. `vela-grill` writes it
  with the human (`vela-scaffold` once `vela init` created the file on a new project), one section at a time, each line with its source and date. It and `vela-plan-review` read it
  before asking. Roles are still asked for each story. (#238)
- An existing project without `PROJECT.md`: `vela-scaffold` writes it by hand in Vela's format (allandecastro/vela#780),
  the solution asked of the human and the prefix read with `vela solution show`; never `vela init` over the
  project. With no human to ask, nothing is written and the build stops with the question. (#162)
- Messages: the keys always live in `Messages.cs`; where the texts live (in-code dictionary, labels table, RESX web
  resources) is asked once per project and kept in the project context's `Conventions` (it read as fixed to the
  in-code dictionary).

### Changed

- Plan: before adding a step, the builder lists the steps the project already registers on the table and widens the
  `FilterOn` of the step that already has the same behaviour on the same message, stage and mode instead of adding one. Logic outside the project (another
  assembly's steps, cloud flows, classic workflows, business rules) is an open question at the gate: no `vela`
  command lists it yet (allandecastro/vela#773). (#235)

## [0.14.4] - 2026-12-25

A validation that reads the pre-image runs in PreOperation; a clean plan shows green in the PR.

### Changed

- PR body status line: the plan shows ✅ once `vela plan` ran on the final package with no diagnostic (it was 📋); only the apply, the human's approval, stays ⏳.

### Fixed

- Stage choice for a validation: a check that compares with the pre-image goes in PreOperation, not PreValidation, whose image can be stale under a concurrent write (`registration-rules.md`; a Required item in the review checklist). A Delete guard on related rows stays in PreValidation, the last stage that sees the cascaded children. Same rule as Vela's plugin guide. Found by a Copilot review of a demo run that kept "unchanged value is allowed" in PreValidation.

## [0.14.3] - 2026-12-07

The selected builder asks its questions in the host's form.

### Fixed

- `vela-builder` can ask its questions in the host's form: its tool list now carries the question tool (`AskUserQuestion`, generated as `ask_user` for Copilot, which drops the Claude name). Selected on Copilot, the builder had no `ask_user` and asked in plain chat text; the default agent, which has it, did not.

## [0.14.2] - 2026-12-07

Questions to the human: options only, the host adds the free-text answer.

### Fixed

- `vela-grill` and the guard: no separate `<key>_other` field on a Copilot `ask_user` form, and no "Other" option - VS Code adds a custom answer to every choice, so the extra field was a useless extra question. The guard now denies any form field that is not a choice.

## [0.14.1] - 2026-12-07

Every question to the human is a choice with a free-text way out; Copilot denials carry their reason.

### Changed

- `vela-grill`: every question to the human is a choice - the proposal first (recommended), the alternatives, last "Other - I write it" - never an open question; on Copilot's `ask_user` form, each choice field has an optional `<key>_other` text field, since a form choice cannot be typed into.
- Guard: a Copilot `ask_user` that is not a choice (a text-only field, a choice field with no `<key>_other`, no `choices` or free text turned off) is denied with the reason. On Copilot every denial now also returns its reason as JSON (`permissionDecisionReason`), so the model sees why instead of "hook exited with code 2".

## [0.14.0] - 2026-12-07

A pull request a reviewer can read, marked ready at the apply gate; Vela CLI 0.36.2.

### Changed

- The pull request body is the README's view for a reviewer, not the README pasted: what changes for users and why, a status line, open questions in a warning, cases and registration as tables, the deploy command, then the evidence, review, Canvas and front matter folded. A worked example in `references/pr-body-example.md`; a project's `.github/pull_request_template.md` wins. The builder marks the PR ready at the apply gate even with an open question.
- The turn-end hook also checks the pull request at the apply gate: a Build Report whose pull request is still a draft (`gh pr view`, when `gh` and a remote exist) gets one more turn to run `gh pr ready`.
- Docs: `vela-builder`, `project-files` (no longer "the agent pastes the trace and the review into the pull request"), `install` and `hooks` describe the reviewer's PR body, `gh pr ready` at the gate and the hook's checks.
- The turn-end hook no longer answers a subagent's stop (Copilot fires `agentStop` for the read-only reviewer too, which was told to fill the Build Report): its parent's turn end is checked.
- Verified against Vela CLI 0.36.2 (`vela help --json` unchanged; `vela init` now writes `Vela.*` 0.48.0): the note to bump the package references after `vela init` is gone.

## [0.13.3] - 2026-12-07

A dispatched builder's question goes to the human; the dispatching agent never settles it itself.

### Fixed

- An agent that dispatched `vela-builder` answered the builder's open questions itself ("settled by convention") and dispatched it again: the question now goes to the human as written, or, with no human to ask, the agent stops and reports it (`AGENTS.md`, `using-vela`).

## [0.13.2] - 2026-12-07

A dispatched builder no longer dispatches itself until the host's sub-agent depth limit.

### Fixed

- A dispatched `vela-builder` dispatched itself again until the host's sub-agent depth limit (Copilot in VS Code, 4 levels), building nothing: the builder now knows it is the builder and never dispatches `vela-builder`; `AGENTS.md` and `using-vela` say so.

## [0.13.1] - 2026-12-07

The builder pushes its branch so the draft PR opens, and every stop can be resumed.

### Fixed

- `vela-builder` pushes its branch before `gh pr create --draft` (the draft PR never opened on an unpushed branch), and every stop (a question, a Hand-off, the apply gate) is resumable: committed, pushed, draft PR. `AGENTS.md`: run as the builder (Copilot: select it); a dispatched builder returns its question and is dispatched again to resume.

## [0.13.0] - 2026-12-07

Vela 0.48: tests seed the currency instead of simulating the platform; designs compare with images and ask about unverified platform behaviour.

### Changed

- Verified against Vela.Plugins / Vela.Testing / Vela.Messages 0.48.0 (`vela init` 0.36.1 still writes 0.47.0: bump
  the three references). The harness computes base-currency columns from a seeded `transactioncurrency` (verified
  with a probe plugin: base = amount / rate, absent from the PreOperation Target, old/new in pre/post images,
  recomputed on a currency change, a written value replaced).
- `vela-plugin-testing`: seed the currency, never hand-set `*_base`, never simulate the platform with a test-only
  plugin; a harness gap is reported and recorded as unverified (#195).
- `vela-plugin-authoring`: before/after of a value through a pre-image and a post-image on PostOperation - no re-read,
  no `SharedVariables` between steps without a cited verified fact. `vela-plan-review`: a design-changing platform
  behaviour that Learn and Vela's docs do not state is an open question or a live check. Review checklist flags
  platform simulation (#196).

## [0.12.1] - 2026-12-06

`vela-grill` offers its proposal as a pickable option in the host's question tool, a drafted message written out
in each language.

### Changed

- `vela-grill`: with the host's question tool (Claude Code `AskUserQuestion`, Copilot `ask_user`), the choices are
  its options - the proposal first, a drafted message written out in full in each language - so the human picks
  instead of retyping it.

## [0.12.0] - 2026-12-06

A turn that changed plugin code ends only with the Build Report shown in the chat (turn-end hook, Claude Code
and Copilot); a rule whose outcome the user sees carries its messages per language; the story file's life cycle is
documented.

### Added

- `docs/project-files.md`: the story file's life cycle - each `kind` / `status`, who sets it, what it allows.
- Rules registry: a rule whose outcome the user sees names its **Messages** - the key and the exact text in each of
  the project's languages, approved by the human (`vela-grill` drafts and asks); the code's message source is
  written from it and a case checks the text.
- Turn-end hook (`hooks/bin/report.sh`; Claude Code `Stop`, Copilot `agentStop`): a turn that changed plugin code in
  a Vela project does not end before the story's Build Report (`kind: feature`) or Hand-off (`status: blocked`)
  exists; the agent gets one more turn to fill it and show it in the chat, and with no git remote commits locally.
  Blocks once per stop (`stop_hook_active`), so it never loops.
- `vela-builder`: shows the Build Report in the chat at the apply gate; no git remote or no `gh` → local commit, the
  chat report is the deliverable.

## [0.11.0] - 2026-12-06

Verified against Vela CLI 0.36.1. Enforces the build loop: the guard denies plugin code written before a story
Canvas, and every story goes through `vela-builder`. Copilot CLI and VS Code load the agents again.

### Added

- Hook rule **canvas**: the guard denies writing plugin code (a `.cs` under `src/` or `tests/` of a project holding
  `PROJECT.md`) while no story Canvas is open (`docs/features/*/README.md` with `kind: canvas`, or a Canvas with
  uncommitted changes). A run that skipped the build loop wrote its plugin with no Canvas, branch or report.

### Fixed

- Copilot CLI, and VS Code through it, dropped both agents at load ("custom agent markdown frontmatter is
  malformed: skills: Expected array"), so `vela-builder` could not be selected. The agents' `skills` is now a list,
  and the Copilot plugin gets its own manifest (`plugin.json`) and agent copies (`.github/plugin/agents/`, generated)
  whose skills are named `vela:<skill>`, the name Copilot preloads; Claude Code keeps `.claude-plugin/` and
  `agents/`. Lint rejects a scalar `skills`.

### Changed

- `AGENTS.md` and `using-vela`: a story, a bug fix or any plugin change is built by the `vela-builder` agent; an
  agent not running as it and unable to dispatch it stops and tells the human.
- `docs/install.md`: VS Code reads agent hooks in preview, not yet verified by this pack (was "has no hooks").

- Verified against Vela CLI 0.36.1 (`vela help --json` unchanged). Its `vela add step` / `vela add test` also
  accept the short name given to `vela add plugin` (with `--entity`); the skills keep passing the plugin's class
  name, which every 0.36 CLI accepts.

## [0.10.0] - 2026-12-06

Verified against Vela CLI 0.36.0 and `Vela.Plugins` / `Vela.Testing` 0.47.0. A minor: aligned with Vela 0.47
(messages in Shared, `<Entity><Name>Plugin` naming), amendments name their case and review round (**existing
Canvases with bare-id amendments must be rewritten**), the plan asks about derived columns, non-human writers and
Update guards, the guard no longer blocks reading generated files, and a docs page for `spec-check`.

### Changed

- Verified against Vela CLI 0.36.0 and `Vela.Plugins` / `Vela.Testing` 0.47.0 (contract refreshed: one
  description reworded, nothing the pack uses changed). The behaviour changes the help diff misses are below.
- Vela 0.47: localized messages live in `src/<P>.Shared/Messages.cs` (`ProjectMessages`, a
  `DictionaryMessageSource` from `Vela.Messages`), registered in the Plugins project's `ProjectServices.cs`;
  `vela init` no longer writes `Messages.cs` (`plugin-authoring-api.md`, `cli-surface.md`, `registration-rules.md`,
  `review-checklist.md`, `vela-scaffold`).
- Evals: the fixture plugins follow Vela's `<Entity><Name>Plugin` naming (`AccountDefaultDescriptionPlugin`,
  `AccountNormalizeDescriptionPlugin`, `ContactPhoneNormalizePlugin`, `AccountRegionStampPlugin`); the live
  project must be redeployed to the dev org under these names before the live scenarios run again.
- Docs: a page for `spec-check` (`docs/spec-check.md`) - why it exists, what it compares, each failure with its
  usual cause and fix, what does not count as a change, its outcomes, running it locally and in CI (a GitHub Actions
  example), its limits. The `vela-code-review` page, the FAQ and the build loop link to it.
- Docs: the `vela-code-review` page shows how to run `spec-check` in your own CI (command, arguments, a fresh
  `origin/main` base) and a table of its outcomes (exit `0` / `1` / `2`, `NOTE`, "nothing to check"); the FAQ and
  the build loop link to it.
- Plan: a gotcha on derived columns (a money `_base` is recalculated from its currency too - filter on every
  input); the grill asks whether non-human writers (integrations, imports, application users) are exempt from a
  role rule, and whether an Update guard refuses a value re-sent unchanged or lowered; `vela-plan-review` checks the
  Canvas before the frozen-spec commit (cases trace to the story or a decision, a role story says why not
  privileges, the Update-guard decision is recorded); the review checklist makes a missing Update-guard decision
  **Required**; the template keeps the DoD as the front-matter cases (never counted) and writes an ADR at the
  decision's level, not the story's. From a real run (an account credit-limit rule by role).
- `spec-check`: an amendment is `{id: <RULE>/<case> | <RULE>, review: <round>}`. A case id covers that case only, a
  rule id the rule's own text (not a new case); an entry without its review round fails, and so does a round that
  `.vela-runs/<slug>/review.md` does not hold. Before, any amendment of a rule covered every later edit of it: a real
  run added a case and widened two others during the build with one free-text line. **Existing Canvases** with
  bare-id amendments must be rewritten in this form.
- The reviewer cites files relative to the repository root (its output lands in the pull request body); the evals
  check that no absolute path reaches `review.md` or the README.

### Fixed

- Guard: reading a generated file (Read, `view`, VS Code `read_file`) is no longer denied - the hook runs on every
  tool, and treated any tool with a path as a write. Only a tool named for a write, or one carrying new content, is
  checked. Reported from a VS Code Copilot run that could not read `Roles.cs`.

## [0.9.1] - 2026-12-05

Verified against Vela CLI 0.34.1 and `Vela.Plugins` / `Vela.Testing` 0.45.0. A patch: a guard false positive
fixed, the CLI contract refreshed.

### Changed

- Verified against Vela CLI 0.34.1 (contract refreshed: two exit-code descriptions reworded, nothing the pack uses
  changed); `references/cli-surface.md` notes that a non-interactive `vela apply` without `--auto-approve` exits `4`.

### Fixed

- Guard: printing the environment is allowed when the same pipeline masks every value (`cut -d= -f1`,
  `sed 's/=.*/.../'`, `awk -F= '{print $1}'`, no `tee`); `env | grep X` and an unmasked `env` in another command of
  the line are still denied. A false positive reported from a Vela session.

## [0.9.0] - 2026-12-03

Verified against Vela CLI 0.34.0 and `Vela.Plugins` / `Vela.Testing` 0.45.0. A minor: the build loop's gate changes
(the Build Report's layout and Code review section, the reviewer's output shape).

### Changed

- The Build Report's review evidence is a structured **Code review** section instead of one line: the last round's
  verdict in its heading, counts, every Critical/Required of every round copied as the reviewer wrote it with its
  fix commit, the Canvas decisions the reviewer checked, and the Nits as non-blocking suggestions. The PR body is the
  README alone (nothing pasted from `.vela-runs/`), so this section is the review the human reads. A new eval check
  compares it with `.vela-runs/<slug>/review.md` (#170).
- `vela-reviewer` reads `references/review-checklist.md` first, cites only what its material holds, and returns a
  fixed shape (`Verdict:`, `Checklist:`, `Findings:`, `Canvas decisions checked:`, an end line), saved unchanged in
  `review.md`; a reply without it is dispatched again, never summarised (#143, #144).
- Evals: the actor dispatches the reviewer as a fresh general-purpose subagent acting as the worktree's agent, never
  the installed `vela:vela-reviewer` type; `check.py` checks every round of `review.md` has the reviewer's shape,
  which also catches a summary or an older copy of the agent (#143, #147).
- The Build Report opens with what the human decides (Gate, blocking decisions, rule fixes, assumptions), then what
  was built and the evidence, and ends with the Sync log and the Canvas; the Canvas's REASONS sections sit under
  `## Canvas` as `###`. The reviewer keeps each Canvas decision checked to one line. The run trace example gains
  its `vela add` row.
- `vela-builder` copies each review round into `review.md` whole, never abridged, and writes the Build Report in the
  template's order; a re-review round has a `Closed:` block and keeps `Canvas decisions checked:` ("None in this
  round's scope" when it touched none).
- Evals 2026-12-03, account-default-description: Claude Code r1-r2 pass (24/24). Copilot CLI r1 and r4 pass; r2 and
  r3 fail on the new review checks (an abridged `review.md`, a Build Report outside the template, a re-review round
  without its decisions block), which the builder and reviewer fixes above address; r4, after them, passes with
  two Required findings raised and closed across rounds; r5 and r6, on the merged pack, pass (24/24).
- Evals: `check.py` tolerates a note after the `Canvas decisions checked` heading.

## [0.8.1] - 2026-11-27

Verified against Vela CLI 0.34.0 and `Vela.Plugins` / `Vela.Testing` 0.45.0 (no change since 0.8.0). The skills'
`metadata.version` patches move once more: the last automatic bump landed after the `v0.8.0` tag.

### Changed

- Versions change only in a release pull request, prepared by `node scripts/release.mjs vX.Y.Z` (plugin version,
  changed skills and hook scripts, docs tag references, CHANGELOG section); the version-bump workflow that pushed a
  commit to `main` after every merge is removed, and `main` is protected (pull request with green CI, no force
  push, no deletion).

### Fixed

- CodeQL alerts: the CI workflow declares `permissions: contents: read`; the lint checks a skill's
  `metadata.version` line by line instead of a regex open to exponential backtracking.

## [0.8.0] - 2026-11-26

Verified against Vela CLI 0.34.0 and `Vela.Plugins` / `Vela.Testing` 0.45.0 (campaign 2026-11-26:
account-erp-outbound passes on Claude Code).

### Changed

- Verified against Vela CLI `0.34.0` and `Vela.Plugins` / `Vela.Testing` `0.45.0`: `contract/` refreshed,
  `references/cli-surface.md` points to the schemas of `vela help --json` (`documents.<name>.schema`, per-command
  `exitCodes`) instead of copying the JSON shapes; `plan`/`apply` exit `4` writes no JSON document.
- The CLI contract check also covers the JSON output: `contract/pack-reads.json` declares the fields the pack reads
  per document and the exit codes it handles per command. The daily drift fails only when one of them breaks (a read
  field removed, retyped or no longer required, a handled code gone, an unhandled code added, a read mode gone, a
  `schemaVersion` change); additive changes are reported as information.
- Vela.Plugins 0.45.0 disposes the `IDisposable` services an `AddScoped` factory creates: `plugin-authoring-api.md`
  says to return a new instance per execution (never a static one), and the review checklist rates a static one
  Required.
- `docs/index.md`: a clearer intro (the pack builds a Dataverse plugin from a user story and stops before
  deploying).

## [0.7.6] - 2026-11-26

### Changed

- The Vela site section is named **AI layer** and lives at `/vela/ai-layer/` (was "AI agents", `/vela/agents/`):
  it covers the whole pack, not only the agents (`docs/index.md`, `docs/toc.yml`, README, RELEASING.md).

## [0.7.5] - 2026-11-26

Documentation and release-process fix on top of v0.7.3; verified against the same Vela versions as 0.7.0.

### Fixed

- The pages of v0.7.3 named v0.7.0 (`docs/index.md` and the links to this repository). They now name their own tag;
  `scripts/check-docs.mjs --release vX.Y.Z` fails on any other tag or a plugin version that differs, and the
  `release-check` workflow runs it on every published release.
- The build loop diagram is back on one row (the two-row version lost the Verify → Review and findings → Implement
  arrows); the findings loop is dashed.

### Changed

- `RELEASING.md`: every release, a patch included, goes through a release pull request that names its tag.

## [0.7.3] - 2026-11-26

- Documentation patch: the build loop diagram on two rows (reverted in 0.7.5), `RELEASING.md` in three steps, the
  tag check in `scripts/check-docs.mjs`.

## [0.7.0] - 2026-11-25

Verified against Vela CLI 0.33.0 (0.33.1 has the same contract) and `Vela.Plugins` / `Vela.Testing` 0.44.0.

### Added

- Vela CLI contract check: `contract/` holds `vela help --json` of the verified CLI (0.33.0) and its version, the
  pack's single source of it. `scripts/check-cli-contract.mjs` (in `scripts/check.sh`) fails on a `vela` command
  or option the skills, references, agents or docs cite that the CLI lacks, and on a version mismatch with
  `references/cli-surface.md` or `docs/install.md`. A daily workflow diffs the newest Vela.Cli and opens an issue
  when a release changes something the pack uses (#149).
- `docs/install.md` states the minimum Vela CLI version and how to check it.

### Changed

- Version policy (`AGENTS.md` golden rule 2, `using-vela`, the session hook): an older minor Vela CLI stops the
  run with `vela update`, an older patch warns.
- Public preview: until 1.0 a minor release may break compatibility, a patch does not (`docs/overview.md`,
  `docs/install.md`, README).
- `ROADMAP.md` removed: the versioning rule, the release steps and the Vela compatibility policy are in
  `RELEASING.md`; plans and follow-ups are GitHub issues, triaged with `priority:` and `area:` labels.
- CI runs on GitHub-hosted runners only (the repository is public); the self-hosted runner is removed.

## [0.6.0] - 2026-11-24

Verified against Vela CLI 0.33.0 and `Vela.Plugins` / `Vela.Testing` 0.44.0.

### Changed

- `README.md` shortened to what the pack is, how to install it and how to contribute; the rest moved to `docs/`.
- `PluginPipeline` is the only test harness the skills teach, now that `PluginContext` is internal in
  `Vela.Testing` 0.44. The harness, pitfalls and CLI references are aligned with framework 0.44.0 and CLI 0.33.0.
- The generated Copilot agents load skills with Copilot's `skill` tool.

### Added

- `docs/`: the user documentation of the pack (overview, install, the build loop, project files, the deploy guard,
  one page per agent and per skill, how the pack is tested, FAQ). The Vela docs site publishes it as its "AI agents"
  section, copied from a pinned tag.
- `scripts/check-docs.mjs`, run by `scripts/check.sh`: every skill and agent has a page, every page is in the
  section's `toc.yml` with a description and one title, links stay inside the section or point at Vela's docs,
  links to this repository use a tag.
- GitHub Copilot CLI as an eval actor (`evals/tools/copilot_actor.sh`).
- Mutation checks in the evals: behaviour bugs planted after a run; each one the tests miss is a missing test.
- Campaign 2026-11-24 on Vela 0.44 / CLI 0.33: four scenarios pass on Claude Code and on GitHub Copilot CLI (on
  Copilot after a fix: the target solution is asked of the human, never `tbd` when one is reachable).

## Earlier releases

Condensed; the full history is in git (`ROADMAP.md` at [v0.6.0](https://github.com/allandecastro/vela-agentic/blob/v0.6.0/ROADMAP.md)).

- **0.5 (2026-11):** `PROJECT.md` as the only source of the publisher prefix and solutions, `--solution` required on
  plan and apply; one plugin class per table with behaviour-named handlers; one requirement per story; security-role
  models and read-denied cases; gitleaks and the `spec-check` tests in CI.
- **0.4 (2026-10):** guaranteed eval runs (hidden criteria, deterministic checks, a separate grader, N runs, pass
  rate); a leaner pack that discovers CLI and API detail instead of copying it; the rules registry and the test
  intent guard (`spec-check`).
- **0.3 (2026-09):** every skill has a passing blind scenario, one against a dev org; the isolated `vela-reviewer`
  as the default review; `scripts/check.sh` and a pre-push hook.
- **0.2 (2026-09):** skills self-contained once installed; agents with declared tools and a read-only reviewer; the
  apply guard parses commands and is embedded for Copilot; preview on the final package; `vela-custom-api`.
- **0.1:** the initial pack: skills, agents and references from one source for Claude Code and Copilot; the gated
  build loop with the Vela Canvas and the Build Report; the code-review gate; the optional apply guard; evals and
  the maintainer skills.

[Unreleased]: https://github.com/allandecastro/vela-agentic/compare/v0.6.0...HEAD
[0.6.0]: https://github.com/allandecastro/vela-agentic/releases/tag/v0.6.0
