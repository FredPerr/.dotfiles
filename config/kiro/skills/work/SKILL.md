---
name: work
description: Git workflow for a project tied to Teamwork tickets: worktrees, atomic commits, stacked PRs, PR creation with CI check, review feedback, Teamwork status and time log, worktree clean-up. Use when starting a task or fix, creating a branch or worktree, committing, splitting changes into PRs, opening or reviewing a PR, answering review comments, logging time, running or testing a worktree locally, moving tickets to deploy, or cleaning worktrees.
---

## Layout

- A project folder `<project>/` holds one or more repos side by side. With several repos, work from `<project>/` so all of them are visible. Each repo keeps its own `worktrees/` folder, and a change spanning repos uses the same worktree name in each.
- All edits happen in `<repo>/worktrees/<name>`. Scratch files (drafts, timestamps) live in `<worktree>/.agents/work/`, which each repo ignores through its own `.git/info/exclude` (see the layout rule below), so the user can open them and nothing gets committed. `/tmp` stays unused.
- `<repo>/worktrees/` holds three small config files:
  - `branches.txt`: the environment branches, one per line, production first (for example `main`, `staging`, `develop`). The line ending in `*` is the **root branch**: the one worktrees branch from and PRs target (often `develop`). When the file is missing, detect the default branch, ask the user to confirm, and offer to create it.
  - `reviewers.txt`: usernames to assign on PRs, one per line: Bitbucket usernames for a Bitbucket repo, GitHub usernames for a GitHub repo.
  - `aws.txt`: read by the `aws-access` skill.
  - `run.txt`: the long-running processes that test the repo locally (see `references/run-locally.md`), one per line as `role | ready check | command`. The ready check is `url <url>` (answers with success) or `log <text>` (appears in the pane's output). Example: `frontend | log Local: | <dev server command>`.
- Each repo excludes `worktrees/` and `.agents/` in its `.git/info/exclude`, not in a global git ignore, because Kiro denies reads on globally ignored paths. Before creating a worktree, append whichever of the two lines is missing: `echo worktrees/ >> "$(git -C <repo> rev-parse --path-format=absolute --git-common-dir)/info/exclude"`, likewise for `.agents/`.
- The repo root stays checked out on the root branch. Pull it before creating a worktree.
- **Shell habits.** The user approves each shell command, and does not want blanket approval of `for ... in ...; do` loops. Avoid loops and long `&&` chains in a command line. Run each repo or worktree in its own tool call (independent calls go in the same response), or use a script of this skill, which is one fixed command: `/Users/fredperr/.kiro/skills/work/scripts/ticket-status.sh <project-dir> <ticket-id>` prints, per worktree of the ticket, the changed files, commits ahead of and behind the root branch, and the PR with its CI result. Put a multi-step routine you repeat in a script under `scripts/` rather than a loop in a command.
- **GitHub MCP server runs in Docker.** Its entry in `mcp.json` publishes port 8085 (`-p 127.0.0.1:8085:8085`). A leftover container keeps that port, and every connect then fails with "Connection closed" (the cause is `Bind for 127.0.0.1:8085 failed: port is already allocated`). Run it with `--name github-mcp` in the `docker run` args, so Docker refuses a duplicate and `docker ps --filter name=github-mcp` finds the leftover. When the server fails to connect, run `docker ps --filter publish=8085` and stop the stale container (ask the user first) before resetting the server.
- **Bitbucket goes through the Atlassian MCP server.** No Bitbucket CLI or API credentials exist locally, and `curl` or a web fetch of a PR URL fails on auth. For every Bitbucket read or write (PR details, diff, comments, creation, reviewers, pipelines), get the `cloudId` from `getAccessibleAtlassianResources`, find the operation with `discover` (for example "get bitbucket pull request"), and run it with `executeRead` / `executeWrite`. Use the workspace and repo slugs from `git remote -v`.

## Communicating with the user

- **Ticket references.** Every time you mention a ticket in the chat, give its ID and title, the whole thing in one inline code span: `` `(48213) Add user login` ``. Never write a bare ID. Read the title from the Teamwork task when you do not have it.
- **Questions and status go in plain text lines** at the end of the message, so they stand out. Never use a fenced code block or a markdown block for them: they do not wrap long lines. Write each as a normal paragraph that starts with an emoji, and leave a blank line between them. Pick the emoji by meaning:
  - Question or decision needed (purple): `🟣 <question>`, followed on the next line by `⭐ <recommended answer>`.
  - Problem, failure or blocker (red): `🔴 <what failed and what is needed>`.
  - Everything passed or is validated (green): `🟢 <what passed>`.

  With several questions, put each in its own paragraph, numbered (`🟣 Q1 - <title>: ...`). Keep the rest of the message free of questions.

## Language

Write everything you put in Teamwork, git or a PR in English, also when the ticket or the chat is in French: task titles and descriptions, comments, commit messages, PR titles and bodies, and the review replies you propose.

## Establish a ticket

Run this when the user wants to establish, scope or split a ticket before any code. It ends with subtasks that are small enough to ship as their own PRs, each with its business rules and edge cases.

1. **Read the ticket and the code it touches.** Read the Teamwork task (description, estimate, subtasks) and the code it concerns. Done when you can name what exists today.
2. **Grill the user on the open questions** (ownership, permissions, data migration, API shape, scope, cutover), following the `grilling` skill: numbered questions with a recommended answer, worded so "yes" accepts it. Look up facts in the code yourself, and ask only decisions.
3. **Split first, without edge cases.** Propose a list of small subtasks, each shippable on its own, with the dependencies between them. Describe each rule at a high level only. Done when the user confirms the split.
4. **Create the subtasks** under the ticket (`twprojects-create_tasks` with `parent_task_id`, same tasklist and assignee as the parent, `notify` false). Each description uses these sections:

   ```md
   ### Context

   ### Specifications

   ### Acceptance criteria
   ```

   Context says why the task exists and what it depends on. Specifications lists the business rules. Acceptance criteria lists checks a reviewer can run. Where edge cases are not yet specified, write "Edge cases: to be specified before implementation" and "Edge cases: to be completed".
5. **Specify each subtask, one at a time, in grilling rounds.** Read the code the subtask touches first, so every question rests on facts. Ask the frontier of the design tree as numbered questions with a recommended answer. When a finding contradicts the ticket (for example a seeded role that must change), say so in the question. Once the tree is settled, update the subtask's Specifications and Acceptance criteria, and update the sibling subtasks the answers affect. Done when no "to be specified" or "to be completed" line is left in it.

Each subtask then follows "Start work" with its own worktree.

## Start work

1. **Find the Teamwork ticket.** Use the ticket the user names. With no ticket, search Teamwork for the most relevant task, propose it as the parent of a new subtask (or let the user choose an existing task), and create the subtask once the user confirms. Done when you hold a ticket ID.
2. **Create the worktree**, named `<ticket-id>-<change>-<NN>[x]`:
   - `<change>` is the kind (`feature`, `bug`, `chore`, ...) followed by a short kebab-case description.
   - `<NN>` numbers the PRs of one ticket from `00`. When a PR grows too big and you split it, the parts take letters: `00a`, `00b`, `00c`.
   - Example: `48213-feature-user-login-00`.

   ```sh
   git -C <repo> worktree add worktrees/<name> -b <name> origin/<root-branch>
   ```

   The branch name equals the worktree name. When the task depends on other tasks whose PRs are not merged yet, branch from the branch of the PR it depends on instead of the root branch (`git -C <repo> worktree add worktrees/<name> -b <name> <dependency-branch>`), and make the PR target that branch. With several unmerged dependencies, base on the lowest branch that contains them all, or ask the user when none does. A hotfix branches from the production branch (first line of `branches.txt`) instead, and the user is told the fix must also reach the other environment branches.
3. **Bootstrap the worktree.** Run `mise install` and the project's install command (from the lockfile, README or mise tasks), and copy the untracked config files the project needs (such as `.env`) from the repo root. Done when the install exits 0.
4. **Stamp the start:** write the current time with its UTC offset (ISO 8601) to `<worktree>/.agents/work/started-at`.
5. **Open the workspace** (see below).

### Kiro workspace

Every worktree opens in a Kiro workspace that holds all the worktrees of the change, so the user reviews and edits across repos in one window. The workspace file lives in the first worktree created for the change, at `<worktree>/.agents/work/<name>.code-workspace`, and lists each worktree of that name across the project's repos (absolute paths, the repo where the agent mainly works first):

```json
{ "folders": [{ "path": "<worktree of repo A>" }, { "path": "<worktree of repo B>" }] }
```

Open it with `kiro <workspace-file>`. When a later repo gets a worktree of the same name, add its folder to the file and open it again. A single-repo change gets a workspace with one folder.

## Coding standards
Read `references/coding-standards.md` before writing code in a worktree and when self-reviewing a diff: frontend patterns, object-oriented paradigm, smelly names with their replacements, domain modeling and the pattern vocabulary.
## Validate and commit

The user validates every changed file before it is committed. Leave your edits unstaged: they show in the "Changes" section of source control, and the user moves a file to "Staged" once validated. Stage nothing yourself.

When the user has staged files, commit exactly what is staged. Write [Conventional Commits](https://www.conventionalcommits.org/) (`type(scope): subject`) and keep each commit atomic: one logical change that builds on its own. When the staged files mix several changes, ask the user to split them.

## Stay current

Before opening a PR, and whenever the user asks, fetch and rebase the worktree on the root branch, resolve conflicts, and rerun the checks. Push a rebased branch with `git push --force-with-lease`. In a stack, rebase every layer (`gh stack rebase` on GitHub).

## Slice into PRs

Aim for a PR a reviewer finishes in one sitting: under 15-20 files or about 1000 lines. Go higher when the bulk is easy to review (mechanical renames, generated files, moved code) and the description says so. Otherwise split by concern into `a`, `b`, `c` parts.

Stack the parts whenever one depends on another: each PR targets the branch of the PR below it, and the bottom one targets the root branch.
- **GitHub:** keep one single stack per repo: new work goes on top of the open PRs, so a task depending on several open PRs is based on the top branch of the stack. `gh stack` is a gh extension (`gh extension install github/gh-stack`). A PR that belongs to a stack cannot change its base: `gh stack unstack <stack-number>` first (the number is `.stack.number` in `gh api repos/<owner>/<repo>/pulls/<pr>`), change the base, rebase the branches above with `git rebase --onto`, push with `--force-with-lease`, then relink everything bottom to top with `gh stack link <pr> <pr> ...`. Build a Stack with `gh stack` (GitHub's stacked pull requests). Name the layer branches after the worktree names (`<ticket>-<change>-00a`, `00b`, ...). Pass the flags `gh stack` needs in a non-interactive shell (`submit --auto`, `view --json`) and read its `--help` when unsure.
- **Bitbucket:** set each PR's destination to the lower part's branch, and retarget it to the root branch once the lower PR merges.

## Open the PR

1. **Confirm every change is validated and committed:** the worktree has no unstaged or staged changes left. Ask the user to validate the remaining files first. Then **self-review** the diff against `references/coding-standards.md`, with the `code-review` skill and the `semantic_reviewer` agent, and bring what they find to the user as new unstaged changes to validate.
2. **Stay current** with the root branch (section above).
3. **Run the project's checks** from the worktree, as far as the project defines them: tests, lint of every kind (biome, TypeScript, architecture, e2e), and build. Continue once all of them pass.
4. **Draft the PR for the user to edit.** Read the repo's template (GitHub: `.github/pull_request_template.md` or `.github/PULL_REQUEST_TEMPLATE/`; Bitbucket: `.bitbucket/pull_request_template.md` on the source branch, otherwise the repo's "Default description" setting), then write:
   - `<worktree>/.agents/work/pr-title.txt`: the ticket ID and a summary, ending with `(AI)`. Example: `48213 Add user login (AI)`.
   - `<worktree>/.agents/work/pr-body.md`: the template's sections filled as briefly as possible: the Changes section is one short, plain-language phrase (two at most) saying what the change does from the user's point of view, with no technical content (no class, file, key, or API names, no implementation details, no list of side effects). Technical detail belongs in the diff and the commit messages, not the PR body. Add a line with the Teamwork task link (the task's `meta.webLink`, so reviewers can open the ticket) and a line for each related PR (the sibling PRs of the ticket across the project's repos, and the PR it depends on or blocks), with their URLs. Open the PRs in dependency order, or edit the earlier bodies once the later URLs exist (`gh pr edit <pr> --body-file <file>`). Fill the parts of the template you can answer from the change, and leave the parts that need the user (manual test results, screenshots, rollout notes, unchecked boxes) as the template's own placeholders: the user receives a partially written PR and completes it.

   For a change the user can see (frontend), capture screenshots as well (`references/screenshots.md`). Give the user both paths, and the screenshots folder when there is one, and wait for their go-ahead. Done when they confirm.
5. **Create the PR** from those two files, ready for review (not a draft), with the usernames in `reviewers.txt` assigned. On GitHub: `gh pr create --title "$(cat <title-file>)" --body-file <body-file>`. Then write the current time with its UTC offset to `<worktree>/.agents/work/ended-at`. Finish by giving the user the PR link in the chat (`gh pr view --json url`), also while CI is still running.
6. **Watch CI until green.** GitHub: `gh pr checks <pr> --watch --fail-fast`. Bitbucket: the pipelines of the PR's branch. On a failure, read the logs, make the fix in the worktree, leave it unstaged for the user to validate, then commit, push, and watch again. Report to the user when a failure needs a decision. Done when every check is green.
7. **Teamwork status:** move the ticket to "In review" once each of its PRs is open or merged (no sibling worktree of the ticket lacks a PR, in any repo of the project).
8. **Log time** (below).

## Screenshots of visual changes

Read `references/screenshots.md` for a change the user can see (frontend): capturing screenshots with the Playwright MCP into a folder for the PR.

## Slack review request

Read `references/slack-review.md` when the user asks for a Slack message asking the team to review the ticket's PRs.

## Log time

Each PR gets one Teamwork time log, placed in the user's day so it does not overlap other entries.

1. Compute the elapsed time from `started-at` to `ended-at`, round it up to the next 30 minutes (57 min becomes 60 min, 61 min becomes 90 min), and propose that as the default duration. Always log in 30-minute steps, rounded up. The user sets the final duration.
2. Fetch the user's time logs for that day (`twprojects-list_timelogs`, fields `timeLogged` and `minutes`).
3. Place the entry in a slot of the chosen duration that ends at `ended-at`, moving it earlier past any overlapping entry. Tell the user when you moved it.
4. Create it on the ticket with `twprojects-create_timelog` (`date`, `time` as the slot start, `hours`, `minutes`).
5. **Warn about the estimate, before and after logging.** Read the ticket's `estimateMinutes` (`twprojects-get_task`) and the time already logged on it (`twprojects-list_timelogs` with `task_id`, summing `minutes`). Tell the user when the entry would bring the total to 80% of the estimate or more, or past it, with the numbers (logged so far, this entry, estimate, remaining or over by), so they can advise their manager. A ticket with `estimateMinutes` 0 has no estimate: say so once, and check its parent task too. Do this for every log request, also when the user sets the duration.

## Run the project locally

Read `references/run-locally.md` to test a worktree locally: tmux panes from `run.txt`, port handling, and showing the session in Ghostty.

## Review feedback

Read `references/review-feedback.md` to review someone else's PR in its own worktree, or to answer review comments on your PR.

## Deploy and clean-up

Read `references/deploy-and-cleanup.md` when the user asks to move "In review" tickets to "Deploy", or to clean up worktrees.
