#!/usr/bin/env python3
"""
Archel Media widget for Waybar.
- MPRIS control through playerctl (Spotify / VLC / ...)
- Real audio spectrum through PipeWire's PulseAudio monitor (parec)
- Last state cached to disk so the bar shows instantly when it reappears
- Auto-launches Spotify (or VLC) in the background when no player is running
"""
import json
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

CACHE = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "archel-media"
PLAYER_FILE = CACHE / "player"
STATE_FILE = CACHE / "state.json"
LAUNCH_COOLDOWN = CACHE / "launch-cooldown"
BARS = 20
RATE = 44100
FFT_SIZE = 2048
COLORS = ["#f39eaa", "#d8a8c9", "#b9a9dc", "#a8d8e8"]
SCROLL_VISIBLE = 16   # caractères visibles pour "titre · artiste" avant défilement
SCROLL_MAX = 30       # troncature absolue du texte défilant
LAUNCH_RETRY_S = 60

# Icônes nerd font par lecteur (glyph, couleur)
PLAYER_ICONS = {
    "spotify": (chr(0xF1BC), "#1DB954"),   # nf-fa-spotify, vert Spotify
    "vlc": (chr(0xF040), "#EE7100"),       # nf-md-vlc, orange VLC
}
DEFAULT_ICON = ("♫", "#f39eaa")

def player_icon(p):
    pl = (p or "").lower()
    for key, icon in PLAYER_ICONS.items():
        if key in pl:
            return icon
    return DEFAULT_ICON

# État du marquee (persist entre les ticks du widget)
_scroll = {"key": None, "i": 0, "tick": 0}

def marquee(full):
    """Fenêtre glissante de SCROLL_VISIBLE caractères sur `full` (boucle)."""
    if len(full) <= SCROLL_VISIBLE:
        return full
    if _scroll["key"] != full:
        _scroll.update(key=full, i=0, tick=0)
    _scroll["tick"] += 1
    if _scroll["tick"] >= 8 and _scroll["tick"] % 4 == 0:
        # avance d'un caractère tous les 4 ticks (~160 ms)
        _scroll["i"] = (_scroll["i"] + 1) % (len(full) + 3)
    s = full + "   "
    i = _scroll["i"]
    return (s + s)[i:i + SCROLL_VISIBLE]

def run(args, timeout=0.6):
    try:
        return subprocess.run(args, text=True, stdout=subprocess.PIPE,
                              stderr=subprocess.DEVNULL, timeout=timeout).stdout.strip()
    except (subprocess.TimeoutExpired, FileNotFoundError):
        return ""

def players():
    raw = run(["playerctl", "-l"], timeout=0.8)
    return [x.strip() for x in raw.splitlines() if x.strip()]

def selected_player():
    available = players()
    if not available:
        return None
    try:
        saved = PLAYER_FILE.read_text().strip()
    except OSError:
        saved = ""
    if saved and any(p == saved or p.startswith(saved + ".") for p in available):
        return next(p for p in available if p == saved or p.startswith(saved + "."))
    # Prefer a currently playing player, then Spotify, then VLC, then first MPRIS player.
    for p in available:
        if run(["playerctl", "-p", p, "status"]) == "Playing":
            return p
    for hint in ("spotify", "vlc"):
        for p in available:
            if hint in p.lower():
                return p
    return available[0]

def ctl(action):
    p = selected_player()
    if p:
        run(["playerctl", "-p", p, action], timeout=1.5)

def metadata(p):
    if not p:
        return ("Aucun lecteur", "Clique sur ⌄ pour lancer Spotify ou VLC", "Stopped")
    status = run(["playerctl", "-p", p, "status"])
    fmt = "{{title}}|||{{artist}}|||{{album}}"
    data = run(["playerctl", "-p", p, "metadata", "--format", fmt])
    parts = (data.split("|||") + ["", "", ""])[:3]
    title, artist, album = [x.strip() for x in parts]
    return (title or "Lecture en cours", artist or p, status or "Stopped")

def truncate(s, n):
    s = (s or "").strip()
    return s if len(s) <= n else s[: n - 1] + "…"

def launch_cmd(name):
    # La fenêtre est rendue invisible par la windowrule Hyprland
    # (workspace 9 silent, voir ~/.config/hypr/modules/rules.lua) :
    # le processus tourne, MPRIS répond, aucune fenêtre à l'écran.
    cmd = {"spotify": ["spotify"],
           "vlc": ["vlc"]}.get(name)
    if cmd and shutil.which(cmd[0]):
        try:
            subprocess.Popen(cmd, stdout=subprocess.DEVNULL,
                             stderr=subprocess.DEVNULL, start_new_session=True)
            return True
        except OSError:
            return False
    return False

def launch_background_player():
    """Lance Spotify (ou VLC) en arrière-plan si aucun lecteur MPRIS n'est actif."""
    if players():
        return
    now = time.time()
    try:
        last = float(LAUNCH_COOLDOWN.read_text().strip())
    except (OSError, ValueError):
        last = 0.0
    if now - last < LAUNCH_RETRY_S:
        return
    if launch_cmd("spotify") or launch_cmd("vlc"):
        try:
            CACHE.mkdir(parents=True, exist_ok=True)
            LAUNCH_COOLDOWN.write_text(str(now))
        except OSError:
            pass

def save_state(p, title, artist, status):
    try:
        CACHE.mkdir(parents=True, exist_ok=True)
        STATE_FILE.write_text(json.dumps(
            {"player": p, "title": title, "artist": artist, "status": status},
            ensure_ascii=False))
    except OSError:
        pass

def load_state():
    try:
        return json.loads(STATE_FILE.read_text())
    except (OSError, ValueError):
        return None

def pango_escape(s):
    return (s.replace("&", "&amp;").replace("<", "&lt;")
             .replace(">", "&gt;").replace('"', "&quot;"))

def spectrum_markup(levels):
    out = []
    for i, level in enumerate(levels):
        color = COLORS[min(3, int(i * 4 / max(1, len(levels))))]
        height = max(1, min(7, int(level * 8)))
        out.append(f'<span foreground="{color}">{"▂▃▄▅▆▇█"[height-1]}</span>')
    return "".join(out)

def audio_stream():
    if not shutil.which("parec"):
        return None
    # PipeWire-Pulse exposes the default output monitor as @DEFAULT_MONITOR@.
    try:
        return subprocess.Popen(
            ["parec", "--raw", "--format=float32le", f"--rate={RATE}",
             "--channels=2", "--device=@DEFAULT_MONITOR@"],
            stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0
        )
    except OSError:
        return None

def spectrum_levels(proc, smooth, buf):
    """Lecture non bloquante : n'attend jamais plus de ~150 ms sur parec."""
    import numpy as np
    import select
    if proc is None or proc.stdout is None or proc.poll() is not None:
        return ([0.04] * BARS if not any(smooth) else smooth), smooth, buf
    need = FFT_SIZE * 2 * 4
    while len(buf) < need:
        r, _, _ = select.select([proc.stdout], [], [], 0.05)
        if not r:
            break
        chunk = os.read(proc.stdout.fileno(), need - len(buf))
        if not chunk:
            break
        buf.extend(chunk)
    if len(buf) < need:
        return (smooth if any(smooth) else [0.025] * BARS), smooth, buf
    raw = bytes(buf[:need])
    del buf[:need]
    samples = np.frombuffer(raw, dtype="<f4").reshape(-1, 2).mean(axis=1)
    samples = samples * np.hanning(len(samples))
    fft = np.abs(np.fft.rfft(samples))
    freqs = np.fft.rfftfreq(len(samples), 1 / RATE)
    edges = np.geomspace(55, 12000, BARS + 1)
    vals = []
    for lo, hi in zip(edges[:-1], edges[1:]):
        band = fft[(freqs >= lo) & (freqs < hi)]
        vals.append(float(np.sqrt(np.mean(band * band))) if band.size else 0.0)
    peak = max(vals + [1e-8])
    normalized = [min(1.0, (v / peak) ** 0.65) for v in vals]
    # Smooth attack/release to make the meter fluid without fake movement.
    smooth = [max(v, old * 0.72) for v, old in zip(normalized, smooth)]
    return smooth, smooth, buf

def emit(obj):
    print(json.dumps(obj, ensure_ascii=False), flush=True)

def build_label(p, title, artist):
    """Label compact : icône du lecteur + titre/artiste, marquee si trop long."""
    glyph, color = player_icon(p)
    icon = f'<span foreground="{color}">{glyph}</span> '
    full = truncate(f"{title} · {artist}" if artist else title, SCROLL_MAX)
    if len(full) <= SCROLL_VISIBLE:
        shown = full.ljust(SCROLL_VISIBLE)
        if artist and " · " in shown:
            t, a = shown.split(" · ", 1)
            inner = f'{pango_escape(t)} <span foreground="#aaa6bb">· {pango_escape(a)}</span>'
        else:
            inner = pango_escape(shown)
    else:
        inner = pango_escape(marquee(full))  # toujours SCROLL_VISIBLE caractères
    # police mono + largeur fixe en caractères : le spectre ne bouge pas horizontalement
    return f'{icon}<span font_family="monospace">{inner}</span>'

def render(p, title, artist, status, levels):
    bars = spectrum_markup(levels)
    text = (f'{build_label(p, title, artist)}'
            f'<span font_family="monospace" font_size="small"> {bars}</span>')
    tooltip = (f"{title}\n{artist}\nLecteur : {p or 'aucun'}\n"
               f"État : {status}\nSpectre : sortie audio PipeWire")
    emit({"text": text, "tooltip": tooltip,
          "class": "playing" if status == "Playing" else "paused"})

def widget():
    try:
        import numpy as np  # noqa: F401
    except ImportError:
        emit({"text": "♪  Installe numpy",
              "tooltip": "python-numpy est requis pour le spectre FFT"})
        return
    # Affiche immédiatement le dernier état connu : pas de blanc quand la barre réapparaît.
    cached = load_state()
    if cached:
        render(cached.get("player"), cached.get("title", ""),
               cached.get("artist", ""), cached.get("status", "Stopped"),
               [0.04] * BARS)
    proc = audio_stream()
    smooth = [0.0] * BARS
    buf = bytearray()
    last_launch_check = 0.0
    tick = 0
    p, title, artist, status = None, "", "", "Stopped"
    try:
        while True:
            if time.time() - last_launch_check > 5:
                last_launch_check = time.time()
                launch_background_player()
            # playerctl toutes les ~2 s seulement : la boucle tourne à ~25 fps
            # pour le spectre et le défilement du texte.
            if tick % 20 == 0:
                p = selected_player()
                title, artist, status = metadata(p)
                save_state(p, title, artist, status)
            # Émet d'abord le texte avec les derniers niveaux connus :
            # la barre n'attend jamais sur parec pour s'afficher.
            render(p, title, artist, status,
                   smooth if any(smooth) else [0.025] * BARS)
            try:
                levels, smooth, buf = spectrum_levels(proc, smooth, buf)
            except Exception:
                pass
            tick += 1
            time.sleep(0.04)
    except BrokenPipeError:
        pass
    finally:
        if proc and proc.poll() is None:
            proc.terminate()

def choose():
    available = players()
    choices = []
    for p in available:
        nice = "Spotify" if "spotify" in p.lower() else "VLC" if "vlc" in p.lower() else p
        choices.append((nice, p))
    entries = [n for n, _ in choices]
    if shutil.which("spotify"):
        entries.append("▶ Lancer Spotify")
    if shutil.which("vlc"):
        entries.append("▶ Lancer VLC")
    if not entries:
        return
    if shutil.which("rofi"):
        try:
            selected = subprocess.run(
                ["rofi", "-dmenu", "-i", "-p", "Lecteur", "-no-custom"],
                input="\n".join(entries), text=True, stdout=subprocess.PIPE,
                stderr=subprocess.DEVNULL
            ).stdout.strip()
        except OSError:
            selected = ""
        if selected == "▶ Lancer Spotify":
            launch_cmd("spotify")
            return
        if selected == "▶ Lancer VLC":
            launch_cmd("vlc")
            return
        for nice, p in choices:
            if selected == nice:
                CACHE.mkdir(parents=True, exist_ok=True)
                PLAYER_FILE.write_text(p)
                return
        return
    # Fallback: cycle through detected players, or launch Spotify.
    if choices:
        current = selected_player()
        names = [p for _, p in choices]
        next_p = names[(names.index(current) + 1) % len(names)] if current in names else names[0]
        CACHE.mkdir(parents=True, exist_ok=True)
        PLAYER_FILE.write_text(next_p)
    else:
        launch_cmd("spotify")

def button(which):
    p = selected_player()
    if which == "toggle":
        status = run(["playerctl", "-p", p, "status"]) if p else ""
        return "Ⅱ" if status == "Playing" else "▶"
    if which == "source":
        return player_icon(p)[0]
    return {"prev": "󰒮", "next": "󰒭"}.get(which, "♪")

def buttond(which):
    """Daemon persistant : émet l'icône du bouton dès qu'elle change (~0,3 s)."""
    last = None
    try:
        while True:
            cur = button(which)
            if cur != last:
                emit({"text": cur, "class": f"btn-{which}"})
                last = cur
            time.sleep(0.3)
    except BrokenPipeError:
        pass

def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "widget"
    if mode == "widget":
        widget()
    elif mode == "buttond":
        buttond(sys.argv[2] if len(sys.argv) > 2 else "toggle")
    elif mode == "choose":
        choose()
    elif mode in ("prev", "next", "toggle"):
        ctl("previous" if mode == "prev" else "next" if mode == "next" else "play-pause")
    elif mode == "button":
        print(button(sys.argv[2] if len(sys.argv) > 2 else "toggle"))
    else:
        print("Usage: media.py [widget|buttond MODE|choose|prev|toggle|next|button MODE]")

if __name__ == "__main__":
    main()
