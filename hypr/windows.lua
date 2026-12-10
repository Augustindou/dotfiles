-- Window rules. https://wiki.hypr.land/Configuring/Basics/Window-Rules/
local apps = require("hypr.apps")

-- Ignore apps asking to be maximized.
hl.window_rule({ match = { class = ".*" }, suppress_event = "maximize" })

-- Fix XWayland drag-and-drop ghosts stealing focus.
hl.window_rule({
	match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
	no_focus = true,
})

-- Small centered dialogs: stopgap TUIs, file pickers, polkit, Folio's chooser.
local function dialog(match)
	hl.window_rule({ match = match, float = true, center = true, size = { 875, 600 } })
end
dialog({ class = apps.tui_class })
dialog({ class = "(xdg-desktop-portal-gtk|folio-chooser|hyprpolkitagent|org.hyprland.polkitagent)" })
dialog({ title = "^(Open.*Files?|Open [Ff]older.*|Save.*Files?|Save.*As|Save|All Files|.*wants to (open|save).*|[Cc]hoose.*)$" })

-- Folio's preview and Omaview size themselves.
hl.window_rule({ match = { class = "folio-preview" }, float = true })
hl.window_rule({ match = { class = "omaview" }, float = true, center = true })

-- The screen recording's camera (bin/shell-screenrecord places it).
hl.window_rule({ match = { class = "^shell-camera$" }, float = true, pin = true, no_initial_focus = true })

-- 1Password: keep it out of screen shares; quick access floats in the middle.
hl.window_rule({ match = { class = "^(1[pP]assword|com\\.onepassword\\.OnePassword)$" }, no_screen_share = true })
hl.window_rule({
	match = { class = "^(1[pP]assword|com\\.onepassword\\.OnePassword)$", title = ".*Quick Access.*" },
	float = true,
	center = true,
	pin = true,
})

-- Picture-in-picture: small, pinned, top right.
hl.window_rule({
	match = { title = "(Picture.?in.?[Pp]icture)" },
	float = true,
	pin = true,
	size = { 600, 338 },
	keep_aspect_ratio = true,
	border_size = 0,
	move = { "(monitor_w-window_w-40)", "(monitor_h*0.04)" },
})

-- Hide the "is sharing your screen" bar browsers open.
hl.window_rule({ match = { title = ".*is sharing.*" }, workspace = "special silent" })
