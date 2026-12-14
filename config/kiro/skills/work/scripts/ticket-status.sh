#!/bin/sh
# One line per worktree of a ticket, across the repos of a project:
# worktree, unstaged/staged file count, commits ahead of and behind the root branch, PR number, PR state, CI result.
# Usage: ticket-status.sh <project-dir> <ticket-id>
set -eu
project="$1"
ticket="$2"
for worktree in "$project"/*/worktrees/"$ticket"-*; do
  [ -d "$worktree" ] || continue
  repo="$(basename "$(dirname "$(dirname "$worktree")")")"
  root="$(sed -n 's/\*$//p' "$(dirname "$worktree")/branches.txt" 2>/dev/null | head -1)"
  root="${root:-develop}"
  changed="$(git -C "$worktree" status --short | wc -l | tr -d ' ')"
  ahead="$(git -C "$worktree" rev-list --count "origin/$root..HEAD" 2>/dev/null || echo '?')"
  behind="$(git -C "$worktree" rev-list --count "HEAD..origin/$root" 2>/dev/null || echo '?')"
  pr="$(cd "$worktree" && gh pr view --json number,state,statusCheckRollup --jq '"#\(.number) \(.state) CI:\(if (.statusCheckRollup|length)==0 then "none" elif ([.statusCheckRollup[]|select(.conclusion=="FAILURE")]|length)>0 then "failing" elif ([.statusCheckRollup[]|select(.status!="COMPLETED")]|length)>0 then "running" else "green" end)"' 2>/dev/null || echo 'no PR')"
  printf '%s/%s changed=%s ahead=%s behind=%s %s\n' "$repo" "$(basename "$worktree")" "$changed" "$ahead" "$behind" "$pr"
done
