-- Add the daemons and apps you want to start at Hyprland launch.
hl.on("hyprland.start", function()
    hl.exec_cmd("/home/axel/.config/waybar/waybar-dynamic.sh")
    -- Repli OLED de la waybar après inactivité (si hypridle est installé)
    hl.exec_cmd("sh -c 'command -v hypridle >/dev/null && exec hypridle'")
    hl.exec_cmd("nm-applet --indicator")
    hl.exec_cmd("hyprpaper")
end)
