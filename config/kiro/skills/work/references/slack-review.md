## Slack review request

When the user asks for it, write a Slack message (markdown to paste) that asks the team to review the ticket's PRs. The user edits and re-posts it as the PRs move, so build it again from the live state each time they ask.

1. **Collect the PRs** of the ticket in every repo of the project (`gh pr list --search "<ticket-id>" --state all --json number,title,url,state,reviewDecision,statusCheckRollup,latestReviews,mergedAt,baseRefName` per repo, or the PR URLs the user gives).
2. **Required approvals** for each repo: the `required_approving_review_count` of the ruleset that targets the PR's base branch (`gh api repos/<owner>/<repo>/rulesets`, then `rulesets/<id>`). When it cannot be read, ask the user.
3. **Order** the PRs in the order a reviewer should read them: a PR before the PRs that depend on it, the backend before the frontend that calls it, small independent fixes last. Number the lines `1.`, `2.`, ...
4. **One line per PR**, numbered in review order: `<n>. [BE|FE] [<review mark> ][#<number>](<PR url>) :bookmark: [<title>](<task url>)`
   - `[BE]` backend, `[FE]` frontend (use the repo's role; add other tags the same way).
   - The PR number is the only text linking to the PR, and comes first. The title is the PR title without the ticket id and the `(AI)`. It links to the Teamwork task (the task's `meta.webLink`), with `:bookmark:` before it to set it apart from the PR link.
   - **Review mark**, from the approvals counted in `latestReviews` with state `APPROVED`:
     - no approval: nothing, no emoji;
     - some approvals, fewer than required: the count as a keycap emoji (`:one:`, `:two:`, ...);
     - the required count reached: `:white_check_mark:`.
   - **Merged**: no review mark, and the visible texts of the line (the `[BE|FE]` tag, the `#<number>` and the title) are struck through. Slack ignores `~text~` and `~~text~~` in pasted text, so strike with combining characters: `/Users/fredperr/.kiro/skills/work/scripts/strike.sh "<text>"` for each text, keeping the URLs and the `:bookmark:` untouched: `3. [̶F̶E̶]̶ [#̶4̶2̶3̶](<PR url>) :bookmark: [F̶i̶x̶ ...](<task url>)`. Closed without merge: the same, followed by `[CLOSED]`.
   - A problem is flagged after the review mark: CI failing `:x: CI`, changes requested `:warning: changes requested`. Nothing else gets an emoji.
5. **Output only those lines**: no header, footer or explanation inside the message. Put them in one code block the user can copy, and say outside it which statuses it reflects and when.
