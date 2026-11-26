# Rapport — bugs & paquets manquants sur la fresh install (à intégrer dans l'ISO Archel)

Date : 2025-11-25 — testé sur nouvelle install Arch UEFI (Hyprland + SDDM), ESP sur /boot/efi, racine sur NVMe (gpt6).

## 1. Thème GRUB cassé (bug d'installation)

**Symptôme** : au boot, thème par défaut au lieu du thème starcitizen.

**Cause racine** :
- `/etc/default/grub` contenait `GRUB_THEME="/mnt/boot/grub/themes/scifi/theme.txt"` — chemin d'un ancien montage live (`/mnt/boot` n'existe plus sur le système installé) + mauvais thème.
- Le chargeur actif (`Boot0001 "Archel"` → `EFI/Archel/grubx64.efi`) a le prefix `(,gpt6)/boot/grub` et lit donc **`/boot/grub/grub.cfg`**, or le thème n'était copié que dans `/boot/efi/grub/themes/starcitizen/`, pas dans `/boot/grub/themes/`.

**Fix appliqué** (`~/fix-grub-theme.sh`) : copier le thème dans `/boot/grub/themes/starcitizen/`, mettre `GRUB_THEME="/boot/grub/themes/starcitizen/theme.txt"`, régénérer **les deux** `grub.cfg` (`/boot/grub/` et `/boot/efi/grub/`).

**→ Pour l'ISO** : `install-os-config.sh` doit écrire le `GRUB_THEME` avec un chemin cible (pas `/mnt/...`), copier le thème dans `/boot/grub/themes/` **et** `/boot/efi/grub/themes/`, et générer le `grub.cfg` à l'endroit correspondant au prefix du `grubx64.efi` installé.

## 2. Archel-settings non déployé

**Symptôme** : pas de binaire `archel`/`archel-privileged`, pas de `archel.desktop`, pas de policy polkit `org.archel.privileged.policy`, pas de `~/.config/archel`.

**Fix** (`~/install-archel-settings.sh`) : installer `rust cargo base-devel qt6-base qt6-declarative qt6-tools`, builder `cargo build --release -p archel -p archel-privileged` (avec `QMAKE=/usr/bin/qmake6`, requis par CXX-Qt), installer dans `/usr/bin`, `.desktop` dans `/usr/share/applications/`, policy dans `/usr/share/polkit-1/actions/`.

**→ Pour l'ISO** : embarquer un binaire précompilé (ou builder à l'install) + les 3 fichiers système + dépendances dans les paquets de base.

## 3. C toolchain absente

`gcc g++ cc make cmake pkg-config` tous absents (seuls glibc/binutils présents) → impossible de builder CXX-Qt (génère du C++).

**→ Pour l'ISO** : ajouter `base-devel` (et `rust cargo`) au paquet de base.

## 4. Dépôt multilib commenté

Steam indisponible en natif (`[multilib]` commenté dans `/etc/pacman.conf` par défaut).

**→ Pour l'ISO** : décommenter `[multilib]` + `Include` dans `airootfs/etc/pacman.conf`. Discord est OK en natif (`extra`).

## 5. flatpak absent

Ni flatpak ni le remote Flathub installés.

**→ Pour l'ISO** : `pacman -S flatpak` + `flatpak remote-add --if-not-exists flathub ...`.

## 6. Touches spéciales incomplètes dans la config Hyprland

`keybinds.lua` ne gérait que luminosité (`XF86MonBrightness*`) et audio basique (`XF86AudioMute/Raise/Lower/Play`). Manquaient : `XF86AudioNext/Prev`, `XF86Sleep`, `XF86Suspend`, `XF86PowerOff` (le `~/bin/powermenu.sh` existait mais n'était bindé à rien).

**Fix** : 11 binds `XF86` dans `keybinds.lua` (veille → `systemctl suspend`, power → `powermenu.sh`).

**→ Pour l'ISO** : mettre à jour `config/hypr/modules/keybinds.lua` dans le dépôt Archel.

## 7. Luminosité nécessite sudo

Pas de règle udev backlight ni groupe `video` → `~/bin/brightness.sh` échoue sans mot de passe.

**Fix** : `sudo bash ~/bin/setup-backlight.sh` (règle udev `90-backlight.rules` + `usermod -aG video`), puis `newgrp video`.

**→ Pour l'ISO** : poser la règle udev et le groupe `video` dans `airootfs`.

## 8. Aucun agent polkit dans la session Hyprland

**Symptôme** : erreur dans Archel-settings — « Autorisation refusée pour `power set (/sys/.../scaling_governor)` — démarrez un agent polkit (hyprpolkitagent) ». `pkexec archel-privileged` échoue car aucun agent polkit n'est lancé (polkit actif, mais pas d'agent GUI dans Hyprland).

**Fix** (`~/fix-polkit-power.sh`) : `pacman -S hyprpolkitagent`, ajout de `/usr/lib/hyprpolkitagent` dans `autostart.lua`, test `pkexec archel-privileged dry-run`.

**→ Pour l'ISO** : paquet `hyprpolkitagent` + lancement dans `config/hypr/modules/autostart.lua`.

## 9. power-profiles-daemon absent

Pas de modes de puissance (performance/équilibré/économie) ; le fallback cpufreq de l'app écrit dans `/sys/.../scaling_governor` (root-only) → refus polkit.

**→ Pour l'ISO** : `pacman -S power-profiles-daemon` + `systemctl enable --now power-profiles-daemon`.

## 10. yay absent / applis AUR (Spotify…)

Spotify n'existe pas dans les dépôts officiels (que sur AUR/flatpak) ; aucun helper AUR installé.

**Fix** (`~/install-yay-spotify.sh`) : `yay-bin` depuis l'AUR puis `yay -S spotify`.

**→ Pour l'ISO** : préinstaller `yay-bin` (ou prévoir flatpak pour ces applis).

## 11. Base pacman vide en sortie d'install

Les DB `core`/`extra` n'existaient pas → `pacman -S` échouait tant que `pacman -Sy` n'avait pas été fait.

**→ Pour l'ISO** : `pacman -Sy` en première étape de tout script post-install.

## 12. Waybar — clics morts, pas de batterie, barre statique OLED, luminosité inactive (2026-11-25)

**Symptômes** :
- Clics sur CPU/RAM/réseau/audio de la waybar : rien ne se lance.
- Clic sur le launcher 󰐥 : rien.
- Aucun module batterie affiché alors que `BAT0` est présent (`/sys/class/power_supply/`).
- Barre affichée en permanence (risque burn-in sur écran OLED).
- Touches `XF86MonBrightness*` sans effet ; aucun outil de luminosité installé (`brightnessctl`/`upowerctl`/`light` absents).
- Le style semblait « changer » quand on passait en mode compact.

**Causes racines** :
- `on-click` pointaient vers `archel settings sys|net|audio` — or `archel settings` n'accepte **aucun** sous-argument (`error: unexpected argument 'sys'`) → tous les clics échouaient silencieusement. Corrigé : `archel settings`.
- `~/bin/powermenu.sh` était référencé par le launcher mais **n'existait pas**.
- Waybar 0.16 : le placeholder `{timeToEmpty}` n'existe plus dans le tooltip batterie → `error: battery: argument not found` au chargement. Remplacé par `{time}`.
- `/sys/class/backlight/intel_backlight/` : la valeur max s'appelle **`max_brightness`** (pas `max`) ; `brightness` est `root:root 644` → écriture impossible sans règle udev (voir §7, jamais appliquée sur cette machine : toujours `root:root`, user pas dans `video`).
- Ni `hypridle` ni `swayidle` installés → aucune détection d'inactivité native.
- Waybar n'a pas d'autohide « au survol », mais supporte **nativement** `on-sigusr1`/`on-sigusr2` = `show`/`hide`/`toggle` (bascule vers le mode `invisible` de gtk-layer-shell) et `mode: dock|hide|invisible|overlay`.
- Le « changement de style » venait d'un second CSS (style-laptop.css) qui modifiait polices/rayons → supprimé : un seul `style.css`, l'adaptation laptop/desktop passe uniquement par les propriétés natives waybar (`height`, `icon-size`) générées dans `config-active.json`.

**Fix appliqué** (déployé dans `~/Projects/Archel`) :
- `config/waybar/config` : module `battery` (BAT0, `interval: 10`, états `warning: 30` / `critical: 15`, icônes nerd font, tooltip `{time}`/`{cycles}`), `mode: "dock"`, `on-sigusr1: "hide"`, `on-sigusr2: "show"`, tous les `on-click` → `archel settings`, launcher → `~/bin/powermenu.sh`.
- `config/waybar/style.css` : thème pastel d'origine conservé tel quel + section `#battery` (charging sky, warning butter, critical rouge clignotant).
- `config/waybar/waybar-dynamic.sh` : détecte laptop (1 seul écran, hauteur effective ≤ 1000 px → `height=66`, `icon-size=26`) vs desktop (`height=64`, `icon-size=40`), relance waybar au branchement/débranchement d'un écran ; repli OLED après 8 s d'inactivité souris (fallback quand hypridle absent) via `kill -USR1`/`-USR2 -x waybar`.
- `config/hypr/hypridle.conf` : listener 8 s → `pkill -USR1 -x waybar` (hide) / `pkill -USR2 -x waybar` (show) ; lancé automatiquement au démarrage si hypridle est installé.
- `config/hypr/modules/autostart.lua` : lance `waybar-dynamic.sh` au lieu de `waybar`, + hypridle si présent.
- `config/hypr/modules/keybinds.lua` : `XF86MonBrightnessUp/Down` → `~/bin/brightness.sh up/down` (écrit `/sys/class/backlight/*/brightness`, OSD `hyprctl notify` avec jauge `██████░░░░`, **hors waybar**).
- `bin/powermenu.sh` (menu rofi verrouiller/suspendre/redémarrer/éteindre), `bin/brightness.sh`, `bin/setup-backlight.sh` (règle udev `90-backlight.rules` + `usermod -aG video`).

**Vérifications effectuées** :
- Repli natif prouvé par captures d'écran (`grim`) : après `SIGUSR1` la zone du bas est pixel-identique au fond d'écran (diff ~46) ; après `SIGUSR2` la barre revient identique. Repli **automatique** confirmé : `hide (inactif 8s)` puis diff 45 → la barre disparaît seule après 8 s sans mouvement de souris.
- `hyprctl layers` ne reflète pas le mode invisible (la surface reste listée) : seule une capture d'écran prouve le hide.

**Bugs rencontrés et corrigés en session** :
- `kill -USR1 -x waybar` dans un script bash → le builtin `kill` ne connaît pas `-x` (« illegal pid », masqué par `2>/dev/null`) → **le signal n'était jamais envoyé**, aucun repli auto. Corrigé : `pkill -USR1/-USR2 -x waybar`.
- Envoi de `SIGUSR2` à waybar < 1 s après son lancement → waybar tué (handler pas encore installé ; SIGUSR2 par défaut = terminate). Corrigé : plus d'envoi initial (l'état de départ est visible, `mode: dock`).
- Plusieurs wrappers possibles (autostart + relance manuelle) → waybar dupliquée ("deux nav") et signaux hide/show contradictoires. Corrigé : verrou `flock` anti-doublon + `pkill` des waybar orphelins au démarrage + resync `HIDDEN=0` à chaque relance.
- Waybar 0.16 : `on-sigusr1/2` valent `show|hide|toggle|reload|noop` (parsing insensible à la casse via `capitalize`).
- Polling batterie confirmé en `-l debug` : `battery: worker interval is 2000` → en prod, lecture de `BAT0` toutes les 10 s.
- `hyprctl binds` liste bien `XF86MonBrightnessUp/Down`.
- `archel settings` démarre bien la GUI (les anciens `archel settings sys` échouaient).

**Manquements restants** :
- **Luminosité toujours inopérante tant que** `sudo bash ~/bin/setup-backlight.sh` n'a pas été exécuté (une fois) + relogin/`newgrp video` : vérifié, `/sys/class/backlight/intel_backlight/brightness` est toujours `root:root 644` et l'user n'est pas dans `video`. Sans ça, `brightness.sh` envoie juste l'OSD + une notification « droits insuffisants ». **→ Pour l'ISO** : poser la règle udev + le groupe `video` dans l'airootfs (voir §7).
- `hypridle` non installé par défaut → repli OLED dégradé (souris seule) sans le paquet. **→ Pour l'ISO** : `pacman -S hypridle`.
- Batterie à 100 % (secteur branché, `status: Full`) : aucun changement visuel au poll toutes les 10 s — comportement normal, l'affichage bouge au débranchement (icône charge 󰂄, puis % qui descend).
- Waybar : `height` demandé < 66 px est clampé (`Requested height: 46 is less than the minimum height: 66 required by the modules`) à cause des `min-height` des boutons taskbar du CSS → la compacité laptop passe surtout par `icon-size`.

---

## Scripts de réparation créés sur la machine (dans ~)

- `~/fix-grub-theme.sh` — thème GRUB starcitizen
- `~/install-archel-settings.sh` — build + install Archel-settings
- `~/install-discord-steam.sh` — multilib + discord + steam natifs
- `~/fix-polkit-power.sh` — hyprpolkitagent + power-profiles-daemon + test pkexec
- `~/install-yay-spotify.sh` — yay-bin + spotify (AUR)
- `~/bin/powermenu.sh` — menu power rofi (clic launcher waybar)
- `~/bin/brightness.sh` — luminosité + OSD `hyprctl notify` (touches XF86MonBrightness*)
- `~/bin/setup-backlight.sh` — règle udev backlight + groupe `video` (à lancer une fois en sudo)

## Sources clonées

`~/Projects/Archel` (config Hyprland/SDDM/ISO), `~/Projects/Archel-settings` (app Rust/Qt6).

## 13. Daemon de notifications (mako)

**Constat** : seul `libnotify` (librairie client) était présent → `notify-send` échouait (`ServiceUnknown`). L'OSD luminosité (`hyprctl notify` dans `~/bin/brightness.sh`) n'en a pas besoin, c'est l'OSD interne d'Hyprland.

**Fix** : `pacman -S mako` + config pastel `config/mako/config` (même palette que waybar/rofi) + lancement dans `config/hypr/modules/autostart.lua` (`command -v mako && exec mako`).

**→ Pour l'ISO** : ajouter le paquet `mako` à la liste de base + copier `config/mako/` dans `~/.config/` de l'airootfs.

Maj OSD : `bin/volume.sh` (up/down/mute/get, mute = `pactl set-sink-mute toggle`) appelé par les binds `XF86Audio*` de `keybinds.lua` ; `anchor=center` dans les sections `[app-name=Luminosité]` / `[app-name=Volume]` de `config/mako/config` → OSD centré écran. Copier `bin/volume.sh` dans l'airootfs.

## 14. SDDM — login toujours en QWERTY + rien ne s'affiche quand le compte est verrouillé

**Symptômes** :
- Écran de login SDDM toujours en QWERTY (`X11 Layout: (unset)` dans `localectl`, aucun `xorg.conf.d`) alors que la session Hyprland est en `fr`.
- Après 3 mauvais mots de passe, `pam_faillock` (deny=3, unlock_time=600 par défaut) verrouille le compte : PAM n'envoie plus que des messages texte (« Le compte est verrouillé… (10 minutes left to unlock) ») et `pam_authenticate` ne rend plus la main → le daemon n'envoie aucun `LoginFailed` et le thème n'affichait **rien** (il ne gérait que `onLoginFailed`) : écran figé.

**Fix** (thème `config/sddm/themes/archel/Main.qml` + `~/sddm-archel/Main.qml`) :
- Switch **AZERTY/QWERTY en bas à gauche** du greeter, qui bascule les groupes XKB via l'objet `keyboard` exposé par SDDM 0.21 (`keyboard.layouts` / `currentLayout` / `setCurrentLayout`). Libellé AZERTY/QWERTY déduit du `shortName` (`fr`/`us`).
- `config/x11/xorg.conf.d/00-keyboard.conf` : `XkbLayout "fr,us"` + `grp:alt_shift_toggle` → 2 groupes XKB dans le serveur X du greeter (SDDM ne passe pas `-config` à Xorg, il lit bien `/etc/X11/xorg.conf.d`). AZERTY par défaut.
- `Connections` : handler `onInformationMessage` → affiche les messages PAM (verrouillage faillock) en ambre ; `onLoginFailed`/`onLoginSucceeded` gèrent `loginPending` ; **watchdog 20 s** qui réactive l'interface si le daemon ne répond jamais (cas du compte verrouillé).

**→ Pour l'ISO** : copier `config/x11/` dans `airootfs/etc/X11/` (fait dans `install-sddm-config.sh`) ; sur une machine existante : `sudo bash ~/apply-sddm-archel.sh` (installe aussi `00-keyboard.conf`) puis redémarrer.

**Vérifications** : `qmllint` OK sur les deux `Main.qml` ; chargement offscreen via `qml6` avec stubs des context properties (`sddm`, `keyboard`, `config`, `userModel`, `sessionModel`) : thème chargé sans erreur, `doLogin()` → `loginPending=true`, `informationMessage`/`loginFailed` → retour à `false`, switch visible, labels `AZERTY`/`QWERTY`, bascule `currentLayout` 0→1 OK.

## 15. Hyprland — navigation workspaces façon Windows + Spotify caché

**Demande** : Alt+Tab pour changer d'app, Ctrl+Alt+flèches pour les workspaces (croissant/décroissant avec wrap 1↔9), Spotify accessible (fenêtre cachée sur un workspace).

**Fix** (`config/hypr/modules/keybinds.lua`, `rules.lua`, `bin/spotify-toggle.sh`) :
- `ALT+Tab` / `ALT+SHIFT+Tab` = `hl.dsp.window.cycle_next()` (cycle fenêtres DU workspace actif ; l'ancien `focus { last = true }` suivait la dernière fenêtre globale → saut de workspace si elle était ailleurs, ex. Spotify).
- `CTRL+ALT+droite/gauche` = workspace suivante/précédente **avec wrap-around 1..9** (formule `((id-1+delta)%9+9)%9+1`, testée sous lua5.4 : 1+gauche=9, 9+droite=1). `CTRL+ALT+MAJ+flèche` = déplacer la fenêtre active dessus (`window.move { follow = true }`).
- `SUPER+1..9` / `SUPER+MAJ+1..9` = aller au ws N / y déplacer la fenêtre (boucle façon config shipped).
- Note Hyprland 0.57 : l'IPC `hyprctl dispatch <legacy>` est parsé en Lua (`hl.dispatch(...)`) ; `hl.dsp.exec_raw("workspace e+1")` spawnerait un process → ne PAS utiliser. Utiliser `hl.dsp.focus({ workspace = id })` / `hl.dsp.window.move({ workspace = id, window = "address:...", follow = ... })`.
- Spotify/VLC : windowrule `workspace = "2 silent"` (avant : ws 9) ; `SUPER+M` (`bin/spotify-toggle.sh`) ramène la fenêtre sur le ws actif en grand (ou la renvoie sur le ws 2). La fenêtre existante a été déplacée 9→2 en live.

**Vérifié** : `hyprctl reload` ok ; binds enregistrés (modmask 12/13 = fonctions, SUPER+1..9 = focus, SUPER+SHIFT+1..9 = move) ; fenêtre Spotify bien passée ws 9 → 2 sans changer le ws actif ; `focus({workspace=2})` OK via IPC.

**Maj §15** : Spotify/VLC restent sur le **ws 9** (`workspace = "9 silent"`, `HIDDEN_WS=9` dans `bin/spotify-toggle.sh`) — atteindre via `SUPER+9` ou `CTRL+ALT+gauche` depuis ws 1 (wrap). Animation workspaces passée en `style = "fade"` (`appearance.lua`) : le slide par défaut partait dans le mauvais sens lors du wrap 1→9 (direction calculée sur le delta numérique). Fenêtre Spotify déplacée 2→9 en live, ws actif inchangé.

**Maj §15 (animation)** : le slide est conservé (plus de fade). Le 2e argument du style d'animation force la direction (`"slide left"` / `"slide right"`, lu dans `WorkspaceAnimationController.cpp`) : les binds `CTRL+ALT+flèches` appellent `hl.animation(...)` à chaud (vérifié appelable à runtime via IPC, `pcall` de sécurité) pour poser la bonne direction selon la touche **avant** le `hl.dispatch`, donc le wrap 1→9 à gauche slide bien à gauche. `appearance.lua` : workspaces/workspacesIn/workspacesOut en `style = "slide"` (bezier pastel).
