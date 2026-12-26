-- Hyprland Lua config
-- Migrated from hyprland.conf (hyprlang) on 2026-08-09.
-- hyprlang was deprecated in Hyprland 0.55; the original is kept at
-- ~/.config/hypr/hyprland.conf.pre-lua-20260809 for reference.
-- Refer to https://wiki.hypr.land/Configuring/Start/

-- In three parts:
--   hyprland.lua (this file)     personal: programs, start-up apps, keys, mouse, app rules
--   theme.lua                    knight-shell: the look, and the programs the desktop is made of
--   ~/.config/dash/host/hypr.lua this machine: screen, graphics cards, its own devices and tools
-- A mistake in one of the other two is reported by Hyprland, and the rest still loads.
package.path = os.getenv("HOME") .. "/.config/dash/?.lua;" .. package.path
if package.searchpath("host.hypr", package.path) then
    require("host.hypr")
else    -- a machine without its own file: every screen at its best mode
    hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })
end
if package.searchpath("theme", package.path) then require("theme") end


---------------------
---- MY PROGRAMS ----
---------------------

local terminal    = "kitty"
local fileManager = "dolphin"
local menu        = "fuzzel"
local search      = "qs -c dash ipc call dash search"   -- the dash's search slab; fuzzel (menu) is the fallback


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
    -- nm-applet removed: its indicator icon has no tooltip and was invisible
    -- with the light breeze icon theme. Waybar's network module replaces it.
    -- hl.exec_cmd("nm-applet --indicator")
    -- Bluetooth tray icon (pairing wizard lives in blueman-manager).
    hl.exec_cmd("blueman-applet")
    -- Polkit agent: draws the password prompt when a GUI app asks for root
    -- (Dolphin admin actions, rog-control-center, etc.). Started directly, not
    -- via its systemd user unit, because graphical-session.target never activates.
    hl.exec_cmd("/usr/lib/hyprpolkitagent/hyprpolkitagent")
    -- was: exec-once = [workspace special:discord silent] discord
    hl.exec_cmd("discord", { workspace = "special:discord silent" })
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
end)


-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")


----------------------------
---- WINDOWS: BEHAVIOUR ----
----------------------------

hl.config({
    general = {
        -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
        resize_on_border = true,

        allow_tearing = false,

        layout = "dwindle",
    },
})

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
