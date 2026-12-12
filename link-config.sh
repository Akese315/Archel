#!/bin/bash
# Gère les liens entre le dépôt Archel et les configurations du système.
#
#   ./link-config.sh                crée (ou répare) les liens
#   ./link-config.sh --theme        idem + thème SDDM et /etc/sddm.conf.d (sudo)
#   ./link-config.sh status         affiche l'état des liens
#   ./link-config.sh import         importe la config du système vers le dépôt
#   ./link-config.sh unlink         retire les liens et restaure les sauvegardes
#
# Seuls les dossiers listés dans DOTFILES sont liés : le reste de ~/.config
# (mozilla, netbird, opencode…) n'est jamais touché.
#
# Remarque : on lie des DOSSIERS entiers, jamais des fichiers isolés.
# L'outil `archel` réécrit ses fichiers via tmp + rename, ce qui remplacerait
# un lien de fichier par un fichier ordinaire ; un lien de dossier, lui,
# fonctionne (l'écriture se fait à l'intérieur du dossier lié).

set -euo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_SRC="$REPO_ROOT/config"
APPS_SRC="$REPO_ROOT/applications"
CONFIG_DST="$HOME/.config"
APPS_DST="$HOME/.local/share/applications"

# Sous-dossiers de ~/.config gérés par le dépôt.
DOTFILES=(hypr waybar mako rofi kitty wlogout zed Thunar xfce4 gtk-3.0 gtk-4.0)

BLUE=$'\e[1;34m'; GREEN=$'\e[1;32m'; YELLOW=$'\e[1;33m'; RED=$'\e[1;31m'; RESET=$'\e[0m'
info() { echo "  → $*"; }
ok()   { echo "${GREEN}  ✔ $*${RESET}"; }
warn() { echo "${YELLOW}  ⚠ $*${RESET}"; }
die()  { echo "${RED}✘ $*${RESET}" >&2; exit 1; }
step() { echo; echo "${BLUE}==> $*${RESET}"; }

stamp() { date +%Y%m%d-%H%M%S; }

# link_one <source> <cible>
link_one() {
    local src="$1" dst="$2"

    if [ -L "$dst" ]; then
        if [ "$(readlink -f -- "$dst")" = "$(readlink -f -- "$src")" ]; then
            info "déjà lié : ${dst/#$HOME/\~}"
            return 0
        fi
        warn "lien vers $(readlink -- "$dst") → remplacé"
        rm -f -- "$dst"
    elif [ -e "$dst" ]; then
        local bak
        bak="$dst.bak-$(stamp)"
        mv -- "$dst" "$bak"
        warn "sauvegarde : ${bak/#$HOME/\~}"
    fi

    mkdir -p -- "$(dirname -- "$dst")"
    ln -s -- "$src" "$dst"
    ok "lié : ${dst/#$HOME/\~} → ${src/#$REPO_ROOT/\.}"
}

# --------------------------------------------------------------------------
cmd_link() {
    step "Création des liens vers $CONFIG_DST"

    local name src dst
    for name in "${DOTFILES[@]}"; do
        src="$CONFIG_SRC/$name"
        dst="$CONFIG_DST/$name"
        if [ ! -d "$src" ]; then
            warn "absent du dépôt : config/$name"
            continue
        fi
        link_one "$src" "$dst"
    done

    step "Création des liens des entrées de menu"
    shopt -s nullglob
    local entry
    for entry in "$APPS_SRC"/*.desktop; do
        link_one "$entry" "$APPS_DST/$(basename -- "$entry")"
    done
    shopt -u nullglob
}

# --------------------------------------------------------------------------
cmd_import() {
    step "Import de la configuration du système vers le dépôt"

    local name src dst
    for name in "${DOTFILES[@]}"; do
        src="$CONFIG_SRC/$name"
        dst="$CONFIG_DST/$name"
        if [ -L "$dst" ]; then
            info "$name : déjà lié, rien à importer"
            continue
        fi
        if [ ! -d "$dst" ]; then
            warn "$name : absent du système, ignoré"
            continue
        fi
        mkdir -p -- "$src"
        rsync -a --delete \
            --exclude='*.bak' --exclude='*.bak-*' --exclude='*.save' \
            "$dst/" "$src/"
        ok "$name importé"
    done

    shopt -s nullglob
    local entry dst_entry
    for entry in "$APPS_DST"/*.desktop; do
        dst_entry="$APPS_SRC/$(basename -- "$entry")"
        [ -L "$entry" ] && { info "$(basename -- "$entry") : déjà lié"; continue; }
        mkdir -p -- "$APPS_SRC"
        cp -a -- "$entry" "$dst_entry"
        ok "$(basename -- "$entry") importé"
    done
    shopt -u nullglob
}

# --------------------------------------------------------------------------
cmd_status() {
    step "État des liens"
    local name src dst target
    for name in "${DOTFILES[@]}"; do
        src="$CONFIG_SRC/$name"
        dst="$CONFIG_DST/$name"
        if [ -L "$dst" ] && [ "$(readlink -f -- "$dst")" = "$(readlink -f -- "$src")" ]; then
            ok "$name : lié au dépôt"
        elif [ -L "$dst" ]; then
            warn "$name : lien vers $(readlink -- "$dst")"
        elif [ -e "$dst" ]; then
            warn "$name : copie locale (non liée)"
        else
            info "$name : absent du système"
        fi
    done

    shopt -s nullglob
    local entry
    for entry in "$APPS_SRC"/*.desktop; do
        dst="$APPS_DST/$(basename -- "$entry")"
        [ -L "$dst" ] && ok "$(basename -- "$entry") : lié" || warn "$(basename -- "$entry") : non lié"
    done
    shopt -u nullglob
}

# --------------------------------------------------------------------------
cmd_unlink() {
    step "Suppression des liens"
    local name src dst newest
    for name in "${DOTFILES[@]}"; do
        src="$CONFIG_SRC/$name"
        dst="$CONFIG_DST/$name"
        if [ -L "$dst" ] && [ "$(readlink -f -- "$dst")" = "$(readlink -f -- "$src")" ]; then
            rm -f -- "$dst"
            ok "$name : lien retiré"
        else
            info "$name : pas de lien à retirer"
            continue
        fi
        newest="$(ls -1dt -- "$dst".bak-* 2>/dev/null | head -n1 || true)"
        if [ -n "$newest" ] && [ -e "$newest" ]; then
            mv -- "$newest" "$dst"
            ok "$name : sauvegarde restaurée (${newest/#$HOME/\~})"
        fi
    done

    shopt -s nullglob
    local entry
    for entry in "$APPS_SRC"/*.desktop; do
        dst="$APPS_DST/$(basename -- "$entry")"
        [ -L "$dst" ] && rm -f -- "$dst" && ok "$(basename -- "$entry") : lien retiré"
    done
    shopt -u nullglob
}

# --------------------------------------------------------------------------
cmd_theme() {
    [ "$(id -u)" -eq 0 ] || die "--theme doit être lancé avec sudo"

    step "Liens du thème SDDM (système)"
    link_one "$CONFIG_SRC/sddm/themes/archel" /usr/share/sddm/themes/archel
    link_one "$CONFIG_SRC/sddm/sddm.conf.d/00-archel.conf" /etc/sddm.conf.d/00-archel.conf
    info "relance SDDM pour appliquer : sudo systemctl restart sddm"
}

# --------------------------------------------------------------------------
case "${1:-link}" in
    link)    cmd_link;     [ "${2:-}" = "--theme" ] && cmd_theme ;;
    --theme) cmd_link;     cmd_theme ;;
    import)  cmd_import ;;
    status)  cmd_status ;;
    unlink)  cmd_unlink ;;
    -h|--help|help)
        sed -n '2,16p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
        ;;
    *)
        die "commande inconnue : $1 (essayez --help)"
        ;;
esac
