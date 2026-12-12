-- ──────────────────────────────────────────────────────────
--  Pastel — palette shared across Hyprland / Waybar / Rofi
--  rose #f7b8d3 · peach #ffd6ba · mint #a8e6cf
--  sky #a8d8ea · lavender #c9b8f0 · butter #fdebb0
-- ──────────────────────────────────────────────────────────
hl.config({
    general = {
        gaps_in = 6,
        gaps_out = 18,
        border_size = 2,
        ["col.active_border"] = 0xffc9b8f0,   -- lavender
        ["col.inactive_border"] = 0x59a9a4c4, -- muted lilac-grey
        resize_on_border = true,
        layout = "dwindle",
    },

    decoration = {
        rounding = 12,
        active_opacity = 1.0,
        inactive_opacity = 0.93,
        shadow = {
            enabled = true,
            range = 12,
            render_power = 3,
            color = 0x4a2e2b3f, -- soft lavender-tinted shadow
        },
        blur = {
            enabled = true,
            size = 10,
            passes = 3,
            vibrancy = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },
})

-- Smooth, slightly bouncy curves fitting a soft aesthetic
hl.curve("pastel", { type = "bezier", points = { { 0.25, 0.1 }, { 0.3, 1 } } })
hl.curve("pastel_out", { type = "bezier", points = { { 0.4, 0 }, { 0.6, 1 } } })

-- Waybar (layer shell) : le repli/réaffichage (SIGUSR1/SIGUSR2 natifs waybar)
-- glisse la barre vers le bas / la fait remonter, au lieu de couper net.
hl.animation({ leaf = "layers",         enabled = true, speed = 3, bezier = "pastel",     style = "slide" })
hl.animation({ leaf = "layersIn",       enabled = true, speed = 2, bezier = "pastel_out", style = "slide" })
hl.animation({ leaf = "layersOut",      enabled = true, speed = 2, bezier = "pastel",     style = "slide" })
hl.animation({ leaf = "fadeLayersIn",   enabled = true, speed = 2, bezier = "pastel_out" })
hl.animation({ leaf = "fadeLayersOut",  enabled = true, speed = 2, bezier = "pastel" })

-- Workspaces en slide. La direction est forcée à chaque appui par les binds
-- CTRL+ALT+flèches (keybinds.lua) via le 2e argument du style ("slide left" /
-- "slide right") : sinon, avec le wrap 1->9, Hyprland déduit la direction du
-- delta des IDs (+8) et le slide partait dans le mauvais sens.
hl.animation({ leaf = "workspaces",    enabled = true, speed = 2,   bezier = "pastel",     style = "slide" })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 1.8, bezier = "pastel_out", style = "slide" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 2,   bezier = "pastel",     style = "slide" })
