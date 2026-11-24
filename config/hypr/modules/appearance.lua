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
