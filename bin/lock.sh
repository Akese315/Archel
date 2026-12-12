#!/usr/bin/env bash
# Lance hyprlock avec la disposition clavier ACTIVE de Hyprland.
# Sans ça, hyprlock utilise XKB_DEFAULT_LAYOUT (forcé à "fr" dans
# modules/env.lua) même sur une machine en QWERTY.
#
# Test sans verrouiller :  ARCHEL_LOCK_DRY_RUN=1 ~/bin/lock.sh
set -u

get() { hyprctl getoption "input:$1" 2>/dev/null | awk '/^str:/{print $2}'; }

layout=$(get kb_layout)
variant=$(get kb_variant)
model=$(get kb_model)

[ -n "${layout:-}" ] || layout=us
[ -n "${variant:-}" ] || variant=""
[ -n "${model:-}" ] || model=pc105

if [ "${ARCHEL_LOCK_DRY_RUN:-0}" = "1" ]; then
    echo "hyprlock layout=$layout variant=$variant model=$model"
    exit 0
fi

exec env XKB_DEFAULT_LAYOUT="$layout" \
         XKB_DEFAULT_VARIANT="$variant" \
         XKB_DEFAULT_MODEL="$model" \
         hyprlock "$@"
