-- Every monitor at its preferred mode, scale 1. A host file
-- (hosts/<hostname>.lua) can override per output.

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

local function hostname()
	local file = io.open("/etc/hostname", "r")
	local name = file and file:read("*l")
	if file then
		file:close()
	end
	return name and name:match("^%s*(.-)%s*$") or ""
end

local host_file = os.getenv("HOME") .. "/.config/hypr/hosts/" .. hostname() .. ".lua"
local exists = io.open(host_file, "r")
if exists then
	exists:close()
	dofile(host_file)
end
