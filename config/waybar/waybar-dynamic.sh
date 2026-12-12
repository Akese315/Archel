#!/usr/bin/env bash
# waybar-dynamic.sh — lance waybar avec une hauteur adaptée aux écrans actifs
# (laptop compact / desktop confort) et gère le repli OLED ANIMÉ :
# waybar-visibility.sh tue/relance waybar, et c'est Hyprland qui anime la
# disparition/apparition de la surface (layersOut/layersIn = slide,
# voir ~/.config/hypr/modules/appearance.lua).
#   - hypridle si installé (clavier + souris) : voir ~/.config/hypr/hypridle.conf
#   - sinon surveillance de la position souris (hyprctl cursorpos)
DIR="$HOME/.config/waybar"
IDLE_TIMEOUT="${WAYBAR_IDLE_TIMEOUT:-8}"   # secondes d'inactivité avant repli
ZONE=80                                     # hauteur de la zone de détection en bas (px effectifs)

# Verrou anti-doublon : une seule instance du wrapper
exec 9>"$DIR/.waybar-dynamic.lock"
flock -n 9 || { echo "waybar-dynamic: instance déjà active, abandon"; exit 0; }

detect_mode() {
    hyprctl monitors -j | jq -r '
        if (length == 1) and ((.[0].height / .[0].scale) <= 1000)
        then "laptop" else "desktop" end'
}

gen_config() {
    local mode="$1"
    # Taskbar wlr/taskbar retirée : navigation clavier (SUPER+flèches, ALT+Tab)
    # + workspaces Hyprland suffisent. La définition reste dans config si besoin.
    jq '.height = 48' "$DIR/config" > "$DIR/config-active.json"
}

start_waybar() {
    # 9>&- : waybar ne doit pas hériter du verrou flock
    waybar -c "$DIR/config-active.json" -s "$DIR/style.css" 9>&- >/dev/null 2>&1 &
}

waybar_running() { pgrep -x waybar >/dev/null 2>&1; }

# Vrai si la souris est dans la zone basse (où se trouve la barre) du moniteur actif
mouse_in_bar_zone() {
    local pos mon cx cy sx sy scale effH yeff
    pos=$(hyprctl cursorpos -j 2>/dev/null | jq -c '.')
    mon=$(hyprctl monitors -j 2>/dev/null | jq -c '.[] | select(.focused)')
    [ -z "$mon" ] || [ "$mon" = "null" ] && return 1
    read -r cx cy       <<< "$(echo "$pos" | jq -r '[.x, .y] | @tsv')"
    read -r sx sy scale <<< "$(echo "$mon" | jq -r '[.x, .y, .scale] | @tsv')"
    [ -n "$scale" ] && [ "$scale" != "0" ] || return 1
    effH=$(echo "$mon" | jq -r '.height / .scale' | awk '{ printf "%.0f", $1 }')
    # cursorpos et monitors x/y sont déjà en coordonnées layout (scale appliqué) :
    # seule la hauteur physique de monitors a besoin d'être divisée par scale (effH).
    yeff=$(awk -v cy="$cy" -v sy="$sy" 'BEGIN{ printf "%.0f", cy - sy }')
    [ "$yeff" -gt $(( effH - ZONE )) ]
}

MODE=$(detect_mode)
gen_config "$MODE"
echo "$MODE" > "$DIR/.mode"
echo "waybar-dynamic: mode=$MODE"
start_waybar   # démarre visible (Hyprland animera l'apparition)

HIDDEN=0
LAST_POS=""
LAST_MOVE=$(date +%s)
TICK=0
while true; do
    sleep 0.1
    TICK=$(( TICK + 1 ))

    # toutes les ~2 s : changement d'écran (laptop <-> desktop) -> relance waybar
    if [ $(( TICK % 20 )) -eq 0 ]; then
        NEW=$(detect_mode)
        if [ "$NEW" != "$MODE" ]; then
            MODE=$NEW
            gen_config "$MODE"
            echo "$MODE" > "$DIR/.mode"
            echo "waybar-dynamic: mode -> $MODE, relance waybar"
            pkill -x waybar 2>/dev/null
            sleep 0.5
            start_waybar
            HIDDEN=0   # la nouvelle instance démarre visible
        fi
    fi

    # sécurité : waybar doit tourner quand on est censé être visible
    if [ "$HIDDEN" = "0" ] && ! waybar_running; then
        echo "waybar-dynamic: waybar absent, relance"
        start_waybar
    fi

    # à chaque tick (~100 ms) : repli OLED (si pas d'hypridle) — réactif
    if [ -z "$(pgrep -x hypridle 2>/dev/null)" ]; then
        pos=$(hyprctl cursorpos -j 2>/dev/null | jq -c '.')
        now=$(date +%s)
        if [ "$pos" != "$LAST_POS" ]; then
            LAST_POS="$pos"; LAST_MOVE=$now
            if mouse_in_bar_zone && [ "$HIDDEN" = "1" ]; then
                HIDDEN=0
                "$DIR/waybar-visibility.sh" show   # relance waybar (layersIn animé)
                echo "waybar-dynamic: show (souris en zone basse)"
            fi
        elif [ $(( now - LAST_MOVE )) -ge "$IDLE_TIMEOUT" ] && [ "$HIDDEN" = "0" ] && ! mouse_in_bar_zone; then
            HIDDEN=1
            "$DIR/waybar-visibility.sh" hide   # tue waybar (layersOut animé)
            echo "waybar-dynamic: hide (inactif $(( now - LAST_MOVE ))s)"
        fi
    fi
done
