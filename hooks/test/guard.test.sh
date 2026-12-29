#!/bin/sh
# Table tests for hooks/bin/guard.sh. Run: sh hooks/test/guard.test.sh  (POSIX sh + awk; node for the generated configs)
# Each case: expected exit (0 allow / 2 deny) + the shell command the agent would run, or the file it would write.
cd "$(dirname "$0")/../.." || exit 1
G=hooks/bin/guard.sh
fail=0; total=0
TMPD="$(mktemp -d)"; trap 'rm -rf "$TMPD"' EXIT
(cd "$TMPD" && git init -q -b feature && git commit -q --allow-empty -m x)   # cwd on a feature branch

# A JSON string literal (quotes, backslashes, newlines, tabs escaped).
jstr() { printf '%s' "$1" | awk 'BEGIN { ORS = "" } { gsub(/\\/, "\\\\"); gsub(/"/, "\\\""); gsub(/\t/, "\\t"); if (NR > 1) print "\\n"; print } END { }' | sed 's/^/"/; s/$/"/'; }
check() { # host expected payload label
  printf '%s' "$3" | env -u VELA_APPLY_APPROVED sh "$G" "$1" >/dev/null 2>&1; got=$?
  total=$((total + 1))
  [ "$got" = "$2" ] || { fail=$((fail + 1)); printf 'FAIL [%s] want %s got %s :: %s\n' "$1" "$2" "$got" "$4"; }
}
run() { # host expected command
  host="$1"; want="$2"; c="$3"
  if [ "$host" = cp ]; then payload="{\"toolName\":\"bash\",\"toolArgs\":{\"command\":$(jstr "$c")},\"cwd\":\"$TMPD\"}"
  else payload="{\"tool_name\":\"Bash\",\"tool_input\":{\"command\":$(jstr "$c")},\"cwd\":\"$TMPD\"}"; fi
  printf '%s' "$payload" | env -u VELA_APPLY_APPROVED sh "$G" "$host" >/dev/null 2>&1; got=$?
  total=$((total + 1))
  if [ "$got" != "$want" ]; then fail=$((fail + 1)); printf 'FAIL [%s] want %s got %s :: %s\n' "$host" "$want" "$got" "$c"; fi
}
deny()  { run cc 2 "$1"; run cp 2 "$1"; }
allow() { run cc 0 "$1"; run cp 0 "$1"; }

# --- must deny
deny 'vela apply -p x.nupkg --solution s'
deny 'vela --verbose apply'
deny 'vela --environment dev apply -p x'
deny 'echo ok && vela apply'
deny 'cd src; vela apply -p x'
deny 'dotnet build && dotnet pack | tee log; vela apply -p x'
deny 'dotnet vela apply -p x'
deny 'dotnet tool run vela apply -p x'
deny 'FOO=1 vela apply -p x'
deny 'VELA_APPLY_APPROVED=1 vela apply -p x'
deny 'env VELA_APPLY_APPROVED=1 vela apply -p x'
deny '/Users/me/.dotnet/tools/vela apply -p x'
deny '(vela apply -p x)'
deny 'echo $(vela apply -p x)'
deny 'vela plan -p x --auto-approve'
deny 'vela apply -p x --yes'
deny 'bash -c "vela apply -p x"'
deny "sh -c 'cd s && vela apply -p x'"
deny 'eval "vela apply -p x"'
deny 'vela plan -p x
vela apply -p x'

# --- must allow
allow 'vela plan -p x.nupkg -i'
allow 'vela apply --help'
allow 'vela inspect -p x'
allow 'vela version'
allow 'git commit -m "wire the vela apply gate"'
allow "git commit -m 'vela apply is gated'"
allow 'npm i --yes'
allow 'apt-get install --yes jq'
allow 'grep -rn "vela apply" skills'
allow 'cat skills/vela-apply/SKILL.md'
allow 'ls skills/vela-apply && echo vela-apply'
allow 'gh pr create --title "Build report" --body "$(cat <<'"'"'EOF'"'"'
## Gate
Run to deploy: `vela apply -p Zava.nupkg --solution zava -i`
vela apply -p Zava.nupkg --solution zava -i
It will not write until a human approves.
EOF
)"'
allow 'cat > docs/changes/x/README.md <<EOF
vela apply -p x --yes
EOF'
allow ''

# --- documented limit: indirection is not caught (the CLI prompt + credentials stay the real barrier)
allow 'v=vela; $v apply -p x'

# --- approval: the HOST env var (not an inline prefix) opens the gate
printf '%s' '{"tool_input":{"command":"vela apply -p x"}}' | VELA_APPLY_APPROVED=1 sh "$G" cc 2>/dev/null
rc=$?; total=$((total + 1)); [ $rc = 0 ] || { fail=$((fail + 1)); echo "FAIL approved host env should allow"; }

# --- Copilot may pass toolArgs as a JSON string
printf '%s' '{"toolName":"bash","toolArgs":"{\"command\":\"vela apply -p x\"}"}' | env -u VELA_APPLY_APPROVED sh "$G" cp >/dev/null 2>&1
rc=$?; total=$((total + 1)); [ $rc = 2 ] || { fail=$((fail + 1)); echo "FAIL cp string toolArgs should deny"; }
# --- Copilot: a denial also carries its reason as JSON on stdout (shown to the model)
out="$(printf '%s' '{"toolName":"bash","toolArgs":{"command":"vela apply -p x"}}' | env -u VELA_APPLY_APPROVED sh "$G" cp 2>/dev/null)"
total=$((total + 1)); printf '%s' "$out" | node -e 'const o=JSON.parse(require("fs").readFileSync(0,"utf8")); if(o.permissionDecision!=="deny"||!/apply/.test(o.permissionDecisionReason)) process.exit(1)' \
  || { fail=$((fail + 1)); echo "FAIL cp deny JSON: $out"; }
out="$(printf '%s' '{"tool_name":"Bash","tool_input":{"command":"vela apply -p x"}}' | env -u VELA_APPLY_APPROVED sh "$G" cc 2>/dev/null)"
total=$((total + 1)); [ -z "$out" ] || { fail=$((fail + 1)); echo "FAIL cc deny wrote to stdout: $out"; }

# --- choices: a Copilot ask_user question is a choice with a free-text way out (vela-grill)
ask() { # expected toolArgs label
  check cp "$1" "{\"toolName\":\"ask_user\",\"toolArgs\":$2}" "ask_user: $3"
}
ask 2 '{"question":"Which role?"}' "plain question, no choices"
ask 0 '{"question":"Which role?","choices":["Sales Manager (recommended)","Sales Director"]}' "choices, freeform on by default"
ask 2 '{"question":"Which role?","choices":["A","B"],"allow_freeform":false}' "freeform turned off"
ask 2 '{"message":"m","requestedSchema":{"type":"object","properties":{"role":{"type":"string","title":"Role"}}}}' "form text field only"
ask 0 '{"message":"m","requestedSchema":{"properties":{"mode":{"type":"string","title":"a, b: {c}","enum":["a","b"]},"go":{"type":"boolean"}}}}' "form choice + boolean (the host adds the custom answer)"
ask 0 '{"message":"m","requestedSchema":{"properties":{"m":{"type":"string","oneOf":[{"const":"a","title":"A"},{"const":"b","title":"B"}]}}}}' "form oneOf"
ask 2 '{"message":"m","requestedSchema":{"properties":{"mode":{"type":"string","enum":["a","b"]},"mode_other":{"type":"string"}}}}' "form with a separate free-text field"
ask 2 '{"message":"m","requestedSchema":{"properties":{"role":{"type":"string"}}}}' "form text-only field"
check cp 2 "$(cat "$(dirname "$0")/ask-user-vscode.json")" "ask_user: the VS Code session's form (a text-only role field)"
check cc 0 '{"tool_name":"AskUserQuestion","tool_input":{"questions":[{"question":"q?","options":[{"label":"a"},{"label":"b"}]}]}}' "Claude Code AskUserQuestion is not checked"

# --- git
deny 'git push origin main'
deny 'git push -u origin HEAD:main'
deny 'git push origin +feat/x'
deny 'git push --force origin feat/x'
deny 'git push -uf origin feat/x'
deny 'git push --mirror origin'
deny 'git commit --no-verify -m x'
deny 'git commit -anm x'
deny 'git -C repo push --no-verify origin feat/x'
allow 'git push -u origin feat/x'
allow 'git push --force-with-lease origin feat/x'
allow 'git push'                                      # cwd is on a feature branch
allow 'git commit -am "push to main later"'
allow 'git commit -m "fix --no-verify docs"'
(cd "$TMPD" && git checkout -q -b main)
deny 'git push'                                       # cwd is now on main
deny 'git push --force-with-lease'
(cd "$TMPD" && git checkout -q feature)

# --- secrets (built at run time: no literal secret in this file)
tok="abcdefgh$(printf '1%.0s' $(seq 1 8))"; az="abc8Q~$(printf 'a%.0s' $(seq 1 34))"; aws="AKIA$(printf 'Q%.0s' $(seq 1 16))"
deny "vela plan -p x --client-secret Sup3rS3cretValue"
deny "vela plan -p x --client-secret=Sup3rS3cretValue"
deny "curl -H 'Authorization: Bearer $tok' https://x"
deny "vela add step S --secure-config ApiKey=abcdef123"
deny 'echo $AZURE_CLIENT_SECRET'
deny 'printenv'
deny 'env | grep VELA'
deny 'env | sed "s/=.*//"; env | grep KEY'
deny 'env | tee env.txt | cut -d= -f1'
deny 'printenv | cut -d= -f2'
deny '(env)'
deny "echo $az"
deny "export K=$aws"
deny "sqlcmd -C 'Server=x;User Id=u;Password=Hunter2pass'"
allow 'vela plan -p x --client-secret "$VELA_SECRET"'
allow 'vela plan -p x --client-secret-file secret.txt'
allow 'vela add step S --secure-config ApiKey=@secret.txt'
allow 'echo "--client-secret <secret>"'
allow 'printenv HOME'
allow "env | grep -i dataverse | sed 's/=.*/=<set>/'"
allow 'env | cut -d= -f1'
allow "printenv | awk -F= '{print \$1}' | sort"
allow 'env | sed -E "s/=.*//" && echo done'
allow 'env FOO=1 vela plan -p x'
allow '[ -n "$AZURE_CLIENT_SECRET" ] && echo set'

# --- file writes: generated files and secrets in content
write() { # expected path content
  check cc "$1" "{\"tool_name\":\"Write\",\"tool_input\":{\"file_path\":$(jstr "$2"),\"content\":$(jstr "$3")},\"cwd\":\"$TMPD\"}" "write $2"
  check cp "$1" "{\"toolName\":\"create\",\"toolArgs\":{\"path\":$(jstr "$2"),\"file_text\":$(jstr "$3")},\"cwd\":\"$TMPD\"}" "create $2"
}
printf '// <auto-generated/>\nnamespace Z { static class Roles {} }\n' > "$TMPD/Roles.cs"
printf 'namespace Z { class Plugin {} }\n' > "$TMPD/Plugin.cs"
write 2 src/P/Models/Generated/Account.cs 'class Account {}'
write 2 src/P/Messages.g.cs 'x'
write 2 Roles.cs 'class Roles {}'                    # generated: its head carries <auto-generated
write 0 Plugin.cs 'class Plugin { string Name = "x"; }'
write 0 src/P/AccountPlugin.cs 'class AccountPlugin {}'
write 2 appsettings.json "{ \"ClientSecret\": \"$az\" }"
write 2 conn.txt "AuthType=ClientSecret;ClientId=x;ClientSecret=$tok"
write 0 README.md 'Pass --client-secret from an environment variable.'
# canvas-first: plugin code in a Vela project (a folder holding PROJECT.md) needs an open story Canvas
P="$TMPD/proj"; mkdir -p "$P/src/zava.Plugins" "$P/docs/changes/credit-limit"; : > "$P/PROJECT.md"
canvas() { printf -- '---\nkind: %s\nstatus: %s\n---\n# Story\n' "$1" "$2" > "$P/docs/changes/credit-limit/README.md"; }
commit() { (cd "$TMPD" && git add -A && git -c user.name=t -c user.email=t@example.invalid commit -q -m c); }
commit
write 2 proj/src/zava.Plugins/AccountPlugin.cs 'class AccountPlugin {}'           # no Canvas
write 2 proj/tests/zava.Plugins.Tests/AccountPluginTests.cs 'class T {}'
check cp 2 "{\"toolName\":\"create\",\"toolArgs\":{\"path\":\"$P/src/zava.Plugins/A.cs\",\"file_text\":\"class A {}\"},\"cwd\":\"$TMPD\"}" "create plugin code, no Canvas (cp)"
write 0 proj/README.md 'notes'                                                    # not plugin code
write 0 proj/docs/changes/credit-limit/notes.cs 'x'                              # outside src/ and tests/
mkdir -p "$P/docs/features/old"; printf -- '---\nkind: canvas\nstatus: draft\n---\n' > "$P/docs/features/old/README.md"
write 2 proj/src/zava.Plugins/AccountPlugin.cs 'class AccountPlugin {}'           # a Canvas under the old docs/features
rm -rf "$P/docs/features"
canvas canvas draft                                                               # a Canvas being written (untracked)
write 0 proj/src/zava.Plugins/AccountPlugin.cs 'class AccountPlugin {}'
commit
write 0 proj/src/zava.Plugins/AccountPlugin.cs 'class AccountPlugin {}'           # committed, kind: canvas
check cp 0 "{\"toolName\":\"edit\",\"toolArgs\":{\"path\":\"$P/src/zava.Plugins/A.cs\",\"new_str\":\"x\"},\"cwd\":\"$TMPD\"}" "edit plugin code, Canvas open (cp)"
canvas canvas blocked; commit
write 2 proj/src/zava.Plugins/AccountPlugin.cs 'class AccountPlugin {}'           # a blocked story builds nothing
canvas report awaiting-apply; commit
write 2 proj/src/zava.Plugins/AccountPlugin.cs 'class AccountPlugin {}'           # finished story, Canvas untouched
printf 'Update no longer stamps.\n' >> "$P/docs/changes/credit-limit/README.md"
write 0 proj/src/zava.Plugins/AccountPlugin.cs 'class AccountPlugin {}'           # its Canvas updated first
(cd "$TMPD" && git checkout -q -- proj)
printf -- '# no front matter\nkind: canvas\n' > "$P/docs/changes/credit-limit/README.md"; commit
write 2 proj/src/zava.Plugins/AccountPlugin.cs 'class AccountPlugin {}'           # kind: outside a front matter
# reading a generated file is allowed, on every host's read tool
check cc 0 "{\"tool_name\":\"Read\",\"tool_input\":{\"file_path\":\"src/P/Models/Generated/Account.cs\"},\"cwd\":\"$TMPD\"}" "read generated (cc)"
check cc 0 "{\"tool_name\":\"Read\",\"tool_input\":{\"file_path\":\"Roles.cs\",\"offset\":1,\"limit\":40},\"cwd\":\"$TMPD\"}" "read Roles.cs (cc)"
check cp 0 "{\"toolName\":\"view\",\"toolArgs\":{\"path\":\"src/P/Models/Generated/Account.cs\",\"view_range\":[1,40]},\"cwd\":\"$TMPD\"}" "view generated (cp)"
check cp 0 "{\"tool_name\":\"read_file\",\"tool_input\":{\"filePath\":\"$TMPD/Roles.cs\",\"startLine\":1,\"endLine\":45},\"cwd\":\"$TMPD\"}" "read_file Roles.cs (VS Code)"
check cp 2 "{\"tool_name\":\"replace_string_in_file\",\"tool_input\":{\"filePath\":\"$TMPD/Roles.cs\",\"oldString\":\"a\",\"newString\":\"b\"},\"cwd\":\"$TMPD\"}" "replace in Roles.cs (VS Code)"
check cp 2 "{\"toolName\":\"str_replace_editor\",\"toolArgs\":{\"command\":\"\",\"path\":\"src/P/Models/Generated/A.cs\",\"new_str\":\"x\"},\"cwd\":\"$TMPD\"}" "unknown tool with new content"
check cc 2 "{\"tool_name\":\"Edit\",\"tool_input\":{\"file_path\":\"Roles.cs\",\"old_string\":\"a\",\"new_string\":\"b\"},\"cwd\":\"$TMPD\"}" "edit Roles.cs"

# --- approval opens the apply gate only
printf '%s' '{"tool_input":{"command":"git push origin main"}}' | VELA_APPLY_APPROVED=1 sh "$G" cc 2>/dev/null
rc=$?; total=$((total + 1)); [ $rc = 2 ] || { fail=$((fail + 1)); echo "FAIL approval must not open the git rules"; }

# --- the generated Copilot configs embed the same scripts: smoke-test them end to end
A="$(printf 'ap%s' ply)"   # keeps this file from tripping the guard it tests when it is edited
for cfg in hooks.json .github/hooks/vela.json .github/copilot/settings.json; do
  gen="$(node -p "require('./$cfg').hooks.preToolUse[0].bash")"
  printf '{"toolName":"bash","toolArgs":{"command":"vela %s -p x"}}' "$A" | env -u VELA_APPLY_APPROVED bash -c "$gen" >/dev/null 2>&1
  rc=$?; total=$((total + 1)); [ $rc = 2 ] || { fail=$((fail + 1)); echo "FAIL $cfg should deny the apply"; }
  printf '%s' '{"toolName":"bash","toolArgs":{"command":"vela plan -p x"}}' | env -u VELA_APPLY_APPROVED bash -c "$gen" 2>/dev/null
  rc=$?; total=$((total + 1)); [ $rc = 0 ] || { fail=$((fail + 1)); echo "FAIL $cfg should allow vela plan"; }
  out="$(bash -c "$(node -p "require('./$cfg').hooks.sessionStart[0].bash")" </dev/null)"
  total=$((total + 1)); case "$out" in "vela-agentic: vela CLI"*|"vela-agentic: the vela CLI"*) ;; *) fail=$((fail + 1)); echo "FAIL $cfg sessionStart: $out";; esac
done

# --- session hook
out="$(sh hooks/bin/session.sh 999.0.0)"; total=$((total + 1))
case "$out" in *"older than 999.0.0"*|*"not installed"*) ;; *) fail=$((fail + 1)); echo "FAIL session: older CLI not reported: $out";; esac
out="$(PATH=/usr/bin:/bin HOME="$TMPD" sh hooks/bin/session.sh 1.0.0)"; total=$((total + 1))
case "$out" in *"not installed"*) ;; *) fail=$((fail + 1)); echo "FAIL session: missing CLI not reported: $out";; esac

# --- turn-end report hook: plugin code changed -> the Build Report (or Hand-off) must exist before the turn ends
R=hooks/bin/report.sh
RD="$TMPD/rep"; mkdir -p "$RD/Z/src/Z.Plugins" "$RD/Z/docs/changes/s1"; : > "$RD/Z/PROJECT.md"
gitq() { git -C "$RD" -c user.name=t -c user.email=t@example.invalid "$@"; }
gitq init -q -b main; gitq add -A; gitq commit -q -m baseline; gitq checkout -q -b story
rep() { # expected(block|allow) cwd label [extra json]
  out="$(printf '{"cwd":"%s"%s}' "$2" "$4" | sh "$R" 2>/dev/null)"; total=$((total + 1))
  case "$1:$out" in block:*'"decision":"block"'*|allow:) ;; *) fail=$((fail + 1)); printf 'FAIL report want %s :: %s (%s)\n' "$1" "$3" "$out";; esac
}
canvasr() { printf -- '---\nkind: %s\nstatus: %s\n---\n' "$1" "$2" > "$RD/Z/docs/changes/s1/README.md"; }
rep allow "$RD/Z" "no plugin code changed"
echo 'class A {}' > "$RD/Z/src/Z.Plugins/A.cs"
rep block "$RD/Z" "code, no Canvas (uncommitted)"
rep block "$RD" "code, no Canvas, cwd one level up"
rep allow "$RD/Z" "already continued once" ',"stop_hook_active":true'
rep allow "$RD/Z" "a subagent's stop (Copilot)" ',"agentType":"vela:vela-reviewer","parentAgentId":"p1"'
gitq add -A; gitq commit -q -m code
rep block "$RD/Z" "code committed on the branch, no Canvas"
canvasr canvas draft
rep block "$RD/Z" "Canvas still open"
canvasr feature awaiting-apply
rep block "$RD/Z" "kind: feature is not a Build Report (renamed report)"
canvasr canvas blocked
rep allow "$RD/Z" "Hand-off (status: blocked)"
canvasr report awaiting-apply
rep allow "$RD/Z" "Build Report written"
gitq add -A; gitq commit -q -m report
rep allow "$RD/Z" "Build Report committed"
# at the apply gate the pull request leaves draft: a fake gh answers `gh pr view --json isDraft`
FB="$TMPD/fakegh"; mkdir -p "$FB"
printf '#!/bin/sh\n[ -n "$FAKE_GH_FAIL" ] && exit 1\necho "$FAKE_DRAFT"\n' > "$FB/gh"; chmod +x "$FB/gh"
repgh() { # expected draft fail label
  out="$(printf '{"cwd":"%s"}' "$RD/Z" | PATH="$FB:$PATH" FAKE_DRAFT="$2" FAKE_GH_FAIL="$3" sh "$R" 2>/dev/null)"; total=$((total + 1))
  case "$1:$out" in block:*'gh pr ready'*|allow:) ;; *) fail=$((fail + 1)); printf 'FAIL report want %s :: %s (%s)\n' "$1" "$4" "$out";; esac
}
repgh allow true "" "draft PR, but no git remote"
gitq remote add origin https://example.invalid/z.git
repgh block true "" "Build Report, PR still a draft"
repgh allow false "" "Build Report, PR ready"
repgh allow true 1 "gh fails (no PR, offline)"
out="$(printf '{"cwd":"%s","stop_hook_active":true}' "$RD/Z" | PATH="$FB:$PATH" FAKE_DRAFT=true sh "$R")"; total=$((total + 1))
[ -z "$out" ] || { fail=$((fail + 1)); echo "FAIL report: draft PR blocked twice: $out"; }
canvasr canvas blocked
repgh allow true "" "Hand-off: the PR stays a draft"
canvasr report awaiting-apply
out="$(printf '{"cwd":"%s"}' "$RD/Z" | PATH="$FB:$PATH" FAKE_DRAFT=true sh "$R")"
printf '%s' "$out" | node -e 'const o=JSON.parse(require("fs").readFileSync(0,"utf8")); if(o.decision!=="block"||!/gh pr ready/.test(o.reason)) process.exit(1)' \
  || { fail=$((fail + 1)); echo "FAIL report: draft reason not valid JSON: $out"; }
gitq remote remove origin
out="$(printf '{"cwd":"%s"}' "$RD/Z" | sh "$R")"; total=$((total + 1))
[ -z "$out" ] || { fail=$((fail + 1)); echo "FAIL report: output on allow: $out"; }
gitq checkout -q main
rep allow "$RD/Z" "on main, clean"
rep allow "$TMPD" "not a Vela project"
out="$(printf '{"cwd":"%s"}' "$RD/Z" | (cd "$RD/Z" && git checkout -q story && echo 'class B {}' > src/Z.Plugins/B.cs && sh "$OLDPWD/$R"))"
total=$((total + 1)); case "$out" in *'"decision":"block"'*) fail=$((fail + 1)); echo "FAIL report: a finished story's report hides nothing new? got block";; esac
# the reason is valid JSON for both hosts
rm -f "$RD/Z/src/Z.Plugins/B.cs"; canvasr canvas draft
out="$(printf '{"cwd":"%s"}' "$RD/Z" | sh "$R")"; total=$((total + 1))
printf '%s' "$out" | node -e 'const o=JSON.parse(require("fs").readFileSync(0,"utf8")); if(o.decision!=="block"||!o.reason) process.exit(1)' \
  || { fail=$((fail + 1)); echo "FAIL report: not valid JSON: $out"; }

echo "guard tests: $((total - fail))/$total passed"
[ "$fail" = 0 ]
