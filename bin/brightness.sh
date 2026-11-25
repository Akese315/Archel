#!/usr/bin/env bash
# Contrôle la luminosité du rétroéclairage et affiche un OSD (hors waybar)
# via `hyprctl notify`. Usage : brightness.sh up|down|set <valeur>|get
DEV=$(ls /sys/class/backlight/ 2>/dev/null | head -1)
BL="/sys/class/backlight/$DEV"
MAX=$(cat "$BL/max_brightness" 2>/dev/null || cat "$BL/max" 2>/dev/null)
[ -z "$MAX" ] && { echo "aucun rétroéclairage trouvé" >&2; exit 1; }
CUR=$(cat "$BL/brightness" 2>/dev/null || echo "$MAX")
STEP=$(( MAX / 20 ))   # 5 % par pas
[ "$STEP" -lt 1 ] && STEP=1

case "${1:-get}" in
    up)   NEW=$(( CUR + STEP )); [ "$NEW" -gt "$MAX" ] && NEW=$MAX ;;
    down) NEW=$(( CUR - STEP )); [ "$NEW" -lt 1 ] && NEW=1 ;;
    set)  NEW=$2
          [[ "$NEW" =~ ^[0-9]+$ ]] || { echo "valeur invalide" >&2; exit 1; }
          [ "$NEW" -gt "$MAX" ] && NEW=$MAX
          [ "$NEW" -lt 1 ] && NEW=1 ;;
    get)  NEW=$CUR ;;
    *)    echo "usage: $0 up|down|set <0-$MAX>|get" >&2; exit 1 ;;
esac

# Écriture : directe si les droits udev sont en place (voir setup-backlight.sh),
# sinon via sudo non-interactif si un timestamp sudo est encore valide.
WRITE_OK=0
if [ -w "$BL/brightness" ]; then
    echo "$NEW" > "$BL/brightness" 2>/dev/null && WRITE_OK=1
elif sudo -n true 2>/dev/null; then
    echo "$NEW" | sudo -n tee "$BL/brightness" >/dev/null 2>&1 && WRITE_OK=1
fi

CUR=$(cat "$BL/brightness")
PCT=$(( CUR * 100 / MAX ))

# Jauge textuelle sur 10 blocs
FILLED=$(( PCT / 10 )); [ "$FILLED" -gt 10 ] && FILLED=10
BAR=""
for i in $(seq 1 10); do
    if [ "$i" -le "$FILLED" ]; then BAR="${BAR}█"; else BAR="${BAR}░"; fi
done

COLOR="#a8d8ea"                       # sky
[ "$PCT" -le 20 ] && COLOR="#f2a0a0"   # rouge pâle si très faible

hyprctl notify 1 1800 "$COLOR" " Luminosité  ${PCT}%  ${BAR}"

if [ "$WRITE_OK" = "0" ] && [ "${1:-get}" != "get" ]; then
    hyprctl notify 3 6000 "#f2a0a0" " Droits insuffisants — lance une fois : sudo bash ~/bin/setup-backlight.sh"
    exit 1
fi
