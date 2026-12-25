-- Hyprland Lua config
-- Migrated from hyprland.conf (hyprlang) on 2026-08-09.
-- hyprlang was deprecated in Hyprland 0.55; the original is kept at
-- ~/.config/hypr/hyprland.conf.pre-lua-20260809 for reference.
-- Refer to https://wiki.hypr.land/Configuring/Start/

------------------
---- MONITORS ----
------------------

hl.monitor({
    output   = "eDP-1",
    mode     = "2560x1440@165",
    position = "0x0",
    scale    = 1.25,
})


---------------------
---- MY PROGRAMS ----
---------------------

local terminal    = "kitty"
local fileManager = "dolphin"
local menu        = "fuzzel"
-- day or night, as the dash last had it (gold by day, silver by night): so a config reload keeps the right colours
local isDay = (function() local f = io.open(os.getenv("HOME") .. "/.local/state/dash/theme-now"); if not f then return false end
    local t = f:read("l"); f:close(); return t == "day" end)()
local search      = "qs -c dash ipc call dash search"   -- the dash's search slab; fuzzel (menu) is the fallback
local rog         = "rog-control-center"


-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
    -- Respawn loop: waybar 0.15.0 segfaulted in libgdk-3 on 2026-11-10 and the
    -- bar stayed gone for days. This brings it back within a second if it dies.
    -- 2026-12-22: waybar replaced by the Quickshell crafted bar (dash CraftedBar.qml).
    -- The dash no longer has a switch back to waybar (removed 2026-12-23): to go back, check out the dotfiles
    -- tag pre-refactor-2026-12-23 or earlier for ~/.config/quickshell/dash, then uncomment the next line.
    -- hl.exec_cmd([[sh -c 'while true; do waybar; sleep 1; done']])
    -- NOTE: upstream renamed swww -> awww (Arch pkg `awww`, which "provides" swww,
    -- so `pacman -Q swww` still resolves). The `swww-daemon` binary no longer
    -- exists, which is why the wallpaper vanished after the 2026-08-07 upgrade.
    -- Deliberate deviation from the original config, not a migration artifact.
    hl.exec_cmd("awww-daemon")
    -- nm-applet removed: its indicator icon has no tooltip and was invisible
    -- with the light breeze icon theme. Waybar's network module replaces it.
    -- hl.exec_cmd("nm-applet --indicator")
    -- Bluetooth tray icon (pairing wizard lives in blueman-manager).
    hl.exec_cmd("blueman-applet")
    -- Notifications: handled by the quickshell dash (Notifs.qml), not dunst.
    -- Polkit agent: draws the password prompt when a GUI app asks for root
    -- (Dolphin admin actions, rog-control-center, etc.). Started directly, not
    -- via its systemd user unit, because graphical-session.target never activates.
    hl.exec_cmd("/usr/lib/hyprpolkitagent/hyprpolkitagent")
    -- Gold dropdown dash (Keys / Audio / Network / System / Time tabs),
    -- opened from the waybar module groups.
    -- Config: ~/.config/quickshell/dash/
    hl.exec_cmd("qs -c dash")
    -- Clipboard history for SUPER+SHIFT+V (cliphist; text and images).
    hl.exec_cmd("wl-paste --watch cliphist store")
    -- Night light daemon; the dash turns it on between sunset and sunrise
    -- (Time tab) via `hyprctl hyprsunset temperature ...`.
    hl.exec_cmd("hyprsunset")
    -- Locks the session before suspend (incl. lid close). See hypridle.conf.
    hl.exec_cmd("hypridle")
    hl.exec_cmd(rog)
    -- was: exec-once = [workspace special:discord silent] discord
    hl.exec_cmd("discord", { workspace = "special:discord silent" })
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
-- Qt apps use KDE's platform theme: Breeze style + the "Dash" colour scheme
-- in kdeglobals (see apply-theme.sh), KDE file dialogs.
hl.env("QT_QPA_PLATFORMTHEME", "kde")
hl.env("AQ_DRM_DEVICES", "/dev/dri/card1:/dev/dri/card0")


-----------------------
---- LOOK AND FEEL ----
-----------------------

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

        -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
        resize_on_border = true,

        allow_tearing = false,

        layout = "dwindle",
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

-- See https://wiki.hypr.land/Configuring/Layouts/Dwindle-Layout/ for more
-- NOTE: dwindle.pseudotile was removed in Hyprland 0.56; pseudotiling is now
-- per-window only, via the SUPER + P bind below.
hl.config({
    dwindle = {
        preserve_split = true,
    },
})

hl.config({
    master = {
        new_status = "master",
    },
})

hl.config({
    misc = {
        -- if the lock screen process dies, a new locker may take over (the
        -- session stays locked either way; see quickshell/lock/rescue.sh)
        allow_session_lock_restore = true,
        -- variable refresh rate for fullscreen apps only (games/video);
        -- 1 (always) can flicker on the desktop at low refresh
        vrr = 2,
        force_default_wallpaper = -1,
        disable_hyprland_logo   = false,
    },
})

-- xwayland apps don't scale properly with wayland's window ratio.
-- Turned it off instead and use ctl + or ctl - in app to scale.
hl.config({
    xwayland = {
        force_zero_scaling = true,
    },
})


---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,

        sensitivity = 0, -- -1.0 - 1.0, 0 means no modification.

        touchpad = {
            natural_scroll = false,
        },
    },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" })

hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})


---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER" -- Sets "Windows" key as main modifier

hl.bind(mainMod .. " + Q",     hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + C",     hl.dsp.window.close())
-- SUPER+M (exit Hyprland, no confirmation) removed 2026-12-20.
hl.bind(mainMod .. " + L",     hl.dsp.exec_cmd("loginctl lock-session"))  -- hyprlock via hypridle
hl.bind(mainMod .. " + V",     hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + R",     hl.dsp.exec_cmd(search))
hl.bind(mainMod .. " + P",     hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J",     hl.dsp.layout("togglesplit")) -- dwindle only
hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd(search))      -- Launcher: the dash's search slab

-- Window state
hl.bind(mainMod .. " + F",         hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.window.pin({ action = "toggle" }))   -- floating windows: show on every workspace
-- Tabbed groups
hl.bind(mainMod .. " + G",            hl.dsp.group.toggle())
hl.bind(mainMod .. " + bracketright", hl.dsp.group.next())
hl.bind(mainMod .. " + bracketleft",  hl.dsp.group.prev())

-- Clipboard history (cliphist): the dash's Capture tab, search focused
hl.bind(mainMod .. " + SHIFT + V", hl.dsp.exec_cmd("qs -c dash ipc call dash clipboard"))
-- dash panels by bar position, left to right (1 = bell ... 7 = clock); toggles
for i = 1, 7 do
    hl.bind(mainMod .. " + ALT + " .. i, hl.dsp.exec_cmd("qs -c dash ipc call dash position " .. i))
end
hl.bind(mainMod .. " + ALT + BackSpace", hl.dsp.exec_cmd("qs -c dash ipc call dash clearNotifications"))
-- Colour picker: copies the hex under the cursor
hl.bind(mainMod .. " + SHIFT + C", hl.dsp.exec_cmd("hyprpicker -a"))
-- Notifications / tray (dash Tray tab)
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("~/.config/quickshell/dash/toggle.sh tray"))

-- Move focus with mainMod + arrow keys, raising the newly focused window.
-- The original bound movefocus and bringactivetotop to the same key; in Lua
-- that is one bind running both dispatchers.
local function focusAndRaise(direction)
    return function()
        hl.dispatch(hl.dsp.focus({ direction = direction }))
        hl.dispatch(hl.dsp.window.bring_to_top())
    end
end

hl.bind(mainMod .. " + left",  focusAndRaise("left"))
hl.bind(mainMod .. " + right", focusAndRaise("right"))
hl.bind(mainMod .. " + up",    focusAndRaise("up"))
hl.bind(mainMod .. " + down",  focusAndRaise("down"))

-- Classic Alt + Tab
hl.bind("ALT + Tab", function()
    hl.dispatch(hl.dsp.window.cycle_next())
    hl.dispatch(hl.dsp.window.bring_to_top())
end)

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

hl.bind(mainMod .. " + F1", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + F2", hl.dsp.focus({ workspace = "e-1" }))

-- Special workspace (scratchpad)
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness (was: bindel)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),     { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),   { locked = true, repeating = true })
-- Brightness keys also pop the dash OSD (volume/mic pop it on their own).
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -q -e4 -n2 set 5%+ && qs -c dash ipc call dash osd brightness"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -q -e4 -n2 set 5%- && qs -c dash ipc call dash osd brightness"), { locked = true, repeating = true })
-- Caps lock OSD: the dash watches the caps LED itself (no bind needed).

-- Requires playerctl (was: bindl)
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })

-- Program submap: SUPER + E, then a letter to launch, then auto-reset.
local function execThenReset(cmd)
    return function()
        hl.dispatch(hl.dsp.exec_cmd(cmd))
        hl.dispatch(hl.dsp.submap("reset"))
    end
end

hl.define_submap("execProgram", function()
    hl.bind("space", execThenReset("kitty"))
    hl.bind("F", execThenReset("firefox"))
    hl.bind("D", execThenReset("discord"))
    hl.bind("C", execThenReset("code"))
    hl.bind("S", execThenReset("steam"))
    hl.bind("B", execThenReset("bolt"))
    hl.bind("O", execThenReset("obs"))
    hl.bind("K", execThenReset("kicad"))
    hl.bind("escape", hl.dsp.submap("reset"))
end)

hl.bind(mainMod .. " + E", hl.dsp.submap("execProgram"))

-- Screen capture: ~/.config/quickshell/dash/capture.sh (also the dash's
-- Capture tab). Screenshots save to ~/Pictures/Screenshots + clipboard.
local capture = "~/.config/quickshell/dash/capture.sh"
hl.bind(mainMod .. " + CTRL + 3",         hl.dsp.exec_cmd(capture .. " shot screen"))
hl.bind(mainMod .. " + CTRL + 4",         hl.dsp.exec_cmd(capture .. " shot region"))
hl.bind(mainMod .. " + CTRL + SHIFT + 4", hl.dsp.exec_cmd(capture .. " shot region annotate"))  -- satty
hl.bind(mainMod .. " + CTRL + 5",         hl.dsp.exec_cmd("~/.config/quickshell/dash/toggle.sh capture"))
-- start/stop recording (area + audio as picked in the Capture tab)
hl.bind(mainMod .. " + CTRL + R",         hl.dsp.exec_cmd("qs -c dash ipc call dash record"))


--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- Ignore maximize requests from apps.
hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})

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

-- Picture-in-picture (Firefox/Chromium video popouts): float, pin to every
-- workspace, keep the video's shape, park it bottom-right.
hl.window_rule({
    name  = "pip",
    match = { title = [[^(Picture-in-Picture|Picture in picture)$]] },
    float = true,
    pin   = true,
    keep_aspect_ratio = true,
    size  = "640 360",
    move  = "monitor_w-660 monitor_h-380",
})

-- Fix some dragging issues with XWayland
hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

---- Full screen always in a new workspace

-- VLC
hl.window_rule({
    name  = "vlc-workspace",
    match = { class = [[^(vlc)$]] },
    workspace = "name:vlc",
})
hl.window_rule({
    name  = "vlc-fullscreen",
    match = { class = [[^(vlc)$]] },
    fullscreen = true,
})

-- Steam
hl.window_rule({
    name  = "steam-workspace",
    match = { class = [[^steam_app_\d+$]] },
    workspace = "name:steam",
})
hl.window_rule({
    name  = "steam-fullscreen",
    match = { class = [[^steam_app_\d+$]] },
    fullscreen = true,
})

-- KiCad
hl.window_rule({
    name  = "kicad-workspace",
    match = { class = [[^kicad$]] },
    workspace = "name:kicad",
})
hl.window_rule({
    name  = "kicad-float",
    match = { workspace = "name:kicad" },
    float = true,
})
hl.window_rule({
    name  = "kicad-noanim",
    match = { class = [[^(kicad)$]] },
    no_anim = true,
})
-- Matches any window title containing "Schematic Editor" OR "PCB Editor"
hl.window_rule({
    name  = "kicad-editor-size",
    match = {
        initial_title = [[^(.*Schematic Editor.*|.*PCB Editor.*)$]],
        workspace     = "name:kicad",
    },
    size = "95% 95%",
})
hl.window_rule({
    name  = "kicad-editor-center",
    match = {
        initial_title = [[^(.*Schematic Editor.*|.*PCB Editor.*)$]],
        workspace     = "name:kicad",
    },
    -- ACCEPTED DEVIATION: the original was `center 1`, where the `1` meant
    -- "center ignoring the monitor's reserved area" (i.e. center on the full
    -- panel, disregarding waybar). Hyprland 0.56's Lua API types `center` as a
    -- strict boolean, so that argument cannot be expressed -- the window now
    -- centers within the usable area instead, sitting roughly half a bar-height
    -- lower. Cosmetic only, and deliberately accepted.
    -- If true monitor-centering is ever wanted back, drop `center` and use
    -- `move = "2.5% 2.5%"` (correct for the 95% x 95% size rule above).
    center = true,
})


---------------------
---- LAYER RULES ----
---------------------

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
