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
intent, Dataverse pitfalls, registration legality, SOLID and DRY).

## What it reads and writes

- Reads the diff, the Canvas, `docs/rules/` and `docs/adr/`.
- Writes `.vela-runs/<slug>/review.md`, and copies it into the Code review section of the Build Report.

## What it never does

- Reach the gate with an unresolved Critical or Required finding.
- Dismiss a finding on its own: only the reviewer or the human closes one.
- Fix a rule's wording in `docs/rules/` during the build; that goes to the gate for the human.
- Self-review when a reviewer agent can be dispatched. When none can, the Build Report says so.

## Running `spec-check` yourself

You can run [`spec-check.cs`](https://github.com/allandecastro/vela-agentic/blob/v0.9.1/skills/vela-code-review/scripts/spec-check.cs)
in your own CI, from the project root, after `dotnet build` (it reads the restored `Vela.Plugins.dll`):

```sh
git fetch origin
dotnet run <pack>/skills/vela-code-review/scripts/spec-check.cs -- \
  --base origin/main --canvas docs/features/<slug>/README.md
```

The base is the branch the story merges into: fetch first and pass the remote branch (`origin/main`), because a
stale local base misses a rule id or ADR number taken on main in the meantime. The Canvas declares the rules the
story adds, changes or retires. Run it from the project root, or point it at the repository with its `repo` option.

It reads git history and writes nothing. Its outcomes:

| Outcome | Meaning | What to do |
| --- | --- | --- |
| Exit `0` | Clean. | Continue to the review. |
| Exit `1` | A violation (listed). | It blocks the review: go back to design with the human, or fix the code. |
| Exit `2` | Cannot check: the base is not a commit, or the project is not restored. | Fix and re-run. Never a pass. |
| `NOTE` line | An id already used twice on the base, by two merged stories. | Not blocking. Renumber it in a separate change, not in this story. |
| "nothing to check" | The project has no `docs/rules/` registry. | Recorded as not checked, never as a pass. |

Source: [`skills/vela-code-review/SKILL.md`](https://github.com/allandecastro/vela-agentic/blob/v0.9.1/skills/vela-code-review/SKILL.md).
