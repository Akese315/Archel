# Archel

Configuration personnelle d’un environnement Arch Linux basé sur Hyprland, avec un thème SDDM assorti.

Le dépôt contient :

- une configuration Hyprland modulaire en Lua ;
- un thème SDDM nommé `archel` ;
- un profil Archiso complet (`archiso/`) qui construit une image ISO live
  d'Archel, installable avec `install-os-config.sh` ;
- des scripts pour préparer un système installé depuis un environnement live Arch ;
- un script pour copier la configuration dans l’arborescence `airootfs` d’un projet Archiso.

## Structure

```text
config/
├── hypr/
│   ├── hyprland.lua
│   ├── hyprlock.conf
│   ├── hyprpaper.conf
│   ├── modules/       # Programmes, raccourcis, apparence, écrans, règles...
│   └── wallpapers/
├── waybar/            # barre d'état
├── rofi/  wlogout/    # lanceur et menu de session
├── kitty/             # terminal
├── zed/  Thunar/  gtk-3.0/
└── sddm/
    ├── sddm.conf.d/   # Configuration du greeter SDDM
    └── themes/archel/ # Thème SDDM et ses fonds d’écran

applications/          # entrées de menu (.desktop) personnelles
link-config.sh         # importe / lie ces configurations avec ~/.config

archiso/
├── build.sh           # construit l'ISO Archel (mkarchiso)
└── profile/           # profil Archiso (airootfs, paquets, démarrage)
```

## Prérequis

Pour utiliser la configuration :

- une installation Arch Linux démarrée en UEFI ;
- Hyprland, SDDM et NetworkManager installés ;
- les programmes utilisés par la configuration : Kitty, Dolphin, Firefox, Waybar,
  `nm-applet`, Hyprpaper, Hyprlock et un lanceur comme Rofi ou Wofi ;
- `rsync`, `genfstab`, `arch-chroot`, `grub-install` et `grub-mkconfig` pour le
  script d’installation du système.

Les commandes et paquets exacts peuvent dépendre de l’image Archiso utilisée.

## Configurations versionnées et liens

Seule une partie de `~/.config` est versionnée — la configuration déclarative,
pas les profils d'application ni les secrets :

| Versionné | Exclu (et pourquoi) |
| --- | --- |
| `hypr`, `waybar`, `rofi`, `kitty`, `wlogout`, `zed`, `Thunar`, `gtk-3.0` | `mozilla` (profil navigateur, 442 Mo) |
| `applications/*.desktop` (lanceurs perso) | `netbird` (tokens, profil) |
| `config/sddm` (thème + greeter) | `opencode` (état, auth, skills) |

`link-config.sh` gère les deux sens :

```bash
./link-config.sh            # sauvegarde puis lie ~/.config/<app> -> config/<app>
./link-config.sh  --theme   # idem + thème SDDM et /etc/sddm.conf.d (sudo)
./link-config.sh  status    # état des liens
./link-config.sh  import    # importe la config du système vers le dépôt
./link-config.sh  unlink    # retire les liens et restaure les sauvegardes
```

Après `link`, modifier `~/.config/hypr` revient à modifier le dépôt : un
`git diff` montre directement les changements de configuration.

**On lie des dossiers, jamais des fichiers.** L'outil `archel` réécrit ses
fichiers via `tmp` + `rename` (`crates/archel-core/src/hyprland/mod.rs`) : un
lien de fichier serait remplacé par un fichier ordinaire, alors qu'un lien de
dossier continue de fonctionner. Ses sauvegardes `*.bak-*` (5 par fichier au
plus) sont ignorées par git.

L'ISO, elle, embarque de **vraies copies** (`build.sh` parcourt `config/*/` et
les copie dans `/etc/skel/.config`) : elle ne dépend d'aucun chemin du dépôt.
Les `applications/*.desktop` ne sont pas injectées dans l'ISO (elles pointent
vers des AppImage de `~/Applications`).

## Image ISO Archiso

Le dépôt contient un profil Archiso complet dans `archiso/` :

```text
archiso/
├── build.sh          # construit l'ISO avec mkarchiso
└── profile/          # profil Archiso
    ├── profiledef.sh     # nom, label, bootmodes, permissions
    ├── packages.x86_64   # paquets officiels uniquement (aucun AUR)
    ├── pacman.conf
    ├── bootstrap_packages
    ├── airootfs/         # utilisateur live, SDDM, NetworkManager, motd…
    ├── efiboot/  grub/  syslinux/
```

L'image produite est un Arch Linux live complet :

- Hyprland, SDDM (thème `archel`), Waybar, Kitty, Dolphin, Firefox,
  Rofi/Wofi, Zed, NetworkManager (avec Bluetooth via `bluez`/`bluez-utils`),
  PipeWire, Papirus, polices Noto et JetBrains Mono ;
- les outils d'installation et de secours de l'ISO Arch (parted, gdisk,
  rsync, arch-install-scripts, grub, efibootmgr…) ;
- l'utilisateur du live est créé pendant la construction par
  `airootfs/etc/pacman.d/hooks/zz-archel-create-user.hook` ;
- au démarrage : SDDM en autologin sur tty1 (session Hyprland), console root
  de secours sur tty2 ;
- `archel-install-os` est embarqué dans `/usr/local/bin` : c'est une copie de
  `install-os-config.sh` prête à l'emploi sur le live ;
- le thème GRUB (`~/Programmation/grub-theme`, « scifi » par défaut) est embarqué
  dans `/usr/share/archel/grub-theme` et installé sur le disque par
  `archel-install-os`. Le menu de l'ISO, lui, reste systemd-boot (UEFI) et
  syslinux (BIOS).

### Construire l'ISO

Prérequis : le paquet `archiso` (`sudo pacman -S archiso`) et environ
15 Gio d'espace libre pour le dossier de travail.

```bash
./archiso/build.sh
# ISO générée dans archiso/out/
```

Le script copie le profil dans un dossier de travail, y injecte `config/hypr`,
le thème SDDM et `install-os-config.sh`, puis lance `mkarchiso` (via sudo).

Variables d'environnement facultatives :

| Variable | Défaut | Rôle |
| --- | --- | --- |
| `ARCHEL_USER` | `axel` | utilisateur du système live |
| `ARCHEL_PASSWORD` | `archel` | mot de passe du live |
| `ARCHEL_OUT` | `archiso/out` | dossier de sortie de l'ISO |
| `ARCHEL_WORK` | `/var/tmp/archel-archiso-work` | dossier de travail |
| `ARCHEL_GRUB_THEME` | `~/Programmation/grub-theme` | dépôt du thème GRUB embarqué |
| `ARCHEL_GRUB_THEME_NAME` | `scifi` | nom du thème installé sur le disque |

Exemple : `ARCHEL_USER=axel ARCHEL_PASSWORD=monmotdepasse ./archiso/build.sh`

### Tester et graver

Pour le test dans une VM, `run_archiso` a besoin de `qemu-desktop` : il fournit
`qemu-system-x86_64`, le module d'affichage SDL utilisé par défaut et les
firmware UEFI `edk2-ovmf` (référencés par `run_archiso -u`). `qemu-base` seul ne
suffit pas : il n'embarque ni interface graphique SDL/GTK ni audio PulseAudio.

```bash
sudo pacman -S --needed qemu-desktop   # archiso doit déjà être installé

# QEMU, démarrage UEFI
sudo run_archiso -u -i archiso/out/archel-*.iso

# clé USB (remplacer sdX par le bon périphérique !)
sudo dd if=archiso/out/archel-*.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

Depuis le live : partitionner (`cfdisk`, `parted`…), monter la racine sur
`/mnt` et l'ESP sur `/mnt/boot/efi`, puis lancer `sudo archel-install-os`
(voir la section suivante).

### Installation dans un projet Archiso existant

`install-sddm-config.sh` reste utilisable pour copier la configuration dans une
arborescence Archiso contenant `airootfs` :

```text
projet-archiso/
├── airootfs/
└── Archel/
```

Depuis le dossier `Archel` :

```bash
chmod +x install-sddm-config.sh
./install-sddm-config.sh
```

Le script copie ensuite :

- `config/hypr` vers `airootfs/etc/skel/.config/hypr` ;
- le thème SDDM vers `airootfs/usr/share/sddm/themes/archel` ;
- la configuration SDDM vers `airootfs/etc/sddm.conf.d`.

Après cette étape, reconstruisez votre image Archiso avec votre outil habituel.

## Installation sur un système monté

`install-os-config.sh` transforme un système Arch préparé sur `/mnt` en
installation démarrable. Depuis un environnement live Arch, montez d’abord la
partition racine et la partition EFI :

```bash
mount /dev/sdX2 /mnt
mkdir -p /mnt/boot/efi
mount /dev/sdX1 /mnt/boot/efi
```

Puis exécutez le script depuis le live :

```bash
chmod +x install-os-config.sh
sudo ./install-os-config.sh
```

Le script doit être lancé en root et vérifie que `/mnt` et `/mnt/boot/efi`
sont montés. Il :

1. copie le système live vers `/mnt` avec `rsync` ;
2. nettoie les artefacts du live : autologin SDDM et root/tty2, `journald`
   volatil, veille désactivée, services `choose-mirror`, `pacman-init`,
   Hyper-V/VirtualBox/VMware, `livecd-*`, `cloud-init`, clés SSH, `machine-id`
   et caches des utilisateurs ;
3. configure la locale `fr_FR.UTF-8` (`locale-gen`) et le fuseau horaire
   `Europe/Paris` avec l'horloge matérielle en UTC ;
4. configure les comptes : `root` verrouillé (administration par `sudo`) et
   mot de passe de l'utilisateur demandé (ou via `ARCHEL_TARGET_PASSWORD`) ;
5. génère `/etc/fstab` ;
6. remplace le preset `mkinitcpio` Archiso ;
7. active SDDM, NetworkManager et Bluetooth ;
8. copie le noyau depuis `/mnt/usr/lib/modules/*/vmlinuz` vers
   `/mnt/boot/vmlinuz-linux`, puis génère les initramfs ;
9. installe GRUB en mode UEFI ;
10. copie le thème GRUB embarqué (`/usr/share/archel/grub-theme`) et règle
    `GRUB_THEME` ;
11. active la détection des systèmes Windows avec `os-prober` ;
12. génère la configuration GRUB.

Le live reste en `C.UTF-8`/UTC ; seuls les systèmes installés reçoivent
`fr_FR.UTF-8` et `Europe/Paris`.

L'utilisateur installé est celui du live (UID 1000, `axel` par défaut) et son
mot de passe est demandé à l'installation :

```bash
sudo ./install-os-config.sh
# ou, sans interaction :
sudo ARCHEL_TARGET_PASSWORD='...' ./install-os-config.sh
```

Si la copie doit être faite manuellement avant l’exécution de `mkinitcpio` :

```bash
cp /mnt/usr/lib/modules/*/vmlinuz /mnt/boot/vmlinuz-linux
```

Un journal complet est écrit dans `/var/log/install.log`. Une fois l’installation
terminée :

```bash
umount -R /mnt
poweroff
```

Retirez ensuite le support live avant de redémarrer.

## Personnalisation

Les programmes lancés par défaut sont définis dans
`config/hypr/modules/programs.lua`. Les services démarrés avec Hyprland sont
définis dans `config/hypr/modules/autostart.lua`.

Les écrans, raccourcis, règles, entrées et apparences sont séparés dans les
autres modules du dossier `config/hypr/modules`. Le fond et les couleurs du
thème SDDM sont configurés dans `config/sddm/themes/archel/theme.conf`.

## Attention

Les scripts modifient ou remplacent des fichiers du système cible, notamment
`/etc/fstab`, le preset `mkinitcpio`, la configuration GRUB et les fichiers de
configuration copiés dans `airootfs`. Vérifiez les périphériques `/dev/sdX1` et
`/dev/sdX2` avant toute exécution.

## Licence

Le thème SDDM indique une licence GPL-3.0-or-later.