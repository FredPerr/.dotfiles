## Screenshots of visual changes

`gh` cannot upload images to a PR, so the screenshots go to `<worktree>/.agents/work/screenshots/` for the user to paste into the PR description.

1. Run the worktree as in `references/run-locally.md` . Use the Playwright MCP `browser_run_code_unsafe` tool with a script that sets the viewport (1280x800), signs in with a seeded account (see the backend README), opens the changed screens, waits for the content to load (wait for a field or text of the finished state, not just the dialog), and calls `page.screenshot({ path: '<absolute folder>/<screen>.png' })`. Capture the states the PR changes: before-and-after when the change replaces something, and the error or empty state when the change adds one.
2. Look at each image (read the file) before handing it over, and retake the ones that show a loading state.
3. Tell the user the folder. Offer `open <folder>`, or `osascript -e 'set the clipboard to (read (POSIX file "<file>") as «class PNGf»)'` to put one image on the clipboard.
