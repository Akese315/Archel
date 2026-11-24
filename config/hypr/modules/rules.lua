-- Window rules and workspace rules
-- Example:
-- hl.window_rule({
--     match = { class = "firefox" },
--     float = false,
-- })
--
-- hl.workspace_rule({
--     workspace = "1",
--     gaps_out = 10,
-- })

-- Keep file intentionally empty for now.

-- Blur plein écran derrière le menu power (wlogout)
hl.layer_rule({
    name = "wlogout-blur",
    match = { namespace = "^(wlogout|logout_dialog)$" },
    blur = true,
    ignore_alpha = 0.0,
})
