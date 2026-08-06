Config = {}

-- Framework detection. Leave 'auto' unless you run something unusual.
-- Accepted: 'auto', 'esx', 'qb', 'qbox', 'standalone'.
Config.Framework = 'auto'

-- UI language: 'en' or 'es'. Players can also toggle it in the editor.
Config.Locale = 'en'

-- HUD design / skin. One of: 'kawaii', 'bars', 'neon', 'square'.
Config.Design = 'kawaii'

-- Position editor. The command is always registered; the key is optional and
-- can be rebound by each player from FiveM settings (Key Bindings > FiveM).
Config.Command = 'hud'
Config.OpenKey = '' -- e.g. 'F7'. Empty means no default key.

-- Speed unit for the vehicle HUD: 'kmh' or 'mph'.
Config.SpeedUnit = 'kmh'

-- How often (ms) the on-foot status is refreshed. Lower = smoother, a bit more cost.
Config.Refresh = 200

-- Hide the native GTA cash text (this HUD draws its own money). Turn off if you
-- prefer the game's cash display.
Config.HideNativeCash = true

-- The green/blue health + armor bars under the minimap are drawn by the game's
-- radar layer (or your framework's default HUD). This HUD cannot hide only those
-- without hiding the whole minimap. To remove them: enable the minimap reshape
-- module below (its mask crops them off), or disable your framework's default HUD.

-- Turn whole sections on/off.
Config.Modules = {
    status  = true, -- health, armor, hunger, thirst, stamina, oxygen
    voice   = true, -- mic + range (uses pma-voice if present, native talking otherwise)
    money   = true, -- cash + bank
    info    = true, -- server id, job, time
    vehicle = true, -- speedometer, fuel, gear, seatbelt, lights, signals
}

-- Individual status rings. Oxygen only appears while underwater.
Config.Status = {
    health  = true,
    armor   = true,
    hunger  = true,
    thirst  = true,
    stamina = true,
    oxygen  = true,
}

-- Accent + per-stat colours (cute pastels). Change these freely.
Config.Colors = {
    accent  = '#d9738f',
    health  = '#ff8fab',
    armor   = '#a3b0e0',
    hunger  = '#f4b06a',
    thirst  = '#77c9e6',
    stamina = '#f4d778',
    oxygen  = '#8fe0c6',
}

-- Seatbelt. Shows the indicator and toggles a simple no-eject on the player.
Config.Seatbelt = {
    enabled  = true,
    key      = 'B',    -- toggle key (rebindable in FiveM settings)
    ejection = true,   -- fly through the windscreen on a hard crash with the belt off
}

-- Minimap. By default the HUD does NOT touch the minimap, so it never fights the
-- game or another minimap resource. Turn 'reshape' on only if you want jrmy_hud
-- to reshape the native minimap itself.
Config.Minimap = {
    hideBars   = true,      -- remove the native GTA health/armour bars from the minimap (no asset needed)
    frame      = true,      -- draw a cute pink frame around the minimap (drag/resize it in /hud to fit)
    fit        = false,     -- EXPERIMENTAL: snap the native GTA map to sit inside the pink frame. open /hud, move/resize the frame and the map follows it. needs tuning per resolution, see README
    showOnFoot = true,      -- show the minimap while on foot, not only inside a vehicle
    reshape    = false,     -- make the native minimap truly square/circle (needs a mask asset, see README)
    shape      = 'square',  -- 'square' or 'circle' (only used when reshape = true)
    fitScale   = 1.0,       -- with fit on: extra map-texture size multiplier. leave at 1.0, raise a touch only if you see empty edges inside the frame
    fitOffset  = { x = 0.0, y = 0.0 }, -- with fit on: nudge the map a hair if your resolution needs it (screen fractions)
}
