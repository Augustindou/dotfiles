-- Standalone Hyprland config (no Omarchy). https://wiki.hypr.land/Configuring/
-- ~/.config/hypr links here, so modules load as require("hypr.<file>").

local home = os.getenv("HOME")
package.path = home .. "/.config/?.lua;" .. package.path

-- Reload our modules on every config reload.
for name in pairs(package.loaded) do
	if name:match("^hypr%.") then
		package.loaded[name] = nil
	end
end

require("hypr.envs")
require("hypr.monitors")
require("hypr.input")
require("hypr.looknfeel")
require("hypr.windows")
require("hypr.workspaces")
require("hypr.scratchpad")
require("hypr.bindings")
require("hypr.autostart")
