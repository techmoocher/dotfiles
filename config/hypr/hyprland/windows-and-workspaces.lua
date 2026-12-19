-- See https://wiki.hypr.land/configuring/core/rules/

-- Ignore maximize requests from apps
hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})

-- Floating, centered, fixed-size windows.
local floating = {
    -- { class = "sys-info",    size = "1100 700" },
    -- { class = "netmenu",     size = "700 500"  },
    -- { class = "sys-monitor", size = "1200 750" },
    { class = "waybar-battery",   size = "(monitor_w*0.5) (monitor_h*0.5)" },
    { class = "waybar-audio",     size = "(monitor_w*0.6) (monitor_h*0.6)" },
    { class = "waybar-network",   size = "(monitor_w*0.6) (monitor_h*0.8)" },
    { class = "waybar-bluetooth", size = "(monitor_w*0.6) (monitor_h*0.8)" },
}

for _, w in ipairs(floating) do
    hl.window_rule({
        name   = "float-" .. w.class,
        match  = { class = "^(" .. w.class .. ")$" },
        float  = true,
        center = true,
        size   = w.size,
    })
end

-- Fix dragging issues with XWayland
-- hl.window_rule({
--     name  = "fix-xwayland-drags",
--     match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
--     no_focus = true,
-- })

-- "Smart gaps" / "No gaps when only" -- uncomment all if you wish to use that.
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({ name = "no-gaps-wtv1", match = { float = false, workspace = "w[tv1]" }, border_size = 0, rounding = 0 })
-- hl.window_rule({ name = "no-gaps-f1",   match = { float = false, workspace = "f[1]" },   border_size = 0, rounding = 0 })
