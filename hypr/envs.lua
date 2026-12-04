-- Session environment. uwsm already sets XDG_SESSION_TYPE / XDG_CURRENT_DESKTOP.

hl.env("XCURSOR_THEME", "BreezeX-RosePine-Linux")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "rose-pine-hyprcursor")
hl.env("HYPRCURSOR_SIZE", "24")

-- Prefer Wayland everywhere, fall back to X11.
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "wayland")
hl.env("NIXOS_OZONE_WL", "1")

hl.config({
	-- XWayland apps draw at their own scale (GDK_SCALE, see hosts/) instead of
	-- being upscaled blurry.
	xwayland = { force_zero_scaling = true },
	ecosystem = { no_update_news = true, no_donation_nag = true },
})
