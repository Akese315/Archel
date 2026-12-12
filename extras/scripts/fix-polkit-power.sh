#!/bin/bash
# Corrige l'erreur "Autorisation refusée ... démarrez un agent polkit (hyprpolkitagent)"
# dans Archel-settings (onglet Power / paquets via pkexec archel-privileged).
set -e

echo "==> 1/3 Installation de l'agent polkit Hyprland + power-profiles-daemon"
sudo pacman -Sy --noconfirm
sudo pacman -S --needed --noconfirm hyprpolkitagent power-profiles-daemon

echo "==> 2/3 Activation de power-profiles-daemon (l'onglet Power passera par D-Bus au lieu du fallback cpufreq root-only)"
sudo systemctl enable --now power-profiles-daemon
systemctl is-active power-profiles-daemon

echo "==> 3/3 Test de la chaine polkit (une fenetre d'authentification doit s'afficher)"
pkexec /usr/bin/archel-privileged dry-run && echo "POLKIT OK"

echo "==> Recharge Hyprland pour lancer hyprpolkitagent au prochain login (deja ajoute dans autostart.lua)"
echo "OK — deconnecte-toi/reconnecte-toi, puis reteste l'onglet Power dans 'archel settings'."
