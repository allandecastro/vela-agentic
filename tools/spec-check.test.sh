#!/usr/bin/env bash
# Tests for spec-check (skills/vela-code-review/scripts/spec-check.cs) on throwaway git repos: one fixture per check, plus the clean and plumbing cases.
#   bash tools/spec-check.test.sh
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
SPEC="$HERE/../skills/vela-code-review/scripts/spec-check.cs"
VELA_PLUGINS="${VELA_PLUGINS_VERSION:-0.41.1}"   # any published version: only its step API is read
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
pass=0; fail=0

# Restore Vela.Plugins once (spec-check reads its step API from the NuGet cache).
mkdir -p "$TMP/restore" && cat > "$TMP/restore/R.csproj" <<EOF
<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFramework>net48</TargetFramework></PropertyGroup>
<ItemGroup><PackageReference Include="Vela.Plugins" Version="$VELA_PLUGINS" /></ItemGroup></Project>
EOF
dotnet restore "$TMP/restore/R.csproj" >/dev/null || { echo "restore of Vela.Plugins failed"; exit 1; }
dotnet build "$SPEC" >/dev/null 2>&1 || true   # warm the file-based app build

TEST='using Xunit;
namespace T
{
    public class AccountTests
    {
        [Fact]
        [Trait("Case", "ACC-001/C1")]
        public void Defaults_description()
        {
            var p = Pipeline.For<AccountPlugin>();
            p.Create(new Account());
            Assert.Equal("x", p.Description);
        }
    }
}'

# A base project: rule ACC-001 (case C1), its test, an ADR. Then branch `story` with a Canvas.
new_repo() {
    R="$TMP/r$RANDOM$RANDOM"; mkdir -p "$R"/{docs/rules,docs/adr,docs/changes/s,src/P,tests/T}; cd "$R"
    git init -q -b main; git config user.email t@t; git config user.name t
    printf '<Project><ItemGroup><PackageReference Include="Vela.Plugins" Version="%s" /></ItemGroup></Project>\n' "$VELA_PLUGINS" > src/P/P.csproj
    printf '# Rules - account\n\n### ACC-001 - Default description\nGiven no description When created Then defaulted\nCases:\n  - ACC-001/C1 empty -> defaulted\nTests: AccountTests\n' > docs/rules/account.md
    printf '# 0001 - Calling user\n' > docs/adr/0001-calling-user.md
    printf '%s\n' "$TEST" > tests/T/AccountTests.cs
    echo "class P {}" > src/P/P.cs
    git add -A; git commit -qm base; git checkout -qb story
}
canvas() { printf -- "---\nkind: canvas\nrules: [%s]\namendments: [%s]\n---\n" "$1" "${2:-}" > docs/changes/s/README.md; git add -A; git commit -qm canvas; }
commit() { git add -A; git commit -qm "$1"; }
expect() {  # expect <exit> <name> [grep]
    out="$(dotnet run "$SPEC" -- --base "${BASE:-main}" --canvas docs/changes/s/README.md 2>&1)"; code=$?
    if [ "$code" = "$1" ] && { [ -z "${3:-}" ] || grep -qF -- "$3" <<<"$out"; }; then pass=$((pass+1)); echo "ok   $2"; [ -n "${SHOW:-}" ] && echo "$out" | sed "s/^/     /"
    else fail=$((fail+1)); echo "FAIL $2 (exit $code, want $1)"; echo "$out" | sed 's/^/     /'; fi
    cd "$TMP"
}
add_test() {  # add_test <file> <case-or-empty>
    local trait=""; [ -n "$2" ] && trait="[Trait(\"Case\", \"$2\")]"
    mkdir -p tests/T; printf 'using Xunit;\nnamespace T { public class %s { [Fact] %s public void It() { Assert.True(true); } } }\n' "$1" "$trait" > "tests/T/$1.cs"
}

# clean: a declared new rule with its test
new_repo; canvas "{id: ACC-002, change: add}"
printf '\n### ACC-002 - Number upper case\nCases:\n  - ACC-002/C1 lower -> upper\n' >> docs/rules/account.md; commit spec
add_test NumberTests ACC-002/C1; commit tests; expect 0 "clean story"

# 1. rule changed / added without declaration
new_repo; canvas ""; sed -i.b 's/defaulted$/set to x/' docs/rules/account.md; rm docs/rules/account.md.b; commit spec
expect 1 "1 undeclared rule change" "ACC-001 changed but is not declared"
new_repo; canvas ""; printf '\n### ACC-002 - New\n' >> docs/rules/account.md; commit spec
expect 1 "1 undeclared rule added" "ACC-002 added"

# trace lines only: not a spec change
new_repo; canvas ""; sed -i.b 's/^Tests: AccountTests$/Tests: AccountTests, Other/' docs/rules/account.md; rm docs/rules/account.md.b; commit trace
expect 0 "trace lines are not spec"

# 2. rule deleted: fails unless declared retire (with its tests gone)
new_repo; canvas ""; printf '# Rules - account\n' > docs/rules/account.md; commit spec
expect 1 "2 rule deleted without retire" "not declared \`retire\`"
new_repo; canvas "{id: ACC-001, change: retire}"; printf '# Rules - account\n' > docs/rules/account.md; git rm -q tests/T/AccountTests.cs; commit retire
expect 0 "2 rule retired with its tests"

# 3. registry edited after the build started
new_repo; canvas "{id: ACC-002, change: add}"; printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; commit spec
echo "class Q {}" > src/P/Q.cs; commit code
sed -i.b 's/ACC-002\/C1 x/ACC-002\/C1 y/' docs/rules/account.md; rm docs/rules/account.md.b; commit late
expect 1 "3 spec edited after code" "after the build started"
new_repo; canvas "{id: ACC-002, change: add}" "{id: ACC-002/C1, review: 1}"; printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; commit spec
echo "class Q {}" > src/P/Q.cs; commit code
sed -i.b 's/ACC-002\/C1 x/ACC-002\/C1 y/' docs/rules/account.md; rm docs/rules/account.md.b; commit late
expect 0 "3 recorded amendment"
new_repo; printf -- "---\nkind: canvas\nrules: [{id: ACC-002, change: add}]\namendments:\n  - {id: ACC-002/C1, review: 1}   # review finding\n---\n" > docs/changes/s/README.md; commit canvas
printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; commit spec
echo "class Q {}" > src/P/Q.cs; commit code
sed -i.b 's/ACC-002\/C1 x/ACC-002\/C1 y/' docs/rules/account.md; rm docs/rules/account.md.b; commit late
expect 0 "3 amendment as a block list"
new_repo; printf -- "---\nkind: canvas\nrules: [{id: ACC-002, change: add}]\namendments:   # rules amended in the build\n  # round 1\n  - {id: ACC-002/C1, review: 1}   # review finding\n---\n" > docs/changes/s/README.md; commit canvas
printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; commit spec
echo "class Q {}" > src/P/Q.cs; commit code
sed -i.b 's/ACC-002\/C1 x/ACC-002\/C1 y/' docs/rules/account.md; rm docs/rules/account.md.b; commit late
expect 0 "3 block list with a comment after the key and between items (#159)"
new_repo; printf -- "---\nkind: canvas\nrules: [{id: ACC-002, change: add}]\namendments:   # review-driven only: [{id: ACC-002/C1, review: 1}]\nacceptance_cases: []\n---\n" > docs/changes/s/README.md; commit canvas
printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; commit spec
echo "class Q {}" > src/P/Q.cs; commit code
sed -i.b 's/ACC-002\/C1 x/ACC-002\/C1 y/' docs/rules/account.md; rm docs/rules/account.md.b; commit late
expect 1 "3 the example in the key's comment is not an amendment" "after the build started"
new_repo; printf -- "---\nkind: canvas\nrules: [{id: ACC-002, change: add}]\namendments:\n  # - {id: ACC-002/C1, review: 1}\n---\n" > docs/changes/s/README.md; commit canvas
printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; commit spec
echo "class Q {}" > src/P/Q.cs; commit code
sed -i.b 's/ACC-002\/C1 x/ACC-002\/C1 y/' docs/rules/account.md; rm docs/rules/account.md.b; commit late
expect 1 "3 a commented-out entry is not an amendment" "after the build started"
new_repo; printf -- "---\nkind: canvas\nrules: [{id: ACC-002, change: add}]\namendments:\n  - {id: ACC-001/C1, review: 1}   # was {id: ACC-002/C1, review: 1}\n---\n" > docs/changes/s/README.md; commit canvas
printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; commit spec
echo "class Q {}" > src/P/Q.cs; commit code
sed -i.b 's/ACC-002\/C1 x/ACC-002\/C1 y/' docs/rules/account.md; rm docs/rules/account.md.b; commit late
expect 1 "3 braces in an item's comment are not an entry" "ACC-002/C1"
new_repo; printf -- "---\nkind: canvas\nrules: [{id: ACC-002, change: add}]\namendments:\n  - {id: ACC-002/C1, review: 1}\n---\n# Story\n- note: {see below}\n" > docs/changes/s/README.md; commit canvas
printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; commit spec
echo "class Q {}" > src/P/Q.cs; commit code
sed -i.b 's/ACC-002\/C1 x/ACC-002\/C1 y/' docs/rules/account.md; rm docs/rules/account.md.b; commit late
expect 0 "3 the list ends with the front matter"
new_repo; printf -- "---\nkind: canvas\nrules: [{id: ACC-002, change: add}]\namendments: [\n  # {id: ACC-002/C1, review: 1}\n]\n---\n" > docs/changes/s/README.md; commit canvas
printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; commit spec
echo "class Q {}" > src/P/Q.cs; commit code
sed -i.b 's/ACC-002\/C1 x/ACC-002\/C1 y/' docs/rules/account.md; rm docs/rules/account.md.b; commit late
expect 1 "3 a commented-out entry in an inline list is not an amendment" "after the build started"
new_repo; printf -- "---\nkind: canvas\nrules: [{id: ACC-002, change: add}]\namendments:\n  - {id: ACC-001/C1, review: 1}\n\n  - {id: ACC-002/C1, review: 1}\n---\n" > docs/changes/s/README.md; commit canvas
printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; commit spec
echo "class Q {}" > src/P/Q.cs; commit code
sed -i.b 's/ACC-002\/C1 x/ACC-002\/C1 y/' docs/rules/account.md; rm docs/rules/account.md.b; commit late
expect 0 "3 a blank line between items keeps the list"
new_repo; printf -- "---\nkind: canvas\nrules: [{id: ACC-002, change: add}]\namendments: []\n---\n\n## Code review\n| 1 | Required | the Canvas lists only {id: ACC-002, change: add} |\n" > docs/changes/s/README.md; commit canvas
printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; add_test NewTests ACC-002/C1; commit story
expect 0 "rules: read from the front matter (a declaration quoted in the body)"
new_repo; printf -- "---\nkind: canvas\nrules: [{id: ACC-002, change: add}, {id: ACC-002, change: change}]\namendments: []\n---\n" > docs/changes/s/README.md; commit canvas
printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; add_test NewTests ACC-002/C1; commit story
expect 1 "a rule declared twice with two changes" "declared twice"
new_repo; printf -- "---\nkind: canvas\nrules: []\n# - {id: ACC-002, change: add}\namendments: []\n---\n" > docs/changes/s/README.md; commit canvas
printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; add_test NewTests ACC-002/C1; commit story
expect 1 "a commented-out declaration is not declared" "rule ACC-002 added but is not declared"
new_repo; canvas "{id: ACC-002, change: add}" "{id: ACC-002/C1, review: 1}"; printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; commit spec
echo "class Q {}" > src/P/Q.cs; commit code
printf '  - ACC-002/C2 z\n' >> docs/rules/account.md; commit late
expect 1 "3 an amendment covers only the case it names" "ACC-002/C2"
new_repo; canvas "{id: ACC-002, change: add}" "{id: ACC-002, review: 1}"; printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; commit spec
echo "class Q {}" > src/P/Q.cs; commit code
printf '  - ACC-002/C2 z\n' >> docs/rules/account.md; commit late
expect 1 "3 a rule-id amendment does not cover a new case" "ACC-002/C2"
new_repo; canvas "{id: ACC-002, change: add}" "ACC-002"; printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; commit spec
expect 1 "3 an amendment without its review round" "review-driven"
new_repo; canvas "{id: ACC-002, change: add}" "{id: ACC-002/C1, review: 2}"; printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; commit spec
mkdir -p .vela-runs/s && printf '## Round 1\nVerdict: BLOCK\n' > .vela-runs/s/review.md
expect 1 "3 an amendment citing a round review.md lacks" "does not hold"

# 4. regression test modified / deleted; plumbing-only and whitespace changes are not modifications
new_repo; canvas ""; sed -i.b 's/Equal("x"/Equal("y"/' tests/T/AccountTests.cs; rm tests/T/AccountTests.cs.b; commit weaken
expect 1 "4 regression test modified" "Defaults_description (ACC-001/C1) modified"
new_repo; canvas ""; git rm -q tests/T/AccountTests.cs; commit drop
expect 1 "4 regression test deleted" "deleted"
new_repo; canvas ""
sed -i.b 's/Pipeline.For<AccountPlugin>()/Pipeline.For<AccountPlugin>().OnCreate().PreOperation().Sync()/; s/p.Create(new Account());/p.Create(new Account());   \/\/ comment/' tests/T/AccountTests.cs; rm tests/T/AccountTests.cs.b; commit plumbing
expect 0 "4 plumbing + comment only"
new_repo; canvas ""; sed -i.b 's/Pipeline.For<AccountPlugin>()/Pipeline.For<AccountPlugin>().FilterOn("name")/' tests/T/AccountTests.cs; rm tests/T/AccountTests.cs.b; commit notplumbing
expect 1 "4 a non-plumbing call is a modification" "modified"
new_repo; canvas "{id: ACC-001, change: change}"; sed -i.b 's/Equal("x"/Equal("y"/' tests/T/AccountTests.cs; rm tests/T/AccountTests.cs.b; commit change
expect 0 "4 test changed with its rule declared"
new_repo; canvas "{id: ACC-001, change: tests}"; sed -i.b 's/Pipeline.For<AccountPlugin>()/PluginPipeline.Empty().Register<AccountPlugin>()/' tests/T/AccountTests.cs; rm tests/T/AccountTests.cs.b; commit rewire
expect 0 "4 tests rewired, case still cited"
new_repo; canvas "{id: ACC-001, change: tests}"; git rm -q tests/T/AccountTests.cs; add_test Other ""; commit drop
expect 1 "4 tests rewired but a case dropped" "no longer cited"
new_repo; canvas "{id: ACC-001, change: tests}"; sed -i.b 's/defaulted$/set to x/' docs/rules/account.md; rm docs/rules/account.md.b; commit spec
expect 1 "1 tests-only declaration does not allow a rule change" "rewires its tests only"

# 5. case ids
new_repo; canvas ""; add_test NoCase ""; commit t; expect 1 "5 new test without case" "has no [Trait"
new_repo; canvas ""; add_test Ghost ACC-009/C1; commit t; expect 1 "5 test cites an unknown case" "ACC-009/C1"
new_repo; canvas ""; add_test Near ACC-00/C1; commit t; expect 1 "5 a prefix of a real case is unknown" "ACC-00/C1"

# 6. uncommitted
new_repo; canvas ""; echo "// x" >> tests/T/AccountTests.cs; expect 1 "6 uncommitted test change" "uncommitted"

# 7. ids: twice at HEAD; taken on the base tip; ADR number
new_repo; canvas "{id: ACC-002, change: add}"; printf '\n### ACC-002 - A\n\n### ACC-002 - B\n' >> docs/rules/account.md; commit dup
expect 1 "7 rule id twice at HEAD" "used twice"
new_repo; canvas "{id: ACC-002, change: add}"; printf '\n### ACC-002 - City\n' >> docs/rules/account.md; commit city
git checkout -q main; printf '### ACC-002 - Email\n' > docs/rules/email.md; commit email; git checkout -q story
expect 1 "7 id already taken on the base tip" "already taken on main"
new_repo; canvas ""; printf '# 0001 - Other\n' > docs/adr/0001-other.md; commit adr
expect 1 "7 ADR number twice" "ADR 0001 is used twice"
new_repo; git checkout -q main; printf '# 0001 - Other\n' > docs/adr/0001-other.md; commit adr; git checkout -q story; git merge -q main
canvas ""; expect 0 "7 duplicate already on the base is a note" "not this story's"

# no registry, bad base
# 8. ADR frontmatter
adr() {  # adr <frontmatter lines> - a new ADR 0002
    printf -- '---\n%s\n---\n# 0002 - Provider\n' "$1" > docs/adr/0002-provider.md; commit adr
}
OK='date: 2026-10-23
decision-makers: [human]
applies-to: scoped
tables: [account]
areas: [integrations]'
new_repo; canvas ""; printf '# 0002 - Provider\n' > docs/adr/0002-provider.md; commit adr; expect 1 "8 new ADR without frontmatter" "needs its frontmatter"
new_repo; canvas ""; adr "$OK"; expect 0 "8 new ADR with a valid scope"
new_repo; canvas ""; adr "${OK/account/acount}"; expect 1 "8 unknown table" "table \`acount\`"
new_repo; canvas ""; mkdir -p src/P/Models; echo 'class Lead { const string EntityLogicalNameValue = "lead"; }' > src/P/Models/Lead.cs
  adr "${OK/account/lead}"; expect 0 "8 a table known from its generated model"
new_repo; canvas ""; adr "${OK/integrations/network}"; expect 1 "8 area outside the closed list" "area \`network\`"
new_repo; canvas ""; adr "$(printf 'date: 2026-10-23\ndecision-makers: [human]\napplies-to: scoped\ntables: []\nareas: []')"; expect 1 "8 scoped ADR naming nothing" "at least one table or area"
new_repo; canvas ""; adr "$(printf 'date: 2026-10-23\ndecision-makers: [human]\napplies-to: all\ntables: []\nareas: []')"; expect 0 "8 an all ADR may name nothing"
new_repo; canvas ""; adr "${OK/scoped/maybe}"; expect 1 "8 applies-to outside scoped|all" "scoped or all"
new_repo; canvas ""; expect 0 "8 an untouched ADR without frontmatter is not failed"
new_repo; printf -- '---\n%s\n---\n# 0002 - Provider\n' "$OK" > docs/adr/0002-provider.md; git add -A; git commit -qm a2; git branch -f main; canvas ""
  echo "Decision changed." >> docs/adr/0002-provider.md; commit edit; expect 1 "8 changed ADR keeps its date" "date\` unchanged"
new_repo; printf -- '---\n%s\n---\n# 0002 - Provider\n' "$OK" > docs/adr/0002-provider.md; git add -A; git commit -qm a2; git branch -f main; canvas ""
  sed -i.bak 's/2026-10-23/2026-11-16/' docs/adr/0002-provider.md; rm docs/adr/*.bak; echo "Decision changed." >> docs/adr/0002-provider.md; commit edit; expect 0 "8 changed ADR with a new date"

# A project one folder below the git root (#173): same checks, paths read from the root.
sub_repo() { local d="${1:-app}"; new_repo; mkdir "$d"; git mv -k docs src tests "$d/"; git commit -qm move; git branch -qf main; cd "$d"; }
sub_repo; canvas "{id: ACC-002, change: add}"; printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; add_test NewTests ACC-002/C1; commit story
expect 0 "project below the git root: clean (#173)"
sub_repo; canvas ""; printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; commit story
expect 1 "project below the git root: undeclared rule (#173)" "app/docs/rules/account.md: rule ACC-002 added"
sub_repo; canvas ""; sed -i.b 's/Assert.Equal("x"/Assert.Equal("y"/' tests/T/AccountTests.cs; rm tests/T/AccountTests.cs.b; commit story
expect 1 "project below the git root: modified regression test" "regression test Defaults_description (ACC-001/C1) modified"
sub_repo "my app"; canvas ""; echo "// x" >> tests/T/AccountTests.cs
expect 1 "project in a folder with a space: uncommitted test change" "my app/tests/T/AccountTests.cs: uncommitted change"
sub_repo "projé"; canvas ""; printf '\n### ACC-002 - New\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; commit story
expect 1 "project in a non-ASCII folder: undeclared rule" "projé/docs/rules/account.md: rule ACC-002 added"
sub_repo "app[1]"; printf 'class C { public const string EntityLogicalName = "contact"; }\n' > src/P/Contact.cs; commit model; git branch -qf main
canvas ""; adr "$(printf 'date: 2026-10-23\ndecision-makers: [human]\napplies-to: scoped\ntables: [contact]\nareas: []')"
expect 0 "project in a folder with glob characters: its generated models are read"
sub_repo; canvas ""; git mv tests/T/AccountTests.cs src/P/AccountTests.cs
expect 1 "project below the git root: uncommitted rename out of tests/" "app/tests/T/AccountTests.cs: uncommitted change"
new_repo; canvas ""; mv tests/T/AccountTests.cs src/P/; git add -N src/P/AccountTests.cs
expect 1 "worktree rename out of tests/ (intent-to-add)" "tests/T/AccountTests.cs: uncommitted change"
new_repo; git rm -q -r docs/rules; commit norules; canvas ""; expect 0 "no registry: nothing to check" "nothing to check"
new_repo; canvas ""; BASE=nope expect 2 "bad base" "not a commit"

# Parallel pull requests (#163): the story took ACC-002 and started its build; another story merged ACC-002 into main.
# The builder merges the base into the branch (no rebase: the branch is pushed) and renumbers its own rule.
parallel() {
    new_repo; canvas "{id: ACC-002, change: add}"
    printf '\n### ACC-002 - Number upper case\nCases:\n  - ACC-002/C1 lower -> upper\n' >> docs/rules/account.md; commit spec
    add_test NumberTests ACC-002/C1; commit tests
    git checkout -q main
    if [ "${1:-}" = other-file ]; then printf '# Rules - contact\n\n### CON-001 - Phone\nCases:\n  - CON-001/C1 x\n' > docs/rules/contact.md
    else printf '\n### ACC-002 - Region stamp\nCases:\n  - ACC-002/C1 country -> region\n' >> docs/rules/account.md; fi
    commit other-story; git checkout -q story
    git merge -q main -m "merge main" >/dev/null 2>&1
}
resolve() {  # resolve <story section text>: keep main's ACC-002, the story's rule as given
    printf '# Rules - account\n\n### ACC-001 - Default description\nGiven no description When created Then defaulted\nCases:\n  - ACC-001/C1 empty -> defaulted\nTests: AccountTests\n\n### ACC-002 - Region stamp\nCases:\n  - ACC-002/C1 country -> region\n%s' "$1" > docs/rules/account.md
    git add -A; git commit -qm "merge main" --no-edit
}
renumbered='\n### ACC-003 - Number upper case\nCases:\n  - ACC-003/C1 lower -> upper\n'
parallel other-file; expect 0 "parallel: a clean merge of the base after the build started"
parallel; resolve "$(printf "$renumbered")"; add_test NumberTests ACC-003/C1; canvas "{id: ACC-003, change: add}" "{id: ACC-003, was: ACC-002}"
expect 0 "parallel: own rule renumbered in the merge, declared {id, was}"
parallel; resolve "$(printf "$renumbered")"; add_test NumberTests ACC-003/C1; canvas "{id: ACC-003, change: add}"
expect 1 "parallel: renumbered without an amendment" "after the build started"
parallel; resolve "$(printf '\n### ACC-003 - Number upper case\nCases:\n  - ACC-003/C1 lower -> upper, trimmed\n')"; add_test NumberTests ACC-003/C1
canvas "{id: ACC-003, change: add}" "{id: ACC-003, was: ACC-002}"
expect 1 "parallel: a renumber that also changes the text" "is not ACC-002 renumbered"
parallel; resolve "$(printf "$renumbered")"; add_test NumberTests ACC-003/C1; canvas "{id: ACC-003, change: add}" "{id: ACC-003, was: ACC-009}"
expect 1 "parallel: a renumber from an id the base does not hold" "the base does not hold ACC-009"
parallel; resolve "$(printf '\n### ACC-002 - Number upper case\nCases:\n  - ACC-002/C1 lower -> upper\n')"
expect 1 "parallel: merged with the id still duplicated" "ACC-002 is used twice"

# A review amendment made before the renumber keeps its old id in the history: it follows the renumber.
parallel_amended() {
    new_repo; canvas "{id: ACC-002, change: add}"
    printf '\n### ACC-002 - Number upper case\nCases:\n  - ACC-002/C1 lower -> upper\n' >> docs/rules/account.md; commit spec
    add_test NumberTests ACC-002/C1; commit tests
    printf '  - ACC-002/C2 invariant culture\n' >> docs/rules/account.md; add_test CultureTests ACC-002/C2; commit amend
    git checkout -q main; printf '\n### ACC-002 - Region stamp\nCases:\n  - ACC-002/C1 country -> region\n' >> docs/rules/account.md
    commit other-story; git checkout -q story; git merge -q main -m "merge main" >/dev/null 2>&1
    resolve "$(printf '\n### ACC-003 - Number upper case\nCases:\n  - ACC-003/C1 lower -> upper\n  - ACC-003/C2 invariant culture\n')"
    add_test NumberTests ACC-003/C1; add_test CultureTests ACC-003/C2
}
parallel_amended; canvas "{id: ACC-003, change: add}" "{id: ACC-003/C2, review: 1}, {id: ACC-003, was: ACC-002}"
expect 0 "parallel: an amendment made before the renumber follows it"
parallel_amended; canvas "{id: ACC-003, change: add}" "{id: ACC-003, was: ACC-002}"
expect 1 "parallel: the earlier amendment still needs its entry" "ACC-003/C2"

# A merge before the build started does not start it, even when the base changed src/ and tests/ (review R1).
new_repo; canvas "{id: ACC-002, change: add}"; printf '\n### ACC-002 - Number\nCases:\n  - ACC-002/C1 x\n' >> docs/rules/account.md; commit spec
git checkout -q main; echo "class Q {}" > src/P/Q.cs; add_test QTests ACC-001/C1; commit other; git checkout -q story
git merge -q main -m "merge main" >/dev/null 2>&1; printf '  - ACC-002/C2 y\n' >> docs/rules/account.md; commit design
expect 0 "parallel: a merge of the base before the build started does not start it"
# The renumber in its own commit after a clean merge (the base put its ACC-002 above ACC-001) (review R2).
new_repo; canvas "{id: ACC-002, change: add}"; printf '\n### ACC-002 - Number upper case\nCases:\n  - ACC-002/C1 lower -> upper\n' >> docs/rules/account.md; commit spec
add_test NumberTests ACC-002/C1; commit tests
git checkout -q main; printf '# Rules - account\n\n### ACC-002 - Region stamp\nCases:\n  - ACC-002/C1 country -> region\n\n### ACC-001 - Default description\nGiven no description When created Then defaulted\nCases:\n  - ACC-001/C1 empty -> defaulted\nTests: AccountTests\n' > docs/rules/account.md
commit other; git checkout -q story; git merge -q main -m "merge main" >/dev/null 2>&1 || echo "     (unexpected conflict)"
sed -i.b 's/^### ACC-002 - Number/### ACC-003 - Number/; s/ACC-002\/C1 lower/ACC-003\/C1 lower/' docs/rules/account.md; rm docs/rules/account.md.b
add_test NumberTests ACC-003/C1; canvas "{id: ACC-003, change: add}" "{id: ACC-003, was: ACC-002}"
expect 0 "parallel: renumbered in its own commit after a clean merge"
# A later edit of the renumbered rule is an edit, not a bad renumber (review N1).
parallel; resolve "$(printf "$renumbered")"; add_test NumberTests ACC-003/C1; canvas "{id: ACC-003, change: add}" "{id: ACC-003, was: ACC-002}"
printf '\n  - ACC-003/C2 more\n' >> docs/rules/account.md; commit later
expect 1 "parallel: a later unamended edit of the renumbered rule" "edits rule(s) ACC-003/C2 after the build started"
# The old id of the base cannot be amended through the renumber (review R4).
parallel; resolve "$(printf "$renumbered")"; add_test NumberTests ACC-003/C1; canvas "{id: ACC-003, change: add}" "{id: ACC-003, was: ACC-002}, {id: ACC-002/C1, review: 1}"
expect 1 "parallel: an amendment under the id the base took" "names the id the base took"
# Renumbered twice in one Canvas (review N2).
parallel; resolve "$(printf "$renumbered")"; add_test NumberTests ACC-003/C1; canvas "{id: ACC-003, change: add}" "{id: ACC-003, was: ACC-002}, {id: ACC-003, was: ACC-001}"
expect 1 "parallel: one id renumbered twice" "renumbered twice"
# Both stories changed ACC-001/C1; the human decided a third text in the merge (review R3).
both_changed() {
    new_repo; canvas "{id: ACC-001, change: change}"; sed -i.b 's/empty -> defaulted$/empty -> set to x/' docs/rules/account.md; rm docs/rules/account.md.b; commit spec
    add_test XTests ACC-001/C1; commit tests
    git checkout -q main; sed -i.b 's/empty -> defaulted$/empty -> set to y/' docs/rules/account.md; rm docs/rules/account.md.b; commit other
    git checkout -q story; git merge -q main -m "merge main" >/dev/null 2>&1
    sed -i.b '/^<<<<<<<\|^=======\|^>>>>>>>/d' docs/rules/account.md; rm docs/rules/account.md.b
    printf '# Rules - account\n\n### ACC-001 - Default description\nGiven no description When created Then defaulted\nCases:\n  - ACC-001/C1 empty -> set to z\nTests: AccountTests\n' > docs/rules/account.md
    git add -A; git commit -qm "merge main" --no-edit
}
canvas_decided() {  # canvas_decided <rules> <amendments> <decision what>
    printf -- "---\nkind: canvas\nrules: [%s]\namendments: [%s]\ndecisions:\n  - {by: human, what: \"%s\"}\n---\n" "$1" "$2" "$3" > docs/changes/s/README.md
    git add -A; git commit -qm canvas
}
both_changed; canvas_decided "{id: ACC-001, change: change}" "{id: ACC-001/C1, by: human}" "ACC-001/C1: empty -> set to z, both stories agreed"
expect 0 "parallel: a contradiction resolved by the human's decision"
both_changed; canvas "{id: ACC-001, change: change}" "{id: ACC-001/C1, by: human}"
expect 1 "parallel: a human decision with no answer in decisions:" "has no human answer behind it"
# Kept both sides in git's order (the story's first, the base's last), then renumbered in its own commit (review E2b).
parallel
printf '# Rules - account\n\n### ACC-001 - Default description\nGiven no description When created Then defaulted\nCases:\n  - ACC-001/C1 empty -> defaulted\nTests: AccountTests\n\n### ACC-002 - Number upper case\nCases:\n  - ACC-002/C1 lower -> upper\n\n### ACC-002 - Region stamp\nCases:\n  - ACC-002/C1 country -> region\n' > docs/rules/account.md; git add -A; git commit -qm "merge main" --no-edit
sed -i.b 's/^### ACC-002 - Number/### ACC-003 - Number/; s/ACC-002\/C1 lower/ACC-003\/C1 lower/' docs/rules/account.md; rm docs/rules/account.md.b
add_test NumberTests ACC-003/C1; canvas "{id: ACC-003, change: add}" "{id: ACC-003, was: ACC-002}"
expect 0 "parallel: both sides kept in git's order, then renumbered"
# The human may change the base's rule that took the id: {id: OLD, by: human} is not refused (review nit).
parallel; resolve "$(printf "$renumbered")"; add_test NumberTests ACC-003/C1
canvas_decided "{id: ACC-003, change: add}" "{id: ACC-003, was: ACC-002}, {id: ACC-002/C1, by: human}" "ACC-002 keeps its text"
expect 0 "parallel: a human decision on the base's rule that took the id"
both_changed; canvas "{id: ACC-001, change: change}"
expect 1 "parallel: a contradiction resolved with no decision recorded" "ACC-001/C1 after the build started"

# The human's answer counts only under decisions: (Copilot review of #267).
both_changed
printf -- '---\nkind: canvas\nrules: [{id: ACC-001, change: change}]\namendments: [{id: ACC-001/C1, by: human}]\nnotes:\n  - {by: human, what: "ACC-001/C1 set to z"}\ndecisions: []\n---\n' > docs/changes/s/README.md; commit canvas
expect 1 "parallel: a human answer under another key than decisions:" "has no human answer behind it"
# An answer with escaped quotes (Copilot review of #267).
both_changed
printf -- '---\nkind: canvas\nrules: [{id: ACC-001, change: change}]\namendments: [{id: ACC-001/C1, by: human}]\ndecisions:\n  - {by: human, what: "Use \\"z\\" for ACC-001/C1"}\n---\n' > docs/changes/s/README.md; commit canvas
expect 0 "parallel: a human answer with escaped quotes"
# Renumbered twice (the base took ACC-002, then ACC-003): the amendment made before both follows the chain, in either order.
chain() {
    parallel_amended; canvas "{id: ACC-003, change: add}" "{id: ACC-003/C2, review: 1}, {id: ACC-003, was: ACC-002}"
    git checkout -q main; printf '\n### ACC-003 - Phone format\nCases:\n  - ACC-003/C1 +33 -> kept\n' >> docs/rules/account.md
    commit third-story; git checkout -q story; git merge -q main -m "merge main again" >/dev/null 2>&1
    printf '# Rules - account\n\n### ACC-001 - Default description\nGiven no description When created Then defaulted\nCases:\n  - ACC-001/C1 empty -> defaulted\nTests: AccountTests\n\n### ACC-002 - Region stamp\nCases:\n  - ACC-002/C1 country -> region\n\n### ACC-003 - Phone format\nCases:\n  - ACC-003/C1 +33 -> kept\n\n### ACC-004 - Number upper case\nCases:\n  - ACC-004/C1 lower -> upper\n  - ACC-004/C2 invariant culture\n' > docs/rules/account.md
    git add -A; git commit -qm "merge main again" --no-edit
    add_test NumberTests ACC-004/C1; add_test CultureTests ACC-004/C2
}
chain; canvas "{id: ACC-004, change: add}" "{id: ACC-004/C2, review: 1}, {id: ACC-003, was: ACC-002}, {id: ACC-004, was: ACC-003}"
expect 0 "parallel: renumbered twice, entries in chain order"
chain; canvas "{id: ACC-004, change: add}" "{id: ACC-004/C2, review: 1}, {id: ACC-004, was: ACC-003}, {id: ACC-003, was: ACC-002}"
expect 0 "parallel: renumbered twice, entries in reverse order"

# decisions: layouts a human's answer may take, and what does not count (Copilot review of #269).
decided_as() {  # decided_as <decisions: text, printf format>
    both_changed
    printf -- "---\nkind: canvas\nrules: [{id: ACC-001, change: change}]\namendments: [{id: ACC-001/C1, by: human}]\n$1---\n" > docs/changes/s/README.md; commit canvas
}
decided_as 'decisions:\n- {by: human, what: "ACC-001/C1 set to z"}\n'
expect 0 "parallel: a human answer in an indentless block list"
decided_as 'decisions: [\n  {by: human, what: "ACC-001/C1 set to z"}\n]\n'
expect 0 "parallel: a human answer in a multi-line flow list"
decided_as 'decisions:\n  - {by: human, what: "ACC-001/C1 keeps issue #267 resolution"}\n'
expect 0 "parallel: a human answer with a # in its quoted text"
decided_as 'decisions:\n  - |\n    {by: human, what: "ACC-001/C1 set to z"}\n'
expect 1 "parallel: an answer-shaped text in a scalar is not a decision" "has no human answer behind it"

decided_as "decisions: ['{by: human, what: \"ACC-001/C1 set to z\"}']\n"
expect 1 "parallel: an answer-shaped quoted string in a flow list is not a decision" "has no human answer behind it"
decided_as 'decisions:\n  - |\n    - {by: human, what: "ACC-001/C1 set to z"}\n'
expect 1 "parallel: an answer-shaped item line inside a scalar is not a decision" "has no human answer behind it"

echo "spec-check tests: $pass passed, $fail failed"
[ "$fail" = 0 ]
