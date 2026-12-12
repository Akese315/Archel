# Archel

Configuration personnelle d’un environnement **Arch Linux + Hyprland**, pensée
pour être déployée en une commande sur une nouvelle machine (portable ou tour de
bureau) : Hyprland modulaire en Lua, Waybar, notifications Mako, lanceur Rofi,
terminal Kitty, thème GTK, greeter SDDM assorti.

Palette « pastel » partagée entre les composants : rose, pêche, menthe, ciel,
lavande et beurre.

---

## Prérequis

- Une installation **Arch Linux** à jour, en UEFI (ou une machine existante) ;
- un utilisateur **non root** avec `sudo` ;
- une connexion internet (paquets + clone) ;
- `git` et `rsync` (`sudo pacman -S git rsync`).

Rien d’autre n’est nécessaire : `install.sh` installe le reste.

---

## Installation rapide sur une nouvelle machine

```bash
# 1. Récupérer le dépôt (public, aucun compte requis)
git clone https://github.com/Akese315/Archel.git ~/Projects/Archel
cd ~/Projects/Archel

# 2. Vérifier ce qui sera fait
./install.sh --all --dry-run

# 3. Installer (paquets + config utilisateur + config système)
./install.sh --all --enable-sddm

# 4. Se déconnecter / reconnecter
```

> Si `./install.sh` répond « Permission denied » (clé USB, archive…), lance
> `bash install.sh --all`.

`--all` enchaîne trois phases :

1. **Paquets** — `pacman` avec `packages/pacman.txt`, puis les paquets AUR de
   `packages/aur.txt` si `yay` est présent ;
2. **Utilisateur** — copie de `config/*` vers `~/.config` et de `bin/*` vers
   `~/bin`, avec sauvegarde horodatée dans `~/.config-backup-AAAAMMJJ-HHMMSS/` ;
3. **Système** — thème SDDM, `sddm.conf.d`, clavier X11 du greeter (via `sudo`).

### Options de `install.sh`

| Commande | Effet |
|---|---|
| `./install.sh` | Config utilisateur seulement (sans sudo) |
| `./install.sh --user` | Identique |
| `./install.sh --packages` | Paquets pacman/AUR uniquement |
| `./install.sh --system` | SDDM + clavier X11 (sudo) |
| `./install.sh --all` | Les trois phases |
| `./install.sh --enable-sddm` | Active SDDM au démarrage |
| `./install.sh --dry-run` | Simulation : affiche les actions sans les faire |
| `./install.sh -y` | Ne pose pas de question |

### Après l’installation

```bash
hyprctl reload                     # ou déconnexion / reconnexion
pkill waybar && ~/.config/waybar/waybar-dynamic.sh &
```

Vérifications utiles :

- la barre Waybar apparaît en bas ;
- les notifications s’affichent (`notify-send test`) ;
- le son et la luminosité répondent aux touches `XF86…` ;
- SDDM affiche le thème `archel` au prochain redémarrage.

---

## Spécificités de chaque machine

Deux fichiers ne sont **jamais écrasés** par l’installateur :

| Fichier | Rôle |
|---|---|
| `~/.config/hypr/modules/local.lua` | surcharges locales (écrans, tactile…) |
| `~/.config/hypr/modules/archel.lua` | bloc généré par l’application `archel` |

Un modèle est fourni pour les écrans :

```bash
cp ~/.config/hypr/modules/local.lua.example ~/.config/hypr/modules/local.lua
hyprctl monitors                 # relever les noms (DP-1, HDMI-A-1…)
$EDITOR ~/.config/hypr/modules/local.lua
```

L’installateur remplace aussi les chemins `/home/axel` codés en dur par le home
du compte courant, si celui-ci diffère.

### Thunar

Thunar est une application **GTK3** : son apparence ne vient donc pas d’un
fichier `Thunar/`, mais de :

- `config/gtk-3.0/gtk.css` — sélecteurs `.thunar` (fond, sélection, barre d’outils…) ;
- `config/gtk-3.0/settings.ini` — thème GTK Catppuccin, icônes Papirus, police, curseur ;
- `config/gtk-3.0/bookmarks` — favoris de la barre latérale.

Ses préférences de vue (détails, colonnes, fichiers cachés) sont dans
`config/xfce4/xfconf/xfce-perchannel-xml/thunar.xml`, et son action
« Open Terminal Here » dans `config/Thunar/uca.xml`.

---

## Structure du dépôt

```text
config/
├── hypr/              # Hyprland modulaire en Lua
│   ├── hyprland.lua
│   ├── hyprlock.conf  # écran de verrouillage
│   ├── hypridle.conf  # repli OLED de la Waybar
│   ├── hyprpaper.conf # fond d’écran
│   ├── modules/       # programmes, raccourcis, apparence, écrans, règles…
│   └── wallpapers/
├── waybar/            # config + style + scripts (repli OLED, widget média)
├── mako/              # daemon de notifications
├── rofi/              # lanceur (thème pastel)
├── wlogout/           # menu d’extinction
├── kitty/             # terminal
├── gtk-3.0/ gtk-4.0/  # thème GTK (dont les accents Thunar) + favoris
├── Thunar/            # actions personnalisées du gestionnaire de fichiers
├── xfce4/             # préférences Thunar (vue, colonnes, fichiers cachés…)
├── sddm/              # greeter + thème `archel`
└── x11/               # clavier AZERTY/QWERTY du greeter

bin/                   # luminosité, volume, powermenu, Spotify
packages/              # listes pacman.txt et aur.txt
extras/                # scripts optionnels, widget média, service llama
install.sh             # déploiement sur une machine installée
install-sddm-config.sh # déploiement dans une arborescence Archiso
install-os-config.sh   # installation du système depuis un live Arch
```

---

## Mise à jour

### Du dépôt vers la machine

```bash
cd ~/Projects/Archel
git pull
./install.sh --user --dry-run
./install.sh --user
```

### De la machine vers le dépôt

Après avoir modifié un fichier dans `~/.config`, copie-le dans le dépôt :

```bash
cd ~/Projects/Archel
cp ~/.config/waybar/config config/waybar/config
git add -A
git commit -m "waybar: …"
git push
```

---

## Dépannage

| Problème | Solution |
|---|---|
| `Permission denied` sur `install.sh` | `bash install.sh --all` |
| Waybar ne démarre pas | `pkill waybar ; ~/.config/waybar/waybar-dynamic.sh` puis lire la sortie |
| Les clics Waybar CPU/RAM/réseau ne font rien | installer l’app `archel` (voir `extras/README.md`) |
| `yay` absent | installer `yay` (`extras/scripts/install-yay-spotify.sh`) ou les paquets AUR manuellement |
| SDDM n’apparaît pas au boot | `sudo systemctl enable sddm` (option `--enable-sddm`) |
| Un autre gestionnaire de session est actif | le désactiver avant d’activer SDDM |
| Écrans mal placés sur la tour | éditer `~/.config/hypr/modules/local.lua` |
| Pas de réseau après installation | `sudo systemctl enable --now NetworkManager` |

---

## Sécurité et dépôt public

- Le dépôt est **public** : il contient la configuration, pas de secrets.
- Ne jamais committer `~/.ssh`, `private.key`, `create_axel_key.sh`, ni de token.
- Les fichiers générés ou propres à une machine sont ignorés par `.gitignore` :
  `config-active.json`, `.mode`, `.waybar-*.lock`, `modules/archel.lua`,
  `modules/local.lua`, `__pycache__`, sauvegardes `*.bak`, `Thunar/accels.scm`.

---

## Archiso et installation système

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

`install-os-config.sh` transforme un système Arch préparé sur `/mnt` en
installation démarrable (rsync, fstab, mkinitcpio, GRUB UEFI, os-prober) :

```bash
mount /dev/sdX2 /mnt
mkdir -p /mnt/boot/efi
mount /dev/sdX1 /mnt/boot/efi
sudo ./install-os-config.sh
```

Journal complet : `/var/log/install.log`.

---

## Extras

Voir [`extras/README.md`](extras/README.md) : Archel-settings, correctifs
GRUB/polkit, droits J-Link/ST-Link, Discord/Steam/Spotify, widget média Waybar,
service llama.cpp.

---

## Licence

Le thème SDDM indique une licence **GPL-3.0-or-later**.
