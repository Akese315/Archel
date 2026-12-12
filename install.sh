#!/usr/bin/env bash
# install.sh — déploie l'environnement Archel (Hyprland) sur cette machine.
#
#   ./install.sh                 # config utilisateur uniquement (sûr)
#   ./install.sh --all           # paquets + config utilisateur + config système
#   ./install.sh --packages      # paquets pacman/AUR seulement
#   ./install.sh --system        # SDDM + clavier X11 (demande sudo)
#   ./install.sh --dry-run       # montre ce qui serait fait, sans rien modifier
#
# La config utilisateur est copiée avec sauvegarde horodatée dans
# ~/.config-backup-AAAAMMJJ-HHMMSS/. Les fichiers propres à la machine
# (modules/local.lua, modules/archel.lua) ne sont jamais écrasés.

set -euo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
TARGET_USER="${SUDO_USER:-$(id -un)}"
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
TARGET_HOME="${TARGET_HOME:-$HOME}"

DRY_RUN=0
ASSUME_YES=0
DO_USER=0
DO_SYSTEM=0
DO_PACKAGES=0
ENABLE_SDDM=0
BACKUP_ROOT=""

BLUE=$'\e[1;34m'; GREEN=$'\e[1;32m'; YELLOW=$'\e[1;33m'; RED=$'\e[1;31m'; RESET=$'\e[0m'
info() { echo "${BLUE}→${RESET} $*"; }
ok()   { echo "${GREEN}✔${RESET} $*"; }
warn() { echo "${YELLOW}⚠${RESET} $*"; }
die()  { echo "${RED}✘${RESET} $*" >&2; exit 1; }

usage() {
    cat <<'EOF'
install.sh — déploie l'environnement Archel (Hyprland) sur cette machine.

  ./install.sh                 # config utilisateur uniquement (sûr)
  ./install.sh --all           # paquets + config utilisateur + config système
  ./install.sh --packages      # paquets pacman/AUR seulement
  ./install.sh --system        # SDDM + clavier X11 (demande sudo)
  ./install.sh --dry-run       # montre ce qui serait fait, sans rien modifier

Options : --enable-sddm (active SDDM au démarrage), -y/--yes (sans confirmation).

La config utilisateur est copiée avec sauvegarde horodatée dans
~/.config-backup-AAAAMMJJ-HHMMSS/. Les fichiers propres à la machine
(config/hypr/modules/local.lua, archel.lua) ne sont jamais écrasés.
EOF
}

run() {
    if (( DRY_RUN )); then
        printf '  [dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

while (($#)); do
    case "$1" in
        --dry-run)     DRY_RUN=1 ;;
        -y|--yes)      ASSUME_YES=1 ;;
        --user)        DO_USER=1 ;;
        --system)      DO_SYSTEM=1 ;;
        --packages)    DO_PACKAGES=1 ;;
        --all)         DO_USER=1; DO_SYSTEM=1; DO_PACKAGES=1 ;;
        --enable-sddm) ENABLE_SDDM=1 ;;
        -h|--help)     usage; exit 0 ;;
        *)             die "Option inconnue : $1 (voir --help)" ;;
    esac
    shift
done

if (( ! DO_USER && ! DO_SYSTEM && ! DO_PACKAGES )); then
    DO_USER=1
fi

require_rsync() {
    command -v rsync >/dev/null 2>&1 || die "rsync est requis (pacman -S rsync)."
}

confirm() {
    (( ASSUME_YES )) && return 0
    (( DRY_RUN )) && return 0
    local answer
    read -r -p "$1 [y/N] " answer
    [[ "$answer" =~ ^[yYoO]$ ]]
}

# ---------------------------------------------------------------------------
# 1. Configuration utilisateur (~/.config + ~/bin)
# ---------------------------------------------------------------------------
install_user() {
    if (( EUID == 0 )) && [[ "$TARGET_USER" != "root" ]]; then
        info "Installation de la config utilisateur en tant que $TARGET_USER"
        local args=(--user)
        (( DRY_RUN )) && args+=(--dry-run)
        (( ASSUME_YES )) && args+=(--yes)
        exec sudo -u "$TARGET_USER" env HOME="$TARGET_HOME" "$0" "${args[@]}"
    fi

    require_rsync
    BACKUP_ROOT="$TARGET_HOME/.config-backup-$(date +%Y%m%d-%H%M%S)"

    info "Cible : $TARGET_HOME"
    info "Sauvegarde des fichiers remplacés : $BACKUP_ROOT"

    run mkdir -p "$TARGET_HOME/.config" "$TARGET_HOME/bin" "$TARGET_HOME/Images/Screenshots"

    local dirs=(hypr waybar mako rofi wlogout kitty gtk-3.0 gtk-4.0 Thunar xfce4)
    local d
    for d in "${dirs[@]}"; do
        [[ -d "$REPO_ROOT/config/$d" ]] || continue
        info "Configuration : ~/.config/$d"
        local rsync_args=(-a --backup --backup-dir="$BACKUP_ROOT/$d")
        (( DRY_RUN )) && rsync_args+=(--dry-run --itemize-changes)
        run mkdir -p "$TARGET_HOME/.config/$d"
        rsync "${rsync_args[@]}" "$REPO_ROOT/config/$d/" "$TARGET_HOME/.config/$d/"
    done

    info "Scripts : ~/bin"
    local rsync_bin=(-a --backup --backup-dir="$BACKUP_ROOT/bin")
    (( DRY_RUN )) && rsync_bin+=(--dry-run --itemize-changes)
    rsync "${rsync_bin[@]}" "$REPO_ROOT/bin/" "$TARGET_HOME/bin/"

    # GTK4 : les CSS/assets viennent du thème Catppuccin installé par pacman/AUR.
    local gtk4_theme="/usr/share/themes/catppuccin-mocha-mauve-standard+default/gtk-4.0"
    if [[ -d "$gtk4_theme" ]]; then
        run ln -sfn "$gtk4_theme/assets" "$TARGET_HOME/.config/gtk-4.0/assets"
        run ln -sfn "$gtk4_theme/gtk.css" "$TARGET_HOME/.config/gtk-4.0/gtk.css"
        run ln -sfn "$gtk4_theme/gtk-dark.css" "$TARGET_HOME/.config/gtk-4.0/gtk-dark.css"
    else
        warn "Thème Catppuccin GTK4 introuvable ; installe catppuccin-gtk-theme-mocha."
    fi

    # Les configs Hyprland/Waybar sont écrites avec /home/axel : on adapte au
    # compte courant si le home diffère (typiquement sur une autre machine).
    if (( ! DRY_RUN )) && [[ "$TARGET_HOME" != "/home/axel" ]]; then
        local files=()
        while IFS= read -r -d '' f; do files+=("$f"); done < <(
            grep -rlZ '/home/axel' \
                "$TARGET_HOME/.config/hypr" \
                "$TARGET_HOME/.config/waybar" \
                "$TARGET_HOME/.config/mako" \
                "$TARGET_HOME/.config/rofi" \
                "$TARGET_HOME/.config/wlogout" \
                "$TARGET_HOME/.config/kitty" \
                "$TARGET_HOME/.config/gtk-3.0" \
                "$TARGET_HOME/.config/gtk-4.0" \
                "$TARGET_HOME/.config/Thunar" \
                "$TARGET_HOME/.config/xfce4" \
                "$TARGET_HOME/bin" 2>/dev/null || true
        )
        if ((${#files[@]})); then
            local escaped=${TARGET_HOME//\\/\\\\}
            escaped=${escaped//\#/\\#}
            sed -i "s#/home/axel#${escaped}#g" "${files[@]}"
            ok "Chemins adaptés à $TARGET_HOME (${#files[@]} fichier(s))"
        fi
    fi

    if (( ! DRY_RUN )); then
        chmod +x "$TARGET_HOME"/bin/*.sh 2>/dev/null || true
        chmod +x "$TARGET_HOME"/.config/waybar/waybar-dynamic.sh \
                 "$TARGET_HOME"/.config/waybar/waybar-visibility.sh \
                 "$TARGET_HOME"/.config/waybar/scripts/media.py 2>/dev/null || true
    fi

    ok "Configuration utilisateur installée."
}

# ---------------------------------------------------------------------------
# 2. Configuration système (SDDM, clavier X11)
# ---------------------------------------------------------------------------
install_system() {
    if (( EUID != 0 )) && (( ! DRY_RUN )); then
        info "Configuration système : relance avec sudo"
        local args=(--system)
        (( ASSUME_YES )) && args+=(--yes)
        (( ENABLE_SDDM )) && args+=(--enable-sddm)
        exec sudo "$0" "${args[@]}"
    fi
    (( EUID != 0 )) && warn "Simulation de la partie système (sera faite avec sudo)."

    local ts; ts="$(date +%Y%m%d-%H%M%S)"

    info "SDDM : /etc/sddm.conf.d/00-archel.conf"
    run install -Dm644 "$REPO_ROOT/config/sddm/sddm.conf.d/00-archel.conf" \
        /etc/sddm.conf.d/00-archel.conf

    if [[ -d "$REPO_ROOT/config/sddm/themes/archel" ]]; then
        info "SDDM : thème archel dans /usr/share/sddm/themes/archel"
        if [[ -d /usr/share/sddm/themes/archel ]] && (( ! DRY_RUN )); then
            mv /usr/share/sddm/themes/archel "/usr/share/sddm/themes/archel.bak-$ts"
        fi
        run mkdir -p /usr/share/sddm/themes
        run cp -a "$REPO_ROOT/config/sddm/themes/archel" /usr/share/sddm/themes/
    fi

    info "X11 : clavier du greeter dans /etc/X11/xorg.conf.d/"
    run install -Dm644 "$REPO_ROOT/config/x11/xorg.conf.d/00-keyboard.conf" \
        /etc/X11/xorg.conf.d/00-keyboard.conf

    if (( ENABLE_SDDM )); then
        info "Activation de SDDM"
        run systemctl enable sddm
    else
        warn "SDDM non activé (utilise --enable-sddm pour l'activer au démarrage)."
    fi

    ok "Configuration système installée."
}

# ---------------------------------------------------------------------------
# 3. Paquets
# ---------------------------------------------------------------------------
install_packages() {
    local pacman_list="$REPO_ROOT/packages/pacman.txt"
    local aur_list="$REPO_ROOT/packages/aur.txt"
    [[ -f "$pacman_list" ]] || die "Liste introuvable : $pacman_list"

    local pkgs=()
    mapfile -t pkgs < <(grep -vE '^[[:space:]]*(#|$)' "$pacman_list")
    ((${#pkgs[@]})) || die "Liste pacman vide."

    info "Paquets officiels (${#pkgs[@]})"
    if (( DRY_RUN )); then
        printf '  [dry-run] pacman -S --needed %s\n' "${pkgs[*]}"
    elif (( EUID == 0 )); then
        pacman -S --needed --noconfirm "${pkgs[@]}"
    else
        sudo pacman -S --needed --noconfirm "${pkgs[@]}"
    fi

    if [[ -f "$aur_list" ]]; then
        local aur=()
        mapfile -t aur < <(grep -vE '^[[:space:]]*(#|$)' "$aur_list")
        ((${#aur[@]})) || return 0

        if command -v yay >/dev/null 2>&1; then
            info "Paquets AUR (${#aur[@]})"
            if (( DRY_RUN )); then
                printf '  [dry-run] yay -S --needed %s\n' "${aur[*]}"
            elif (( EUID == 0 )); then
                die "Ne lance pas yay en root ; relance --packages sans sudo."
            else
                yay -S --needed --noconfirm "${aur[@]}"
            fi
        else
            warn "yay absent : installe manuellement les paquets de packages/aur.txt"
            printf '        %s\n' "${aur[@]}"
        fi
    fi

    ok "Paquets traités."
}

# ---------------------------------------------------------------------------
# Exécution
# ---------------------------------------------------------------------------
echo
echo "=== Archel — installation ==="
(( DRY_RUN )) && warn "MODE SIMULATION : aucune modification ne sera faite."
echo

if (( DO_PACKAGES )); then
    if (( EUID != 0 )) && ! command -v sudo >/dev/null 2>&1; then
        die "sudo est requis pour installer les paquets."
    fi
    install_packages
    echo
fi

if (( DO_USER )); then
    install_user
    echo
fi

if (( DO_SYSTEM )); then
    install_system
    echo
fi

echo "${GREEN}=== Terminé ===${RESET}"
cat <<'EOF'

Prochaines étapes :
  • Déconnecte-toi / reconnecte-toi (ou `hyprctl reload` pour Hyprland).
  • Waybar : `pkill waybar && ~/.config/waybar/waybar-dynamic.sh &`
  • Écrans spécifiques au PC tour : copie
      ~/.config/hypr/modules/local.lua.example  ->  local.lua
    puis adapte les sorties vues dans `hyprctl monitors`.
EOF
