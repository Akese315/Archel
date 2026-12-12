local HOME = os.getenv("HOME")

local M = {
    terminal = "kitty",
    fileManager = "thunar",
    browser = "firefox",
    menu = "rofi -show drun",
    launcher = "wofi --show drun",
    zed = "zeditor",
    spotify = "spotify",
    -- Lit la disposition clavier active avant de verrouiller (voir bin/lock.sh).
    hyprlock = HOME .. "/bin/lock.sh",
}

return M
