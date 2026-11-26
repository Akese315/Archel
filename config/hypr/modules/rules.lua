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

-- Lecteurs média (widget waybar) : toujours en arrière-plan sur le workspace 9
-- (silencieux : on n'y bascule pas), même lancés à la main.
-- Atteindre ce workspace : SUPER+9, ou CTRL+ALT+gauche depuis le ws 1 (wrap).
-- Le ramener en grand sur le workspace actif : SUPER+M (bin/spotify-toggle.sh).
hl.window_rule({
    match = { class = "^(Spotify|vlc)$" },
    workspace = "9 silent",
})

