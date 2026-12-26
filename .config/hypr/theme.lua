-- knight-shell's part of Hyprland: how windows look and move, and the programs the desktop is made of.
-- Loaded by hyprland.lua. Nothing personal and nothing about the machine belongs here.

-- day or night, as the dash last had it (gold by day, silver by night): so a config reload keeps the right colours
local isDay = (function() local f = io.open(os.getenv("HOME") .. "/.local/state/dash/theme-now"); if not f then return false end
    local t = f:read("l"); f:close(); return t == "day" end)()


------------------
---- START-UP ----
------------------

hl.on("hyprland.start", function()
    -- Wallpaper
    -- NOTE: upstream renamed swww -> awww (Arch pkg `awww`, which "provides" swww,
    -- so `pacman -Q swww` still resolves). The `swww-daemon` binary no longer
    -- exists, which is why the wallpaper vanished after the 2026-08-07 upgrade.
    -- Deliberate deviation from the original config, not a migration artifact.
    hl.exec_cmd("awww-daemon")
    -- The dash: bar, panels, search, notifications.
    -- Config: ~/.config/quickshell/dash/
    hl.exec_cmd("qs -c dash")
    -- Clipboard history for SUPER+SHIFT+V (cliphist; text and images).
    hl.exec_cmd("wl-paste --watch cliphist store")
    -- Night light daemon; the dash turns it on between sunset and sunrise
    -- (Time tab) via `hyprctl hyprsunset temperature ...`.
    hl.exec_cmd("hyprsunset")
    -- Locks the session before suspend (incl. lid close). See hypridle.conf.
    hl.exec_cmd("hypridle")
end)

-- Qt apps use KDE's platform theme: Breeze style + the "Dash" colour scheme
-- in kdeglobals (see apply-theme.sh), KDE file dialogs.
hl.env("QT_QPA_PLATFORMTHEME", "kde")


--------------
---- LOOK ----
--------------

hl.config({
    general = {
        -- the forged rail stands about 8 px out from every window: with the 3 px border, gaps_in 7 puts two windows 20 px apart,
        -- leaving a 4 px slit between their rails, which the rails' black keylines fill (no wallpaper shows)
        -- (were 5 and 10, before the rails)
        gaps_in  = 7,
        gaps_out = 9,   -- leaves about 4 px between a rail and the screen edge

        border_size = 3,

        col = {
            active_border = {
                -- the dash's steel: light, falling to its shadow tone and back, as a polished rail catches light
                -- (was the gold theme's: 595959aa, dec38bff x4, 595959aa)
                -- (by day its gold; the dash sets these live as day turns, see quickshell/dash/theme-apply.sh)
                colors = isDay and { "rgba(f6e3b0ff)", "rgba(9a7430ff)", "rgba(dec38bff)" }
                               or  { "rgba(e4e9f1ff)", "rgba(8f98a8ff)", "rgba(c3cad6ff)" },
                angle = 0,
            },
            inactive_border = "rgba(595959aa)",
        },
    },

    decoration = {
        rounding       = 10,
        rounding_power = 1,

        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        shadow = {
            -- Hyprland's own glow, drawn underneath the windows: it is what a window without a forged rail has (a lone or
            -- fullscreen one). Windows with a rail also get a thin line of light on top from the dash (WindowRail).
            enabled        = true,
            range          = 20,   -- wide enough to show past the forged rail (about 8 px) that stands round the window
            render_power   = 3,
            color          = isDay and "rgba(fff3e233)" or "rgba(a9c8f833)",   -- the corner stones' cool white light (was the gold theme's b88d3e99)
            color_inactive = "rgba(00000000)",
        },

        blur = {
            enabled  = true,
            size     = 4,
            passes   = 1,
            vibrancy = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },
})

-- Curves (was: bezier = NAME, X0, Y0, X1, Y1)
hl.curve("easeOutQuint",   { type = "bezier", points = { {0.23, 1},    {0.32, 1}  } })
hl.curve("easeInOutCubic", { type = "bezier", points = { {0.65, 0.05}, {0.36, 1}  } })
hl.curve("linear",         { type = "bezier", points = { {0, 0},       {1, 1}     } })
hl.curve("almostLinear",   { type = "bezier", points = { {0.5, 0.5},   {0.75, 1}  } })
hl.curve("quick",          { type = "bezier", points = { {0.15, 0},    {0.1, 1}   } })
hl.curve("settle",         { type = "bezier", points = { {0.42, 0},    {0.58, 1}  } })
-- NOTE: the original was `bezier = fadePulse, 0.15, 0.9, 0.1, 4`. The Lua API
-- caps bezier control points at 2.0, so the final Y is clamped from 4 to 2.
-- This is the one place the migration is not a byte-for-byte behaviour match:
-- the fade overshoot is gentler than before.
hl.curve("fadePulse",      { type = "bezier", points = { {0.15, 0.9},  {0.1, 2}   } })

hl.animation({ leaf = "global",        enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 4.79, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.1,  bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.49, bezier = "linear",       style = "popin 87%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 4,    bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 1.5,  bezier = "linear",       style = "fade" })
hl.animation({ leaf = "fadeSwitch",    enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersIn",  enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesIn",  enabled = true, speed = 1.21, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "workspacesOut", enabled = true, speed = 1.94, bezier = "almostLinear", style = "fade" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 7,    bezier = "quick" })
-- NOTE: the original config re-declared `fade` at the very end, overriding the
-- 3.03/quick line above. Kept in the same order so behaviour is unchanged.
hl.animation({ leaf = "fade",          enabled = true, speed = 8,    bezier = "fadePulse" })

-- "Smart gaps": a lone tiled window (or a fullscreen-1 workspace) fills the
-- screen edge to edge with no border or rounding.
hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
hl.window_rule({
    name  = "no-gaps-wtv1",
    match = { float = false, workspace = "w[tv1]" },
    border_size = 0,
    rounding    = 0,
})
hl.window_rule({
    name  = "no-gaps-f1",
    match = { float = false, workspace = "f[1]" },
    border_size = 0,
    rounding    = 0,
})

hl.config({
    misc = {
        -- if the lock screen process dies, a new locker may take over (the
        -- session stays locked either way; see quickshell/lock/rescue.sh)
        allow_session_lock_restore = true,
    },
})

-- Quickshell dash: no blur any more (2026-12-22). The panel used to be translucent; it is an opaque stone slab now,
-- so blurring what is behind it showed nothing and cost GPU time on every frame the panel or its smoke changed.
-- hl.layer_rule({
--     name         = "dash-blur",
--     match        = { namespace = "quickshell:dash" },
--     blur         = true,
--     ignore_alpha = 0.3,
-- })

-- Dash OSD (centred volume/brightness/caps card): frosted, not see-through.
hl.layer_rule({
    name         = "dash-osd-blur",
    match        = { namespace = "quickshell:osd" },
    blur         = true,
    ignore_alpha = 0.05,
})
