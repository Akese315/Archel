#!/bin/bash
# Installation des droits d'accès matériel (J-Link, ST-Link) + outils de flash.
# À lancer une seule fois avec : sudo bash ~/setup-embedded-sudo.sh
set -euo pipefail

USER_NAME="${SUDO_USER:-axel}"
USER_HOME="$(getent passwd "$USER_NAME" | cut -d: -f6)"

echo "==> 1/5 Nettoyage des Include orphelins de /etc/pacman.conf"
cp -a /etc/pacman.conf /etc/pacman.conf.bak.$(date +%Y%m%d%H%M%S)
python3 - <<'PY'
import re
p = "/etc/pacman.conf"
lines = open(p).read().splitlines(True)
out = []
prev_testing = False
for line in lines:
    if re.match(r"^#\[(core|extra|multilib)-testing\]\s*$", line):
        prev_testing = True
    elif prev_testing and line.startswith("Include ="):
        line = "#" + line
        prev_testing = False
    elif line.strip():
        prev_testing = False
    out.append(line)
open(p, "w").writelines(out)
PY
echo "    OK"

echo "==> 2/5 Mise à jour Arch + installation openocd + stlink"
# Arch impose une mise à jour complète avant d'installer (pas de partial upgrade).
pacman -Syu --needed --noconfirm openocd stlink

echo "==> 3/5 Règles udev SEGGER J-Link (copie locale -> /etc)"
tmp_rules="$(mktemp)"
sed 's/GROUP="dialout"/GROUP="uucp"/' "$USER_HOME/.local/opt/jlink/99-jlink.rules" > "$tmp_rules"
install -Dm644 "$tmp_rules" /etc/udev/rules.d/99-jlink.rules
rm -f "$tmp_rules"

echo "==> 4/5 Groupe série uucp pour $USER_NAME"
getent group uucp >/dev/null || groupadd uucp
usermod -aG uucp "$USER_NAME"

echo "==> 5/5 Rechargement udev"
udevadm control --reload-rules
udevadm trigger

echo
echo "Terminé. Déconnecte/reconnecte la session (ou 'newgrp uucp') pour le groupe."
echo "Branche la carte puis vérifie avec : nrfutil device list   /   st-info --probe"
