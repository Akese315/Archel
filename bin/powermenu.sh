#!/usr/bin/env bash
# Menu power lancé depuis le launcher de la waybar (clic gauche sur 󰐥)
choice=$(printf '%s\n' \
    "󰌾  Verrouiller" \
    "󰒲  Suspendre" \
    "󰜉  Redémarrer" \
    "󰐥  Éteindre" \
    "󰜺  Annuler" \
    | rofi -dmenu -p "Power" -no-custom)

case "$choice" in
    *Verrouiller*) hyprlock ;;
    *Suspendre*)   systemctl suspend ;;
    *Redémarrer*)  systemctl reboot ;;
    *Éteindre*)    systemctl poweroff ;;
esac
