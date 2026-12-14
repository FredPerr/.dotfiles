---
name: work
description: Git workflow for a project tied to Teamwork tickets: worktrees, atomic commits, stacked PRs, PR creation with CI check, review feedback, Teamwork status and time log, worktree clean-up. Use when starting a task or fix, creating a branch or worktree, committing, splitting changes into PRs, opening or reviewing a PR, answering review comments, logging time, moving tickets to deploy, or cleaning worktrees.
---

## Layout

- A project folder `<project>/` holds one or more repos side by side. With several repos, work from `<project>/` so all of them are visible. Each repo keeps its own `worktrees/` folder, and a change spanning repos uses the same worktree name in each.
- All edits happen in `<repo>/worktrees/<name>`. Scratch files (drafts, timestamps) live in `<worktree>/.agents/work/`, which git ignores globally, so the user can open them and nothing gets committed. `/tmp` stays unused.
- `<repo>/worktrees/` holds three small config files:
  - `branches.txt`: the environment branches, one per line, production first (for example `main`, `staging`, `develop`). The line ending in `*` is the **root branch**: the one worktrees branch from and PRs target (often `develop`). When the file is missing, detect the default branch, ask the user to confirm, and offer to create it.
  - `reviewers.txt`: usernames to assign on PRs, one per line: Bitbucket usernames for a Bitbucket repo, GitHub usernames for a GitHub repo.
  - `aws.txt`: read by the `aws-access` skill.
- The repo root stays checked out on the root branch. Pull it before creating a worktree.

## Start work

1. **Find the Teamwork ticket.** Use the ticket the user names. With no ticket, search Teamwork for the most relevant task, propose it as the parent of a new subtask (or let the user choose an existing task), and create the subtask once the user confirms. Done when you hold a ticket ID.
2. **Create the worktree**, named `<ticket-id>-<change>-<NN>[x]`:
   - `<change>` is the kind (`feature`, `bug`, `chore`, ...) followed by a short kebab-case description.
   - `<NN>` numbers the PRs of one ticket from `00`. When a PR grows too big and you split it, the parts take letters: `00a`, `00b`, `00c`.
   - Example: `48213-feature-user-login-00`.

   ```sh
   git -C <repo> worktree add worktrees/<name> -b <name> origin/<root-branch>
   ```

   The branch name equals the worktree name. A hotfix branches from the production branch (first line of `branches.txt`) instead, and the user is told the fix must also reach the other environment branches.
3. **Bootstrap the worktree.** Run `mise install` and the project's install command (from the lockfile, README or mise tasks), and copy the untracked config files the project needs (such as `.env`) from the repo root. Done when the install exits 0.
4. **Stamp the start:** write the current time with its UTC offset (ISO 8601) to `<worktree>/.agents/work/started-at`.

## Commit

Write [Conventional Commits](https://www.conventionalcommits.org/) (`type(scope): subject`) and keep each commit atomic: one logical change that builds on its own.

## Stay current

Before opening a PR, and whenever the user asks, fetch and rebase the worktree on the root branch, resolve conflicts, and rerun the checks. Push a rebased branch with `git push --force-with-lease`. In a stack, rebase every layer (`gh stack rebase` on GitHub).

## Slice into PRs

Aim for a PR a reviewer finishes in one sitting: under 15-20 files or about 1000 lines. Go higher when the bulk is easy to review (mechanical renames, generated files, moved code) and the description says so. Otherwise split by concern into `a`, `b`, `c` parts.

Stack the parts whenever one depends on another: each PR targets the branch of the PR below it, and the bottom one targets the root branch.
- **GitHub:** build a Stack with `gh stack` (GitHub's stacked pull requests). Name the layer branches after the worktree names (`<ticket>-<change>-00a`, `00b`, ...). Pass the flags `gh stack` needs in a non-interactive shell (`submit --auto`, `view --json`) and read its `--help` when unsure.
- **Bitbucket:** set each PR's destination to the lower part's branch, and retarget it to the root branch once the lower PR merges.

## Open the PR

1. **Self-review** the diff with the `code-review` skill and the `semantic_reviewer` agent, and fix what they find.
2. **Stay current** with the root branch (section above).
3. **Run the project's checks** from the worktree, as far as the project defines them: tests, lint of every kind (biome, TypeScript, architecture, e2e), and build. Continue once all of them pass.
4. **Draft the PR for the user to edit.** Read the repo's template (GitHub: `.github/pull_request_template.md` or `.github/PULL_REQUEST_TEMPLATE/`; Bitbucket: `.bitbucket/pull_request_template.md` on the source branch, otherwise the repo's "Default description" setting), then write:
   - `<worktree>/.agents/work/pr-title.txt`: the ticket ID and a summary, ending with `(AI)`. Example: `48213 Add user login (AI)`.
   - `<worktree>/.agents/work/pr-body.md`: the template's sections filled with short bullets that say what the change does from the user's point of view. Prefer several short points over one long one, and leave out details that help no reviewer.

   Give the user both paths and wait for their go-ahead. Done when they confirm.
5. **Create the PR** from those two files, ready for review (not a draft), with the usernames in `reviewers.txt` assigned. On GitHub: `gh pr create --title "$(cat <title-file>)" --body-file <body-file>`. Then write the current time with its UTC offset to `<worktree>/.agents/work/ended-at`.
6. **Watch CI until green.** GitHub: `gh pr checks <pr> --watch --fail-fast`. Bitbucket: the pipelines of the PR's branch. On a failure, read the logs, fix it in the worktree as an atomic commit, push, and watch again. Report to the user when a failure needs a decision. Done when every check is green.
7. **Teamwork status:** move the ticket to "In review" once each of its PRs is open or merged (no sibling worktree of the ticket lacks a PR, in any repo of the project).
8. **Log time** (below).

## Log time

Each PR gets one Teamwork time log, placed in the user's day so it does not overlap other entries.

1. Compute the elapsed time from `started-at` to `ended-at` and propose it as the default duration. The user sets the final duration.
2. Fetch the user's time logs for that day (`twprojects-list_timelogs`, fields `timeLogged` and `minutes`).
3. Place the entry in a slot of the chosen duration that ends at `ended-at`, moving it earlier past any overlapping entry. Tell the user when you moved it.
4. Create it on the ticket with `twprojects-create_timelog` (`date`, `time` as the slot start, `hours`, `minutes`).

## Review someone else's PR

Create a worktree for the PR branch and review there, so the repo root and your own worktrees stay untouched:

```sh
git -C <repo> fetch origin <pr-branch>
git -C <repo> worktree add worktrees/<ticket-id>-review-<pr-number> origin/<pr-branch>
```

Name it `review-<pr-number>` when the PR has no ticket ID. Review with the `code-review` skill and the `semantic_reviewer` agent. Leave the worktree in place: removal belongs to the clean-up below.

## Answer review feedback on your PR

Change the code in the PR's worktree, as atomic commits, and push. The user writes the replies in the PR. When you can answer a comment, propose the reply text to the user.

## Move tickets to deploy

When the user asks to update the "In review" tickets to "Deploy", look up every PR of each ticket across the project's repos. Move the ticket when all its PRs are merged. A ticket with a PR still open stays in review.

## Clean up worktrees

Run this only when the user asks to clean worktrees. List every worktree of the repo (`git worktree list`) and match each branch against the PRs of the repo, open and closed:

- **Merged PR:** remove the worktree (`git worktree remove`) and delete the local branch (`git branch -D`; squash merges leave the branch looking unmerged to git). Done when neither shows up in `git worktree list` and `git branch`.
- **Open PR:** leave it.
- **Closed without merge, or no PR at all:** compare the branch with the root branch and report what it holds (commits not on the root branch, unpushed commits, uncommitted changes). Leave it.

A merged worktree that has uncommitted changes stays too: report it and let the user decide.
