#!/bin/sh
# The baseline project without its PROJECT.md (a project set up before vela init wrote it).
#   sh evals/setup/project-file-missing.sh <work-dir>   -> <work-dir>/ZavaSales (git repo, builds, no PROJECT.md)
set -e
dir=$(cd "$(dirname "$0")" && pwd)
sh "$dir/baseline.sh" "$1" >/dev/null
sol="$1/ZavaSales"
( cd "$sol" && git rm -q PROJECT.md && git -c user.name=eval -c user.email=eval@local commit -q -m "baseline: no PROJECT.md" )
echo "$sol"
