-- Add the daemons and apps you want to start at Hyprland launch.
local HOME = os.getenv("HOME")

hl.on("hyprland.start", function()
    hl.exec_cmd(HOME .. "/.config/waybar/waybar-dynamic.sh")
    -- Repli OLED de la waybar après inactivité (si hypridle est installé)
    hl.exec_cmd("sh -c 'command -v hypridle >/dev/null && exec hypridle'")
    hl.exec_cmd("nm-applet --indicator")
    hl.exec_cmd("hyprpaper")
    -- Daemon de notifications (thème pastel : ~/.config/mako/config)
    hl.exec_cmd("sh -c 'command -v mako >/dev/null && exec mako'")
    -- Agent polkit : indispensable pour les elevations pkexec (archel-privileged, etc.)
    hl.exec_cmd("systemctl --user start hyprpolkitagent.service")
end)
