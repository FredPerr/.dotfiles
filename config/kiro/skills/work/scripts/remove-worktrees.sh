#!/usr/bin/env bash
# Usage: remove-worktrees.sh <repo-dir> <branch>...
# Removes each worktree (forced) and deletes its local branch.
set -euo pipefail
repo="$1"; shift
for branch in "$@"; do
  git -C "$repo" worktree remove --force "worktrees/$branch"
  git -C "$repo" branch -D "$branch"
done
git -C "$repo" worktree prune
git -C "$repo" worktree list
