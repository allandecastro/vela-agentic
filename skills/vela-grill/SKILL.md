---
name: vela-grill
description: Use when a user story is ambiguous or underspecified and only the human can resolve it before building (also run by a human as /vela-grill).
compatibility: "vela CLI + dotnet SDK."
license: MIT
metadata:
  version: "0.1.23"
---

# Grill the story (interview the human)

> Paths like `references/<file>.md` in this skill are relative to **this skill's folder** (the
> directory containing this `SKILL.md`), not to the project you are working in.

Interview the human until no branch of a vague story is unresolved. Interactive sibling of
`vela-plan-review`.

## When to use

- The user asks for `/vela-grill`, or Intake surfaced ambiguity that assumptions can't safely close.

## Process

Announce: `Using vela-grill to resolve the story`.

1. Read the ADRs that touch the story (`docs/adr/`, listed by their frontmatter), the `docs/rules/` files of
   the tables involved and the project context (the body of `PROJECT.md`): never ask what they already
   answer. Restate the story and name the entity/message you think it implies.
2. Ask **one focused question per decision**, always **as a choice**; independent decisions may share a turn,
   numbered, each answerable on its own. Options: your proposal first, marked recommended, then the alternatives -
   a drafted text (a message, in every language asked) written out in full, a name proposed from what you read (the
   org's roles, the model) - so the human picks instead of retyping. Never an open question with no options. With
   the host's question tool, which adds the free-text answer itself - don't add "Other" or a separate text field:
   Claude Code's `AskUserQuestion`; Copilot's `ask_user` (`choices`, or a form whose every field has an `enum`; the
   hook denies a text-only field). In the chat, without one, number the options and end with "Other - write it".
   Roughly in this order,
   skipping what the story answers. Only **business decisions** go to the human; platform facts are
   yours (or assumptions). A business value nobody raised that changes no acceptance case (e.g. which Inactive status
   reason) may take the platform default as an assumption. Ask every edge value that changes an acceptance case (scope,
   empty/malformed input) before ending.
   - Meaning: which column/table (standard or custom) does each story term mean?
   - Direction: which record drives the change, which is written, via which lookup/relationship?
   - Trigger: which message, which attribute? Do **other events** (delete, re-parent, bulk) reach the
     same outcome - in scope?
   - Timing: Sync (blocks the user, rolls back together - even at PostOperation) or Async (never blocks,
     fails on its own)? State each consequence in the question.
   - Data: exact values read and written; defaults and edge cases. A rule that refuses a value on Update: does it
     also refuse that value re-sent unchanged, or lowered while still over the limit (answered with a pre-image)?
     A limit on a money amount: propose the base-currency value (the currency from `vela env show`; `<column>_base`, so a currency change cannot
     bypass it - `references/dataverse-gotchas.md`), the transaction amount as the alternative. A limit, rate or
     list: the same in every environment, or set per environment (an environment variable)?
   - Event or invariant: a reaction to one event, or a rule that must always hold (then which other changes -
     another lookup, a re-parent - must also enforce it)?
   - Security context: calling user (default) or elevated? If the human defers to the defaults while you recommended otherwise, apply the
     default and list your recommendation as an open question at the gate.
   - Roles, when the behaviour depends on the user's rights (read as the user included) - exact names (the tests
     use the generated `Roles`, `vela models --roles`). Never assumed, even from the project context (it only
     proposes the first option); no default covers it, and a "defaults for the rest" answer does not answer a
     question not yet asked. The org's roles unreadable (`vela models --roles` denied or failing): say so in the
     question and propose the story's words as the first option. Asked with a proposed name and the human defers
     ("use your proposals", "defaults for the rest"): that is the human's answer - apply the proposal, record it
     `by: human`, list it at the Gate. Three questions, each its own:
     - which roles the allowed users hold;
     - which roles the refused users hold (the refusal tests run with them);
     - who writes these rows with no person behind it (integrations, imports, application users, flows): same
       rule, or exempt?
   - A message the user sees: which languages (propose the ones `vela env show` lists as provisioned; one the project
     needs but the environment lacks is a gap to raise) and where the texts live (the source: in-code dictionary, labels
     table or RESX web resources - once per project, then a `Conventions` line of the project context; the keys
     are always in `Messages.cs`), and the exact text in each language (draft it, the human approves it; it goes
     in the rule's **Messages**) - never assumed; no default covers it.
   - Target solution unique name, if `PROJECT.md` does not give it (never invented). Not the publisher prefix:
     `vela solution show <uniquename> --json` reads it; ask only if that fails.
   - Definition of done: only if not derivable; otherwise state it back.
   Stop once every branch that changes the registration or the acceptance cases is resolved.
3. Record answers in the Vela Canvas (`references/build-report-template.md`) as the human's decisions;
   platform facts (`references/registration-rules.md`, `references/dataverse-gotchas.md`) go under
   `assumptions:`. An answer that holds for the whole project (purpose, users, app, scope, integrations,
   languages, a naming convention, delivery; a term's meaning - the Glossary, unless the human scopes it to the
   story) also goes in the project context, with its source and date (template:
   `references/build-report-template.md`) - the human's answers only. No `PROJECT.md` yet (a new
   project): they stay in the Canvas `decisions:`, and `vela-scaffold` adds them once `vela init` wrote it.
4. Hand back to `vela-plan-review` to finish the Canvas, then continue (`vela-scaffold`).

## Rationalizations (excuse → rebuttal)

- "I'll assume and move on." → Assumptions belong to `vela-plan-review`; this skill runs because the
  human must decide. Ask.
- "Too many questions annoys the user." → Each load-bearing, numbered, one-line answers. Vague builds annoy more.

## Red flags

- Broad open questions instead of load-bearing ones tied to the registration.
- Ending the interview with a branch still unresolved.

## Verification

- The Canvas has no unresolved branch; every **business decision** came from the human (marked as
  such); only platform facts are assumptions.
