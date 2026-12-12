#!/bin/bash
# Applique le thème SDDM "archel" amélioré (login page) + le curseur Bibata-Modern-Ice.
# À lancer depuis un terminal :  sudo bash ~/apply-sddm-archel.sh
set -euo pipefail

USER_HOME="$(getent passwd "${SUDO_USER:-axel}" | cut -d: -f6)"
SRC="$USER_HOME/sddm-archel"
THEME_DIR=/usr/share/sddm/themes/archel
CONF=/etc/sddm.conf.d/00-archel.conf
BIBATA_TARBALL="$USER_HOME/Downloads/Bibata-Modern-Ice.tar.xz"

echo "==> 1/5 Sauvegarde + installation du thème archel dans $THEME_DIR"
mkdir -p "$THEME_DIR"
if [ -f "$THEME_DIR/Main.qml" ] && [ ! -f "$THEME_DIR/Main.qml.bak" ]; then
    cp -a "$THEME_DIR/Main.qml" "$THEME_DIR/Main.qml.bak"
    echo "    (ancien Main.qml sauvegardé dans Main.qml.bak)"
fi
install -Dm644 "$SRC/Main.qml" "$THEME_DIR/Main.qml"
install -Dm644 "$SRC/theme.conf" "$THEME_DIR/theme.conf"

echo "==> 2/5 Configuration X11 : layouts clavier fr,us (switch AZERTY/QWERTY du greeter)"
mkdir -p /etc/X11/xorg.conf.d
install -Dm644 "$SRC/00-keyboard.conf" /etc/X11/xorg.conf.d/00-keyboard.conf

echo "==> 3/5 Installation du curseur Bibata-Modern-Ice dans /usr/share/icons"
if [ ! -d /usr/share/icons/Bibata-Modern-Ice ]; then
    tmp="$(mktemp -d)"
    tar -xJf "$BIBATA_TARBALL" -C "$tmp"
    cp -a "$tmp/Bibata-Modern-Ice" /usr/share/icons/
    rm -rf "$tmp"
    gtk-update-icon-cache -q /usr/share/icons 2>/dev/null || true
else
    echo "    (déjà installé)"
fi

echo "==> 4/5 Écriture de la config $CONF"
cat > "$CONF" <<'EOF'
[General]
HideUsers=false
Numlock=on

[Theme]
Current=archel
CursorTheme=Bibata-Modern-Ice
Font=Noto Sans
EOF

echo "==> 5/5 Rafraîchissement du cache des polices"
fc-cache -f >/dev/null 2>&1 || true

echo
echo "OK — thème installé. Redémarre la machine (ou 'sudo systemctl restart sddm')"
echo "pour voir la nouvelle page de login (switch AZERTY/QWERTY en bas à gauche,"
echo "et message affiché quand le compte est verrouillé après plusieurs échecs)."
