#!/bin/bash
# Installe le système live sur le disque monté sur /mnt (ESP montée sur /mnt/boot/efi).
# Usage : mount /dev/sdX2 /mnt ; mkdir -p /mnt/boot/efi ; mount /dev/sdX1 /mnt/boot/efi ; install.sh
#
# Le mot de passe de l'utilisateur cible est demandé interactivement, ou fourni
# via ARCHEL_TARGET_PASSWORD (installation non interactive) :
#   sudo ARCHEL_TARGET_PASSWORD='...' ./install-os-config.sh

set -eE

LOG="/var/log/install.log"
TOTAL=12
CURRENT_STEP="initialisation"

# --- Affichage -------------------------------------------------------------
BLUE=$'\e[1;34m'; GREEN=$'\e[1;32m'; YELLOW=$'\e[1;33m'; RED=$'\e[1;31m'; RESET=$'\e[0m'

step() {  # step <numéro> <description>
    CURRENT_STEP="$2"
    echo
    echo "${BLUE}[$1/$TOTAL]${RESET} $2..."
}
ok()   { echo "${GREEN}  ✔ $*${RESET}"; }
info() { echo "  → $*"; }
warn() { echo "${YELLOW}  ⚠ $*${RESET}"; }

# --- Gestion des erreurs ---------------------------------------------------
on_error() {
    local code=$? line=$1 cmd=$2
    echo
    echo "${RED}✘ ERREUR pendant l'étape : ${CURRENT_STEP}${RESET}"
    echo "${RED}  Ligne    : ${line}${RESET}"
    echo "${RED}  Commande : ${cmd}${RESET}"
    echo "${RED}  Code     : ${code}${RESET}"
    echo "${RED}  Journal complet : ${LOG}${RESET}"
    echo "${RED}Installation interrompue.${RESET}"
    exit "$code"
}
trap 'on_error $LINENO "$BASH_COMMAND"' ERR

# --- Journal : tout ce qui s'affiche est aussi écrit dans $LOG -------------
exec > >(tee -a "$LOG") 2>&1

echo "=== Installation démarrée le $(date '+%Y-%m-%d %H:%M:%S') ==="

# --- 0. Vérifications préalables ------------------------------------------
CURRENT_STEP="vérifications préalables"
echo
echo "${BLUE}[0/$TOTAL]${RESET} Vérifications préalables..."

[ "$(id -u)" -eq 0 ] || { echo "${RED}✘ Ce script doit être lancé en root.${RESET}"; exit 1; }

mountpoint -q /mnt || { echo "${RED}✘ /mnt n'est pas monté (partition racine).${RESET}"; exit 1; }
ok "/mnt est monté ($(findmnt -no SOURCE /mnt))"

mountpoint -q /mnt/boot/efi || { echo "${RED}✘ /mnt/boot/efi n'est pas monté (partition EFI).${RESET}"; exit 1; }
ok "/mnt/boot/efi est monté ($(findmnt -no SOURCE /mnt/boot/efi))"

[ -d /sys/firmware/efi ] || warn "Le live n'est pas démarré en UEFI : grub-install (EFI) risque d'échouer."

if [ -f /mnt/etc/os-release ]; then
    warn "Un système semble déjà installé sur /mnt : il sera écrasé."
    warn "Ctrl+C pour annuler ; poursuite dans 10 s..."
    sleep 10
fi

# --- 1. Copie du système ---------------------------------------------------
step 1 "Copie du système vers /mnt (peut prendre plusieurs minutes)"
rc=0
rsync -aAXH --info=progress2 \
    --exclude="/dev/*" --exclude="/proc/*" --exclude="/sys/*" --exclude="/run/*" \
    --exclude="/tmp/*" --exclude="/mnt/*" --exclude="/mnt" --exclude="/etc/fstab" \
    --exclude="/boot/efi/*" \
    --exclude="/root/.zsh_history" --exclude="/home/*/.zsh_history" \
    / /mnt || rc=$?
if [ "$rc" -eq 24 ]; then
    warn "Certains fichiers ont disparu pendant la copie (code 24), sans gravité."
elif [ "$rc" -ne 0 ]; then
    echo "${RED}✘ rsync a échoué (code $rc).${RESET}"
    exit "$rc"
fi
ok "Système copié"

# --- 2. Nettoyage des artefacts du live ------------------------------------
step 2 "Nettoyage des fichiers propres au système live"

# Autologin : ne doit jamais être présent sur un système installé
rm -f  /mnt/etc/sddm.conf.d/90-live-autologin.conf
rm -rf /mnt/etc/systemd/system/getty@tty2.service.d

# Comportement du live : journaux volatils, veille/capot ignorés
rm -f  /mnt/etc/systemd/journald.conf.d/volatile-storage.conf
rm -f  /mnt/etc/systemd/logind.conf.d/do-not-suspend.conf

# Services du live et des machines virtuelles
rm -f /mnt/etc/systemd/system/pacman-init.service
rm -f /mnt/etc/systemd/system/etc-pacman.d-gnupg.mount
for unit in pacman-init.service choose-mirror.service livecd-talk.service \
            hv_fcopy_daemon.service hv_kvp_daemon.service hv_vss_daemon.service \
            vboxservice.service vmtoolsd.service vmware-vmblock-fuse.service \
            cloud-config.service cloud-final.service \
            cloud-init-local.service cloud-init-main.service cloud-init-network.service; do
    rm -f "/mnt/etc/systemd/system/multi-user.target.wants/$unit" \
          "/mnt/etc/systemd/system/cloud-init.target.wants/$unit" \
          "/mnt/etc/systemd/system/hyperv.target.wants/$unit"
done
rm -f /mnt/etc/systemd/system/sound.target.wants/livecd-alsa-unmuter.service

# Outils du live
rm -f  /mnt/usr/local/bin/archel-install-os
rm -f  /mnt/root/.automated_script.sh /mnt/root/.zlogin

# Identité propre à cette installation
: > /mnt/etc/machine-id
rm -f /mnt/etc/ssh/ssh_host_*
arch-chroot /mnt ssh-keygen -A >/dev/null 2>&1 || warn "Régénération des clés SSH impossible (openssh absent ?)."

# Caches et historiques du live
for home in /mnt/home/*/; do
    [ -d "$home" ] || continue
    rm -rf "$home/.cache" "$home/.local/share/Trash"
    rm -f  "$home/.bash_history" "$home/.zsh_history"
done

# Le fichier sudoers du live est renommé pour refléter son rôle réel
if [ -f /mnt/etc/sudoers.d/10-archel-live ]; then
    mv -f /mnt/etc/sudoers.d/10-archel-live /mnt/etc/sudoers.d/10-wheel
    chmod 0440 /mnt/etc/sudoers.d/10-wheel
fi

cat > /mnt/etc/motd << 'EOF'

  _    ____   ____ _   _ _____ _
 / \  |  _ \ / ___| | | | ____| |
/ ___ \|  _ <| |___|  _  | |___| |___
/_/   \_\_| \_\\____|_| |_|_____|_____|

  Arch Linux + Hyprland — Archel
  https://github.com/Akese315/Archel

EOF
ok "Autologins, services live, identité et caches nettoyés"

# --- 3. Locale et fuseau horaire -------------------------------------------
step 3 "Configuration de la locale et du fuseau horaire"

echo 'LANG=fr_FR.UTF-8' > /mnt/etc/locale.conf
echo 'fr_FR.UTF-8 UTF-8' > /mnt/etc/locale.gen
arch-chroot /mnt locale-gen >/dev/null
ok "Locale fr_FR.UTF-8 générée"

ln -sfn /usr/share/zoneinfo/Europe/Paris /mnt/etc/localtime
arch-chroot /mnt hwclock --systohc --utc
ok "Fuseau horaire Europe/Paris, RTC en UTC"

# --- 4. Comptes ------------------------------------------------------------
step 4 "Configuration des comptes"

# root verrouillé : l'administration passe par sudo
arch-chroot /mnt passwd -l root >/dev/null
ok "root verrouillé (administration via sudo)"

TARGET_USER="${ARCHEL_TARGET_USER:-$(getent passwd 1000 | cut -d: -f1)}"
[ -n "$TARGET_USER" ] || { echo "${RED}✘ Aucun utilisateur (UID 1000) dans le système copié.${RESET}"; exit 1; }

# L'utilisateur doit être dans wheel pour sudo
if ! arch-chroot /mnt id -nG "$TARGET_USER" | tr ' ' '\n' | grep -qx wheel; then
    arch-chroot /mnt usermod -aG wheel "$TARGET_USER"
    info "$TARGET_USER ajouté au groupe wheel"
fi

if [ -n "${ARCHEL_TARGET_PASSWORD:-}" ]; then
    printf '%s:%s\n' "$TARGET_USER" "$ARCHEL_TARGET_PASSWORD" | arch-chroot /mnt chpasswd
    ok "mot de passe de $TARGET_USER défini (ARCHEL_TARGET_PASSWORD)"
else
    while :; do
        read -rsp "  Nouveau mot de passe pour $TARGET_USER : " pass1; echo
        read -rsp "  Confirmation : " pass2; echo
        [ -n "$pass1" ] || { warn "mot de passe vide refusé"; continue; }
        [ "$pass1" = "$pass2" ] || { warn "les mots de passe ne correspondent pas"; continue; }
        printf '%s:%s\n' "$TARGET_USER" "$pass1" | arch-chroot /mnt chpasswd
        break
    done
    ok "mot de passe de $TARGET_USER défini"
fi

# --- 5. fstab --------------------------------------------------------------
step 5 "Génération du fstab"
genfstab -U /mnt > /mnt/etc/fstab
info "Contenu :"
sed 's/^/     /' /mnt/etc/fstab
ok "fstab généré"

# --- 6. Retirer la config du live (mkinitcpio) -----------------------------
step 6 "Suppression de la configuration archiso (preset mkinitcpio)"
rm -f /mnt/etc/mkinitcpio.conf.d/archiso.conf
cat > /mnt/etc/mkinitcpio.d/linux.preset << 'EOF'
ALL_config="/etc/mkinitcpio.conf"
ALL_kver="/boot/vmlinuz-linux"
PRESETS=('default' 'fallback')
default_image="/boot/initramfs-linux.img"
fallback_image="/boot/initramfs-linux-fallback.img"
fallback_options="-S autodetect"
EOF
if grep -q 'archiso' /mnt/etc/mkinitcpio.conf; then
    warn "/etc/mkinitcpio.conf mentionne encore 'archiso' : vérifie la ligne HOOKS."
fi
ok "Preset 'linux' remplacé par le preset standard"

# --- 7. Services -----------------------------------------------------------
step 7 "Activation des services (sddm, NetworkManager, Bluetooth) et de graphical.target"
arch-chroot /mnt systemctl enable sddm NetworkManager bluetooth >/dev/null 2>&1
arch-chroot /mnt systemctl set-default graphical.target
ok "Services activés"

# --- 8. Initramfs ----------------------------------------------------------
step 8 "Installation du noyau et génération des initramfs (mkinitcpio -P)"
# Sur le live, le noyau n'est pas dans /boot du système : archiso le place sur le média (bootmnt).
if [ ! -f /mnt/boot/vmlinuz-linux ]; then
    KERNEL_SRC=""
    # 1) Le paquet linux fournit toujours /usr/lib/modules/<version>/vmlinuz (déjà copié par rsync)
    for d in /mnt/usr/lib/modules/*/; do
        if [ -f "${d}vmlinuz" ] && [ "$(cat "${d}pkgbase" 2>/dev/null)" = "linux" ]; then
            KERNEL_SRC="${d}vmlinuz"
            break
        fi
    done
    # 2) Sinon, le média live (absent si copytoram, Ventoy, etc.)
    if [ -z "$KERNEL_SRC" ]; then
        KERNEL_SRC="$(find /run/archiso/bootmnt -name vmlinuz-linux 2>/dev/null | head -n1)"
    fi
    if [ -z "$KERNEL_SRC" ]; then
        echo "${RED}✘ Noyau introuvable (ni dans /usr/lib/modules, ni sur /run/archiso/bootmnt).${RESET}"
        echo "${RED}  Solution : arch-chroot /mnt pacman -Sy linux (nécessite le réseau).${RESET}"
        exit 1
    fi
    info "Copie du noyau depuis $KERNEL_SRC"
    install -Dm644 "$KERNEL_SRC" /mnt/boot/vmlinuz-linux
fi
ok "Noyau présent : /boot/vmlinuz-linux"
arch-chroot /mnt mkinitcpio -P
[ -f /mnt/boot/initramfs-linux.img ] || { echo "${RED}✘ /boot/initramfs-linux.img est absent.${RESET}"; exit 1; }
ok "initramfs générés"

# --- 9. Installation de GRUB ----------------------------------------------
step 9 "Installation de GRUB (UEFI)"
arch-chroot /mnt grub-install --target=x86_64-efi --efi-directory=/boot/efi --bootloader-id=GRUB --removable
ok "GRUB installé sur la partition EFI"

# --- 10. Thème GRUB ---------------------------------------------------------
step 10 "Installation du thème GRUB"
THEME_ROOT="/usr/share/archel/grub-theme"
if [ -f "$THEME_ROOT/theme.txt" ]; then
    THEME_NAME="$(cat /usr/share/archel/grub-theme-name 2>/dev/null || echo archel)"
    GRUB_DIR="/mnt/boot/grub"
    [ -d "/mnt/boot/grub2" ] && GRUB_DIR="/mnt/boot/grub2"
    mkdir -p "$GRUB_DIR/themes"
    rm -rf "$GRUB_DIR/themes/$THEME_NAME"
    cp -a "$THEME_ROOT" "$GRUB_DIR/themes/$THEME_NAME"
    if grep -q '^#\?GRUB_THEME=' /mnt/etc/default/grub; then
        sed -i "s|^#\?GRUB_THEME=.*|GRUB_THEME=\"$GRUB_DIR/themes/$THEME_NAME/theme.txt\"|" /mnt/etc/default/grub
    else
        echo "GRUB_THEME=\"$GRUB_DIR/themes/$THEME_NAME/theme.txt\"" >> /mnt/etc/default/grub
    fi
    ok "Thème GRUB « $THEME_NAME » installé dans $GRUB_DIR/themes/$THEME_NAME"
else
    warn "Aucun thème GRUB embarqué ($THEME_ROOT absent) : étape ignorée."
fi

# --- 11. os-prober ---------------------------------------------------------
step 11 "Activation de os-prober (détection de Windows)"
if grep -q '^#\?GRUB_DISABLE_OS_PROBER' /mnt/etc/default/grub; then
    sed -i 's/^#\?GRUB_DISABLE_OS_PROBER=.*/GRUB_DISABLE_OS_PROBER=false/' /mnt/etc/default/grub
else
    echo 'GRUB_DISABLE_OS_PROBER=false' >> /mnt/etc/default/grub
fi
ok "GRUB_DISABLE_OS_PROBER=false"

# --- 12. grub.cfg ----------------------------------------------------------
step 12 "Génération de grub.cfg"
arch-chroot /mnt grub-mkconfig -o /boot/grub/grub.cfg
[ -s /mnt/boot/grub/grub.cfg ] || { echo "${RED}✘ /boot/grub/grub.cfg est vide ou absent.${RESET}"; exit 1; }
ok "grub.cfg généré"

# --- Fin -------------------------------------------------------------------
echo
echo "${GREEN}=== Installation terminée avec succès ===${RESET}"
echo "Journal : ${LOG}"
echo "Tu peux maintenant : umount -R /mnt ; poweroff, puis retirer l'ISO."
