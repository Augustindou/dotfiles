-- SUPER+S scratchpad: a dimmed, centered terminal at 3/5 of the screen.
local apps = require("hypr.apps")

local SCRATCHPAD = "special:scratchpad"

hl.config({ decoration = { dim_special = 0.6 } })

hl.window_rule({
	match = { workspace = SCRATCHPAD },
	float = true,
	center = true,
	size = { "(monitor_w * 3 / 5)", "(monitor_h * 3 / 5)" },
})

hl.workspace_rule({
	workspace = SCRATCHPAD,
	gaps_in = 4,
	gaps_out = { top = 4, right = 4, bottom = 4, left = 4 },
	no_border = false,
})

-- Seed it with a terminal the first time it opens empty. Not through uwsm:
-- the workspace rule follows the spawned process (see autostart.lua).
hl.on("workspace.created", function(workspace)
	if workspace and workspace.name == SCRATCHPAD and workspace.is_empty then
		hl.exec_cmd(apps.terminal, { workspace = SCRATCHPAD .. " silent" })
	end
end)

-- Refit to the monitor it opens on (window sizes are logical pixels).
hl.on("workspace.special_active", function(workspace, monitor)
	if not (workspace and monitor) or workspace.name ~= SCRATCHPAD then
		return
	end
	local width = math.floor(monitor.width / monitor.scale * 3 / 5)
	local height = math.floor(monitor.height / monitor.scale * 3 / 5)
	for _, window in ipairs(hl.get_workspace_windows(SCRATCHPAD)) do
		hl.dispatch(hl.dsp.window.resize({ window = window, x = width, y = height }))
		hl.dispatch(hl.dsp.window.center({ window = window }))
	end
end)

-- "slide top" drops it down into view; "slide bottom" sends it back up.
hl.animation({ leaf = "specialWorkspaceIn", enabled = true, speed = 3, bezier = "easeOutQuint", style = "slide top" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 2, bezier = "easeInOutCubic", style = "slide bottom" })
