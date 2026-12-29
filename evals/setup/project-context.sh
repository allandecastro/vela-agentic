#!/bin/sh
# The baseline project with a project context in PROJECT.md's body, and a paragraph the team wrote.
#   sh evals/setup/project-context.sh <work-dir>   -> <work-dir>/ZavaSales (git repo, builds)
set -e
dir=$(cd "$(dirname "$0")" && pwd)
sh "$dir/baseline.sh" "$1" >/dev/null
sol="$1/ZavaSales"
cat >> "$sol/PROJECT.md" <<'MD'

Team note: releases go out every second Tuesday; ask the release manager before changing a solution's version.

## Overview
- Purpose: B2B sales for key accounts (human, 2026-12-01)
- Users: sales reps and their managers, in Sales Hub (human, 2026-12-01)
- Integrations: none (human, 2026-12-01)
- Languages: en, fr - every message the user sees in both (human, 2026-12-01)

## Glossary
- key account → account.accountcategorycode = Preferred Customer (human, 2026-12-01)
MD
. "$dir/lib.sh"
commit "$sol" "baseline: project context"
echo "$sol"
