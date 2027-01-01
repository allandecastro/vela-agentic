---
_description: "The vela-builder agent: drives a user story through the build loop and stops at the apply gate"
---

# vela-builder

This page describes `vela-builder`, the agent that takes a user story through the whole build loop. It is for
developers who hand it a story and for reviewers who read the result.

## What it does

`vela-builder` loads [using-vela](skills/using-vela.md), then the skill each step names, and works through the
[build loop](build-loop.md): intake, plan, challenge, scaffold, model, failing tests, implementation, verification,
review, package and preview. It is autonomous up to the preview: the org is only read. It then writes the Build
Report and stops.

- **Questions:** autonomous means no org write, not no question. A business decision the story leaves open goes to
  the human through [vela-grill](skills/vela-grill.md), as choices in the host's question form (`AskUserQuestion`
  on Claude Code, `ask_user` on Copilot; the agent's tool list carries it). With no human reachable, it stops after the Canvas and hands
  back the questions.
- **Review:** the only agent it dispatches is the read-only [vela-reviewer](vela-reviewer.md).
- **Pull request:** it branches before scaffolding, pushes and opens a draft pull request once the Canvas exists, and,
  as its last action at the apply gate (tests green, analyzers clean, no open Critical or Required finding), marks it
  ready; an open question stays in the body's warning. The pull request body is the Build Report laid out for a
  reviewer, refreshed as the README changes. No AI attribution in commits or the pull request, unless a `PROJECT.md`
  Conventions line says otherwise.
- **Run trace:** it keeps one row per step in `.vela-runs/<slug>/trace.md`.
- **Resume:** an interrupted story restarts from the Canvas, the trace and the git log, at the first step with no
  evidence. It never asks again what the Canvas records. When another story merged meanwhile, it merges the base
  into its branch (never a rebase: no force push), renumbers its own rule if the base took its id, asks you about a
  rule merged meanwhile that contradicts its own, then re-runs the tests, `spec-check`, a review and `vela plan`.

## What it never does

- Run `vela apply` or pass `--auto-approve`, unless the user authorized an unattended apply for that run. A ready
  or merged pull request does not mean the org was written.
- Build on a guessed business decision.
- Scaffold, package or open a pull request for a story it marked `status: blocked`.

## Tools

`Bash`, `Read`, `Edit`, `Write`, `Grep`, `Glob`, `Skill` and `Agent`. On Claude Code `using-vela` is preloaded;
on Copilot the generated agent loads the skills with Copilot's `skill` tool.

Source: [`agents/vela-builder.agent.md`](https://github.com/allandecastro/vela-agentic/blob/v0.18.0/agents/vela-builder.agent.md).
