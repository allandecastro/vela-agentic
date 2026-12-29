---
_description: "The vela-code-review skill: spec-check, then an isolated review on spec and standards before the apply gate"
---

# vela-code-review

This page describes `vela-code-review`, the skill that reviews a change between verification and the apply gate. It
is for developers who read the findings and decide on the change.

## When it triggers

Once the tests are green and the build has no analyzer violation, before the Build Report.

## What it does

1. Commits, then takes the diff against the branch point.
2. Runs **`spec-check`**, a script bundled with the skill (`dotnet run`). It fails when the rules registry changed
   outside the rules the Canvas declares, when an existing test was changed or deleted for a rule the story does not
   change, or when the story takes a rule id or ADR number already used on the base branch. A failure blocks before
   any review.
3. Dispatches [vela-reviewer](../vela-reviewer.md) with the real material pasted in: the diff, the Canvas, the RED
   and GREEN test output, the build's diagnostic lines, the `spec-check` output and the run trace.
4. Saves the reviewer's output unchanged in `.vela-runs/<slug>/review.md`, before acting on it: from its `Verdict:`
   line to its end line. A reply without that shape is dispatched again, never summarised.
5. Fixes each Critical or Required finding, verifies again and asks for a scoped re-review. A full review again only
   when a fix touches the registration, the security context, data access, an outbound call or most of the code.

The review has two axes: **spec** (the diff against the Canvas cases and decisions) and **standards** (analyzer
intent, Dataverse pitfalls, registration legality, SOLID and DRY). On the spec axis, a test that cannot fail when
the code is wrong is a Required finding: a boundary tested at one end only, or a role rule's refusal tested while
nobody holds the role. So is a rule whose text disagrees with one of its cases.

## What it reads and writes

- Reads the diff, the Canvas, `docs/rules/`, `docs/adr/` and the project context in `PROJECT.md`.
- Writes `.vela-runs/<slug>/review.md`, and copies it into the Code review section of the Build Report.

## What it never does

- Reach the gate with an unresolved Critical or Required finding.
- Dismiss a finding on its own: only the reviewer or the human closes one.
- Change a rule in `docs/rules/` during the build without a review finding. A finding may be fixed as an amendment
  recorded in the Canvas with its review round, and every amendment goes to the gate for the human to approve.
- Self-review when a reviewer agent can be dispatched. When none can, the Build Report says so.

Why `spec-check` exists, what each failure means and how to fix it, and how to run it in your own CI:
[The spec check](../spec-check.md).

Source: [`skills/vela-code-review/SKILL.md`](https://github.com/allandecastro/vela-agentic/blob/v0.17.0/skills/vela-code-review/SKILL.md).
