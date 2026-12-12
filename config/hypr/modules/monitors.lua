-- Repli pour tout autre écran branché
hl.monitor({
    output = "",
    mode = "preferred",
    position = "auto",
    scale = "auto",
})

hl.monitor({ output = "DP-2",     mode = "3840x2160@60",  position = "0x0",    scale = 1.5 })

hl.monitor({ output = "HDMI-A-2", mode = "1920x1080@144", position = "2560x0", scale = 1 })
