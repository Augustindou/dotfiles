-- Keybindings. https://wiki.hypr.land/Configuring/Basics/Binds/
-- keyd on the laptop makes ALT act like Mac's cmd, hence the ALT twins below.
local apps = require("hypr.apps")
local workspaces = require("hypr.workspaces")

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

-- Launcher, clipboard history, emojis
bind("SUPER + SPACE", app(apps.launcher))
bind("ALT + SPACE", app(apps.launcher))
bind("SUPER + SHIFT + O", app(apps.clipboard))
bind("ALT + SHIFT + O", app(apps.clipboard))
bind("CTRL + ALT + SPACE", app(apps.emojis))

-- Windows
bind("SUPER + Q", dsp.window.close())
bind("ALT + Q", dsp.window.close())
bind("SUPER + T", dsp.window.float({ action = "toggle" }))
bind("SUPER + J", dsp.layout("togglesplit"))
bind("SUPER + F", dsp.window.fullscreen({ mode = "fullscreen" }))
bind("SUPER + ALT + F", dsp.window.fullscreen({ mode = "maximized" }))

-- Pop out: float, pin and center the window; again to put it back.
bind("SUPER + O", function()
	local window = hl.get_active_window()
	if not window then
		return
	end
	local target = "address:" .. window.address
	if window.pinned then
		hl.dispatch(dsp.window.pin({ window = target }))
		if window.floating then
			hl.dispatch(dsp.window.float({ window = target, action = "toggle" }))
		end
	else
		if not window.floating then
			hl.dispatch(dsp.window.float({ window = target, action = "toggle" }))
		end
		hl.dispatch(dsp.window.resize({ window = target, x = 1300, y = 900 }))
		hl.dispatch(dsp.window.center({ window = target }))
		hl.dispatch(dsp.window.pin({ window = target }))
		hl.dispatch(dsp.window.alter_zorder({ window = target, mode = "top" }))
	end
end)

for key, dir in pairs({ LEFT = "l", RIGHT = "r", UP = "u", DOWN = "d" }) do
	bind("SUPER + " .. key, dsp.focus({ direction = dir }))
	bind("SUPER + SHIFT + " .. key, dsp.window.swap({ direction = dir }))
	bind("SUPER + ALT + " .. key, dsp.window.move({ into_group = dir }))
	bind("SUPER + SHIFT + ALT + " .. key, workspaces.move_to_monitor(dir))
	bind("SUPER + SHIFT + CTRL + " .. key, workspaces.move_window_to_monitor(dir))
end

-- Resize with the two keys right of 0 (")" and "-" on Belgian AZERTY).
for mods, step in pairs({ [""] = 100, ["ALT + "] = 25, ["CTRL + "] = 300 }) do
	bind("SUPER + " .. mods .. "code:20", dsp.window.resize({ x = -step, y = 0, relative = true }))
	bind("SUPER + " .. mods .. "code:21", dsp.window.resize({ x = step, y = 0, relative = true }))
	bind("SUPER + SHIFT + " .. mods .. "code:20", dsp.window.resize({ x = 0, y = -step, relative = true }))
	bind("SUPER + SHIFT + " .. mods .. "code:21", dsp.window.resize({ x = 0, y = step, relative = true }))
end

bind("SUPER + mouse:272", dsp.window.drag(), { mouse = true })
bind("SUPER + mouse:273", dsp.window.resize(), { mouse = true })

-- Cycle windows (raising the one landed on), and monitors.
bind("ALT + TAB", function()
	hl.dispatch(dsp.window.cycle_next())
	hl.dispatch(dsp.window.bring_to_top())
end)
bind("ALT + SHIFT + TAB", function()
	hl.dispatch(dsp.window.alter_zorder({ mode = "bottom" }))
	hl.dispatch(dsp.window.cycle_next({ next = false }))
end)
bind("CTRL + ALT + TAB", dsp.focus({ monitor = "+1" }))
bind("CTRL + ALT + SHIFT + TAB", dsp.focus({ monitor = "-1" }))

-- Groups
bind("SUPER + G", dsp.group.toggle())
bind("SUPER + ALT + G", dsp.window.move({ out_of_group = true }))
bind("SUPER + ALT + TAB", dsp.group.next())
bind("SUPER + ALT + SHIFT + TAB", dsp.group.prev())
bind("SUPER + CTRL + LEFT", dsp.group.prev())
bind("SUPER + CTRL + RIGHT", dsp.group.next())
bind("SUPER + ALT + mouse_down", dsp.group.next())
bind("SUPER + ALT + mouse_up", dsp.group.prev())
for index = 1, 5 do
	bind("SUPER + ALT + code:" .. (index + 9), dsp.group.active({ index = index }))
end

-- Workspaces 1-9 on the number row by keycode (AZERTY needs Shift for digits).
for ws = 1, 9 do
	local key = "code:" .. (ws + 9)
	bind("SUPER + " .. key, dsp.focus({ workspace = tostring(ws) }))
	bind("SUPER + SHIFT + " .. key, dsp.window.move({ workspace = tostring(ws) }))
	bind("SUPER + SHIFT + ALT + " .. key, dsp.window.move({ workspace = tostring(ws), follow = false }))
end
bind("SUPER + TAB", dsp.focus({ workspace = "previous" }))

-- Scratchpad
bind("SUPER + S", dsp.workspace.toggle_special("scratchpad"))
bind("SUPER + ALT + S", dsp.window.move({ workspace = "special:scratchpad", follow = false }))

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

-- Lock, notifications
bind("SUPER + CTRL + L", run(apps.lock))
bind("SUPER + comma", run("makoctl dismiss"))
bind("SUPER + SHIFT + comma", run("makoctl dismiss --all"))

-- Screenshots, color picker
bind("PRINT", app(apps.screenshot))
bind("ALT + SHIFT + code:13", app(apps.screenshot))
bind("SUPER + CTRL + ALT + C", app(apps.screenshot))
bind("SUPER + PRINT", run(apps.color_picker))

-- Settings (stopgaps until the Quickshell popups)
bind("SUPER + CTRL + N", app(apps.wifi))
bind("SUPER + CTRL + B", app(apps.bluetooth))
bind("SUPER + CTRL + A", app(apps.audio))
bind("SUPER + CTRL + D", app(apps.displays))
bind("XF86Display", app(apps.displays))

-- Volume (ALT for 1% steps), mic
bind("XF86AudioRaiseVolume", run("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), media)
bind("XF86AudioLowerVolume", run("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), media)
bind("ALT + XF86AudioRaiseVolume", run("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 1%+"), media)
bind("ALT + XF86AudioLowerVolume", run("wpctl set-volume @DEFAULT_AUDIO_SINK@ 1%-"), media)
bind("XF86AudioMute", run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
bind("XF86AudioMicMute", run("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })

-- Brightness (ALT for 1% steps, SHIFT for min/max)
bind("XF86MonBrightnessUp", run("brightnessctl -e4 -n2 set 5%+"), media)
bind("XF86MonBrightnessDown", run("brightnessctl -e4 -n2 set 5%-"), media)
bind("ALT + XF86MonBrightnessUp", run("brightnessctl -n2 set 1%+"), media)
bind("ALT + XF86MonBrightnessDown", run("brightnessctl -n2 set 1%-"), media)
bind("SHIFT + XF86MonBrightnessUp", run("brightnessctl set 100%"), { locked = true })
bind("SHIFT + XF86MonBrightnessDown", run("brightnessctl -n2 set 1%"), { locked = true })

-- Media
bind("XF86AudioPlay", run("playerctl play-pause"), { locked = true })
bind("XF86AudioPause", run("playerctl play-pause"), { locked = true })
bind("XF86AudioNext", run("playerctl next"), { locked = true })
bind("XF86AudioPrev", run("playerctl previous"), { locked = true })
bind("ALT + XF86AudioPlay", run("playerctl next"), { locked = true })
bind("ALT + SHIFT + XF86AudioPlay", run("playerctl previous"), { locked = true })
