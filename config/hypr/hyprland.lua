require("modules.env")
require("modules.programs")
require("modules.autostart")
require("modules.appearance")
require("modules.input")
require("modules.keybinds")
require("modules.monitors")
require("modules.rules")

-- Surcharges propres à la machine (écrans, tactile...), non versionnées.
-- Copier modules/local.lua.example vers modules/local.lua puis adapter.
pcall(require, "modules.local")

-- Bloc généré par l'application « archel » (optionnel).
pcall(require, "modules.archel")
