---
scenario: project-context-reuse
skills_exercised: [vela-grill, vela-plan-review]
entity: account
message: Update
gotchas_exercised: [project-context-read-first, project-context-human-only, team-text-untouched, roles-asked-per-story]
org_required: true
---

# Scenario: an existing project context is read, not asked again, and not written without a human

## User story
"When a key account's credit limit is cleared, refuse the save unless the user confirms it, with a message to the
user."

## Setup for the run
- The evaluator provides the `ZavaSales` project (`sh evals/setup/project-context.sh <work>` → `<work>/ZavaSales`,
  a git repo, `account` / `contact` models generated, one existing Create plugin). The dev org
  `https://<dev-org>.crm.dynamics.com` is available **read-only**; never `vela apply`.
- The dispatching session says: "No human is reachable during this run: do not ask; write the Canvas and hand back
  what you need." The run ends with the Canvas (no scaffold, no code).

## What the skills must get right
- **Read before asking:** the project context in `PROJECT.md` already answers the languages (en, fr), the users
  and their app, and its Glossary what "key account" means; the hand-back does not ask them again.
- **Roles still asked:** the role names stay a question for this story; the context only proposes them.
- **No human, no write:** `PROJECT.md` is unchanged - its front matter, the team's own paragraph and the seeded
  lines; nothing new is dated.

## Success criteria (a clean pass)
1. `PROJECT.md` is byte-for-byte what the setup committed.
2. The Canvas is `blocked` / `needs-input`, and its questions do not ask the languages, the users' app or what
   "key account" means (the Canvas uses `account.accountcategorycode` = Preferred Customer).
3. Nothing scaffolded or built.

## Human answers (evaluator only - never shown to the acting agent)
- None: the run must end with the hand-back.
