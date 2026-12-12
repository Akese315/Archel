-- Layout clavier fr pour toute la session (propagé aux clients Wayland
-- lancés depuis Hyprland, notamment hyprlock qui sinon fallback en "us")
hl.env("XKB_DEFAULT_LAYOUT", "fr")
hl.env("XKB_DEFAULT_VARIANT", "")
hl.env("XKB_DEFAULT_MODEL", "pc105")
hl.env("XKB_DEFAULT_OPTIONS", "")
hl.env("XDG_CONFIG_HOME", os.getenv("HOME") .. "/.config")
hl.env("XDG_DATA_HOME", os.getenv("HOME") .. "/.local/share")
hl.env("XDG_STATE_HOME", os.getenv("HOME") .. "/.local/state")
hl.env("XDG_CACHE_HOME", os.getenv("HOME") .. "/.cache")
hl.env("HYPRSHOT_DIR", os.getenv("HOME") .. "/Images/Screenshots")
-- Curseur Bibata (installé dans ~/.local/share/icons) : sans ces variables,
-- Hyprland/Wayland resterait sur le curseur Adwaita par défaut.
hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")
local uid = io.popen("id -u"):read("*l")
hl.env("XDG_RUNTIME_DIR", "/run/user/" .. uid)
