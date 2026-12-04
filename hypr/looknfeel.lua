-- Colors from the Ristretto palette (hex without '#').
local c = dofile(os.getenv("HOME") .. "/.config/theme/ristretto.lua")

local active = "rgb(" .. c.accent .. ")"
local inactive = "rgba(" .. c.muted .. "aa)"

hl.config({
	general = {
		gaps_in = 4,
		gaps_out = 4,
		border_size = 2,
		col = { active_border = active, inactive_border = inactive },
		resize_on_border = true,
		allow_tearing = false,
		layout = "dwindle",
	},

	decoration = {
		rounding = 8,
		shadow = { enabled = false },
		blur = { enabled = false },
	},

	group = {
		col = { border_active = active, border_inactive = inactive },
		groupbar = {
			font_size = 12,
			font_family = "monospace",
			height = 22,
			text_color = "rgb(" .. c.foreground .. ")",
			text_color_inactive = "rgb(" .. c.muted .. ")",
			col = {
				active = "rgb(" .. c.selection .. ")",
				inactive = "rgb(" .. c.background .. ")",
			},
		},
	},

	dwindle = { preserve_split = true, force_split = 2 },

	misc = {
		disable_hyprland_logo = true,
		disable_splash_rendering = true,
		background_color = "rgb(" .. c.darker_background .. ")",
		focus_on_activate = true,
		vrr = 0,
	},

	cursor = { hide_on_key_press = true },

	binds = { hide_special_on_workspace_change = true },

	animations = { enabled = true },
})

-- Animations (Omarchy's, trimmed). Speed is in tenths of a second.
hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1.0 } } })

hl.animation({ leaf = "global", enabled = true, speed = 8, bezier = "default" })
hl.animation({ leaf = "border", enabled = true, speed = 4.3, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows", enabled = true, speed = 3, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 3.3, bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.2, bezier = "linear", style = "popin 87%" })
hl.animation({ leaf = "fade", enabled = true, speed = 1.4, bezier = "almostLinear" })
hl.animation({ leaf = "layers", enabled = true, speed = 3, bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "workspaces", enabled = false })

-- No gaps, borders or rounding around a lone tiled or maximized window.
hl.workspace_rule({ workspace = "w[tv1]s[false]", gaps_out = 0, gaps_in = 0 })
hl.workspace_rule({ workspace = "f[1]s[false]", gaps_out = 0, gaps_in = 0 })
hl.window_rule({ match = { float = false, workspace = "w[tv1]s[false]" }, border_size = 0, rounding = 0 })
hl.window_rule({ match = { float = false, workspace = "f[1]s[false]" }, border_size = 0, rounding = 0 })
