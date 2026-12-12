#!/bin/bash
# Installe Discord (dépôt extra) et Steam (dépôt multilib) en natif Arch.
set -e

echo "==> 1/3 Activation du dépôt multilib (nécessaire pour Steam, paquets 32 bits)"
sudo sed -i 's/^#\[multilib\]/[multilib]/; s/^#Include = \/etc\/pacman.d\/mirrorlist/Include = \/etc\/pacman.d\/mirrorlist/' /etc/pacman.conf
grep -A1 '^\[multilib\]' /etc/pacman.conf

echo "==> 2/3 Mise à jour des bases + installation"
sudo pacman -Syu --noconfirm
sudo pacman -S --needed --noconfirm discord steam lib32-systemd 2>/dev/null || sudo pacman -S --needed --noconfirm discord steam

echo "==> 3/3 Vérification"
which discord steam
echo "OK — lance 'discord' ou 'steam' depuis ton menu d'applications."
