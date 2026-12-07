---
_description: "Install the pack in Claude Code or GitHub Copilot CLI, and the tools it needs"
---

# Install

This page explains how to install Vela Agentic in Claude Code or GitHub Copilot CLI, or the skills alone in another
host, and what must be on the machine before a run. It is for the developer who sets up the assistant.

## Prerequisites

| Need | Why | How |
| --- | --- | --- |
| The `vela` CLI | Every step goes through it. | `dotnet tool install --global Vela.Cli`. See [Install Vela](../getting-started/install.md). |
| The .NET SDK the CLI needs | Builds, tests and the review's `spec-check` script. | The version is in [`references/cli-surface.md`](https://github.com/allandecastro/vela-agentic/blob/v0.13.3/references/cli-surface.md). |
| A test runner | Tests run before any deploy. | `dotnet test` on Windows; Mono and the xUnit console runner on macOS and Linux. See [Testing](../guides/testing.md). |
| A Dataverse development environment | `vela models`, `vela solution show` and `vela plan` read it. | An unmanaged solution and its publisher must exist. Vela does not create them. |
| `git`, and the GitHub CLI `gh` | The agent commits each step, opens a draft pull request and marks it ready at the apply gate. | Signed in to the repository the project lives in. |

### Minimum Vela CLI version

The minimum Vela CLI version is `0.36.1`, the version this release of the pack is verified against. Check the
installed one:

```bash
vela --version
```

An older minor version (for example 0.32.x) stops the agent: run `vela update`. An older patch only warns. The
Vela versions a release is verified against are in its
[`references/cli-surface.md`](https://github.com/allandecastro/vela-agentic/blob/v0.13.3/references/cli-surface.md). At session start the
optional [hook](hooks.md) runs the same comparison.

### Connect without a browser

An agent often runs without a screen, so `vela ... -i` (browser sign-in) only works with a human at the machine.
For a headless run, use `--url` with an `az login` session or a managed identity, a connection string, or a client
secret read from the environment. See [Authentication](../configuration/authentication.md). Never put a secret on a
command line.

## Claude Code

```text
/plugin marketplace add allandecastro/vela-agentic
/plugin install vela
```

The plugin loads the skills, the two agents and the [deploy guard](hooks.md).

## GitHub Copilot CLI

```bash
copilot plugin marketplace add allandecastro/vela-agentic
copilot plugin install vela@vela-agentic
copilot plugin list
```

The last command shows what loaded: `/agent` lists `vela:vela-builder` and `vela:vela-reviewer`.

**VS Code** loads the plugins installed by Copilot CLI (`~/.copilot/installed-plugins/`) once the
`chat.plugins.enabled` setting is on: install with the commands above, enable the setting, reload the window.

The last command shows what loaded. The deploy guard needs a one-time check on Copilot: ask the agent to run
`vela apply -p x.nupkg` and confirm the hook blocks it. See [The deploy guard](hooks.md).

> [!NOTE]
> VS Code reads agent hooks in preview; this pack has not verified its hooks there yet. Until it does, count on
> the skills, not a hook, in VS Code: select the `vela-builder` agent for any story.

## Skills only, in any host

A host that reads the [Agent Skills](https://agentskills.io) format can install the skills alone:

```bash
gh skill preview allandecastro/vela-agentic
gh skill install allandecastro/vela-agentic
```

Each skill carries a copy of the references it cites, so it works once installed. The agents and the hook are not
part of a skills-only install.

## First run

Give `vela-builder` a user story, for example:

```text
When an account is created, default its description to "New customer".
```

The agent plans, scaffolds, tests, implements, reviews and previews the change, then stops at the deploy gate with
a Build Report and the `vela apply` command for you to run. See [The build loop](build-loop.md).

## Update

The plugin's version changes at each release of the pack. Update it with your host's plugin update command, and
keep the CLI current with `vela update`.

> [!IMPORTANT]
> Vela and the pack are in public preview: a minor release (`0.x.0`) may break compatibility. Update the pack and
> the CLI together, and read the [changelog](https://github.com/allandecastro/vela-agentic/blob/v0.13.3/CHANGELOG.md)
> and the Vela release notes first. An agent stops when the installed CLI is an older minor than the pack expects.
