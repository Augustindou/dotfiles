-- Volume and brightness keys: steps of 5 that land on multiples of 5
-- (43% goes up to 45%, down to 40%).

local M = {}

local STEP = 5

-- The next multiple of STEP from `percent` in `direction` (1 or -1), within [low, 100].
local function snap(percent, direction, low)
	local next
	if direction > 0 then
		next = (math.floor(percent / STEP) + 1) * STEP
	else
		next = (math.ceil(percent / STEP) - 1) * STEP
	end
	return math.max(low, math.min(100, next))
end

local function read_number(path)
	local file = io.open(path, "r")
	if not file then
		return nil
	end
	local value = tonumber(file:read("*l"))
	file:close()
	return value
end

-- Output volume as a percentage, from wpctl ("Volume: 0.43 [MUTED]").
local function volume()
	local pipe = io.popen("wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null")
	local line = pipe and pipe:read("*l") or ""
	if pipe then
		pipe:close()
	end
	local value = tonumber(line:match("Volume: ([%d.]+)"))
	return value and math.floor(value * 100 + 0.5)
end

-- First backlight as a percentage, read from sysfs (no process needed).
local function brightness()
	local pipe = io.popen("ls /sys/class/backlight 2>/dev/null")
	local device = pipe and pipe:read("*l")
	if pipe then
		pipe:close()
	end
	if not device then
		return nil
	end
	local base = "/sys/class/backlight/" .. device .. "/"
	local current, max = read_number(base .. "brightness"), read_number(base .. "max_brightness")
	return current and max and max > 0 and math.floor(current / max * 100 + 0.5)
end

function M.volume(direction)
	return function()
		local current = volume()
		if current then
			-- Changing the volume unmutes.
			hl.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume @DEFAULT_AUDIO_SINK@ " .. snap(current, direction, 0) .. "%")
		end
	end
end

-- Never below 5%: 0 turns some panels fully black.
function M.brightness(direction)
	return function()
		local current = brightness()
		if current then
			hl.exec_cmd("brightnessctl -q set " .. snap(current, direction, STEP) .. "%")
		end
	end
end

return M
