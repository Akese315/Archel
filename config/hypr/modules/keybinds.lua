local programs = require("modules.programs")

hl.bind("CTRL + ALT + T", hl.dsp.exec_cmd(programs.terminal))
hl.bind("SUPER + E", hl.dsp.exec_cmd(programs.fileManager))
hl.bind("ALT + R", hl.dsp.exec_cmd(programs.menu))
hl.bind("ALT + B", hl.dsp.exec_cmd(programs.browser))
hl.bind("ALT + Z", hl.dsp.exec_cmd(programs.zed))
hl.bind("SUPER + L", hl.dsp.exec_cmd(programs.hyprlock))
hl.bind("ALT + S", hl.dsp.exec_cmd(programs.spotify))

-- Déplacer / redimensionner les fenêtres à la souris (maintenir SUPER)
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Basculer une fenêtre en flottant / tiled
hl.bind("SUPER + V", hl.dsp.window.float({ action = "toggle" }))

hl.bind("SUPER + Q", hl.dsp.window.close())
hl.bind("SUPER + left",  hl.dsp.focus({ direction = "left" }))
hl.bind("SUPER + right", hl.dsp.focus({ direction = "right" }))
hl.bind("ALT + Tab", hl.dsp.focus({ last = true }))
hl.bind("SUPER + SHIFT + S", function()
    hl.exec_cmd("hyprshot -m region")
end)

hl.bind("SUPER + SHIFT + right", hl.dsp.window.move({ monitor = 0, follow = true }))
hl.bind("SUPER + SHIFT + left", hl.dsp.window.move({ monitor = 1, follow = true }))

-- Déplacer la fenêtre active dans le layout (permutation avec le voisin de split)
hl.bind("SUPER + CTRL + left",   hl.dsp.window.move({ direction = "left" }))
hl.bind("SUPER + CTRL + right",  hl.dsp.window.move({ direction = "right" }))
hl.bind("SUPER + CTRL + up",     hl.dsp.window.move({ direction = "up" }))
hl.bind("SUPER + CTRL + down",   hl.dsp.window.move({ direction = "down" }))

hl.bind("XF86AudioMute", hl.dsp.exec_cmd("playerctl volume 0"))
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("playerctl volume 0.1+"))
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("playerctl volume 0.1-"))
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"))
