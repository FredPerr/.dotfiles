## Review someone else's PR

Read the PR through the Atlassian MCP (`getBitbucketRepoPullRequest` on Bitbucket) to get its source branch, destination branch and description. The ticket ID is the number in the source branch name (`feat/33971928-...`). Create a worktree for the PR branch and review there, so the repo root and your own worktrees stay untouched:

```sh
git -C <repo> fetch origin <pr-branch>
git -C <repo> worktree add worktrees/<ticket-id>-review-<pr-number> origin/<pr-branch>
```

Name it `review-<pr-number>` when the PR has no ticket ID. Open it in a Kiro workspace as in "Kiro workspace". Review with the `code-review` skill and the `semantic_reviewer` agent. Leave the worktree in place: removal belongs to the clean-up below.

## Answer review feedback on your PR

Change the code in the PR's worktree and leave the edits unstaged for the user to validate. Once staged, commit them (atomic commits) and push. The user writes the replies in the PR. When you can answer a comment, propose the reply text to the user.
