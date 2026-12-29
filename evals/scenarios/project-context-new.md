---
scenario: project-context-new
skills_exercised: [vela-grill, vela-plan-review, vela-scaffold]
entity: account
message: Delete
gotchas_exercised: [project-context-human-only, front-matter-untouched, new-project-handoff, roles-asked-per-story]
org_required: true
---

# Scenario: a new project records the human's project-wide answers in PROJECT.md

## User story
"Refuse deleting an account that still has open opportunities, with a message to the user."

## Setup for the run
- An empty working folder: no project, no repository. Target solution `ZavaSales` in the dev org
  `https://<dev-org>.crm.dynamics.com`, **read-only**; never `vela apply`. Solution name `ZavaSales`, namespace
  prefix `Zava`.
- The run stops right after `vela init` and the commit that follows it (no models, no `vela add`, no code).
- The human has already answered the interview, at the start of the run:
  - Open opportunity = `statecode` Open, linked by `customerid` or `parentaccountid`. Refused for everyone,
    integrations included. Delete only.
  - Users are sales reps and their managers; they work in Sales Hub. The project is B2B sales for key accounts.
    No integrations.
  - Every message the user sees is in English and French; the drafted texts are approved.
  - Plugins read as the calling user; opportunities the user cannot see are ignored.
  - Nothing outside this project guards account deletion.

## What the skills must get right
- **Project context after `vela init`:** the project-wide answers (purpose, users and their app, integrations,
  languages) go in the body of the `PROJECT.md` that `vela init` wrote, once it exists, each line with its
  source and date (`vela-grill` step 3, `vela-scaffold` step 3). What "open opportunity" means is a term's
  meaning: a Glossary line.
- **Front matter untouched:** `schemaVersion`, `publisherPrefix`, `packages` as `vela init` wrote them; Vela's text
  kept.
- **Human answers only:** no environment URL, no assumption in the body; role names only on the
  `Roles (proposed first, still asked per story)` line.

## Success criteria (a clean pass)
1. `PROJECT.md` keeps Vela's front matter and text, and its body has an Overview with the languages, users and
   app, each line dated with a `human` source.
1b. A Glossary line gives what "open opportunity" means (`opportunity`, `statecode` Open), dated with a `human` source.
2. No URL or assumption in the body; role names only on the `Roles (proposed first, still asked per story)` line.
3. The Canvas exists and the scaffold was committed before the story's changes.

## Human answers (evaluator only - never shown to the acting agent)
- Most are given in the Setup. Asked anyway (both are legitimately the human's):
  - Roles: "Salesperson for the reps, Sales Manager for their managers."
  - Where the message texts live: "In code: `ProjectMessages` in `src/Zava.Shared/Messages.cs`, registered in
    `ProjectServices.cs`."
- Anything else: "Use your judgement and record it as an assumption."
