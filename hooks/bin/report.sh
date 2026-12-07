#!/bin/sh
# version: 0.1.1
# vela-agentic turn-end hook (Claude Code `Stop`, Copilot `agentStop`): a turn that changed plugin code in a Vela
# project (a .cs under src/ or tests/ of the folder holding PROJECT.md, on this branch or uncommitted) does not end
# before the story's Build Report exists - a Canvas changed in the same work with `kind: feature` (apply gate), or
# `status: blocked` (Hand-off) - and is shown in the chat. Otherwise it answers {"decision":"block","reason":...},
# which both hosts turn into one more agent turn. At the apply gate (`kind: feature`) with a git remote and `gh`, the
# branch's pull request must not still be a draft: `gh pr ready` is the builder's last action. It blocks once per stop: when the host says the turn already
# continued because of a stop hook (stop_hook_active), it lets the agent stop (a question to the human, a refusal),
# so it can never loop. Never fails the turn: any error allows.
#
# Usage: report.sh   (hook payload JSON on stdin). POSIX sh + awk + grep + git; `gh` when present.
input="$(cat)"
block() { printf '{"decision":"block","reason":"%s"}\n' "$(printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g')"; exit 0; }
printf '%s' "$input" | grep -qE '"stop_hook_active"[[:space:]]*:[[:space:]]*true' && exit 0
# A subagent's stop (Copilot sends agentStop with parentAgentId, e.g. the read-only reviewer): its parent's turn end
# is the one checked.
printf '%s' "$input" | grep -qE '"parentAgentId"[[:space:]]*:[[:space:]]*"[^"]' && exit 0
cwd="$(printf '%s' "$input" | grep -oE '"cwd"[[:space:]]*:[[:space:]]*"([^"\\]|\\.)*"' | head -1 \
  | sed -E 's/^"cwd"[[:space:]]*:[[:space:]]*"//; s/"$//; s/\\\\/\\/g' | tr '\\' '/')"
[ -n "$cwd" ] || cwd="$(pwd)"
[ -d "$cwd" ] || exit 0
command -v git >/dev/null 2>&1 || exit 0

# The project: the folder holding PROJECT.md - the cwd, an ancestor, or one level down (vela init nests it).
root=""; d="$cwd"
while [ -n "$d" ]; do
  [ -f "$d/PROJECT.md" ] && { root="$d"; break; }
  case "$d" in */*) d="${d%/*}" ;; *) d="" ;; esac
done
if [ -z "$root" ]; then
  for p in "$cwd"/*/PROJECT.md; do [ -f "$p" ] && { root="${p%/PROJECT.md}"; break; }; done
fi
[ -n "$root" ] || exit 0
git -C "$root" rev-parse --git-dir >/dev/null 2>&1 || exit 0

# The work: committed on this branch since it left the default branch, plus uncommitted and untracked files.
top="$(git -C "$root" rev-parse --show-toplevel 2>/dev/null)"
rel="$(git -C "$root" rev-parse --show-prefix 2>/dev/null)"   # the project's path in the repository, "" or "a/b/"
base=""
for b in origin/HEAD origin/main origin/master main master; do
  git -C "$root" rev-parse -q --verify "$b^{commit}" >/dev/null 2>&1 && { base="$b"; break; }
done
changed="$(
  { [ -n "$base" ] && mb="$(git -C "$root" merge-base HEAD "$base" 2>/dev/null)" \
      && git -C "$top" diff --name-only "$mb" HEAD 2>/dev/null
    git -C "$top" status --porcelain --untracked-files=all 2>/dev/null | sed -E 's/^.{3}//; s/.* -> //'
  } | sed "s#^$rel##" | sort -u
)"
printf '%s\n' "$changed" | grep -qE '^(src|tests)/.*\.cs$' || exit 0

# The story's Canvas, among the changed files.
state=none
for c in $(printf '%s\n' "$changed" | grep -E '^docs/features/[^/]+/README\.md$'); do
  [ -f "$root/$c" ] || continue
  s="$(awk 'NR == 1 && !/^---/ { exit } NR > 1 && /^---/ { exit }
           /^kind:[ \t]*feature([ \t#]|$)/ { f = 1 } /^status:[ \t]*blocked([ \t#]|$)/ { b = 1 }
           END { print b ? "handoff" : (f ? "report" : "open") }' "$root/$c")"
  [ "$s" = handoff ] && exit 0
  if [ "$s" = report ]; then
    # The apply gate: the pull request leaves draft (skipped with no remote, no gh, no pull request or any gh error).
    command -v gh >/dev/null 2>&1 && [ -n "$(git -C "$root" remote 2>/dev/null)" ] || exit 0
    [ "$(cd "$root" && GH_PROMPT_DISABLED=1 gh pr view --json isDraft -q .isDraft 2>/dev/null)" = true ] || exit 0
    block "The story's Build Report is at the apply gate but its pull request is still a draft. Refresh the body from the README (.vela-runs/<slug>/pr.md, gh pr edit --body-file), then run gh pr ready: an open question stays in the body's warning, it does not keep the pull request in draft. Then end the turn."
  fi
  state=open
done

show='Then show it in the chat - the Gate, the evidence (build, tests, review, vela plan with its exit code) and the vela apply command for the human. With no git remote or no gh, do not stop at the pull request: commit on the local branch and say so; the report in the chat is the deliverable.'
if [ "$state" = open ]; then
  reason="Plugin code changed and the story's Canvas is still open (kind: canvas). Before ending: take the story to the apply gate and fill the Build Report in docs/features/<slug>/README.md (kind: feature), or, if you stop for the human, write the Hand-off (status: blocked) with the question. $show If you are only waiting for the human's answer to a question you just asked, say so and stop."
else
  reason="Plugin code changed (src/, tests/) and no story Canvas was written: this work skipped the build loop. Before ending: write the story's Canvas (docs/features/<slug>/README.md) through vela-builder, take it to the apply gate and fill the Build Report (kind: feature). $show"
fi
block "$reason"
