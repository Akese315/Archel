#!/usr/bin/env bash
# À exécuter UNE SEULE FOIS avec les droits root :
#     sudo bash ~/bin/setup-backlight.sh
# Donne au groupe "video" l'écriture sur le rétroéclairage, comme ça
# ~/bin/brightness.sh fonctionne sans mot de passe (après relogin / newgrp video).
set -e
if [ "$(id -u)" -ne 0 ]; then
    echo "Lance-moi avec sudo : sudo bash $0" >&2
    exit 1
fi

TARGET_USER="${SUDO_USER:-axel}"
usermod -aG video "$TARGET_USER"

cat > /etc/udev/rules.d/90-backlight.rules <<'EOF'
ACTION=="add", SUBSYSTEM=="backlight", RUN+="/bin/chgrp video /sys/class/backlight/%k/brightness /sys/class/backlight/%k/bl_power", RUN+="/bin/chmod g+w /sys/class/backlight/%k/brightness"
EOF

udevadm control --reload-rules
udevadm trigger --subsystem-match=backlight

echo "OK. Déconnecte-toi puis reconnecte-toi (ou tape 'newgrp video') pour activer le groupe."
echo "Ensuite ~/bin/brightness.sh up/down fonctionnera sans mot de passe."
