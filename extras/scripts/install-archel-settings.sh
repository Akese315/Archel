#!/bin/bash
# Installe Archel-settings (Akese315/Archel-settings) sur ce PC.
# Usage : ./install-archel-settings.sh   (sudo demandé pour pacman + install)
set -e

SRC="$HOME/Projects/Archel-settings"
cd "$SRC"

echo "==> 1/4 Installation des dependances de build"
sudo pacman -Sy
sudo pacman -S --needed --noconfirm rust cargo base-devel qt6-base qt6-declarative qt6-tools

echo "==> 2/4 Compilation release (archel + archel-privileged) — peut prendre plusieurs minutes"
QMAKE=/usr/bin/qmake6 cargo build --release -p archel -p archel-privileged

echo "==> 3/4 Installation des binaires et fichiers systeme"
sudo install -Dm755 target/release/archel /usr/bin/archel
sudo install -Dm755 target/release/archel-privileged /usr/bin/archel-privileged
sudo install -Dm644 extras/archel.desktop /usr/share/applications/archel.desktop
sudo install -Dm644 policy/org.archel.privileged.policy /usr/share/polkit-1/actions/org.archel.privileged.policy

echo "==> 4/4 Verification"
archel --help | head -5
ls -la /usr/bin/archel /usr/bin/archel-privileged /usr/share/applications/archel.desktop /usr/share/polkit-1/actions/org.archel.privileged.policy

echo "OK — 'archel settings' (GUI) et 'archel --help' (CLI) sont prets."
