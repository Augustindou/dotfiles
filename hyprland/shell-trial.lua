-- Trial of the dotfiles' own shell (quickshell/, the one the NixOS machines
-- run) in place of Omarchy's, on this Omarchy install. hyprland.lua loads this
-- only while ~/.config/dotfiles/hypr-trial exists: delete that file and log
-- out to get Omarchy's shell back.
--
-- Needs: ~/.config/quickshell linked to the dotfiles' quickshell/ (so `qs`
-- finds it), the packages hypridle, playerctl and hyprpolkitagent, and the
-- lock's PAM files /etc/pam.d/quickshell and quickshell-fingerprint (copies of
-- Omarchy's omarchy-lock-password and omarchy-lock-fingerprint).
--
-- Omarchy's shell also did idle, the lock and the polkit agent; hypridle,
-- our lock and hyprpolkitagent take those over here. Omarchy restarts its
-- shell after updates and font changes (omarchy-restart-shell): its bar then
-- shows up next to ours until the next login.

local M = {}

local home = os.getenv("HOME") or ""
local dotfiles = home .. "/.config/dotfiles"

-- Before Omarchy's defaults load: its autostart, minus its shell.
function M.before_defaults()
	local path = package.searchpath("default.hypr.autostart", package.path)
	package.preload["default.hypr.autostart"] = function()
		local on = hl.on
		hl.on = function(event, handler)
			if event ~= "hyprland.start" then
				return on(event, handler)
			end
			return on(event, function(...)
				local exec = hl.exec_cmd
				hl.exec_cmd = function(cmd, ...)
					if cmd ~= "omarchy-launch-shell" then
						return exec(cmd, ...)
					end
				end
				handler(...)
				hl.exec_cmd = exec
			end)
		end
		dofile(path)
		hl.on = on
	end
end

-- After the user's own config: our services and keys.
function M.after()
	hl.on("hyprland.start", function()
		hl.exec_cmd(o.launch("qs"))
		hl.exec_cmd(o.launch("hypridle -c " .. dotfiles .. "/hypr/hypridle.conf"))
		hl.exec_cmd("systemctl --user start hyprpolkitagent")
		-- Omarchy's lock-before-suspend asks Omarchy's shell to lock, waits 12s
		-- for it, then warns "left unlocked". hypridle locks ours instead.
		hl.exec_cmd("systemctl --user stop omarchy-sleep-lock.service")
	end)

	-- The screen recording's camera (bin/shell-screenrecord places it).
	hl.window_rule({ match = { class = "^shell-camera$" }, float = true, pin = true, no_initial_focus = true })

	-- No title bars on floating windows (Omarchy's hyprbars plugin): their
	-- buttons are for the mouse, the keys do the same.
	if hl.plugin and hl.plugin.hyprbars then
		hl.config({ plugin = { hyprbars = { enabled = false } } })
	end

	local function qs(call)
		return "qs ipc call shell " .. call
	end

	-- Launcher and its pickers
	o.rebind("SUPER + SPACE", "Launcher", qs("launcher"))
	o.rebind("ALT + SPACE", "Launcher", qs("launcher"))
	o.rebind("SUPER + ESCAPE", "System menu", qs("menu system"))
	o.rebind("XF86PowerOff", "System menu", qs("menu system"))
	o.rebind("ALT + SHIFT + code:14", "Capture menu", qs("menu capture"))
	o.rebind("ALT + PRINT", "Screen recording", qs("record"))
	-- omasnap itself, as on NixOS: its preview has an Edit button.
	o.rebind("PRINT", "Screenshot", "uwsm-app -- omasnap")
	o.rebind("ALT + SHIFT + code:13", "Screenshot", "uwsm-app -- omasnap")
	o.rebind("SUPER + SHIFT + O", "Clipboard history", qs("clipboard"))
	o.rebind("ALT + SHIFT + O", "Clipboard history", qs("clipboard"))
	o.rebind("SUPER + CTRL + V", "Clipboard history", qs("clipboard"))
	o.rebind("CTRL + ALT + SPACE", "Emojis", qs("emojis"))
	o.rebind("SUPER + CTRL + E", "Emojis", qs("emojis"))
	o.rebind("ALT + SHIFT + P", "Snippets", qs("menu snippets"))

	-- Panels
	o.rebind("SUPER + CTRL + A", "Audio", qs("audio"))
	o.rebind("SUPER + CTRL + B", "Bluetooth", qs("bluetooth"))
	o.rebind("SUPER + CTRL + D", "Displays", qs("displays"))
	o.rebind("SUPER + CTRL + N", "Wi-Fi", qs("wifi"))
	o.rebind("SUPER + CTRL + P", "Battery", qs("battery"))

	-- Notifications
	o.rebind("SUPER + comma", "Dismiss notification", qs("dismissNotification"))
	o.rebind("SUPER + SHIFT + comma", "Dismiss all notifications", qs("dismissAllNotifications"))
	o.rebind("SUPER + SHIFT + ALT + comma", "Notification history", qs("notificationHistory"))
	o.rebind("SUPER + CTRL + ALT + comma", "Do not disturb", qs("toggleDnd"))

	-- Lock: through logind, so hypridle's lock_cmd runs our lock.
	o.rebind("SUPER + CTRL + L", "Lock", "loginctl lock-session")

	-- Volume, brightness and media: Omarchy's went through its shell.
	local levels = dofile(dotfiles .. "/hypr/levels.lua")
	local media = { locked = true, repeating = true }
	o.rebind("XF86AudioRaiseVolume", "Volume up", levels.volume(1), media)
	o.rebind("XF86AudioLowerVolume", "Volume down", levels.volume(-1), media)
	o.rebind("XF86AudioMute", "Mute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", { locked = true })
	o.rebind("XF86MonBrightnessUp", "Brightness up", levels.brightness(1), media)
	o.rebind("XF86MonBrightnessDown", "Brightness down", levels.brightness(-1), media)
	for _, key in ipairs({ "XF86AudioPlay", "XF86AudioPause" }) do
		o.rebind(key, "Play/pause", "playerctl play-pause", { locked = true })
	end
	o.rebind("XF86AudioNext", "Next track", "playerctl next", { locked = true })
	o.rebind("XF86AudioPrev", "Previous track", "playerctl previous", { locked = true })
end

return M
