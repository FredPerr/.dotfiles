#!/usr/bin/env bash
# Usage: worktree-pr-states.sh <repo-dir>
# Prints, per worktree: branch | PR state | number of uncommitted files
set -euo pipefail
repo="$1"
git -C "$repo" worktree list --porcelain | awk '/^worktree /{path=$2} /^branch /{sub("refs/heads/","",$2); print path" "$2}' | while read -r path branch; do
  [ "$path" = "$(cd "$repo" && pwd)" ] && continue
  state=$(cd "$repo" && gh pr list --state all --head "$branch" --json number,state --jq 'map("#\(.number) \(.state)") | join(",")')
  dirty=$(git -C "$path" status --porcelain | wc -l | tr -d ' ')
  echo "$branch | ${state:-NO_PR} | dirty=$dirty"
done
