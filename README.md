# Archel

Configuration personnelle d’un environnement Arch Linux basé sur **Hyprland**
(barre Waybar, notifications Mako, lanceur Rofi, SDDM assorti), pensée pour être
déployée en une commande sur une nouvelle machine — portable comme tour de bureau.

## Démarrage rapide sur une nouvelle machine

```bash
# 1. Récupérer le dépôt
git clone https://github.com/Akese315/Archel.git ~/Projects/Archel
cd ~/Projects/Archel

# 2. Tout installer (paquets + config utilisateur + config système)
./install.sh --all

# 3. Se déconnecter / reconnecter
```

`--all` enchaîne :

1. `pacman` (+ AUR via `yay` si présent) avec `packages/pacman.txt` et `packages/aur.txt` ;
2. la copie de `config/*` et `bin/*` vers `~/.config` et `~/bin`, avec sauvegarde
   horodatée dans `~/.config-backup-AAAAMMJJ-HHMMSS/` ;
3. l’installation système (SDDM + clavier X11) via `sudo`.

### Options

| Commande | Effet |
|---|---|
| `./install.sh` | Config utilisateur seulement (sûr, sans sudo) |
| `./install.sh --user` | Identique |
| `./install.sh --packages` | Paquets pacman/AUR uniquement |
| `./install.sh --system` | SDDM + clavier X11 (sudo) |
| `./install.sh --all` | Les trois |
| `./install.sh --all --enable-sddm` | Idem + active SDDM au démarrage |
| `./install.sh --dry-run` | Simulation : affiche ce qui serait modifié |

### Spécificités de chaque machine

Les fichiers suivants ne sont **jamais écrasés** par l’installateur :

- `~/.config/hypr/modules/local.lua` — surcharges locales (écrans, etc.).
  Un modèle est fourni : `config/hypr/modules/local.lua.example`.
- `~/.config/hypr/modules/archel.lua` — bloc généré par l’application `archel`.

Sur le PC tour, copie le modèle puis adapte les noms de sortie donnés par
`hyprctl monitors` :

```bash
cp ~/.config/hypr/modules/local.lua.example ~/.config/hypr/modules/local.lua
$EDITOR ~/.config/hypr/modules/local.lua
```

L’installateur remplace aussi les chemins `/home/axel` codés en dur par le home
du compte courant, si celui-ci diffère.

## Ce que contient le dépôt

```text
config/
├── hypr/            # Hyprland modulaire en Lua + hyprlock/hypridle/hyprpaper
│   ├── hyprland.lua
│   ├── hyprlock.conf
│   ├── hypridle.conf
│   ├── hyprpaper.conf
│   ├── modules/     # programmes, raccourcis, apparence, écrans, règles…
│   └── wallpapers/
├── waybar/          # config + style + scripts (repli OLED, widget média)
├── mako/            # daemon de notifications
├── rofi/            # lanceur (thème pastel)
├── wlogout/         # menu d’extinction
├── kitty/           # terminal
├── gtk-3.0/ gtk-4.0/# thème GTK
├── sddm/            # greeter + thème `archel`
└── x11/             # clavier AZERTY/QWERTY du greeter

bin/                 # scripts luminosité, volume, powermenu, Spotify
packages/            # listes pacman.txt et aur.txt
extras/              # scripts d’installation optionnels, widget média, service llama
install.sh           # déploiement sur une machine installée
install-sddm-config.sh  # déploiement dans une arborescence Archiso (airootfs)
install-os-config.sh    # installation du système depuis un live Arch
```

## Mise à jour

Après une modification de la config dans `~/.config`, copie-la dans le dépôt puis
redéploie :

```bash
cd ~/Projects/Archel
# … copier les fichiers modifiés dans config/ …
./install.sh --user --dry-run   # vérifier
./install.sh --user             # appliquer
git add -A && git commit -m "…" && git push
```

## Ce qui n’est volontairement pas versionné

- secrets et clés (`~/.ssh`, `private.key`, `create_axel_key.sh`) ;
- état des applications (`discord/`, `google-chrome/`, `dconf/`, caches…) ;
- fichiers générés : `config-active.json`, `.mode`, `.waybar-*.lock`,
  `modules/archel.lua`, `modules/local.lua`, `__pycache__`, sauvegardes `*.bak`.

## Installation dans un projet Archiso

`install-sddm-config.sh` copie `config/hypr`, `config/x11`, la configuration SDDM
et le thème dans une arborescence `airootfs` :

```text
projet-archiso/
├── airootfs/
└── Archel/
```

```bash
./install-sddm-config.sh
```

## Installation du système depuis un live Arch

`install-os-config.sh` transforme un système Arch préparé sur `/mnt` en
installation démarrable (rsync, fstab, mkinitcpio, GRUB UEFI, os-prober).
Monter d’abord la racine et l’ESP :

```bash
mount /dev/sdX2 /mnt
mkdir -p /mnt/boot/efi
mount /dev/sdX1 /mnt/boot/efi
sudo ./install-os-config.sh
```

Un journal complet est écrit dans `/var/log/install.log`.

## Extras

Voir `extras/README.md` : installation d’Archel-settings, correctifs GRUB/polkit,
droits J-Link/ST-Link, scripts Discord/Steam/Spotify, widget média Waybar.

## Attention

`install.sh --system` remplace le thème SDDM et la configuration clavier du
greeter ; `install.sh --all` installe des paquets et peut activer SDDM. Vérifie
les options et fais un `--dry-run` avant la première exécution sur une machine
de production.

## Licence

Le thème SDDM indique une licence GPL-3.0-or-later.
