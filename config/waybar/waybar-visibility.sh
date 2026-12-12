#!/usr/bin/env bash
# waybar-visibility.sh show|hide — replie/réaffiche la waybar EN DOUCEUR.
#
# Le mode "hide" natif de waybar (SIGUSR1) ne unmappe pas la surface : elle
# reste à sa place et devient transparente d'un coup, aucune animation
# Hyprland ne peut se déclencher. À la place :
#   hide -> on TUE waybar : la surface layer-shell est unmappée, Hyprland
#           joue alors l'animation layersOut (slide, ~0.7s) : la barre
#           glisse sous l'écran.
#   show -> on RELANCE waybar : la surface réapparaît, Hyprland joue
#           layersIn (slide) : la barre remonte depuis le bas.
# (animations déclarées dans ~/.config/hypr/modules/appearance.lua)
DIR="$HOME/.config/waybar"
state="${1:-show}"

case "$state" in
    hide)
        pkill -x waybar 2>/dev/null
        ;;
    *)
        if ! pgrep -x waybar >/dev/null 2>&1; then
            waybar -c "$DIR/config-active.json" -s "$DIR/style.css" >/dev/null 2>&1 &
        fi
        ;;
esac
echo "$(date '+%H:%M:%S') waybar-visibility: $state"
