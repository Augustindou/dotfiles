hl.config({
	input = {
		kb_layout = "be",
		repeat_rate = 40,
		repeat_delay = 250,
		numlock_by_default = true,
		follow_mouse = 1,
		sensitivity = 0.5,
		touchpad = {
			natural_scroll = true,
			clickfinger_behavior = true,
			scroll_factor = 0.3,
		},
	},
	misc = {
		key_press_enables_dpms = true,
		mouse_move_enables_dpms = true,
	},
})

-- Ghostty scrolls too fast on the touchpad otherwise.
hl.window_rule({ match = { class = "(com.mitchellh.ghostty|TUI.float)" }, scroll_touchpad = 0.2 })

-- Three-finger swipe between workspaces.
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
