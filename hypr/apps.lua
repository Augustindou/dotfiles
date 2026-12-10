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
M.passwords = "1password --quick-access"

-- The Quickshell launcher and pickers (quickshell/launcher/) and the displays
-- panel (quickshell/panels/), toggled on the focused screen.
local function shell(fn)
	return "qs ipc call shell " .. fn
end
M.launcher = shell("launcher")
M.system_menu = shell("menu system")
M.clipboard = shell("clipboard")
M.emojis = shell("emojis")
M.snippets = shell("menu snippets")
M.displays = shell("displays")
M.record = shell("record") -- stop recording, or the Record menu

return M
