<!-- GENERATED copy of references/cli-surface.md by scripts/sync-copilot.mjs. Edit the source file, not this copy. -->

# Vela CLI surface (reference)

The commands the loop needs and the traps `--help` does not show. A snapshot - the CLI is the contract:
confirm every flag with `vela <command> --help`, or `vela help --json` (every command, option, alias, exit codes
per command, and the JSON Schema of each output document under `documents.<name>.schema`).

**Verified against:** `vela 0.38.0` (CLI; flags re-diffed from `vela help --json`) · `Vela.Plugins` /
`Vela.Testing` `0.50.0` (what `vela init` writes) · the CLI targets .NET 10: the .NET 10 SDK
(also what `spec-check` needs, run with `dotnet run`). This is the pack's only version
record: when the CLI moves, re-run `vela help --json` and update this file.

## Scaffolding - local only, no Dataverse

### `vela init <Name>` (alias `vela new`)
`vela init <Name> --output <dir> --prefix <Prefix> --publisher-prefix <pfx> --solution <uniquename> [--integrations]`
- Lands in `<dir>/<Name>/` (nested). **Minimal by default**: empty `<Prefix>.Shared` (models + shared
  services, `net48;net10.0`), `<Prefix>.Plugins` (`net48`, builds the plugin package into `artifacts/`),
  `tests/<Prefix>.Plugins.Tests` (`net10.0`, compiles the plugin sources - `dotnet test` on any OS; refused below
  framework `0.50.0`: `--core-version 0.50.0` or later, or `--no-tests`), plus `PROJECT.md`, `AGENTS.md`, `README.md`, `.editorconfig` (usings inside the
  namespace - no CS0118), `ProjectServices.cs` in the Plugins project (no `Messages.cs`: localized messages,
  when needed, go in `src/<P>.Shared/Messages.cs`), XML docs on
  (CS1591: a `<summary>` per public type), `.vela/scaffold-manifest.json`. No models.
- **`PROJECT.md`** - front matter `publisherPrefix` and `packages: {<package id>: <solution>}`: the project's only
  record of the prefix and of each package's solution. Written once by `init` (`--publisher-prefix`, `--solution`),
  **never read by the CLI** - read it and pass the values as flags. The body belongs to the team.
- `--prefix` is the **namespace / assembly prefix**, used verbatim (`zava` → `zava.Plugins`): pass it
  PascalCase. Omitted → the solution name.
- `--publisher-prefix` is the **Dataverse publisher prefix** (2-8 chars) and `--solution` the target solution:
  both go to `PROJECT.md` only.
- `--integrations` adds an **empty** Integrations plugin project (`src/<Prefix>.Integrations`, references
  `System.Net.Http`) + its tests, building its own package - the home for outbound calls.
  `--managed-identity`/`--mi` adds the signing step to the Integrations package and implies `--integrations`.
- `--samples` adds demos - never for real work. `--force` regenerates only files Vela wrote and you did not
  edit (tracked in `.vela/scaffold-manifest.json` - commit it). `--interactive` needs a TTY - never from an agent.

### `vela add <kind> <Name>`
Kinds: `plugin | customapi | service | test | step | form-script | ribbon-script`; one file into an existing
project, namespaces from its `RootNamespace`. Run it **inside the project directory or pass `--project <csproj>`**
(else "No .csproj found", exit `2`) and check the "Created"/"Added" line (or `created` in `--json`).
- `add plugin [<Name>] --entity <ModelType> --message <M> --stage <S> --mode <Sync|Async> --filtering-attributes a,b --handler <Method>`
  - a **single-step** plugin (Name default `<Entity>Plugin`; handler default `Handle<Message>` - pass `--handler`
  named after the behaviour). Defaults are Create / PostOperation / Sync - pass the
  Canvas values. Create/Update(+Multiple) **require** `--filtering-attributes` (else exit `2`); logical names
  map to model properties.
- `add step <PluginName> --entity ... --handler <Method> ...` - adds a `RegisterStep()` + handler; the plugin
  becomes **multi-step**. A second step on the same message without `--handler` is a duplicate error. Same filter rule.
- `add customapi <Name> --prefix <publisherPrefix> [--bound --entity <ModelType> | --global] [--function|--action]
  --description "..." [--display-name "..."] [--in Name:type[?][=description]]... [--out Name:type[=description]]...` - `--prefix`
  **required** (from `PROJECT.md`; named `<prefix>_<Name>`); default action; no `--entity` = global.
- `add service <Name> --entity <ModelType>` - table-scoped interface + implementation (`<Table>/Services/`);
  without `--entity`, a shared one in `Services/` (logic used by several tables).
- `add test <PluginName> [--kind plugin|customapi] [--entity ...] [--message ...]` - run in the test project;
  on an existing test class it **adds the tests of the steps it lacks** - every step of `--message` (`--force`
  overwrites). `--kind customapi` needs `--prefix` when the unique name is not readable from the code.
- `form-script` / `ribbon-script` - TS web resources (preview; **not covered by this pack yet**).

## `vela models` - connects to Dataverse (reads metadata)
- Scope is REQUIRED: `--solution <name>` and/or `--entities a,b` (also `--custom-apis`, `--messages`, `--roles`,
  `--solution-roles`; `--intersect` adds the N:N tables of the scoped ones - see `--help`). Bare `--custom-apis` takes every Custom API: add `--package <nupkg>` to
  exclude the ones you authored.
- C#: **`--project src/<Prefix>.Shared/<Prefix>.Shared.csproj`** (its namespace, `Models/Generated`). Without
  `--project` or `--namespace` nothing is generated ("Could not infer a namespace", exit `2`) - check the
  "Generated N file(s)" line as well as the exit code.
- Offline: `--from-solution <solution.zip> --namespace <ns>` (only what the zip contains).
- `--verify` - no write; **exit 5** on drift, of the models and, with `--roles` / `--solution-roles`, of the
  `Roles` class (ids, template ids, privileges) - run it before a deployment.

## Read-only org commands - `vela solution`, `vela table`, `vela env`, `vela logs`
- **`vela solution show <uniquename> --json <connection>`** → `solution` + `publisherPrefix` (`documents.solution.schema`), exit `0`;
  missing solution → exit `4`. Confirms the target solution exists and `--publisher-prefix` matches.
- **`vela table show <table> [--json] <connection>`** - what already runs on the table: every assembly's steps
  (message, stage, mode, rank, filter, images, managed), classic workflows, business rules, cloud flows and bound
  Custom APIs, and the columns an update cannot set or that are computed (`--json`: `steps`, `workflows`, `flows`,
  `customApis`, `columns.computed`, `columns.notValidForUpdate`). Exit `4` = the table could not be read.
- **`vela env show [--json] <connection>`** - the environment's facts: version, base and provisioned languages, base
  currency, installed first-party apps, solutions, model-driven apps and the tables they open (`--json`:
  `organization.baseCurrency`, `organization.languages`, `packages`, `solutions`, `apps[].tables`). Exit `4` = not read.
- **`vela logs` (alias `vela trace`) `<connection>`** - plug-in trace rows (newest first), or failed system
  jobs with `--jobs`. Filters (`--errors`, `--since`, `--type`, `--correlation`, `--full`, `--json`...) in
  `--help`. Trace rows exist only when the org's plug-in trace log setting is on.

## Package - `vela sign`
Sign the built package **before** `plan`/`apply`, so the previewed package is the applied one. Pass secrets
via `--fingerprint`, `--pfx-credential` or the `*-env` forms - never `--pfx-password`/`--pfx-base64` on the
command line.

## Deploy - `plan` (safe) vs `apply` (writes) vs `inspect` (read)
`vela plan --package artifacts/<pfx>_<P>.Plugins.<ver>.nupkg --solution <uniquename> <connection>` (or
`--packages-dir`; `--strict`, `--detailed-exitcode` in `--help`).
- **`--solution` is required on `plan` and `apply`** (resolves the publisher prefix; `apply` adds every
  component to it). Without it: exit `2` before connecting, "vela plan requires --solution <uniquename>".
  The solution + publisher must already exist and the solution be **unmanaged** there: checked right after
  connecting, before anything is read or written - missing or managed → exit `4` (a managed one means the
  connection points at a test/production org, not the development one).
- `--secure-config <NAME=@file>` (one trailing line ending is dropped) or env `VELA_SECURE_CONFIG_<NAME>` - never
  `NAME=VALUE` on a command line. An empty variable or file keeps the live value (with a warning); only
  `--secure-config NAME=` clears it.
- `vela plan` never writes; run it on the exact package you will apply.
- `vela apply` writes. On a TTY it requires a typed `yes`; non-interactive refuses unless `--auto-approve` (exit `4`).
  **Do not auto-approve unless explicitly told to.** Operations are idempotent upserts: a partial apply
  (exit `7`) is fixed then re-run.
- `vela inspect` - local packages vs the live environment (read-only).
- **Output:** JSON when piped (an agent's shell usually is), or force `--json` / `--out <file>`; notices on stderr.
  Shapes: `documents.<plan|inspect|solution>.schema` in `vela help --json` - fields are added without a
  `schemaVersion` bump, a nullable one may be absent. `plan`/`apply` exit `4` writes no JSON document.
- **`plan` JSON:** decide on `hasChanges`; read `operations` (match by `action`, `kind`, `type`) and every
  `diagnostics` line; don't parse `notes`.
  - A **`package` operation** creates/republishes the package; after a recompile with no definition change,
    the registration diff is empty yet `hasChanges` is true. `summary` counts registrations, not the package.
  - `packages[].sha256`: the hash of each package previewed (a rebuild changes it) - the Build Report's
    `package_sha256`, and `vela apply --expect-sha256 <it>` refuses any other package (exit `4`).
  - Each step's `definition` carries its `relationships` (`ForRelationship` scope): check it matches the Canvas.
  - First deploy: `currentAssemblies` is `[]` and `info` says "... not found in Dataverse (first deployment)" -
    expected. A package with no plugin and no Custom API is not created (`info` says so) - expected.
  - A rank collision: only one involving your steps is reported - with only managed steps it is an `info` line
    (`--strict` passes), with an unmanaged step or between your own steps a diagnostic naming them (`Yours:`);
    hidden platform steps never count. What to do: `dataverse-gotchas.md` (Execution order).
- **`apply` JSON:** the plan shape plus **`executed`** (`created`, `updated`, `deleted`, `packageRepublished`,
  `addedToSolution`, `byKind`). `summary` is the diff remaining *after* the apply: report from `executed` +
  the exit code, never from `summary` (exit `0` also covers nothing to apply and a prompt not
  answered `yes`). On exit `7`, the `apply-failed` document's `failure` object lists every operation under `completed`,
  `failed` or `notApplied`.
- **`inspect --json`:** empty `diagnostics` after an apply means local and live match.

## Auth / connection (on models/plan/apply/inspect/solution/logs)
Resolution order:
1. `--connection-string` or env `DATAVERSE_CONNECTION_STRING`.
2. `--url` + `--tenant-id` + `--client-id` + (`--client-secret-stdin` | env `DATAVERSE_CLIENT_SECRET`);
   avoid `--client-secret <value>` (leaks into history).
3. `--interactive`/`-i` - browser login, token cached under `~/.vela`; needs a browser, not headless.
   `vela logout` clears it.
4. `--url` alone → ambient Azure credential (`az login` / managed identity) - headless.

## Exit codes
Per command (with its own meaning): `commands[].exitCodes` in `vela help --json`.

`0` success · `2` invalid arguments (incl. `plan`/`apply` without `--solution`, before connecting) · `3` file not found · `4` error (incl. `--strict`, a missing
solution on `solution show`; on `plan`/`apply` a refusal **before any write**, its message naming the cause: a
missing or managed solution, a Custom API name without the publisher prefix, a step on a message or table the org
has no filter for, a bound-API step on another table, a removed plugin type that still has steps, a changed
assembly set) · `5` drift (`models --verify`) or apply not converged ·
`6` Dataverse connection failure (any network error on any Dataverse call; `models` stops rather than
skipping) · `7` partial apply (fix, re-run `apply`) · `8` changes pending (`plan --detailed-exitcode` only).

## Other
Run `vela version` first; `vela update` updates the tool. `vela menu` (default with no arguments) is an
interactive TTY menu - not for agents.
