-- Global workspaces 1-9: 1-7 on the external display, 8-9 on the laptop panel.
-- With a single display, all of them are on it.

local MAIN = { 1, 2, 3, 4, 5, 6, 7 }
local SIDE = { 8, 9 }

local M = {}

local function is_internal(monitor)
	return monitor.name:match("^eDP") or monitor.name:match("^LVDS") or monitor.name:match("^DSI")
end

-- The internal panel and the first external display, ignoring `gone` (a
-- monitor that is being removed but is still listed).
local function displays(gone)
	local internal, external
	for _, monitor in ipairs(hl.get_monitors()) do
		if not monitor.is_mirror and monitor.name ~= gone then
			if is_internal(monitor) then
				internal = internal or monitor
			elseif not external or monitor.id < external.id then
				external = monitor
			end
		end
	end
	return internal, external
end

local function contains(list, id)
	for _, value in ipairs(list) do
		if value == id then
			return true
		end
	end
	return false
end

local function apply_rules(gone)
	local internal, external = displays(gone)
	local main = external or internal
	local side = internal or external
	if not main then
		return
	end
	for _, id in ipairs(MAIN) do
		hl.workspace_rule({ workspace = tostring(id), monitor = main.name })
	end
	for _, id in ipairs(SIDE) do
		hl.workspace_rule({ workspace = tostring(id), monitor = side.name })
	end
end

-- Show one of `ids` on `monitor`: the lowest that already exists there,
-- otherwise the first one.
local function show_own(monitor, ids)
	local active = monitor.active_workspace
	if active and contains(ids, active.id) then
		return
	end

	for _, id in ipairs(ids) do
		local workspace = hl.get_workspace(id)
		if workspace and workspace.monitor and workspace.monitor.name == monitor.name then
			monitor:set_workspace({ workspace = workspace.name })
			return
		end
	end

	hl.dispatch(hl.dsp.focus({ monitor = monitor.name }))
	hl.dispatch(hl.dsp.focus({ workspace = tostring(ids[1]) }))
end

-- Move every workspace to its home monitor and give each monitor one of its
-- own to show. Runs at startup and on hotplug, not on reload, so workspaces
-- moved by hand stay put.
local function place()
	local internal, external = displays()
	if not internal or not external then
		return
	end

	local focused_window = hl.get_active_window()
	local focused_monitor = hl.get_active_monitor()

	local function home(ids, monitor)
		for _, id in ipairs(ids) do
			local workspace = hl.get_workspace(id)
			if workspace and workspace.monitor and workspace.monitor.name ~= monitor.name then
				hl.dispatch(hl.dsp.workspace.move({ workspace = tostring(id), monitor = monitor.name }))
			end
		end
	end

	home(MAIN, external)
	home(SIDE, internal)
	show_own(hl.get_monitor(external.name), MAIN)
	show_own(hl.get_monitor(internal.name), SIDE)

	if focused_window and hl.get_window("address:" .. focused_window.address) then
		hl.dispatch(hl.dsp.focus({ window = "address:" .. focused_window.address }))
	elseif focused_monitor and hl.get_monitor(focused_monitor.name) then
		hl.dispatch(hl.dsp.focus({ monitor = focused_monitor.name }))
	end
end

-- Bind actions for the monitor in `direction` ("l", "r", "u", "d").
function M.move_to_monitor(direction)
	return function()
		local target = hl.get_monitor(direction)
		if target then
			hl.dispatch(hl.dsp.workspace.move({ monitor = target.name }))
		end
	end
end

function M.move_window_to_monitor(direction)
	return function()
		local target = hl.get_monitor(direction)
		if target then
			hl.dispatch(hl.dsp.window.move({ monitor = target.name }))
		end
	end
end

apply_rules()

hl.on("hyprland.start", place)

hl.on("monitor.added", function()
	apply_rules()
	place()
end)

-- Moving things during a monitor's teardown can crash Hyprland, so wait a
-- tick. Hyprland rehomes the removed monitor's workspaces itself.
hl.on("monitor.removed", function(monitor)
	local name = monitor and monitor.name
	hl.timer(function()
		apply_rules(name)
	end, { type = "oneshot", timeout = 1 })
end)

return M
