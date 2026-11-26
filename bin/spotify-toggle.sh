#!/bin/bash
# Spotify en "grande fenêtre".
# La windowrule de ~/.config/hypr/modules/rules.lua envoie toujours la fenêtre
# Spotify (et VLC) sur le workspace 9 en silencieux : lancer Spotify ne montre
# donc rien à l'écran (le processus tourne en arrière-plan pour le widget
# média de la waybar). Ce script ramène la fenêtre sur le workspace ACTIF et
# la focusse ; si elle y est déjà, il la renvoie sur le workspace 9.
# Atteindre le ws 9 : SUPER+9 ou CTRL+ALT+gauche depuis le ws 1 (wrap).
# Bind : SUPER + M (voir modules/keybinds.lua).
set -u

HIDDEN_WS=9

clients=$(hyprctl clients -j 2>/dev/null) || clients="[]"
addr=$(jq -r '.[] | select(.class == "Spotify") | .address' <<<"$clients" | head -1)

if [ -z "$addr" ] || [ "$addr" = "null" ]; then
    # Aucune fenêtre Spotify : on le lance (la windowrule l'enverra sur le ws $HIDDEN_WS).
    nohup spotify >/dev/null 2>&1 &
    exit 0
fi

ws=$(jq -r --arg a "$addr" '.[] | select(.address == $a) | .workspace.id' <<<"$clients")
active=$(hyprctl activeworkspace -j 2>/dev/null | jq -r '.id')

if [ "$ws" = "$active" ]; then
    # déjà visible ici -> on la renvoie sur le ws $HIDDEN_WS (comportement d'origine)
    hyprctl dispatch "hl.dsp.window.move({ window = 'address:$addr', workspace = $HIDDEN_WS, follow = false })"
else
    # cachée ailleurs (ws $HIDDEN_WS) -> on la ramène sur le workspace actif, en grand
    hyprctl dispatch "hl.dsp.window.move({ window = 'address:$addr', workspace = $active, follow = true })"
    hyprctl dispatch "hl.dsp.focus({ window = 'address:$addr' })"
fi
