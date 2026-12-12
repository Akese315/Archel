# Archel Media — Waybar

Widget compact pour Spotify / VLC, assorti au thème anthracite-lavande d'Archel.

## Fonctionnement

- `playerctl` pilote les lecteurs via MPRIS.
- `parec` récupère le flux de sortie audio PipeWire-Pulse.
- NumPy calcule une FFT sur le signal capturé.
- Waybar affiche les informations et les barres du spectre.
- Le sélecteur ouvre Rofi et permet de choisir Spotify ou VLC.

Le spectre représente le **son de la sortie audio par défaut**, pas nécessairement le flux isolé d'un lecteur si plusieurs applications jouent simultanément.

## Dépendances (Arch Linux)

```bash
sudo pacman -S playerctl pipewire-pulse libpulse python-numpy rofi
```

Spotify et VLC doivent être lancés avec leur interface MPRIS disponible. Vérifier avec :

```bash
playerctl -l
pactl get-default-sink
```

`parec` doit pouvoir accéder à `@DEFAULT_MONITOR@`. Si le spectre reste plat, vérifier :

```bash
pactl list short sources
```

et vérifier que la source monitor du sink par défaut est disponible.

## Installation

Copier `scripts/media.py` dans `~/.config/waybar/scripts/` :

```bash
mkdir -p ~/.config/waybar/scripts
cp scripts/media.py ~/.config/waybar/scripts/media.py
chmod +x ~/.config/waybar/scripts/media.py
```

Ajouter les cinq entrées de `waybar/media-modules.jsonc` à la configuration Waybar existante, sans remplacer les autres modules.

Ajouter le contenu de `waybar/style.css` au CSS Waybar.

Placer les modules dans `modules-center` (ou `modules-left` selon la disposition souhaitée). Le module `custom/media-info` est un processus persistant ; ne pas lui ajouter `interval`.

Redémarrer Waybar :

```bash
pkill waybar
waybar
```

## Spotify / VLC en arrière-plan

Si aucun lecteur MPRIS n'est détecté, le widget lance automatiquement Spotify
(ou VLC en secours, avec un cooldown de 60 s). La fenêtre du lecteur est
toujours envoyée sur le **workspace 9** (silencieux) par une windowrule dans
`~/.config/hypr/modules/rules.lua` :

```lua
hl.window_rule({
    match = { class = "^(Spotify|vlc)$" },
    workspace = "9 silent",
})
```

Le processus tourne normalement (MPRIS actif, spectre fonctionnel), mais
aucune fenêtre n'apparaît à l'écran — même si on lance Spotify à la main.
Pour voir le lecteur : aller sur le workspace 9.

## Notes

- Les boutons précédent / lecture-pause / suivant sont des modules séparés : chacun possède sa propre zone cliquable.
- Le chevron ouvre un menu Rofi. Si Rofi n'est pas installé, le script fait défiler les lecteurs MPRIS détectés.
- Le module d'information affiche le titre, l'artiste et le spectre. La pochette n'est pas incluse dans cette première version pour garder le widget discret.
- Pour le rendu Pango, le module `custom/media-info` utilise `escape: false`.
