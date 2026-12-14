## Run the project locally

To test a worktree, run its processes in one shared tmux session named after the project folder (`<project>`). Each `role` from `run.txt` owns one pane, and the panes stay put while worktrees change. The user watches the session in Ghostty (step 6).

For each role the worktree needs (across the project's repos):

1. **Session and pane.** Create the session when missing (`tmux new-session -d -s <project> -c <project-dir>`). Look for the role's pane (`tmux list-panes -s -t <project> -F '#{pane_id} #{@role} #{pane_current_command} #{pane_current_path}'`). A new session's first pane goes to the first role (label it, no split). For any other missing pane, create it with `tmux split-window -h -t <project> -c <worktree> -P -F '#{pane_id}'` (a vertical split: panes sit side by side), label it (`tmux set-option -p -t <pane> @role <role>`), and even out the layout (`tmux select-layout -t <project> even-horizontal`).
2. **Reuse or stop.** A pane whose process already runs from this worktree and is ready stays as it is. A pane running a process from another worktree (its `pane_current_command` is not the shell) gets `tmux send-keys -t <pane> C-c`. Wait until the shell is back. When the process does not exit after about 10 seconds, ask the user.
3. **Free the port.** A role keeps its usual port: the command pins it (for Vite, `--port <port> --strictPort`, so it fails instead of moving to the next one). When another process, outside the role's pane, already listens on that port (`lsof -nP -iTCP:<port> -sTCP:LISTEN`), say what it is and stop it (`kill <pid>`) before starting.
4. **Start** in the same pane: `tmux send-keys -t <pane> 'cd <worktree> && <command>' Enter`.
5. **Wait for the ready check** by polling `curl` for a `url` check, or `tmux capture-pane -p -t <pane> -S -80` for a `log` check. Done when it passes. On timeout, report the last pane lines to the user.

6. **Show the session in Ghostty** once the first pane exists: run `/Users/fredperr/.kiro/skills/work/scripts/show-session.sh <project>`. It does nothing when a tmux client is already attached to the session. Otherwise it opens a tab attached to the session in the front Ghostty window, a new window when none is open, and starts Ghostty first when it is not running. Done when `tmux list-clients -t <project>` lists a client. On a non-macOS machine or without Ghostty, tell the user to run `tmux attach -t <project>`.

Roles the change does not touch keep running. A frontend-only worktree, for example, reuses the running backend pane.
