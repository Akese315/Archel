#!/bin/bash
# Construit l'image ISO d'Archel à partir de archiso/profile.
#
#   ./archiso/build.sh
#
# Variables d'environnement (facultatif) :
#   ARCHEL_USER       utilisateur du système live   (défaut : axel)
#   ARCHEL_PASSWORD   mot de passe du live          (défaut : archel)
#   ARCHEL_OUT        dossier de sortie de l'ISO    (défaut : archiso/out)
#   ARCHEL_WORK       dossier de travail            (défaut : /var/tmp/archel-archiso-work)
#   ARCHEL_GRUB_THEME     dépôt du thème GRUB       (défaut : ~/Programmation/grub-theme)
#   ARCHEL_GRUB_THEME_NAME nom du thème installé    (défaut : scifi)
#
# La construction s'exécute avec sudo : mkarchiso en a besoin.

set -euo pipefail

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ARCHISO_DIR="$REPO_ROOT/archiso"
PROFILE_SRC="$ARCHISO_DIR/profile"
OUT_DIR="${ARCHEL_OUT:-$ARCHISO_DIR/out}"
WORK_ROOT="${ARCHEL_WORK:-/var/tmp/archel-archiso-work}"
LIVE_USER="${ARCHEL_USER:-axel}"
LIVE_PASSWORD="${ARCHEL_PASSWORD:-archel}"

BLUE=$'\e[1;34m'; GREEN=$'\e[1;32m'; YELLOW=$'\e[1;33m'; RESET=$'\e[0m'
step() { echo; echo "${BLUE}==> $*${RESET}"; }
ok()   { echo "${GREEN}  ✔ $*${RESET}"; }
warn() { echo "${YELLOW}  ⚠ $*${RESET}"; }

# Le script peut être lancé par sudo (EUID 0) : retrouve le home de l'appelant.
if [ "$(id -u)" -eq 0 ] && [ -n "${SUDO_USER:-}" ]; then
    USER_HOME="$(getent passwd "$SUDO_USER" | cut -d: -f6)"
else
    USER_HOME="$HOME"
fi

GRUB_THEME_SRC="${ARCHEL_GRUB_THEME:-$USER_HOME/Programmation/grub-theme}"
GRUB_THEME_NAME="${ARCHEL_GRUB_THEME_NAME:-scifi}"

# --------------------------------------------------------------------------
# 0. Prérequis
# --------------------------------------------------------------------------
step "Vérification des prérequis"
command -v mkarchiso >/dev/null 2>&1 || {
    echo "✘ mkarchiso est introuvable : installe archiso (sudo pacman -S archiso)" >&2
    exit 1
}
[ -d "$PROFILE_SRC" ] || { echo "✘ Profil introuvable : $PROFILE_SRC" >&2; exit 1; }
ok "archiso $(pacman -Q archiso 2>/dev/null | cut -d' ' -f2)"

# Relance le script avec sudo si nécessaire (mkarchiso exige root).
if [ "$(id -u)" -ne 0 ]; then
    step "Élévation des privilèges (sudo)"
    exec sudo -E -- bash "${BASH_SOURCE[0]}" "$@"
fi

# mkarchiso refuse de s'exécuter sans HOME/utilisateur post-sudo correct
export SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-$(date +%s)}"

# --------------------------------------------------------------------------
# 1. Copie de travail du profil
# --------------------------------------------------------------------------
step "Préparation du profil dans $WORK_ROOT"
rm -rf -- "$WORK_ROOT"
mkdir -p -- "$WORK_ROOT" "$OUT_DIR"
cp -a -- "$PROFILE_SRC" "$WORK_ROOT/profile"
PROFILE="$WORK_ROOT/profile"
ok "Profil copié"

# --------------------------------------------------------------------------
# 2. Configuration Archel (Hyprland, SDDM)
# --------------------------------------------------------------------------
step "Injection de la configuration Archel dans l'airootfs"

# Tout config/<app>/ est un sous-dossier de ~/.config (sauf sddm, géré plus bas).
# On copie de vrais fichiers : l'ISO ne doit dépendre d'aucun chemin du dépôt.
mkdir -p "$PROFILE/airootfs/etc/skel/.config"
for src in "$REPO_ROOT"/config/*/; do
    name="$(basename -- "$src")"
    [ "$name" = "sddm" ] && continue
    rm -rf "$PROFILE/airootfs/etc/skel/.config/$name"
    cp -a "$src" "$PROFILE/airootfs/etc/skel/.config/$name"
    ok "~/.config/$name"
done

mkdir -p "$PROFILE/airootfs/usr/share/sddm/themes"
rm -rf "$PROFILE/airootfs/usr/share/sddm/themes/archel"
cp -a "$REPO_ROOT/config/sddm/themes/archel" "$PROFILE/airootfs/usr/share/sddm/themes/archel"

mkdir -p "$PROFILE/airootfs/etc/sddm.conf.d"
cp -a "$REPO_ROOT/config/sddm/sddm.conf.d/." "$PROFILE/airootfs/etc/sddm.conf.d/"

# L'installateur embarqué, utilisable depuis le live : sudo archel-install-os
install -Dm755 "$REPO_ROOT/install-os-config.sh" "$PROFILE/airootfs/usr/local/bin/archel-install-os"

# Thème GRUB : embarqué pour que install-os-config.sh l'installe sur le disque.
if [ -f "$GRUB_THEME_SRC/theme.txt" ]; then
    install -d "$PROFILE/airootfs/usr/share/archel/grub-theme"
    rsync -a --delete \
        --exclude='.git' --exclude='readme.md' --exclude='setup.sh' \
        "$GRUB_THEME_SRC/" "$PROFILE/airootfs/usr/share/archel/grub-theme/"
    printf '%s\n' "$GRUB_THEME_NAME" > "$PROFILE/airootfs/usr/share/archel/grub-theme-name"
    ok "thème GRUB « $GRUB_THEME_NAME » embarqué"
else
    warn "pas de theme.txt dans $GRUB_THEME_SRC : thème GRUB ignoré"
fi

ok "thème SDDM, sddm.conf.d et installateur copiés"

# --------------------------------------------------------------------------
# 3. Utilisateur et session du live
# --------------------------------------------------------------------------
step "Configuration du live (utilisateur $LIVE_USER, autologin Hyprland)"

cat > "$PROFILE/airootfs/etc/sddm.conf.d/90-live-autologin.conf" <<EOF
[Autologin]
User=$LIVE_USER
Session=hyprland
Relogin=false
EOF

sed -i \
    -e "s|ARCHEL_LIVE_USER|$LIVE_USER|g" \
    -e "s|ARCHEL_LIVE_PASSWORD|$LIVE_PASSWORD|g" \
    "$PROFILE/airootfs/etc/pacman.d/hooks/zz-archel-create-user.hook"
ok "Autologin et hook de création d'utilisateur prêts"

# --------------------------------------------------------------------------
# 4. Construction de l'ISO
# --------------------------------------------------------------------------
step "Construction de l'ISO (peut durer 20 à 60 minutes)"
mkarchiso -v -w "$WORK_ROOT/mkarchiso" -o "$OUT_DIR" "$PROFILE"

step "Terminé"
ls -lh "$OUT_DIR"/*.iso
ok "ISO générée dans $OUT_DIR"
echo
echo "Tester l'ISO dans QEMU (UEFI) :"
echo "  sudo run_archiso -u -i $OUT_DIR/*.iso"
echo "Copier sur une clé USB :"
echo "  sudo dd if=$OUT_DIR/*.iso of=/dev/sdX bs=4M status=progress oflag=sync"
