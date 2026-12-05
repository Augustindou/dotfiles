-- Every command the config runs, in one place.

local M = {}

-- Run an app as its own systemd unit under the uwsm session.
function M.launch(cmd)
	return "uwsm app -- " .. cmd
end

-- Terminals opened with this class float (see windows.lua).
M.tui_class = "TUI.float"

M.terminal = "ghostty"
M.terminal_class = "com.mitchellh.ghostty"
-- From the zen-browser flake (default package = beta). If it doesn't start,
-- check the name with `ls /etc/profiles/per-user/$USER/bin | grep zen`.
M.browser = "zen-beta"
M.files = "folio"
M.screenshot = "omasnap"
M.color_picker = "hyprpicker -a"
M.passwords = "1password --quick-access"
M.lock = "qs ipc call shell lock" -- the Quickshell lock (quickshell/lock/)

-- The Quickshell launcher and pickers (quickshell/launcher/) and panels
-- (quickshell/panels/), toggled on the focused screen.
local function shell(fn)
	return "qs ipc call shell " .. fn
end
M.launcher = shell("launcher")
M.clipboard = shell("clipboard")
M.emojis = shell("emojis")
M.wifi = shell("wifi")
M.bluetooth = shell("bluetooth")
M.audio = shell("audio")
M.displays = shell("displays")

return M
