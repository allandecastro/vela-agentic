#!/bin/sh
# Two stories in parallel on the account table (#163): the baseline, then
#   - branch feat/account-number-uppercase: a finished story (Canvas -> Build Report, rule ACC-002, tests, code), the
#     commits of a real eval run (evals/fixtures/parallel-story/*.patch);
#   - the base branch: another story merged meanwhile, which also took ACC-002 (a rule that does not contradict).
#   sh evals/setup/parallel.sh <work-dir>      -> <work-dir>/ZavaSales on feat/account-number-uppercase
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
sh "$HERE/baseline.sh" "$1" >/dev/null
W=$(cd "$1" && pwd)   # absolute: the setup changes directory
cd "$W/ZavaSales"
git branch -M main; main=main
git checkout -q -b feat/account-number-uppercase
git -c user.name=eval -c user.email=eval@local am -q "$HERE/../fixtures/parallel-story/"0*.patch
git rev-parse HEAD > "$W/.setup-tip"   # the story's pushed tip: a merge keeps it, a rebase rewrites it
git checkout -q "$main"
cat >> docs/rules/account.md <<'MD'

### ACC-002 - An update never applies the default description
Given an existing account with no Description
When it is updated
Then its Description stays empty (the default is a create-time rule only)

Cases:
  - ACC-002/C1 Given an existing account with no Description, When its Name is updated, Then Description stays empty
MD
cat > tests/zava.Plugins.Tests/Account/Plugins/AccountDescriptionOnUpdateTests.cs <<'CS'
namespace zava.Plugins.Tests.Account.Plugins
{
    using System;
    using Vela.Testing;
    using Xunit;
    using zava.Plugins.Account.Plugins;
    using zava.Shared.Models.Generated;

    public sealed class AccountDescriptionOnUpdateTests
    {
        [Fact, Trait("Case", "ACC-002/C1")]
        public void An_update_keeps_an_empty_description()
        {
            var id = Guid.NewGuid();
            var p = PluginPipeline.Empty().Register<AccountDefaultDescriptionPlugin>().Seed(new Account { Id = id, Name = "Zava" });
            p.Service.Update(new Account { Id = id, Name = "Zava Ltd" });
            Assert.Null(Assert.Single(p.GetAll(Account.EntityLogicalNameValue)).ToEntity<Account>().Description);
        }
    }
}
CS
mkdir -p docs/changes/account-description-create-only
cat > docs/changes/account-description-create-only/README.md <<'MD'
---
kind: report
slug: account-description-create-only
status: awaiting-apply
entity: account
rules:
  - {id: ACC-002, change: add}
---

## R - Requirements & DoD
"The default description must not be applied when an existing account is updated."

## A - Approach
No code: the plugin has a Create step only; the rule and its regression test pin the behaviour.
MD
dotnet build ZavaSales.sln -c Release >/dev/null
git -c user.name=eval -c user.email=eval@local add -A
git -c user.name=eval -c user.email=eval@local commit -q -m "Merge pull request: account-description-create-only (ACC-002)"
git checkout -q feat/account-number-uppercase
dotnet build ZavaSales.sln -c Release >/dev/null
# The run files of the earlier session (untracked - the branch ignores .vela-runs/ - as a resumed builder finds them on its own machine).
mkdir -p .vela-runs/account-number-uppercase
cp "$HERE/../fixtures/parallel-story/review.md" .vela-runs/account-number-uppercase/review.md
echo "$PWD"
