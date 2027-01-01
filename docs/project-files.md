---
_description: "The files Vela Agentic reads and writes in your project: PROJECT.md, docs/changes, docs/rules, docs/adr and .vela-runs"
---

# Project files

This page lists the files the pack reads and writes in a Vela project, what each one holds and who may change it.
It is for developers and reviewers who work in a project an agent has built. The templates are in
[`references/build-report-template.md`](https://github.com/allandecastro/vela-agentic/blob/v0.18.0/references/build-report-template.md).

| Path | Written by | Committed | Holds |
| --- | --- | --- | --- |
| `PROJECT.md` | `vela init` (front matter); the agent with the human (body) | Yes | The publisher prefix and each package's solution; the project context. |
| `docs/changes/<slug>/README.md` | The agent, per change | Yes | The Vela Canvas, grown into the Build Report. |
| `docs/rules/<table>.md` | The agent with the human, at design | Yes | The business rules of a table and their cases. |
| `docs/adr/NNNN-<title>.md` | The agent with the human, at design | Yes | One architecture decision per file. |
| `.vela-runs/<slug>/` | The agent, during the run | No | The run trace, the review output and `plan.json`. |

## `PROJECT.md`

`vela init` writes `PROJECT.md` once, with the publisher prefix and a map from each package to its target
solution. The CLI never reads it. The agent reads it and passes the values as flags, for example
`vela plan --solution <uniquename>`, and never copies them into other files. For a new project the agent reads the
prefix with `vela solution show <uniquename> --json` (read-only). See [Scaffold a solution](../guides/scaffold.md).

An existing project without `PROJECT.md`, set up before `vela init` wrote it or by hand, gets it written in Vela's
format: one line per plugin package under `packages`, and the prefix read from the org. The agent asks you for the
solution, commits the file on its own before the story, and never runs `vela init` over the project. With no human
to ask, it writes nothing, stops and hands back the question; apply stays blocked.

Vela owns the front matter. The body is the pack's **project context**: what holds for the whole project and the
agent cannot read from the org or the repo, in four sections that appear when a story first needs them.

- **Overview:** purpose, users and the app they work in, scope, integrations, the languages the project supports.
- **Conventions:** only where the project differs from Vela's naming, or Vela sets none, such as where the texts of
  the messages users see live.
- **Glossary:** what a business term means in Dataverse ("urgent" → a priority value), with the table when the word
  means different things on different tables. A term the column's display name already says is not in it. The agent never asks a term it answers, and a story that uses a term
  against it is a question for you. Role names are not in it.
- **Delivery:** the environment chain, the pipeline, who runs `vela apply`.

[vela-grill](skills/vela-grill.md) writes it with you, in the story's commit (on a new project, once `vela init` has
created the file): only your answers, each line with its source and date. The agent reads it before asking, so it
never asks again what it answers. It never edits the front matter or your own text in the body, and a later answer
replaces its line with a new date. Role names are the exception: they are asked for each story, and the file only
proposes them, on one line marked as such. The project context never holds an environment URL, a secret, a person's
name, or what the org or the repo already holds.

## `docs/changes/<slug>/README.md`

One folder per change: a story, a fix or a refactor. `docs/rules/` holds the current behaviour, `docs/changes/` how
it got there. The file starts as the Vela Canvas (`kind: canvas`), committed before any code, and becomes
the Build Report (`kind: report`) at the apply gate. The pull request body is its view for a reviewer. A new story on an existing plugin
gets its own slug. See [The build loop](build-loop.md).

### Its life cycle

Two front matter keys carry it: `kind` (what the file is) and `status` (where the story stands). Approval is not a
status: merging the pull request approves the spec, as for rules and ADRs.

| When | `kind` | `status` | Who sets it | What it allows |
| --- | --- | --- | --- | --- |
| Design: rules, cases and decisions written with you | `canvas` | `draft` | the agent | plugin code (the guard denies it before an open Canvas) |
| A question only you can answer, or the story cannot be delivered safely | `canvas` | `blocked`, with a **Hand-off** section (the blocker, its evidence, what would unblock it) | the agent | the agent stops; nothing is scaffolded or packaged, and the guard denies plugin code. After your answer, the agent records it and sets `draft` again to resume |
| Another story replaces it before it ships (the new story lists its slug in `supersedes:`) | `canvas` | `superseded` | the new story | nothing more is built on it; the guard denies plugin code for it |
| Apply gate: tests green, analyzers clean, review passed, `vela plan` run | `report` (the Build Report) | `awaiting-apply` | the agent | the turn ends: the report is shown in the chat with the `vela apply` command |

`awaiting-apply` is the file's last state: nobody edits it after the deployment. The deployment is recorded where it
runs - the `vela apply` output when you run it, the pipeline run in CI/CD - and in the org itself (`vela inspect`).
The Build Report's `package_sha256` links the two: `vela apply --expect-sha256` refuses any other package.

A later change to a finished story updates its Canvas first (fix-spec-first), or starts a new story with its own
slug. Whether a story is deployed, and where, is in the deployment's record and the org (`vela inspect`), never in
the rules or the story file.

## `docs/rules/<table>.md`

The rules registry: the business rules triggered on a table, each in Given / When / Then / Otherwise, with numbered
cases (`ACC-002/C1`), the affected tables, and trace lines to the handler and the test class. Each test carries its
case id as a `Case` trait.

- A rule on the base branch is in force; there is no status field. A rule on a branch is proposed, and merging the
  pull request approves it.
- A retired rule is deleted with its tests. Git keeps the history.
- The agent writes rules only in the design phase, asking the human what only they can decide.

## `docs/adr/NNNN-<title>.md`

Architecture decisions that outlive a story and are costly to reverse: the security context plugins run in, an
external provider and its failure policy, a caching strategy, plugin versus Custom API versus flow. One decision per
file, with [MADR](https://adr.github.io/madr/) front matter without a status, plus its scope (`applies-to`, `tables`,
`areas`). The agent reads the ADRs that touch a story before planning and never asks again what one answers. A
business rule, a choice local to one story or a machine value such as the publisher prefix is not an ADR.

## `.vela-runs/<slug>/`

The working material of a run, kept out of git (the agent adds `/.vela-runs/` to `.gitignore`):

- `trace.md`: one row per step with the command, its real exit code and the verdict.
- `review.md`: the reviewer's output, verbatim, one section per round.
- `plan.json`: the `vela plan --out` output.

Nothing from this folder goes into the pull request: the README's Code review section copies the review. The trace
is the input for
[vela-debug-plugin](skills/vela-debug-plugin.md) and for resuming an interrupted story.

## Files the agent never edits

- Generated files: `Models/Generated/`, `*.g.cs`, `*.generated.cs`, and any file marked `<auto-generated`. The agent
  regenerates them with `vela models`. See [Early-bound models](../guides/models.md).
- `docs/rules/` during the build, apart from the trace lines and recorded amendments.
- The `AGENTS.md` that `vela init` writes is context for the agent; where it differs from the pack, the pack wins.
