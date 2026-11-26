#!/usr/bin/env bash
# waybar-dynamic.sh — lance waybar avec une hauteur adaptée aux écrans actifs
# (laptop compact / desktop confort) et gère le repli OLED via les signaux
# NATIFS de waybar (config: on-sigusr1=hide, on-sigusr2=show) :
#   - hypridle si installé (clavier + souris) : voir ~/.config/hypr/hypridle.conf
#   - sinon surveillance de la position souris (hyprctl cursorpos)
DIR="$HOME/.config/waybar"
IDLE_TIMEOUT="${WAYBAR_IDLE_TIMEOUT:-8}"   # secondes d'inactivité avant repli
ZONE=80                                     # hauteur de la zone de détection en bas (px effectifs)

# Verrou anti-doublon : une seule instance du wrapper (sinon les signaux hide/show se contredisent)
exec 9>"$DIR/.waybar-dynamic.lock"
flock -n 9 || { echo "waybar-dynamic: instance déjà active, abandon"; exit 0; }

detect_mode() {
    hyprctl monitors -j | jq -r '
        if (length == 1) and ((.[0].height / .[0].scale) <= 1000)
        then "laptop" else "desktop" end'
}

gen_config() {
    local mode="$1"
    if [ "$mode" = "laptop" ]; then
        jq '.height = 64 | .["wlr/taskbar"]["icon-size"] = 40' \
            "$DIR/config" > "$DIR/config-active.json"
    else
        jq '.height = 64 | .["wlr/taskbar"]["icon-size"] = 40' \
            "$DIR/config" > "$DIR/config-active.json"
    fi
}

start_waybar() {
    waybar -c "$DIR/config-active.json" -s "$DIR/style.css" &
    WPID=$!
}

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
    yeff=$(awk -v cy="$cy" -v sy="$sy" -v s="$scale" 'BEGIN{ printf "%.0f", (cy - sy) / s }')
    [ "$yeff" -gt $(( effH - ZONE )) ]
}

# Tuer d'éventuels waybar orphelins (l'ancien wrapper sortira de sa boucle tout seul)
pkill -x waybar 2>/dev/null
sleep 0.5

MODE=$(detect_mode)
gen_config "$MODE"
echo "$MODE" > "$DIR/.mode"
echo "waybar-dynamic: mode=$MODE"
start_waybar   # démarre visible (mode: dock)

HIDDEN=0
LAST_POS=""
LAST_MOVE=$(date +%s)
TICK=0
while kill -0 "$WPID" 2>/dev/null; do
    sleep 0.5
    TICK=$(( TICK + 1 ))

    # toutes les ~2 s : changement d'écran (laptop <-> desktop) -> relance waybar
    if [ $(( TICK % 4 )) -eq 0 ]; then
        NEW=$(detect_mode)
        if [ "$NEW" != "$MODE" ]; then
            MODE=$NEW
            gen_config "$MODE"
            echo "$MODE" > "$DIR/.mode"
            kill "$WPID" 2>/dev/null
            wait "$WPID" 2>/dev/null
            echo "waybar-dynamic: mode -> $MODE, relance waybar"
            start_waybar
            HIDDEN=0   # la nouvelle instance démarre visible
        fi
    fi

    # toutes les ~1 s : repli OLED par signal natif (si pas d'hypridle)
    if [ $(( TICK % 2 )) -eq 0 ] && [ -z "$(pgrep -x hypridle 2>/dev/null)" ]; then
        pos=$(hyprctl cursorpos -j 2>/dev/null | jq -c '.')
        now=$(date +%s)
        if [ "$pos" != "$LAST_POS" ]; then
            LAST_POS="$pos"; LAST_MOVE=$now
            if mouse_in_bar_zone && [ "$HIDDEN" = "1" ]; then
                HIDDEN=0
                pkill -USR2 -x waybar 2>/dev/null   # natif: show
                echo "waybar-dynamic: show (souris en zone basse)"
            fi
        elif [ $(( now - LAST_MOVE )) -ge "$IDLE_TIMEOUT" ] && [ "$HIDDEN" = "0" ] && ! mouse_in_bar_zone; then
            HIDDEN=1
            pkill -USR1 -x waybar 2>/dev/null      # natif: hide
            echo "waybar-dynamic: hide (inactif $(( now - LAST_MOVE ))s)"
        fi
    fi
done
