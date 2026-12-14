## Move tickets to deploy

When the user asks to update the "In review" tickets to "Deploy", look up every PR of each ticket across the project's repos. Move the ticket when all its PRs are merged. A ticket with a PR still open stays in review.

## Clean up worktrees

Run this only when the user asks to clean worktrees. List every worktree of the repo (`git worktree list`) and match each branch against the PRs of the repo, open and closed:

- **Merged PR:** stop the process in any pane running from that worktree (`C-c`, as in `references/run-locally.md`), then remove the worktree (`git worktree remove`) and delete the local branch (`git branch -D`; squash merges leave the branch looking unmerged to git). Done when neither shows up in `git worktree list` and `git branch`.
- **Open PR:** leave it.
- **Closed without merge, or no PR at all:** compare the branch with the root branch and report what it holds (commits not on the root branch, unpushed commits, uncommitted changes). Leave it.

A merged worktree that has uncommitted changes stays too: report it and let the user decide.
