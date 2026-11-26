#!/usr/bin/env bash
# Volume + OSD non intrusif (bas-centre) : notification mako (jauge via le
# hint "value", remplacée en place à chaque appui) avec repli sur
# `hyprctl notify` si mako n'est pas lancé.
#
# up/down agissent sur le SINK système via pactl — PAS via playerctl :
# playerctl ne pilote que le lecteur MPRIS actif (Spotify, etc.) et échoue
# ("No players found") quand aucune app ne joue, d'où un volume qui ne
# change "que de temps en temps".
# Usage : volume.sh up|down|mute|get
SINK="@DEFAULT_SINK@"

get_pct() {
    pactl get-sink-volume "$SINK" 2>/dev/null | grep -o '[0-9]\+%' | head -1 | tr -d '%'
}

case "${1:-get}" in
    up)   NEW=$(( $(get_pct) + 10 )); [ "$NEW" -gt 100 ] && NEW=100
          pactl set-sink-volume "$SINK" "${NEW}%" ;;
    down) NEW=$(( $(get_pct) - 10 )); [ "$NEW" -lt 0 ] && NEW=0
          pactl set-sink-volume "$SINK" "${NEW}%" ;;
    mute) pactl set-sink-mute "$SINK" toggle ;;
    get)  ;;
    *) echo "usage: $0 up|down|mute|get" >&2; exit 1 ;;
esac

# pactl set-sink-volume s'applique de façon synchrone : pas de sleep,
# pour garder le script réactif quand on maintient la touche (bind répétable).
PCT=$(get_pct); [ -z "$PCT" ] && PCT=0
MUTED=$(pactl get-sink-mute "$SINK" 2>/dev/null | grep -o 'yes\|no')

# En mute, on garde le VRAI niveau (pas 0). L'app-name reste TOUJOURS
# "Volume" pour que le remplacement mako (x-canonical-private-synchronous)
# marche aussi au toggle mute ; l'état muet est signalé par le hint
# category=muted (section mako [app-name=Volume category=muted], jauge rouge)
# + la couleur de la jauge.
if [ "$MUTED" = "yes" ] || [ "$PCT" -eq 0 ]; then
    IS_MUTED=1
    GLYPH="󰝟"; LABEL="Muet"
elif [ "$PCT" -lt 50 ]; then
    IS_MUTED=0
    GLYPH="󰕿"; LABEL="Son"
else
    IS_MUTED=0
    GLYPH="󰕾"; LABEL="Son"
fi

# Jauge textuelle sur 10 blocs
FILLED=$(( PCT / 10 )); [ "$FILLED" -gt 10 ] && FILLED=10
BAR=""
for i in $(seq 1 10); do
    if [ "$i" -le "$FILLED" ]; then BAR="${BAR}█"; else BAR="${BAR}░"; fi
done

send_osd() { # $1=titre $2=corps $3=pct $4=urgence $5=timeout_ms $6=muted
    local hints=(-h int:value:"$3" -h string:x-canonical-private-synchronous:volume)
    [ "$6" = "1" ] && hints+=(-h string:category:muted)
    if pgrep -x mako >/dev/null 2>&1; then
        notify-send -a "Volume" "${hints[@]}" \
            -u "$4" -t "$5" "$1" "$2"
    else
        local color="#ffd6ba"              # pêche
        [ "$6" = "1" ] && color="#f2a0a0"  # rouge pâle si muet
        hyprctl notify 1 "$5" "$color" " $1  $2"
    fi
}

send_osd "$GLYPH $LABEL" "${PCT} %  ${BAR}" "$PCT" normal 1500 "$IS_MUTED"
