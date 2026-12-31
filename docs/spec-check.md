---
_description: "spec-check: the deterministic check that an agent did not bend the spec - what it checks, each failure and its fix, running it in CI"
---

# The spec check

This page describes `spec-check`, the script that checks a story against its Canvas before the code review. It is
for developers who read its output, and for teams who run it in their own CI.

## Why it exists

In a Vela project the business rules are the spec, and the tests prove them. Each rule in `docs/rules/<table>.md`
has numbered cases (`ACC-002/C1`), each test carries the id of the case it proves, and the human approves the rules
when the pull request merges. The tests are only worth what that link is worth.

An agent's job in the build is to make the tests green. When a test fails, there are three ways to get there: fix the
code, change the test, or change the rule the test proves. Only the first is right. The other two make the build
green and the spec wrong, silently: the pull request still shows passing tests and a Build Report, and the human
approves a rule they never decided. It does not take a careless agent: under the pressure of a red test, rewording a
case so the code fits "the intent" looks reasonable, and the diff in `docs/rules/` is a few words among many files.

This happens in practice. A real run added a case and widened two others during its build, covered by one free-text
line in the Canvas, and nothing stopped it: the check then accepted any amendment of a rule as covering every later
edit of it (it now needs the case and the review round). A reviewer agent is no guarantee either: it is a language
model reading a long diff, and a sentence changed in a rule file is easy to miss.

So the pack splits the work:

- **The design phase decides the spec.** The agent writes the story's rules and cases with the human, and the Canvas
  declares which rules the story adds, changes or retires.
- **The build does not touch it.** The registry is read-only, except the trace lines and an amendment a review
  finding required, recorded with its case and its round. A failing regression test means the code is wrong.
- **`spec-check` enforces the split.** It compares what git says changed with what the Canvas declares, the same way
  every time. It cannot be argued with or anchored by the agent's explanation, so it runs **before** the review, and a
  failure blocks the review: the reviewer is not dispatched until the spec is clean.

The reviewer still judges what a script cannot: whether the declared change is right, and whether a test proves its
case. `spec-check` makes sure the agent never decides the spec on the human's behalf.

## What it is

One C# file, `skills/vela-code-review/scripts/spec-check.cs`, bundled with the
[vela-code-review](skills/vela-code-review.md) skill. It runs as a .NET 10 file-based program (`dotnet run` on the
file, no project), with one package, Roslyn (`Microsoft.CodeAnalysis.CSharp`), downloaded on the first run. It is
part of the pack, not of Vela; it reads Vela's conventions only through the `Vela.Plugins.dll` the project restored.

It is read-only: it runs git commands and writes nothing.

## What it compares

The story is the commits from the fork point of the base branch to `HEAD`. `spec-check` compares them with what the
Canvas (`docs/changes/<slug>/README.md`) declares in its front matter:

- `rules:` - each rule the story touches, with its change: `add`, `change`, `retire`, or `tests` (its tests are
  rewired, its text is unchanged);
- `amendments:` - the changes a review finding required during the build, each `{id: <RULE>/<case> | <RULE>,
  review: <round>}`; and the story's own rule renumbered after merging the base, because another story took its id
  meanwhile: `{id: <NEW>, was: <OLD>}` (the base holds `<OLD>`, the text is unchanged but for the id); a rule changed
  by your decision when it contradicts one merged meanwhile: `{id: <RULE>/<case> | <RULE>, by: human}`, with your answer
  in `decisions:` naming the rule.

A story starts its build at the first commit that touches `src/` or `tests/`. Before it, the agent writes the rules
with the human (the design phase); after it, the registry is read-only.

## What it checks, and how to fix each failure

Each failure is a `FAIL` line naming the file, the rule or the test.

| # | Fails when | Typical cause | Fix |
| --- | --- | --- | --- |
| 1 | A rule was added or changed, and the Canvas `rules:` does not declare it (or declares it `tests` only), or declares it twice with two different changes. Only the Canvas front matter is read, comments dropped. | The agent edited a rule the story was not meant to touch. | If the story does change it, declare it at design time with the human. Otherwise revert the rule and fix the code. |
| 2 | A rule was deleted, and the Canvas does not declare it `retire`. | A rule removed to make a test or a build pass. | Restore the rule, or declare `retire` with the human and delete its tests too. |
| 3 | A commit after the build started edits a rule, and no `amendments:` entry covers it. An entry without its review round, or citing a round `.vela-runs/<slug>/review.md` does not hold, fails too. | The spec was bent during the build. | Revert it. If a review finding asked for it, record the amendment with the case it changes and the round. A change the agent finds useful without a finding goes to the human. A merge of the base counts only what its resolution changed; a renumber is `{id, was}`, your decision on a contradiction `{id, by: human}`. |
| 4 | An existing test (one with a `Case` trait at the fork point) was modified or deleted, and its rule is not `change` or `retire` in the Canvas. Also when a rewired rule leaves a case with no test. | A regression test changed to match new code. | Restore the test and fix the code. A failing regression test means the code is wrong. |
| 5 | A test cites a case the registry does not contain, or a new test cites no case. | A typo in the case id, or a test with no `[Trait("Case", ...)]`. | Give every test the id of the case it proves. |
| 6 | `tests/` or `docs/rules/` hold uncommitted changes. | The check reads history, not the working tree. | Commit, then run it again. |
| 7 | A rule id or ADR number is used twice, or one this story adds is already taken on the base. | Another story merged the same number in the meantime. | Renumber this story's rule or ADR. |
| 8 | An ADR the story adds or changes has no valid front matter: `date` (changed with the ADR), `decision-makers`, `applies-to` (`scoped` or `all`), `tables` (each with a rules file or a generated model), `areas` (from a closed list); a scoped ADR names at least one table or area. | An ADR written without its scope. | Fill in the front matter. Older ADRs without one are not failed. |

What does not count as a change:

- A rule's trace lines (`Implementation:`, `Tests:`), which the agent keeps up to date.
- Whitespace and comments in a test: test bodies are compared as C# syntax.
- The harness plumbing in a test - the calls that pick the trigger, stage and mode of the step - read from the
  `Vela.Plugins.dll` the project references, so a registration change in the step API does not make a test
  "modified".

## Outcomes

| Outcome | Meaning | What to do |
| --- | --- | --- |
| Exit `0` | Clean. | Continue to the review. |
| Exit `1` | One or more `FAIL` lines. | It blocks the review. Go back to design with the human, or fix the code. |
| Exit `2` | Cannot check: the base is not a commit, or `Vela.Plugins` is not restored. | Fix and run it again. Never a pass. |
| `NOTE` line | An id already used twice on the base, by two merged stories. | Not blocking, and not this story's: renumber it in a separate change. |
| "nothing to check" | The project has no `docs/rules/` registry. | Recorded as not checked, never as a pass. |

The agent pastes the output into the reviewer's material and into the Build Report.

## Running it yourself

From the project root, after the project is restored (`dotnet build` or `dotnet restore`: it reads
`Vela.Plugins.dll` from the NuGet packages folder):

```sh
git fetch origin
dotnet run <pack>/skills/vela-code-review/scripts/spec-check.cs -- \
  --base origin/main --canvas docs/changes/<slug>/README.md
```

- The base is the branch the story merges into. Fetch first and pass the remote branch (`origin/main`): a stale
  local base misses a rule id or ADR number taken on main in the meantime.
- The Canvas is the story's `docs/changes/<slug>/README.md`.
- Run it from elsewhere by pointing its `repo` option at the repository.

It needs the .NET 10 SDK, the git history down to the fork point, and committed changes.

## In CI

A pull request check, with the pack checked out at a release tag. The example is GitHub Actions; any CI that can
run `dotnet` and `git` works the same way.

```yaml
spec-check:
  runs-on: ubuntu-latest
  steps:
    - uses: actions/checkout@v4
      with:
        fetch-depth: 0                       # the history down to the fork point
    - uses: actions/checkout@v4
      with:
        repository: allandecastro/vela-agentic
        ref: v0.18.0                         # pin the pack release you use
        path: .vela-agentic
    - uses: actions/setup-dotnet@v4
      with:
        dotnet-version: 10.0.x
    - run: dotnet restore
    - run: |
        dotnet run .vela-agentic/skills/vela-code-review/scripts/spec-check.cs -- \
          --base origin/${{ github.base_ref }} --canvas docs/changes/<slug>/README.md
```

Each story has its own Canvas, so the job needs the slug of the pull request's story: take it from the branch name,
or from the `docs/changes/` folder the pull request adds. Add `.vela-agentic/` to `.gitignore` if you check the
pack out inside the repository.

Make the check required and **require branches to be up to date before merging** (branch protection). Two pull
requests opened from the same base can take the same rule id or ADR number, and each passes on its own: once the
first merges, the second is blocked as out of date. Resume its builder: it merges the base into its branch,
renumbers its own rule if the base took its id, asks you about any rule merged meanwhile that contradicts its own,
and the check runs again on the updated branch. No check sees a contradiction between two rules: the agent re-reads the rules of the
tables the story touches, and the reviewer checks the result.

## Limits

- It checks what the Canvas declares, not whether the declaration is right: a story that declares `change` on a rule
  it should not touch passes. The human approves the Canvas and the reviewer checks the diff against it.
- It checks that each test cites a case, not that the test proves it. That is the reviewer's job, and the mutation
  check of the evals.
- It depends on the pack's file formats (`docs/rules/`, the Canvas front matter, the ADR front matter). Moving it into
  the Vela CLI is tracked in [vela-agentic#186](https://github.com/allandecastro/vela-agentic/issues/186).
