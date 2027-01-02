---
name: vela-plugin-testing
description: Use when a Vela plugin's behaviour needs proving without a real Dataverse org, including writing the failing (RED) tests before implementation and reproducing a reported bug as a failing test.
compatibility: "vela CLI + dotnet SDK."
license: MIT
metadata:
  version: "0.1.21"
---

# Verify with the Vela.Testing harness

> Paths like `references/<file>.md` in this skill are relative to **this skill's folder** (the
> directory containing this `SKILL.md`), not to the project you are working in.

Prove plugin behaviour locally with **`Vela.Testing`**; nothing deploys until it is green. **Read
`references/harness-api.md` first** (API, runner commands); this is the workflow.

## When to use

- **Before** authoring logic (test-first), then implement to green (`vela-plugin-authoring`).
- To reproduce a reported bug as a failing test before fixing it.

## Coverage (mandatory - no happy-path-only)

One case for each, from the Canvas's acceptance cases:
- the **primary behaviour**;
- a **transformation** (upper-case, trim...): already in form, fully not, and **mixed** (`abc` / `ABC` /
  `aBc-1`);
- each **edge** (empty / null / invalid / boundary) - for text, `""`, `null` and whitespace-only are three
  cases; a boundary, position, length or match guard at **each end**: a value equal to the limit and one past it,
  on **every branch that compares** (a comparison with the previous value too: raised, equal, lowered), each case
  reaching that comparison past the earlier guards (a derived value: equal reached from other inputs, e.g. another
  amount in another currency); `@x.com` and
  `user@`; text before and after an exact match;
- each **applicable gotcha** (`references/dataverse-gotchas.md`): image, filtering attribute,
  relationship scope, bulk `*Multiple`, async step (failure lands in `AsyncStepFailures`, not thrown);
- on **Update**: column **not sent** vs **cleared** (sent as null) vs **re-sent empty while already empty** - different cases. A column that can't
  be cleared (`statecode`): "sent with the same value" instead. On **Create**, a filtered column sent as null
  is its own case too;
- a **bug repro** covers the class of inputs, not only the reported value (a host with and without a dot);
- negative pipeline cases ("same value" **and** "cleared") assert the step **ran** (`ExecutionLog`,
  `HandlerInvoked`) and left the value alone - else a broken trigger passes too. "Does not fire" asserts
  `Assert.Empty(p.ExecutionLog)` (filter not matched) or `HandlerInvoked == false` (skipped: out of
  `ForRelationship` scope, depth guard) - plus the effect.
- what must **not** change is asserted when the story depends on it (the other columns, no extra write) -
  untested behaviour is unprotected;
- a "does nothing" case **seeds the state the bug would change** (reactivation: an *active* contact stays
  active) - a start state already equal to the expected one proves nothing;
- a read of other rows (a lookup, a query) **seeds a non-matching row too** (another account, an inactive
  contact), seeded **first** so a dropped filter would return it - otherwise the filter is untested;
- an **authorisation** rule ("only X may ..."): the refused caller holds a **generated** role that is not X (missing
  from `Roles`: regenerate with `vela models --roles` naming it - never build it in the test), and X is
  held **by someone else** (another user, a team the caller is not in) - a refusal where nobody holds X proves only
  "nobody qualifies". Also: a caller with **no role of their own** (rights only through a team without X - in a PreOperation or
  PostOperation step, a caller with no rights at all is refused by the platform first, so that test proves nothing), refused with the
  rule's message; each early exit passed (a team path: the caller is in a team without X); a user in a **child
  business unit** when the check reads roles; each filter that excludes the caller - on every query that reads the
  caller (a team path has two: membership and team roles) - is proven by a mutation check (step 6);
- a registration edge the story **keeps** (a deployed filter, a "does not fire") is a case like a new one.

**Runner:** **`PluginPipeline`**, the only harness - it runs the registration as Dataverse does (filters,
images, ranks, cascades, async); a class with several steps on one trigger is tested on their combined effect. A
case needing a depth, shared variables or a parent context registers the plugins that produce them
(`references/harness-api.md`).

## Process

Announce: `Using vela-plugin-testing to <purpose>`.

1. `vela init` scaffolds a `.Tests` project (unless `--no-tests`). Run `vela add test <Name> --kind plugin --entity <Entity> --message <M>` **inside the test project**; after
   `vela add step`, re-run it with the new message (it completes the class; no `--force`). Fill the
   generated tests: real value for the filtered column, replace `todo_*` placeholders, put a case in the stub (un-skip it) or delete it.
   `--kind customapi`: set the inputs, remove `Skip`.
2. Write the tests in the real shape (`references/harness-api.md`), e.g.
   ```csharp
   var p = PluginPipeline.Empty().Register<AccountPlugin>();
   var id = p.Service.Create(new Account { Name = "Zava" });
   var saved = p.Service.Retrieve<Account>(id, a => a.Description);                 // using Vela.Context;
   Assert.Equal("Created via Vela plugin", saved.Description);                       // what was saved
   ```
3. Write the full **Coverage** set.
4. **RED first (mandatory):** behaviour cases **fail** for the right reason before any logic; a no-op case
   that passes at RED asserts the handler ran (`HandlerInvoked`) or is backed by a mutation check (guard/no-op
   cases may pass - list them). **Commit the RED tests alone** (provable in git), then hand off; come back for
   step 6 once green.
5. Run `dotnet test` on every test assembly (`<P>.Integrations.Tests` too); a test project from an earlier
   `vela init` (`net48`) needs Mono on macOS/Linux (`references/harness-api.md`).
6. **After GREEN - mutation checks:** commit the code first, then for each guarded no-op case, each filter that
   excludes the caller and each comparison flipped to its twin (`>` ↔ `>=`): edit the file in place, run, see a
   test fail, `git checkout -- <file>` - never a copy outside the project. One trace row per check, with the
   failing tests' names. A mutant no test kills because the registry lacks the case is a design question: ask the
   human (`vela-grill`), then record the case as `{id: <RULE>/<case>, by: human}` with the answer in `decisions:` -
   never add it to `docs/rules/` on your own, nor label it `review:` when no review drove it.

## Tests carry their functional case

- Every test carries the id of the registry case it proves: `[Trait("Case", "ACC-002/C1")]` (cases are in
  `docs/rules/<table>.md`, which you write in the design commit - a case missing there means back to design). No test without its functional
  justification - technical ones included (a generated `Fires_On_*` proves a case's trigger: tag it with that
  case; a Custom API's definition and missing-input tests prove the case of the inputs they pin - give it its own
  case in the registry rather than borrowing another). A test without a case id, or with an id not in the registry, fails `spec-check`.
- **Regression tests are not yours to bend.** A test that existed before the story and now fails means the code
  is wrong - fix the code, in its own commit after the design commit, and record it in the Build Report (a regression found, not part
  of the story). Modify or delete an existing test only when its rule is listed in the Canvas `rules:`
  as `change` or `retire`, and keep it faithful to the case's Given/When/Then. If you believe the spec itself is
  wrong, stop and go back to design (ask the human); never edit `docs/rules/` during the build (its
  `Implementation:` / `Tests:` trace lines aside, and a review-driven amendment listed in the Canvas `amendments:` with its review round).
- **CS0118** (a `...Tests.<Table>` namespace hides the model type): keep the usings inside the namespace, as the
  scaffold's `.editorconfig` asks.
- **Never encode a harness divergence** in a test (e.g. computed columns such as `fullname` are not computed) -
  Vela's [limitations](https://allandecastro.github.io/vela/reference/limitations) page.
- **Never simulate the platform.** A base-currency column (`<money>_base`, `exchangerate`): seed the
  `transactioncurrency` row with its `exchangerate` and let the harness compute it - never hand-set `*_base`. A
  platform behaviour the plugin depends on and the harness does not simulate (limitations page): no test-only
  plugin or double that imitates it - stop, report the gap, record the behaviour as unverified at the Gate.
- **A removed step** is tested too: through the pipeline, the message no longer runs the handler
  (`Assert.Empty(p.ExecutionLog)`), and `vela plan` shows the `delete step`.

## Rationalizations (excuse → rebuttal)

- "It builds, that's enough." → A green build proves nothing about behaviour.
- "It passes on .NET 10, so it works on the org." → The sandbox is .NET Framework: compare strings ordinally, and
  a `PlatformNotSupportedException` is the runtime, not the plugin (`references/harness-api.md`).
- "I'll test it on the org." → The org is for the gated `apply`.

## Red flags

- Claiming success from `dotnet build` alone, or from a partial/crashed run.
- The generated "fires" test as the only assertion, or `Does_What_It_Should` left skipped or empty.
- A reference added to the plugin project and not to the test project (the tests compile the plugin sources).

## Verification

- Tests seen **RED**, then green after implementation.
- The runner reports **all green** - paste the summary line, name the runner - and the green cases
  match the declared acceptance cases.
- **Authored code** (plugin + tests) has no VELA00x violations. Without all three, no `plan`/`apply`.
