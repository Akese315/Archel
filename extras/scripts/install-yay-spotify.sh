#!/bin/bash
# Installe yay (AUR helper) puis Spotify depuis l'AUR.
# Le keybind ALT+S de Hyprland lance "spotify" en natif.
set -e

echo "==> 1/3 Dependances pour builder depuis l'AUR"
sudo pacman -Sy --noconfirm
sudo pacman -S --needed --noconfirm git base-devel

echo "==> 2/3 Installation de yay-bin (précompilé, plus rapide que yay source)"
cd ~/Projects
[ -d yay-bin ] || git clone https://aur.archlinux.org/yay-bin.git
cd yay-bin
makepkg -si --noconfirm
yay --version

echo "==> 3/3 Installation de spotify depuis l'AUR"
yay -S --noconfirm spotify

echo "==> Verification"
which spotify && spotify --version 2>/dev/null | head -1
echo "OK — ALT+S dans Hyprland lancera Spotify."
