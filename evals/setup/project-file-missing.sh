#!/bin/sh
# The baseline project without its PROJECT.md (a project set up before vela init wrote it).
#   sh evals/setup/project-file-missing.sh <work-dir>   -> <work-dir>/ZavaSales (git repo, builds, no PROJECT.md)
set -e
dir=$(cd "$(dirname "$0")" && pwd)
sh "$dir/baseline.sh" "$1" >/dev/null
sol="$1/ZavaSales"
# No way back to the file: no git history, no hash of it in the scaffold manifest.
( cd "$sol" && rm -f PROJECT.md && rm -rf .git \
  && python3 -c "import json,sys; p='.vela/scaffold-manifest.json'; d=json.load(open(p)); [v.pop('PROJECT.md', None) for v in d.values() if isinstance(v, dict)]; d.pop('PROJECT.md', None); json.dump(d, open(p, 'w'), indent=2)" \
  && git init -q && git add -A && git -c user.name=eval -c user.email=eval@local commit -q -m "baseline: no PROJECT.md" )
echo "$sol"
