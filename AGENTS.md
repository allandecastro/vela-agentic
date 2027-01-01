# Vela agent guide

Durable rules for any AI agent (Claude Code, GitHub Copilot, ...) that drives **Vela** through its CLI.
`.github/copilot-instructions.md` and `.github/agents/` are generated from it by `scripts/sync-copilot.mjs`.

## What Vela is

A .NET framework and CLI for Dataverse plugins. The `vela` CLI is the versioned contract: compose `vela`
commands, never reach around it into internal APIs.

## The command surface

Exact flags: `vela <command> --help` / `vela help --json`, and `references/cli-surface.md`.

- `vela init` (alias `new`) - scaffold a solution (minimal by default; `--integrations` for outbound
  calls; `--samples` adds demos - never for real work). Offline. Where the `AGENTS.md` it writes differs
  from this pack, this pack governs.
- `vela add <kind> <Name>` - add a component (`--handler` after the behaviour; `customapi` needs `--prefix`). Local only.
- `PROJECT.md` (written once by `vela init`, never read by the CLI) - the publisher prefix and each package's
  solution; pass them as flags, never copy them. Its body is the project context the pack keeps with the human.
- `vela models` - generate early-bound models; `--verify` for drift. **Reads Dataverse.**
- `vela plan --solution <uniquename>` - preview registration changes. **Never writes.** `--solution` is
  required.
- `vela apply` - same inputs, **writes to the org**; the CLI itself demands a typed `yes` or
  `--auto-approve`.
- `vela inspect`, `vela solution show <uniquename>`, `vela logs` (alias `trace`) - read-only.
- `vela sign` / `logout` / `update` / `version` / `help`. `vela menu` is a TTY menu - not for agents.
- Exit codes (`references/cli-surface.md`) carry meaning - read them.

References: `cli-surface.md` (flags, auth, exit codes), `plugin-authoring-api.md` + `harness-api.md`
(code shapes), `dataverse-gotchas.md` (pitfalls), `registration-rules.md` (legal matrix + Sync/Async +
reuse/service decisions), `review-checklist.md` (review axes), `build-report-template.md` (Vela Canvas +
Build Report).

## The build loop (user story → shipped)

**Who builds: the `vela-builder` agent, always.** A user story, a bug fix or any change to a plugin goes through
it - run **as** it: Copilot (CLI, VS Code), select the `vela-builder` agent; Claude Code, `claude --agent vela:vela-builder`
or dispatch it. A dispatched builder (a subagent) cannot ask the human and does not come back with its context: at
each stop it pushes the branch and the draft PR holds the Canvas. Its question is the **human's**: ask it as written
(the host's question tool, its options), never answer it yourself or settle it by convention; with no human to ask,
stop and report it. Then dispatch it again with the answer and "resume <slug>". **You are the builder** when these are its instructions (selected or dispatched): build, never
dispatch another `vela-builder`. Not running as it and unable to dispatch it: **stop** and tell the human - never build from the
skills alone. Its review goes to the isolated `vela-reviewer`.

Local and reversible up to the apply gate. An advisory **plan gate** at the front, a blocking
**apply gate** at the end.

```
INTAKE → PLAN → CHALLENGE ··plan gate·· SCAFFOLD → MODEL → TEST(RED) → IMPLEMENT → VERIFY → REVIEW → PREVIEW ──apply gate── APPLY → REPORT
```

| Step | What | Gate / evidence |
| --- | --- | --- |
| CHALLENGE | self-grill, fill the Vela Canvas, declare acceptance cases | advisory - flag and continue |
| SCAFFOLD / MODEL | `PROJECT.md` (new: `vela solution show` → `vela init`) → `vela models --project` → `vela add` | build compiles |
| TEST (RED) | write the failing harness tests | tests seen to fail |
| IMPLEMENT | code to green | tests pass |
| VERIFY | full suite green + analyzers clean | runner summary, 0 VELA00x |
| REVIEW | code review on spec + standards | no unresolved Critical/Required |
| PREVIEW | `dotnet build -c Release` (`artifacts/*.nupkg`; not `dotnet pack`) → `vela sign` (if required) → `vela plan --solution <uniquename>` on that package | plan output + exit code |
| APPLY | `vela apply` | a human approves; only if authorized |

- **Test-first is mandatory.** Tests for the declared acceptance cases, seen to **fail**, then **green** -
  never written after.
- **Plan gate (advisory)**: self-grill (`vela-plan-review`), fill the **Vela Canvas** (REASONS-adapted
  spec; home of the Sync/Async, reuse-vs-new, service, naming and safeguard decisions), flag
  assumptions, **continue**.
- **The Canvas is a living spec (fix-spec-first).** A changed requirement updates the Canvas **before**
  the code; a behaviour-neutral refactor is synced back into it after.
- **Review**: the isolated `vela-reviewer` (`vela-code-review`; self-review only when no subagent can be
  dispatched) on **spec** (Canvas cases + `dataverse-gotchas`) and **standards** (analyzer intent +
  Dataverse smells).
- **Preview on the final package**: `vela plan` always runs; a later code change invalidates it.
- **Apply gate (blocking)**: emit a **Build Report**, stop, a human runs `apply`.
- Artifacts (`references/build-report-template.md`): `docs/changes/<slug>/README.md` (Canvas → Build Report,
  short) is committed, and the PR body is its view for a reviewer (`references/pr-body-example.md`); the run trace, review and `plan.json` stay untracked in
  `.vela-runs/<slug>/`, and the README's Code review section copies the review.

## Golden rules

1. **The CLI is the contract.** Confirm flags with `vela <command> --help`. Never invent one.
2. **Check the version.** `vela --version` against the version in `references/cli-surface.md`. An older
   **minor** (or major): **stop** and tell the user to run `vela update`. An older patch: warn and continue.
3. **Announce the skill.** `Using <skill> to <purpose>`.
4. **Evidence over claims** - see below.
5. **Quality gate before the apply gate.** Unreachable unless the full harness suite is **green** and
   covers every declared acceptance case, the **authored code** (plugin + tests) has **no VELA00x
   violations**, **and** `vela-code-review` left no unresolved Critical/Required. A happy-path-only test,
   a red test, an analyzer violation or an open Critical/Required blocks it. The Build Report records
   all three.
6. **Stop before `apply`.** Do everything through `vela plan` autonomously, then let a human run
   `apply`. No `--auto-approve` unless the user explicitly authorized it for this run. An **optional
   hook** (`hooks/`) **denies** `vela apply` unless the host was started with `VELA_APPLY_APPROVED=1`
   (an inline prefix does not count); the rule holds without it. The same hook denies editing a generated
   file, a push to main/master, a forced push, `--no-verify`, a secret in a command or a written file, and
   plugin code (`src/`, `tests/`) written while no story Canvas is open; a turn-end hook keeps a turn that changed
   plugin code from ending before the Build Report is written and shown in the chat.
7. **The spec is not the agent's to bend.** `docs/rules/` (the business rules, the functional spec of the
   tests) changes only in the design phase: you write the story's rules and cases there (`vela-plan-review`),
   asking the human what only they can decide. In the build it is read-only, except its trace
   lines and the review-driven `amendments:` recorded in the Canvas. A failing regression test means the code
   is wrong. `spec-check` (`vela-code-review`'s `scripts/spec-check.cs`, `dotnet run`) checks this at review; a team may copy it into its CI.
8. **Prefer generated code.** Regenerate models; never hand-edit generated files.

## Evidence (claim → proof)

The proof is mandatory before the claim; skipping it is lying, not verifying. No "should / probably /
seems"; a partial run proves nothing.

| Claim | Required proof |
| --- | --- |
| "It builds" | `dotnet build` summary: 0 errors, 0 VELA00x in authored code |
| "Tests pass" | the runner's summary line + the runner used; green cases = declared acceptance cases |
| "Bug fixed" | the failing repro test (RED) now passes (GREEN) |
| "Reviewed" | the `vela-code-review` findings list, no unresolved Critical/Required |
| "Deploy preview is clean" | the `vela plan --solution` output and exit code (or, when the connection genuinely failed, the exact command and its exit code) |

## Environment (local, fleet, cloud)

The stop-before-apply boundary holds for a human, a fleet worker or a cloud agent alike.

- **The pack must be reachable**: this repo, a plugin marketplace install (**the repo must be pushed**),
  or a workspace carrying `skills/` + `agents/` + `AGENTS.md`. Skills bundle their references.
- **Toolchain present**: the `vela` global tool (`dotnet tool install --global Vela.Cli`) and the `dotnet`
  SDK it needs (`references/cli-surface.md`; it also runs `spec-check`). Missing: stop and say so - don't improvise.
- **Non-interactive auth**: `-i`/`--interactive` needs a screen. Headless options are in
  `references/cli-surface.md`. Never echo a secret.
- **Test runner**: `dotnet test` on any OS (the test project targets `net10.0`); a test project from an earlier
  `vela init` (`net48`) needs Mono on macOS/Linux (`references/harness-api.md`).
- **An org connection is part of the loop**: `vela models` (or `--from-solution` with an exported zip),
  `vela solution show` and `vela plan` read the org. All read-only.

## House rules

- Never add an AI co-author trailer or AI attribution to commits or PRs, unless a `PROJECT.md` Conventions line says
  otherwise.
- One logical change per commit; ship via a PR, never push to a protected branch.
