#!/bin/bash
# Accès utilisateur au J-Link (nRF5340 DK) sans mise à jour système.
# Usage : sudo bash ~/fix-udev-jlink.sh
set -euo pipefail
USER_NAME="${SUDO_USER:-axel}"
USER_HOME="$(getent passwd "$USER_NAME" | cut -d: -f6)"

tmp="$(mktemp)"
# uucp pour l'accès persistant + uaccess pour l'accès immédiat à la session active
sed -e 's/GROUP="dialout"/GROUP="uucp", TAG+="uaccess"/' \
    "$USER_HOME/.local/opt/jlink/99-jlink.rules" > "$tmp"
install -Dm644 "$tmp" /etc/udev/rules.d/99-jlink.rules
rm -f "$tmp"

getent group uucp >/dev/null || groupadd uucp
usermod -aG uucp "$USER_NAME"

udevadm control --reload-rules
udevadm trigger --action=add --subsystem-match=usb

echo "OK. Débranche/rebranche la carte nRF5340 puis teste :"
echo "  nrfutil device device-info"
