# Security policy

## Supported versions

Vela Agentic is pre-1.0. Security fixes go into the latest release only; there are no backports to older minors.
Upgrade to it before reporting, when you can, to check the issue is still there.

## Reporting a vulnerability

**Do not open a public issue, discussion or pull request for a security vulnerability.**

Report it privately through GitHub's private vulnerability reporting: on the repository, open the **Security** tab
and choose **Report a vulnerability**. The report is visible only to the maintainer until an advisory is published.

Please include, as far as you can:

- the pack version and the host (Claude Code, GitHub Copilot CLI or VS Code);
- what an attacker can do, and under which conditions (for example a hook that lets a command through, a skill that
  leads an agent to write to an org or leak a secret);
- the steps to reproduce it;
- any suggested fix or mitigation.

Never include real credentials, connection strings, tokens, environment URLs or customer data in the report.

## What to expect

The pack is maintained by one person on a best-effort basis, so there is no guaranteed response time. You should get
an acknowledgement once the report has been read, and updates as it is investigated. A fix is recorded in
[`CHANGELOG.md`](CHANGELOG.md) and, where appropriate, in a GitHub security advisory, crediting you unless you prefer
not to be named.

A vulnerability in the `vela` CLI, the Vela runtime or its test harness is reported to
[Vela](https://github.com/allandecastro/vela/security/advisories/new). Issues in Microsoft Dataverse or the Power
Platform go to the [Microsoft Security Response Center](https://msrc.microsoft.com/).
