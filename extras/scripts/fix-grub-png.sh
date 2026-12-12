#!/usr/bin/env bash
# Corrige le chargement du theme GRUB starcitizen (images PNG non appliquees)
set -euo pipefail

G=/etc/default/grub

# 1) Forcer le terminal graphique gfxterm (sinon 00_header ne genere ni
#    "insmod gfxmenu" ni "set theme=..." dans grub.cfg)
if grep -q '^GRUB_TERMINAL_OUTPUT=' "$G"; then
  sed -i 's|^GRUB_TERMINAL_OUTPUT=.*|GRUB_TERMINAL_OUTPUT=gfxterm|' "$G"
else
  sed -i 's|^#GRUB_TERMINAL_OUTPUT=.*|GRUB_TERMINAL_OUTPUT=gfxterm|' "$G"
  grep -q '^GRUB_TERMINAL_OUTPUT=gfxterm' "$G" || echo 'GRUB_TERMINAL_OUTPUT=gfxterm' >> "$G"
fi

# 2) Precharger le decodeur PNG : les .png du theme sont dans background/ et
#    buttons/, donc 00_header ne detecte pas tout seul qu'il faut "insmod png"
sed -i 's|^GRUB_PRELOAD_MODULES=.*|GRUB_PRELOAD_MODULES="part_gpt part_msdos png"|' "$G"

# 3) Resolution 1920x1080 (taille des images du theme) avec fallback auto
sed -i 's|^GRUB_GFXMODE=.*|GRUB_GFXMODE=1920x1080,auto|' "$G"

grub-mkconfig -o /boot/grub/grub.cfg

echo "=== verification du grub.cfg genere ==="
grep -nE 'insmod png|insmod gfxmenu|insmod gfxterm|set theme|terminal_output' /boot/grub/grub.cfg
