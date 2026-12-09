-- Global workspaces, replacing Omarchy's per-monitor blocks
-- (default/hypr/monitor-workspaces.lua). hyprland.lua loads this module in its
-- place, so it provides the same o.workspaces API that Omarchy's bindings and
-- bar call.
--
-- Workspaces 1-7 live on the external display and 8-9 on the laptop panel.
-- With no external display, all of them are on the panel.

local MAIN = { 1, 2, 3, 4, 5, 6, 7 }
local SIDE = { 8, 9 }

local M = { slots = 9 }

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

-- Connector -> identity for the monitors plugged in now.
local current = {}

-- Each connected monitor's identity (make, model and serial), keyed by
-- connector, as Omarchy's monitor-workspaces.lua names it. monitor-settings.lua
-- keys the monitor panel's saved choices by it. Two monitors that report the
-- same are told apart with " #2", " #3"..., and keep that while plugged in.
function M.identities()
	local monitors = {}
	for _, monitor in ipairs(hl.get_monitors()) do
		if not monitor.is_mirror then
			monitors[#monitors + 1] = monitor
		end
	end

	local function described(monitor)
		local description = monitor.description or ""
		return description ~= "" and description or monitor.name
	end

	local identities, taken = {}, {}
	for _, monitor in ipairs(monitors) do
		local identity = current[monitor.name]
		if identity and not taken[identity] and identity:gsub(" #%d+$", "") == described(monitor) then
			identities[monitor.name] = identity
			taken[identity] = true
		end
	end

	table.sort(monitors, function(left, right)
		return left.name < right.name
	end)
	for _, monitor in ipairs(monitors) do
		if not identities[monitor.name] then
			local identity, count = described(monitor), 1
			while taken[identity] do
				count = count + 1
				identity = described(monitor) .. " #" .. count
			end
			identities[monitor.name] = identity
			taken[identity] = true
		end
	end

	current = identities
	return identities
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

	local target
	for _, id in ipairs(ids) do
		local workspace = hl.get_workspace(id)
		if workspace and workspace.monitor and workspace.monitor.name == monitor.name then
			target = workspace
			break
		end
	end

	if target then
		monitor:set_workspace({ workspace = target.name })
	else
		hl.dispatch(hl.dsp.focus({ monitor = monitor.name }))
		hl.dispatch(hl.dsp.focus({ workspace = tostring(ids[1]) }))
	end
end

-- Move every workspace to its default monitor and give each monitor one of its
-- own workspaces to show. This runs at startup and when a monitor is plugged in.
-- A config reload doesn't run it, so workspaces you moved by hand stay put.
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

-- Bind actions return functions for hl.dispatch, so the keybindings menu and the
-- bar can replay them as `hyprctl dispatch 'o.workspaces.focus(3)'`.
local function action(fn, expression)
	o.bind_expressions[fn] = expression
	return fn
end

local function literal(value)
	return value == nil and "nil" or string.format("%q", value)
end

-- The bar passes its monitor's name. Workspaces are global, so the name is
-- ignored.
function M.focus(slot, monitor_name)
	return action(function()
		hl.dispatch(hl.dsp.focus({ workspace = tostring(slot) }))
	end, "o.workspaces.focus(" .. slot .. (monitor_name and ", " .. literal(monitor_name) or "") .. ")")
end

function M.move_window(slot, follow)
	return action(function()
		hl.dispatch(hl.dsp.window.move({ workspace = tostring(slot), follow = follow ~= false }))
	end, "o.workspaces.move_window(" .. slot .. (follow == false and ", false" or "") .. ")")
end

function M.move_to_monitor(direction)
	return action(function()
		if hl.get_monitor(direction) then
			hl.dispatch(hl.dsp.workspace.move({ monitor = hl.get_monitor(direction).name }))
		end
	end, "o.workspaces.move_to_monitor(" .. literal(direction) .. ")")
end

function M.move_window_to_monitor(direction)
	return action(function()
		local target = hl.get_monitor(direction)
		if target then
			hl.dispatch(hl.dsp.window.move({ monitor = target.name }))
		end
	end, "o.workspaces.move_window_to_monitor(" .. literal(direction) .. ")")
end

apply_rules()

hl.on("hyprland.start", place)

hl.on("monitor.added", function()
	apply_rules()
	place()
end)

-- Omarchy defers this past the monitor's teardown, because moving things during
-- the teardown can crash Hyprland. Hyprland moves the removed monitor's
-- workspaces to a remaining monitor by itself; only the rules need updating.
hl.on("monitor.removed", function(monitor)
	local name = monitor and monitor.name
	hl.timer(function()
		apply_rules(name)
	end, { type = "oneshot", timeout = 1 })
end)

o.workspaces = M

return M
