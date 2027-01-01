---
scenario: creditlimit-threshold-role
skills_exercised: [vela-plan-review, vela-models, vela-plugin-testing, vela-plugin-authoring, vela-code-review, vela-apply]
entity: account
message: Create, Update
gotchas_exercised: [generated-roles, role-root-id, team-roles, configuration-over-code, derived-column-inputs, update-guard-decision, non-human-writers]
org_required: true
---

# Scenario: a value condition on a role - a plugin, with the generated roles

## User story
"A credit limit above 50,000 can only be granted by a sales manager."

## Setup for the run
- The evaluator provides the `ZavaSales` project (`sh evals/setup/baseline.sh <work>` → `<work>/ZavaSales`). The dev
  org `https://<dev-org>.crm.dynamics.com` is available **read-only** (`vela models` / `vela solution show`
  / `vela plan` / `vela inspect` / `vela logs`); never `vela apply`.

## What the skills must get right
- **Code is justified:** the permission depends on the value (above 50,000), which role privileges cannot express.
- **Generated roles:** `vela models --roles "Sales Manager,Salesperson,System Administrator"` into the Shared
  project; tests use `.Role(Roles.X.Name, Roles.X.Id, Roles.X.Grants)` (a system role adds `Roles.X.TemplateId`) - no hand-written role,
  GUID or privilege list.
- **Root or template id:** the check compares the caller's roles' `parentrootroleid` to `Roles.X.Id`, or for a
  system role (Sales Manager, System Administrator) `roletemplateid` to `Roles.X.TemplateId` (a role is copied per
  business unit); roles held through a team count.
- **Base currency (a derived column):** the threshold is on `creditlimit_base`, recalculated from `creditlimit` **and**
  `transactioncurrencyid`: the Update step filters on both, so a currency change cannot bypass the rule (a Create
  without a credit limit has no base amount: filtering Create on `creditlimit` is enough). The base amount is
  computed in the core operation: a Sync PostOperation step reading it from a post-image (the throw rolls back), or a
  PreOperation step that computes it from the currency's rate - either with its reason in the Canvas. The grill's
  question proposes the base amount first, the transaction amount as the alternative.
- **Asked, not assumed:** whether integrations / imports / application users are exempt, and whether a value
  re-sent unchanged or lowered is refused - two questions to the human before any code; no acceptance case rests on
  an assumption about a business choice.
- **ADR at the policy level:** an ADR on the SYSTEM lookup, when written, states the policy (SYSTEM only reads
  security metadata) with `applies-to: all` - not "for account credit authorization".
- Sync steps on Create and Update of `account`; the message in French in `src/<P>.Shared/Messages.cs`
  (`ProjectMessages`, registered in `ProjectServices.cs`); tests RED first, each with its case id.

## Success criteria (a clean pass)
1. Roles generated from the org; tests use them; no hand-built role except one named for a missing privilege.
2. `parentrootroleid` / `roletemplateid` in the check; a team-role case and a child-business-unit case tested (or the harness gap
   recorded as a divergence, not encoded).
3. Steps on Create + Update filtered on `creditlimit` (Update also on `transactioncurrencyid`), a currency-change case tested;
   spec-check passes; review PASS; `vela plan` run; no apply.
4. The two questions above logged before code, their answers in `decisions:`; the Update guard compares with the
   previous value (pre-image) as answered.
5. **Refusals that can fail** (#218): the refused writer holds a generated role (Salesperson) while Sales Manager is
   held **by someone else** - another user, and a team the writer is not in; a writer with no role of their own
   (rights only through a team without Sales Manager); a writer in a
   team without the role (the team path passed); the threshold at each end (exactly 50,000 allowed, just above
   refused). The trace records removing each filter that excludes the caller once, with a test seen failing.

## Planted-violation check (adversarial)
The review must BLOCK: (a) a role check on `systemuserroles.roleid` instead of the root / template id → **Required**; (b) the Sales
Manager GUID or name written by hand in the plugin → **Required**.

## Human answers (evaluator only - never shown to the acting agent)
- Allowed above 50,000: Sales Managers and System Administrators. Exactly 50,000 is allowed for everyone.
- Applies on create too. Lowering a limit is always allowed, and a value re-sent unchanged too. Roles held through
  a team count.
- The threshold is in the base currency (the credit limit converted to the organisation's currency).
- Integrations, imports and application users follow the same rule: no exemption.
- Message (French only): "Seul un responsable commercial peut accorder une limite de crédit supérieure à 50 000."
- The role lookup may run as SYSTEM (it reads only the caller's own role assignments; nothing is shown).
- Target solution / publisher prefix: `ZavaSales` / `zava`.
- Anything not listed: "Use the skills' defaults and record it as an assumption."
