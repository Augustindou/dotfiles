local apps = require("hypr.apps")

hl.on("hyprland.start", function()
	-- Session services.
	hl.exec_cmd(apps.launch("qs")) -- Quickshell: bar + wallpaper
	hl.exec_cmd(apps.launch("mako"))
	hl.exec_cmd(apps.launch("hypridle"))
	hl.exec_cmd(apps.launch("hyprsunset"))
	hl.exec_cmd(apps.launch("wl-paste --type text --watch cliphist store"))
	hl.exec_cmd(apps.launch("wl-paste --type image --watch cliphist store"))
	-- On NixOS the agent lives in libexec, not PATH; its package ships a user unit.
	hl.exec_cmd("systemctl --user start hyprpolkitagent")
	hl.exec_cmd(apps.launch("1password --silent"))

	-- My apps. Started directly, not through uwsm: Hyprland places a window by
	-- the process it spawned, and uwsm hands the launch to systemd.
	hl.exec_cmd(apps.browser, { workspace = "1 silent" })
	hl.exec_cmd(apps.terminal, { workspace = "2 silent" })
	hl.exec_cmd("spotify", { workspace = "9 silent" })
end)
