<!-- GENERATED copy of references/pr-body-example.md by scripts/sync-copilot.mjs. Edit the source file, not this copy. -->

# Pull request body - a worked example

The README (`docs/changes/<slug>/README.md`) is the record; the pull request body is its **view for a reviewer**:
what changes and why first, the gate and what is open next, the evidence folded. Write it to `.vela-runs/<slug>/pr.md`
from the README and push it with `gh pr edit --body-file` each time the README changes - never hand-edit the body
alone. The project has a `.github/pull_request_template.md`: fill its sections with this content instead.

Rules: the title line says what the change does; the status line states each gate as the README records it - ✅ done
(the plan too, once `vela plan` ran on the final package with no diagnostic - exit 8, changes pending, or 0), ❌ failed,
⏳ waiting on a human (the apply); an open
question or a blocking decision goes in a `[!WARNING]`, the deploy command in an `[!IMPORTANT]`; the acceptance
cases and the registration are tables; the evidence, the review, the REASONS Canvas and the front matter are
`<details>`, copied from the README, never re-summarised. Keep it proportional: a one-case story has a one-row table.

The body for a credit-limit story at the apply gate:

````markdown
## Only a Sales Manager can set an account credit limit above 50,000

✅ Tests 10/10 · ✅ Analyzers clean · ✅ Review PASS (4 rounds) · ✅ Plan: 1 package, 2 steps to create · ⏳ Apply: a human, after review

> [!WARNING]
> **Open:** does the dev org require signed plug-in packages? The package is unsigned. If it does, sign it and
> rerun `vela plan` on the signed package before applying.

### What changes for users

Creating or updating an account with a credit limit above 50,000 is refused unless the caller holds the
`Sales Manager` role, directly or through a team. Imports, flows and application users follow the same rule.
Exactly 50,000, a lower value, clearing it or an update that leaves it out are allowed.

The user sees (rule `ACC-001`):

| Language | Message |
| --- | --- |
| fr | « Seul un responsable des ventes peut accorder une limite de crédit supérieure à 50 000. » |

### Acceptance cases

| Case | Given | When | Then | Test |
| --- | --- | --- | --- | --- |
| ACC-001/C1 | no Sales Manager role | create with a limit > 50,000 | refused, French message | `Rejects_OverLimit_Create_For_NonManager_With_French_Message` |
| ACC-001/C2 | no Sales Manager role | set exactly 50,000 | allowed | `Allows_Exactly_Threshold` |
| ACC-001/C6 | Sales Manager through a team | set > 50,000 | allowed | `Allows_Team_Held_Role` |

### Registration (`vela plan`)

| Message | Stage | Mode | Filter | Handler |
| --- | --- | --- | --- | --- |
| Create | PreOperation | Sync | `creditlimit` | `OnCreateCreditLimitGuard` |
| Update | PreOperation | Sync | `creditlimit` | `OnUpdateCreditLimitGuard` |

### Decisions

- **Human:** strict threshold > 50,000 on Create and Update; no exemption for integrations; the role counts directly
  or through a team; the message is French only.
- **Agent (assumption):** the role is recognised by its generated template id, so business-unit copies match.

> [!IMPORTANT]
> **Deploy (a human, once reviewed):** `vela apply -p artifacts/zava_zava.Plugins.1.0.0.nupkg --expect-sha256 3f9a1c0e7b52d4a86e1f0c9b2a7d5e34c8b61f09a2d7e5c3b4f8a1e6d2c9b07a
> --solution ZavaSales --url https://contoso-dev.crm.dynamics.com` - it refuses any package but the previewed one.
> Rollback is manual: unregister the two steps.

<details><summary>Evidence</summary>

- RED at `3595046`: 10 tests, 4 failed as expected (C1 ×2, C4 ×2).
- GREEN: `dotnet test`, 10 passed, 0 failed. Build Release: 0 warnings, 0 errors, 0 VELA00x.
- `vela plan ... --detailed-exitcode`: exit 8 (changes pending, no diagnostic), the two steps above. Package SHA-256 `cfdf89...4f34`.

</details>

<details><summary>Code review - PASS, 4 rounds, 0 open Critical/Required</summary>

The README's Code review section, as written: every Critical/Required with its fix commit, the decisions checked,
the suggestions.

</details>

<details><summary>Canvas (REASONS)</summary>

The README's R, E, A, S, O, N, S sections.

</details>

<details><summary>Front matter</summary>

```yaml
kind: report
slug: account-credit-limit-sales-manager-guard
status: awaiting-apply
# ... the README's front matter, unchanged
```

</details>
````
