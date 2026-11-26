local programs = require("modules.programs")

hl.bind("ALT + T", hl.dsp.exec_cmd(programs.terminal))
hl.bind("ALT + E", hl.dsp.exec_cmd(programs.fileManager))
hl.bind("ALT + R", hl.dsp.exec_cmd(programs.menu))
hl.bind("ALT + B", hl.dsp.exec_cmd(programs.browser))
hl.bind("ALT + Z", hl.dsp.exec_cmd(programs.zed))
hl.bind("SUPER + L", hl.dsp.exec_cmd(programs.hyprlock))
hl.bind("ALT + S", hl.dsp.exec_cmd(programs.spotify))
-- Spotify en grande fenêtre : ramène sa fenêtre (cachée sur le ws 9 par la
-- windowrule de modules/rules.lua) sur le workspace actif et la focusse.
hl.bind("SUPER + M", hl.dsp.exec_cmd("/home/axel/bin/spotify-toggle.sh"))

-- Alt+Tab : cycler les fenêtres DU WORKSPACE ACTIF (comportement classique),
-- sans sauter sur un autre workspace.
hl.bind("ALT + Tab", hl.dsp.window.cycle_next())
hl.bind("ALT + SHIFT + Tab", hl.dsp.window.cycle_next({ next = false }))

-- Workspaces façon Windows (Ctrl+Win+flèche chez Windows, ici Ctrl+Alt+flèche),
-- avec wrap-around sur les workspaces 1..9 : ws 1 + gauche -> ws 9, ws 9 + droite -> ws 1.
-- droite/gauche = workspace suivante/précédente,
-- + Maj = déplacer la fenêtre active sur le workspace suivant/précédent (avec focus).
local WS_MAX = 9
local function ws_next_id(delta)
    local ws = hl.get_active_workspace()
    if not ws or not ws.id then return nil end
    return ((ws.id - 1 + delta) % WS_MAX + WS_MAX) % WS_MAX + 1
end
-- Force la direction du slide de workspace selon la touche pressée.
-- Sinon Hyprland la déduit du delta des IDs : wrap 1->9 (gauche) = +8 -> slide
-- dans le mauvais sens. Le 2e argument du style ("slide left"/"slide right")
-- force la direction (voir WorkspaceAnimationController.cpp). pcall : si
-- hl.animation n'est pas appelable à chaud, on retombe sur le comportement auto.
local function set_ws_slide_dir(delta)
    local dir = delta > 0 and "right" or "left"   -- droite = "next" = slide vers la gauche
    pcall(hl.animation, { leaf = "workspaces",    enabled = true, speed = 2,   bezier = "pastel",     style = "slide " .. dir })
    pcall(hl.animation, { leaf = "workspacesIn",  enabled = true, speed = 1.8, bezier = "pastel_out", style = "slide " .. dir })
    pcall(hl.animation, { leaf = "workspacesOut", enabled = true, speed = 2,   bezier = "pastel",     style = "slide " .. dir })
end
local function ws_rel(delta)
    local id = ws_next_id(delta)
    if id then
        set_ws_slide_dir(delta)
        hl.dispatch(hl.dsp.focus({ workspace = id }))
    end
end
local function win_ws_rel(delta)
    local id = ws_next_id(delta)
    if id then
        set_ws_slide_dir(delta)
        hl.dispatch(hl.dsp.window.move({ workspace = id, follow = true }))
    end
end
hl.bind("CTRL + ALT + right", function() ws_rel(1) end)
hl.bind("CTRL + ALT + left",  function() ws_rel(-1) end)
hl.bind("CTRL + ALT + SHIFT + right", function() win_ws_rel(1) end)
hl.bind("CTRL + ALT + SHIFT + left",  function() win_ws_rel(-1) end)

-- SUPER + 1..9 : aller directement au workspace N
-- SUPER + MAJ + 1..9 : y déplacer la fenêtre active
for i = 1, 9 do
    hl.bind("SUPER + " .. i,             hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. i,     hl.dsp.window.move({ workspace = i }))
end

-- Luminosité écran : OSD mako bas-centre (voir ~/bin/brightness.sh), répétable
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("/home/axel/bin/brightness.sh up"), { repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("/home/axel/bin/brightness.sh down"), { repeating = true })

-- Volume : OSD mako bas-centre (voir ~/bin/volume.sh), répétable
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("/home/axel/bin/volume.sh mute"))
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("/home/axel/bin/volume.sh up"), { repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("/home/axel/bin/volume.sh down"), { repeating = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"))
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"))
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"))