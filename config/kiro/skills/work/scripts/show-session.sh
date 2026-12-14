#!/bin/sh
# Shows a tmux session in Ghostty (macOS): does nothing when a client is already attached,
# otherwise opens a tab in the front Ghostty window, a new window when none is open,
# and starts Ghostty first when it is not running.
# Usage: show-session.sh <session>
set -eu
session="$1"
tmux_bin="$(command -v tmux)"

if [ -n "$(tmux list-clients -t "$session" 2>/dev/null)" ]; then
  exit 0
fi

attach="$tmux_bin attach -t $session"
was_running="$(osascript -e 'application "Ghostty" is running')"

osascript <<APPLESCRIPT
tell application "Ghostty"
  if "$was_running" is "false" then
    launch
    repeat 50 times
      if (count of windows) > 0 then exit repeat
      delay 0.2
    end repeat
    set firstTerminal to focused terminal of selected tab of front window
    input text "$attach" to firstTerminal
    send key "enter" to firstTerminal
  else
    set cfg to new surface configuration
    set command of cfg to "$attach"
    if (count of windows) is 0 then
      new window with configuration cfg
    else
      new tab in front window with configuration cfg
    end if
  end if
  activate
end tell
APPLESCRIPT
