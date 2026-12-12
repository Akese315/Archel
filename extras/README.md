# Extras

Scripts et ressources **optionnels**, non déployés par `install.sh`.

## Scripts système

| Script | Rôle |
|---|---|
| `scripts/install-archel-settings.sh` | Compile et installe `archel` / `archel-privileged` depuis `~/Projects/Archel-settings` |
| `scripts/install-discord-steam.sh` | Installe Discord et Steam |
| `scripts/install-yay-spotify.sh` | Installe `yay` puis Spotify |
| `scripts/fix-polkit-power.sh` | Installe l’agent polkit Hyprland + `power-profiles-daemon` |
| `scripts/fix-grub-theme.sh` | Corrige le chemin et la copie du thème GRUB |
| `scripts/fix-grub-png.sh` | Corrige l’image de fond GRUB |
| `scripts/setup-embedded-sudo.sh` | Droits J-Link/ST-Link + udev + outils de flash |
| `scripts/fix-udev-jlink.sh` | Recharge les règles udev J-Link |
| `scripts/apply-sddm-archel.sh` | Applique rapidement le thème SDDM |

## Ressources

- `archel-media-widget/` — source du widget média Waybar (copie déployée dans
  `config/waybar/scripts/media.py`).
- `systemd/llama-qwen4.service` — service utilisateur llama.cpp (spécifique au
  modèle local ; à copier manuellement dans `~/.config/systemd/user/`).

## Sécurité

Ne jamais versionner `create_axel_key.sh`, les clés privées, jetons ou fichiers
`*.key`.
