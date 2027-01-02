<!-- GENERATED copy of references/build-report-template.md by scripts/sync-copilot.mjs. Edit the source file, not this copy. -->

# Vela Canvas (plan) & Build Report templates

The **Vela Canvas** is a REASONS-style spec adapted to Dataverse plugins (from Thoughtworks' SPDD): the
single artifact the reviewer reasons about, and the home of the decisions the tooling does not make
(Sync/Async, reuse-vs-new, services, naming, safeguards). It grows into the **Build Report**. Both are
Markdown + YAML front-matter; the PR body is its view for a reviewer (`pr-body-example.md`). Keep it **proportional**: one line per section is fine
for a simple story.

**One folder per change** (a story, a fix, a refactor): `docs/changes/<slug>/README.md` is the Canvas that becomes the Build Report (`kind:
canvas` → `kind: report`) - a short, durable record: decisions, cases, evidence lines, gate. The run's working
material stays **untracked** in `.vela-runs/<slug>/` (add `/.vela-runs/` to `.gitignore`): `trace.md` (the Run
trace), `review.md` (the reviewer's output, verbatim) and `plan.json` (`vela plan --out`); the PR body is
the README's view (`pr-body-example.md`), nothing else - nothing from `.vela-runs/` is pasted (with a cloud agent it
does not outlive the run), so the README's **Code review** section is the review the human reads. Before a project exists, write the README at that path under the working directory;
after `vela init`, at the same relative path inside the project. Never another path or name. A
new story on an existing plugin gets its **own** slug and file, referencing the plugin.

**Living spec (fix-spec-first):** a requirement change updates the Canvas **before** the code; a
behaviour-neutral refactor updates the code, then is **synced** back into the Canvas.

**Rules registry:** the Build Report is the history of one change; `docs/rules/<table>.md` is the current set of
business rules on a table (template at the end). The Canvas names the rules the story adds, changes or retires
(`rules:`). The registry is the **functional spec of the tests**: each rule's cases carry an id (`ACC-002/C1`)
and each test carries it (`[Trait("Case", "ACC-002/C1")]`). It is written in the **design** phase and is
**read-only during the build** (`spec-check`, a script of `vela-code-review`, checks it at review) - except a rule's trace lines
(`Implementation:` / `Tests:`), synced to the code like the Canvas, and a **review-driven amendment** (a new case
id, a corrected sentence) listed in the Canvas `amendments:` as `{id: <RULE>/<case> | <RULE>, review: <round>}` and
recorded in the Sync log with its finding. A change the builder finds useful without a finding (a new edge, a bulk
path) is not an amendment: it is a question for the human, or a follow-up story.
**Architecture decisions** are **ADRs**, one file each in `docs/adr/NNNN-<title>.md` (template at the end): a
choice that outlives the story, shapes structure, security, integration or data, and is costly to reverse -
the execution security context, an external provider and its failure policy (timeout, retry, what the user
sees), where data migration lives, a caching strategy, plugin vs Custom API vs flow. Written in the design phase
in the commit of the story that raises it (or by the dispatcher before parallel builds), read before planning,
cited by the Canvas (`{by: adr, what: "0001 - ..."}`), never re-asked. **Not an ADR:** a business rule
(`docs/rules/`, even when several rules share it), a choice local to the story (Canvas `decisions:`), a pack
convention (naming, documentation), a machine value (publisher prefix, solution - Vela's). An ADR is written at
the decision's own level: its title and Context name the policy ("SYSTEM only reads security metadata"), not the
story; the story's specifics (the table, the role) stay in the Canvas, which cites the ADR.

**Lifecycle = git.** Rules and ADRs carry no `proposed` / `active` / `accepted` status: on a branch or in a PR
they are proposed, merged on the base branch they are in force (the human merges - that is the approval).
A replaced rule is deleted with its tests, a replaced ADR edited or deleted - git keeps the history. Whether a story is deployed, and
where, is in the org (`vela inspect`) and the deployment's own record (the `vela apply` output, a pipeline run) - never
the registry or the story file.

## Vela Canvas (front gate - produced by `vela-plan-review`)

```markdown
---
kind: canvas
slug: account-default-description
date: 2026-09-25
status: draft             # draft | blocked (needs-input, undeliverable) | superseded - merging approves it;
                          # the Build Report then carries the run status (awaiting-apply).
entity: account           # table the step is registered on (may differ from the table it writes)
# Multi-step plugin: a `steps:` list instead of the scalar fields, e.g.
#   steps:
#     - {message: Create, stage: PreOperation, mode: Sync, filter: [Name], handler: OnDescriptionDefault, images: []}
#     - {message: Update, stage: PreOperation, mode: Sync, filter: [Description], handler: OnDescriptionCheck,
#        images: [{pre: [AccountNumber]}]}
message: Create
stage: PreOperation
mode: Sync
filtering_attributes: [Name]   # model property names (as FilterOn / --filtering-attributes take them)
images: []                # e.g. [{pre: [StateCode]}, {post: [StateCode, ParentCustomerId]}]
# A Custom API replaces message/stage/mode/filtering_attributes/images with:
#   custom_api: {unique_name: <pfx>_<Name>, binding: global | bound:<entity>, kind: action | function,
#                callers: [flows | code | web-api], inputs: [email:string!], outputs: [leadScore:int]}
reuse: new-plugin         # new-plugin | add-step:<PluginName> | change-step:<PluginName> | reuse:<name>
                          # change-step: a deployed step (read with `vela inspect`) changed or removed;
                          # list every step of the plugin under `steps:` (even one), each with
                          # change: keep | add | change | remove
service: none             # none | new:<Name> | reuse:<Name>
namespace_prefix: Zava    # scaffold --prefix (PascalCase namespace, not the publisher prefix)
rules:                    # rules this story adds / changes / retires in docs/rules/<table>.md
  - {id: ACC-001, change: add}            # add | change | retire | tests (its tests rewired, text unchanged)
supersedes: []            # slugs of earlier stories this one replaces, if any
amendments: []            # review-driven only: [{id: ACC-001/C3, review: 1}] - a case id, or the rule id for its text;
                          # your rule renumbered after merging the base: {id: ACC-003, was: ACC-002};
                          # a contradiction with a merged rule, or a case a surviving mutant exposed, as the human decided: {id: ACC-001/C1, by: human}
acceptance_cases:         # the rule's cases, by id - each becomes a test carrying [Trait("Case", "<id>")]
  - "ACC-001/C1 Given an account with no Description, When it is created, Then Description = 'Created via Vela plugin'"
  - "ACC-001/C2 Given a whitespace-only Description, When it is created, Then it is defaulted"
  - "ACC-001/C3 Given a non-empty Description, When it is created, Then it is left untouched"
decisions:                # business decisions and who or what made them (vela-grill answers)
  - {by: human, what: "'empty' means null or whitespace"}   # by: human | adr | rule (a registry rule it keeps)
                          # by: human = the human's answer (deferring to your recommendation included); the
                          # story's own words need no entry; your reading of them is a question, never a decision
assumptions:              # platform facts relied on, not decided by the human
  - "Create PreOperation edits of ctx.Request.Target are persisted with the record."
open_questions: []
skills: [vela-plan-review, vela-scaffold, vela-models, vela-plugin-authoring, vela-plugin-testing, vela-code-review]
---

## Canvas

### R - Requirements & DoD
<story verbatim; DoD = the acceptance cases in the front matter, never restated or counted>

### E - Entities
<entities and attributes read/written, e.g. account.description (read + write)>

### A - Approach
<stage, Sync vs Async and WHY (registration-rules); the steps already on the table; reuse vs new and WHY>

### S - Structure
<project, `vela add plugin` vs `vela add step`, new or reused service>

### O - Operations
<the RegisterStep() chain, the handler outline, the test cases (= acceptance cases)>

### N - Norms
<naming (generated conventions + prefix), thin handler/SRP, reuse over duplication>

### S - Safeguards
<registration legality (registration-rules), applicable gotchas, no secrets in code, stop before apply>

## Hand-off (only when status: blocked)
<the blocker, its evidence, what would unblock it, open questions. Nothing is scaffolded or packaged.>
```

## Build Report (deploy gate - the Canvas grown, with evidence)

Keeps every Canvas front-matter key (abridged below) and adds the build keys; `kind` and `status` change. Order:
what the human decides first (Gate, blocking decisions, rule fixes, assumptions), then what was built and its
evidence, the Canvas last.

```markdown
---
kind: report
date: 2026-09-25
slug: account-default-description
status: awaiting-apply    # the file's last state: nobody edits it after a deployment
entity: account
message: Create
vela_cli: <vela version>
framework: <Vela.Plugins version>
packages: [zava_Zava.Plugins.1.0.0.nupkg]   # every previewed package (+ zava_Zava.Integrations.<ver>.nupkg for an outbound call)
package_sha256: <sha256 of the previewed package>   # one per package: the plan's packages[].sha256
signed: no                # yes | no (a human signs before apply) | n/a (the human said not required) | unknown (asked at the gate) - `vela plan` does not tell
harness: pass             # pass | fail  (must be pass; a run over 0 tests is fail - it checked nothing)
analyzers: clean          # clean | violations  (authored code)
review: pass              # pass | block  (no unresolved Critical/Required)
plan_preview: changes     # changes (exit 8 with --detailed-exitcode) | clean (exit 0) | unavailable (record the command + exit)
plan_command: "vela plan -p artifacts/zava_Zava.Plugins.1.0.0.nupkg --solution ZavaSales --url <org> --detailed-exitcode --out .vela-runs/<slug>/plan.json"
---

## Gate - human approval required
Run to deploy (`--expect-sha256` refuses any package but the previewed one, exit `4`, before connecting):
`vela apply -p <pkg> --expect-sha256 <package_sha256> --solution <uniquename> <the plan's connection, e.g. --url https://<org>> [--secure-config <Name>=@<file>]` - this will: <exact changes from the plan's `operations`>.
A secure-config value the agent does not hold is an **open question** (who supplies it, how); the plan's
"expects the secure configuration" diagnostic stays as evidence - never a placeholder. Exit `7` = partial
apply (fix, re-run); `5` = not converged - both reported, never "done".
Rollback: `vela apply` of the package built from the base commit (`<base sha>`) - it removes the steps this story
added. Limits, stated: a first deployment (no plugin in the base package) leaves its steps registered - a human
unregisters them; data written meanwhile is not reverted.
Check on the org (only when the story depends on what the harness does not model - an outbound call, the org's
real roles, the order among Microsoft steps): <one operation to do, the expected result, `vela logs --type <PluginType> --errors --since 15m --url <org>`>.

## Blocking decisions (the human must answer before apply - a handful at most)
<business decisions not yet made by the human, most important first; a SYSTEM security context chosen
without the human is one of them>

## Rule fixes for the human to approve
<each review-driven amendment made in the build (its id, review round and finding), then the wording or case fixes
found during the build and not amended - none is final until the human approves it>

## Assumptions taken (FYI)
<platform facts and low-impact choices made without the human>

## What was built
- Commands run; components created / models generated; handler summary

## Evidence
- `dotnet build`: <0 errors, 0 VELA00x in authored code>
- Acceptance cases (RED→green): [x] empty→defaulted  [x] whitespace→defaulted  [x] non-empty→untouched
- Harness: <runner summary + runner name>; RED run: <summary> + the failing test names, each with its case id
- Solution: `vela solution show <uniquename> --json` → `{"solution": ..., "publisherPrefix": ...}` (exit 0)
- Package: <path> · sha256 <hash> · signed <yes/no/n/a/unknown>
- `vela plan --solution <uniquename>` (on that package, after review): <the `operations` apply WOULD run,
  every `diagnostics` line, the exit code; or "unavailable" with the exact command and exit code>

### Code review - <PASS | BLOCK>

<isolated `vela-reviewer` | self-review: no subagent available>, <n> round(s) · <n> Critical · <n> Required · <n> suggestions

**Blocking findings** (every Critical/Required of every round, copied as the reviewer wrote them; "None." when none)

| Round | Severity | Finding | Fixed in |
| --- | --- | --- | --- |
| 1 | Required | <file:line - what - why - fix> | <fix commit> (RED <commit>) · or `open` (then BLOCK) |

**Canvas decisions checked** (copied from the reviewer's last full round)

- <Sync/Async + stage, reuse vs new, service, filter, ...>: <what the reviewer confirmed>

**Suggestions (non-blocking)** (the Nits: <n>, applied / not applied)

1. <file:line - what - fix>

Copied from `.vela-runs/<slug>/review.md`, never summarised: the verdict is the last round's.

## Sync log
<Canvas changes made during the build (requirement change → Canvas first; refactor → synced back)>

## Canvas
<the approved Canvas carried forward as-is (its ### R-E-A-S-O-N-S sections); mid-build updates under "Sync log">

## Run trace (in `.vela-runs/<slug>/trace.md`, not in this README)
One row per step, appended as you go; the input for `vela-debug-plugin` and for diagnosing the run. Every value is copied from the
tool's output - `exit` is the real code, `-` when nothing ran. Never estimate a value you did not observe.

| # | step | skill | command | exit | verdict |
|---|------|-------|---------|------|---------|
| 1 | scaffold | vela-scaffold | `vela init ZavaSales --prefix Zava --publisher-prefix zava --solution ZavaSales` | 0 | ok |
| 2 | model | vela-models | `vela models --entities account --project src/Zava.Shared/Zava.Shared.csproj --url <org>` | 0 | Generated <N> file(s) |
| 3 | add | vela-scaffold | `vela add plugin AccountPlugin --entity Account --message Create --stage PreOperation --mode Sync --filtering-attributes name --handler OnDescriptionDefault` | 0 | Created |
| 4 | test-red | vela-plugin-testing | `dotnet test tests/Zava.Plugins.Tests -c Release` | 1 | RED 2 fail (expected) |
| 5 | verify | vela-plugin-testing | `dotnet test tests/Zava.Plugins.Tests -c Release` | 0 | GREEN 12/12 |
| 6 | review | vela-code-review | `vela-reviewer` | - | PASS 2 Nits |
| 7 | package | vela-apply | `dotnet build ZavaSales.sln -c Release` (→ `artifacts/zava_Zava.Plugins.1.0.0.nupkg`, dll checked) | 0 | ok |
| 8 | plan | vela-apply | `vela plan -p artifacts/zava_Zava.Plugins.1.0.0.nupkg --solution ZavaSales --url <org> --detailed-exitcode --out .vela-runs/<slug>/plan.json` | 8 | changes: create package + 1 step |
```

## Rules registry - `docs/rules/<table>.md` (one file per table, written in English)

One file per table, holding the rules **triggered** on it; a rule that also affects another table gets one
`See also` line in that table's file. Rules are written for the business, in Given / When / Then / Otherwise,
with the technical trace separate. A rule that relies on another names it in its **Given** (`Given the account's
website, already https by ACC-003, ...`) and in the cases that depend on it - a `See also` line alone does not
state the dependency. A rule whose outcome the user sees (a refusal, a warning) names its message in **Messages**:
the key, and the exact text in each of the project's languages - the code's message source is written from it, and
a case checks the text. A rule in the file on the base branch is in force; a retired rule is deleted with its
tests (git keeps the history).

```markdown
# Rules - account

### ACC-002 - An account with active contacts cannot be deleted
Since: account-delete-guard (2026-10-17)

Given an account that has at least one active contact (contacts whose parent customer is the account)
When a user deletes the account
Then the delete is refused with AccountHasActiveContacts
Otherwise (no active contact, or only inactive ones) the delete goes ahead

Cases (the functional spec of the tests - each test carries its id as [Trait("Case", "<id>")]):
  - ACC-002/C1 Given 2 active contacts, When the account is deleted, Then it is refused with "2 active contacts"
  - ACC-002/C2 Given only inactive contacts, When the account is deleted, Then it is deleted
  - ACC-002/C3 Given an active contact of another account, When the account is deleted, Then it is deleted

Messages (what the user sees - its key, then its text in each language the project supports, approved by the human):
  - AccountHasActiveContacts
      en: "This account has {0} active contacts. Deactivate them or move them to another account first."
      fr: "Ce compte a {0} contacts actifs. Désactivez-les ou rattachez-les à un autre compte d'abord."

Exceptions / assumptions:
  - Contacts the user cannot read are not counted (runs as the user - default security context)
Affects: contact

Implementation: AccountPlugin.OnDeleteGuard · Delete · PreValidation · Sync
Tests: AccountPluginTests

```

In the affected table's file: `See also ACC-002 (account) - deleting an account is blocked while it has active contacts.`

## ADR - `docs/adr/NNNN-<title>.md` (one decision per file, written in English)

A changed decision is edited in place (or the ADR deleted); git keeps the history. The frontmatter is
[MADR](https://adr.github.io/madr/)'s, without `status` (acceptance = the merge, in git) plus the scope:
`date` (last updated - a story that changes the ADR changes it), `decision-makers` (who decided: `human`, or
`agent (<story slug>)`), `applies-to: all` (every story) or `scoped` with `tables` (logical names) and `areas`
(`security`, `messages`, `data-access`, `integrations`, `registration`, `testing`, `deployment`). A decision that
limits what any story may do (running as SYSTEM, impersonation, an outbound call) is `all`. Agents open only
the ADRs that touch the story, so the list stays cheap as it grows. `spec-check` validates the frontmatter of an
ADR a story adds or changes.

**Reading them:** `head -8 docs/adr/*.md` shows every ADR's frontmatter and title; open each `all` one, each one
whose `tables` names a table the story touches or whose `areas` it involves, and any ADR without a frontmatter.

```markdown
---
date: 2026-10-23
decision-makers: [human]
applies-to: all
tables: []
areas: [security, data-access]
---
# 0001 - Plugins run as the calling user

## Context
Stories read other tables (contacts of an account); SYSTEM would expose rows the user cannot read.

## Decision
Plugins read and write as the calling user. SYSTEM only when a story justifies it in its Canvas.

## Consequences
Read-denied and write-denied cases are tested. A count may differ from what an admin sees.
```

## Project context - the body of `PROJECT.md` (written in English)

Vela owns the front matter (the values its commands take as flags); the body is the pack's **project context**:
what holds for the whole project and the agent cannot read from the org or the repo. Short; a section appears when
a story first needs it, never generated wholesale.

- **Written** by `vela-grill`, in the story's commit (the merge approves it): only the human's answers (offered as
  choices drawn from what the org or the repo shows), each line with its source and date. Never an agent assumption or a dispatcher's
  default - those stay in the Canvas.
- **Read** by `vela-grill` and `vela-plan-review` with the ADRs: never ask what it answers. Roles excepted: the
  users' role names are still asked per story. They appear only on a `Roles (proposed first, still asked per
  story)` line, never in another line.
- **Edited** only below Vela's text: never the front matter, never the team's own text. A later answer that changes a
  line replaces it, with the new date (git keeps the history).
- **Re-checked** before it is relied on, when a read-only command can confirm it (a Glossary column against the
  generated models, once its table is generated); a mismatch is a question.
- **Glossary:** a story term's meaning (`vela-grill`'s Meaning answer) - the term, the Dataverse element it means,
  and the table when the word means different things on different tables. A Meaning answer goes there unless the
  human scopes it to the story; a term the element's display name already says is not a line. A story that
  uses a term against its line is a question, like a rule conflict. Never a role (the `Roles` line).
- **Never in it:** an environment URL (per user), a secret, a person's name (write the role), what the org or the
  repo already holds (installed apps, provisioned languages, package ids, tables, privileges - the models hold
  columns and labels, not what a business word means), or a decision an ADR
  records (the ADR is its home).

```markdown
## Overview
- Purpose: field service for a utility's installers (human, 2026-11-03)
- Users: dispatchers and field technicians, in Field Service (human, 2026-11-03)
- Roles (proposed first, still asked per story): dispatchers → Field Service - Dispatcher (human, 2026-11-03)
- Scope: work orders and bookings; not billing (human, 2026-11-03)
- Integrations: the ERP, for parts stock (human, 2026-11-03)
- Languages: en, de - every message the user sees in both (human, 2026-11-03)

## Conventions
<only where the project differs from Vela, or Vela sets none>
- Message texts: a Dataverse labels table (human, 2026-11-03)
- Custom API classes: no Plugin suffix (human, 2026-11-03)
- AI attribution: a co-author trailer on commits (human, 2026-11-03) - without this line, none

## Glossary
- customer (work order) → msdyn_workorder.msdyn_serviceaccount, not msdyn_billingaccount (human, 2026-11-03)
- urgent → msdyn_workorder.msdyn_priority = Urgent (human, 2026-11-03)
- status (work order) → msdyn_workorder.msdyn_systemstatus, not statuscode (human, 2026-11-03)

## Delivery
- Environments: dev → test → prod, deployed by the release pipeline (human, 2026-11-03)
- `vela apply`: the dev lead, on dev only (human, 2026-11-03)
```
