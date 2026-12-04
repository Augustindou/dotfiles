-- Every command the config runs, in one place.

local M = {}

-- Run an app as its own systemd unit under the uwsm session.
function M.launch(cmd)
	return "uwsm app -- " .. cmd
end

-- Stopgap TUIs open in a floating terminal (see windows.lua).
M.tui_class = "TUI.float"
local function tui(cmd)
	return "ghostty --class=" .. M.tui_class .. " -e " .. cmd
end

M.terminal = "ghostty"
M.terminal_class = "com.mitchellh.ghostty"
-- From the zen-browser flake (default package = beta). If it doesn't start,
-- check the name with `ls /etc/profiles/per-user/$USER/bin | grep zen`.
M.browser = "zen-beta"
M.files = "folio"
M.screenshot = "omasnap"
M.color_picker = "hyprpicker -a"
M.passwords = "1password --quick-access"
M.lock = "loginctl lock-session" -- hypridle runs the locker

-- Stopgaps until the Quickshell launcher and popups exist.
M.launcher = "walker"
M.clipboard = "walker -m clipboard"
M.emojis = "walker -m symbols"
M.wifi = tui("nmtui")
M.bluetooth = tui("bluetui")
M.audio = tui("wiremix")
M.displays = "nwg-displays"

return M
