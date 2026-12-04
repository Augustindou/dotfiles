-- Framework 13: HiDPI panel.
hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = 2 })

-- XWayland apps draw themselves at 2x (xwayland.force_zero_scaling is on).
hl.env("GDK_SCALE", "2")
