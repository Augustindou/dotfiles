-- Keybindings. https://wiki.hypr.land/Configuring/Basics/Binds/
-- keyd on the laptop makes ALT act like Mac's cmd, hence the ALT twins below.
-- keyd also takes SUPER+arrows for text navigation, so nothing here uses them.
local apps = require("hypr.apps")
local workspaces = require("hypr.workspaces")
local levels = require("hypr.levels")

local bind = hl.bind
local dsp = hl.dsp

-- An app, started as its own unit under uwsm.
local function app(cmd)
	return dsp.exec_cmd(apps.launch(cmd))
end

-- A short-lived command.
local function run(cmd)
	return dsp.exec_cmd(cmd)
end

local media = { locked = true, repeating = true }

-- Apps
bind("SUPER + RETURN", app(apps.terminal))
bind("SUPER + SHIFT + RETURN", app(apps.browser))
bind("SUPER + SHIFT + B", app(apps.browser))
bind("SUPER + SHIFT + F", app(apps.files))
bind("CTRL + SHIFT + SPACE", app(apps.passwords))
bind("ALT + SHIFT + SPACE", app(apps.passwords))

-- Launcher, clipboard history, emojis, snippets
bind("SUPER + SPACE", run(apps.launcher))
bind("ALT + SPACE", run(apps.launcher))
bind("SUPER + SHIFT + O", run(apps.clipboard))
bind("ALT + SHIFT + O", run(apps.clipboard))
bind("CTRL + ALT + SPACE", run(apps.emojis))
bind("SUPER + ESCAPE", run(apps.system_menu))
bind("SUPER + SHIFT + P", run(apps.snippets))
bind("ALT + SHIFT + P", run(apps.snippets))

-- Windows
bind("SUPER + Q", dsp.window.close())
bind("ALT + Q", dsp.window.close())
bind("SUPER + T", dsp.window.float({ action = "toggle" }))
bind("SUPER + J", dsp.layout("togglesplit"))
bind("SUPER + F", dsp.window.fullscreen({ mode = "fullscreen" }))

-- Resize with the two keys right of 0 (")" and "-" on Belgian AZERTY).
bind("SUPER + code:20", dsp.window.resize({ x = -100, y = 0, relative = true }))
bind("SUPER + code:21", dsp.window.resize({ x = 100, y = 0, relative = true }))
bind("SUPER + SHIFT + code:20", dsp.window.resize({ x = 0, y = -100, relative = true }))
bind("SUPER + SHIFT + code:21", dsp.window.resize({ x = 0, y = 100, relative = true }))

bind("SUPER + mouse:272", dsp.window.drag(), { mouse = true })
bind("SUPER + mouse:273", dsp.window.resize(), { mouse = true })

-- Cycle windows, raising the one landed on.
bind("ALT + TAB", function()
	hl.dispatch(dsp.window.cycle_next())
	hl.dispatch(dsp.window.bring_to_top())
end)
bind("ALT + SHIFT + TAB", function()
	hl.dispatch(dsp.window.alter_zorder({ mode = "bottom" }))
	hl.dispatch(dsp.window.cycle_next({ next = false }))
end)

-- Workspaces 1-9 on the number row by keycode (AZERTY needs Shift for digits).
for ws = 1, 9 do
	local key = "code:" .. (ws + 9)
	bind("SUPER + " .. key, dsp.focus({ workspace = tostring(ws) }))
	bind("SUPER + SHIFT + " .. key, dsp.window.move({ workspace = tostring(ws) }))
end
bind("SUPER + TAB", dsp.focus({ workspace = "previous" }))

-- Move the whole workspace to another monitor (keyd passes these through).
for key, dir in pairs({ LEFT = "l", RIGHT = "r", UP = "u", DOWN = "d" }) do
	bind("SUPER + SHIFT + ALT + " .. key, workspaces.move_to_monitor(dir))
end

-- Universal copy/paste/cut. Terminals take CTRL+SHIFT. Key down and up are
-- sent separately: send_shortcut can leave the key stuck repeating.
local function send(mods, key)
	hl.dispatch(dsp.send_key_state({ mods = mods, key = key, state = "down" }))
	hl.timer(function()
		hl.dispatch(dsp.send_key_state({ mods = mods, key = key, state = "up" }))
	end, { timeout = 50, type = "oneshot" })
end

local function in_terminal()
	local window = hl.get_active_window()
	return window and (window.class == apps.terminal_class or window.class == apps.tui_class)
end

local function clipboard(key, terminal_too)
	return function()
		if terminal_too and in_terminal() then
			send("CTRL SHIFT", key)
		else
			send("CTRL", key)
		end
	end
end

bind("SUPER + C", clipboard("C", true))
bind("SUPER + V", clipboard("V", true))
bind("SUPER + X", clipboard("X", false))

-- Notifications
bind("SUPER + comma", run("qs ipc call shell dismissNotification"))
bind("SUPER + SHIFT + comma", run("qs ipc call shell dismissAllNotifications"))

-- Screenshot, screen recording, displays panel
bind("PRINT", app(apps.screenshot))
bind("ALT + PRINT", run(apps.record))
bind("ALT + SHIFT + code:13", app(apps.screenshot))
bind("XF86Display", run(apps.displays))

-- Volume and brightness, in steps of 5 that land on multiples of 5 (levels.lua).
bind("XF86AudioRaiseVolume", levels.volume(1), media)
bind("XF86AudioLowerVolume", levels.volume(-1), media)
bind("XF86AudioMute", run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
bind("XF86AudioMicMute", run("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
bind("XF86MonBrightnessUp", levels.brightness(1), media)
bind("XF86MonBrightnessDown", levels.brightness(-1), media)

-- Media
bind("XF86AudioPlay", run("playerctl play-pause"), { locked = true })
bind("XF86AudioPause", run("playerctl play-pause"), { locked = true })
bind("XF86AudioNext", run("playerctl next"), { locked = true })
bind("XF86AudioPrev", run("playerctl previous"), { locked = true })
