# Lock, sleep, and login screen — how this is wired

Set up 2026-08-10. Covers three separate systems that are easy to confuse:

| What | Program | When it runs |
|---|---|---|
| Suspend on lid close | systemd-logind | always, kernel/systemd level |
| Lock screen | hyprlock, triggered by hypridle | inside a running Hyprland session |
| Login screen (greeter) | SDDM + sddm-astronaut-theme | before any session exists |

hyprlock is **not** the login screen and cannot be — it locks a session that already
exists. SDDM runs before there is a session. They share no config.

---

## 1. Lid close → sleep

Nothing was configured for this. `HandleLidSwitch=suspend` is the systemd-logind
**default** and was already correct. `/etc/systemd/logind.conf` is entirely commented out.

**Gotcha that looks like a bug:** `HoldoffTimeoutSec` (default 30s) makes logind
**ignore lid events for 30 seconds after a resume**, so the machine can't bounce
straight back to sleep as you open it. Close-open-close testing therefore looks
broken when it isn't. Wait ~30s after waking before retesting.

Also relevant: `HandleLidSwitchDocked=ignore` (default) means lid close does nothing
when an external display is attached.

Check what actually happened:
```sh
journalctl -b | grep -iE 'Lid (closed|opened)|suspend entry|suspend exit'
```

## 2. Lid close → lock

- `~/.config/hypr/hypridle.conf` — `before_sleep_cmd = loginctl lock-session`
- `~/.config/hypr/hyprlock.conf` — the lock screen itself
- `~/.config/hypr/hyprland.lua` (autostart block) — `hl.exec_cmd("hypridle")`

Chain: lid closes → logind suspends → PrepareForSleep → hypridle runs
`loginctl lock-session` → logind emits Lock → hypridle runs `lock_cmd` → hyprlock.

hypridle takes a **sleep inhibitor** until the lock is actually up ("Inhibited sleep
with fd N" in its log), so the machine cannot suspend before the locker is showing.

**The failure mode that cost the most time:** if hypridle isn't running, nothing
listens for the Lock signal and `loginctl lock-session` silently does nothing —
exits 0, no error. Always check `pidof hypridle` first.

hypridle only starts from the Hyprland autostart block, which runs **only at session
start**. Editing `hyprland.lua` does nothing to a session that's already running.
To start it in a live session: `systemctl --user start hypridle` (stop it again
before restarting Hyprland, or you get two).

**Do not** `systemctl --user enable hypridle`. The packaged unit is
`WantedBy=graphical-session.target`, and that target is **inactive** here — Hyprland
launched from SDDM never activates it. Worse, plasma-desktop's units are wired into
that target, so activating it would try to pull a second compositor into the session.

Two hyprlock settings exist specifically to close the window where the desktop is
visible before the lock paints — don't undo them:
- `animation = fadeIn, 0, 1, linear` — the `0` disables fade-in. Upstream ships it
  enabled, which fades the lock up from fully transparent, i.e. your desktop is
  plainly readable for the duration.
- `--immediate-render` in `hypridle.conf`'s `lock_cmd` — paints at once instead of
  waiting for the screenshot and blur passes.

Escape hatch if hyprlock ever wedges: Ctrl+Alt+F2 to a TTY, `pkill hyprlock`.

## 3. Login screen (SDDM)

- Theme: `sddm-astronaut-theme` (AUR, Qt6, actively maintained)
- Our config: `/usr/share/sddm/themes/sddm-astronaut-theme/Themes/gold.conf`
- Background: `.../Backgrounds/glass-bg.png` (generated with ffmpeg, dark glass + metallic gold)
- Live via: `/etc/sddm.conf.d/theme.conf` → `[Theme] Current=sddm-astronaut-theme`
- Selected via: `metadata.desktop` → `ConfigFile=Themes/gold.conf`

Preview **without logging out** — this is safe and touches nothing:
```sh
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/sddm-astronaut-theme
```

**Never `systemctl restart sddm` while logged in** — it kills your running session.
Changes here take effect at next boot.

### The maintenance burden

`sddm-astronaut-theme` declares **no pacman backup files**, so a package update
overwrites `metadata.desktop` and resets `ConfigFile` to the stock preset.
`gold.conf` itself survives — pacman doesn't own it.

Symptom: login screen reverts to the stock astronaut look. **Login still works** —
this is cosmetic, not a lockout. Fix:

```sh
sudo sed -i 's|^ConfigFile=.*|ConfigFile=Themes/gold.conf|' \
  /usr/share/sddm/themes/sddm-astronaut-theme/metadata.desktop
```

That sed is anchored and idempotent — it either matches the one line or does nothing,
and it cannot produce a malformed file. Re-running it is always safe.

To end this permanently: copy the theme tree to
`/usr/share/sddm/themes/astronaut-gold` (~19 MB), point that copy's `metadata.desktop`
at `gold.conf`, and set `Current=astronaut-gold`. Nothing pacman does can touch an
unowned directory — at the cost of no upstream updates.

### If the greeter breaks

In escalating order:
1. Wrong theme shown → re-run the sed above.
2. Greeter broken/blank → Ctrl+Alt+F2 to a TTY, `sudo rm /etc/sddm.conf.d/theme.conf`,
   `sudo systemctl restart sddm`.
3. Nothing graphical → boot with `systemd.unit=multi-user.target` from the bootloader.

SDDM occupies one VT; the others are unaffected, so console login always works.
That's the real guarantee — it doesn't depend on SDDM's own theme fallback.

### Rejected: hyprlock as the login screen

Considered SDDM autologin + immediate hyprlock, so you'd boot straight to the gold
lock screen. Rejected: SDDM fails **closed** (broken theme → no desktop), autologin
fails **open** (hyprlock fails to start → live unlocked session at boot). On Arch that
isn't hypothetical — an upstream rename silently killed the wallpaper daemon
(`swww` → `awww`, see the note in `hyprland.lua`), and hyprlock itself shipped with no
config and refused to launch until one was written.

Note the disk is **not encrypted**, so physical access defeats all of this regardless;
the argument above is only about the fail-open/fail-closed difference.

---

## Quick reference

```sh
pidof hypridle                    # the #1 cause of "locking stopped working"
loginctl lock-session             # lock now (same path suspend uses)
systemctl --user start hypridle   # start in an already-running session
journalctl --user -u hypridle -n 20
sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/sddm-astronaut-theme
```

Backups left in place: `metadata.desktop.orig`, `theme.conf.orig` (eucalyptus-drop),
`hyprland.conf.pre-lua-20260809`.

---

## 2026-12-21: one face for lock and login

Lock screen and login screen are now the same QML screen:
`~/.config/quickshell/lock/face/Face.qml` (sharp wallpaper, gold filigree
frame + knotwork password ring from the zoci-ui pack, clock/password on the
left of the art).

- **Lock**: `~/.config/quickshell/lock/shell.qml` (Quickshell WlSessionLock +
  PAM via `/etc/pam.d/hyprlock`). hypridle `lock_cmd` runs `qs -c lock`;
  `inhibit_sleep = 3` holds suspend until the lock sets logind's LockedHint.
  hyprlock.conf is kept as the fallback locker.
- **Login**: SDDM theme `dash` = `sddm/Main.qml` + a copy of `face/`, installed
  to `/usr/share/sddm/themes/dash` by `sudo ~/.config/quickshell/lock/install-sddm.sh`
  (unowned dir: pacman never resets it, unlike the astronaut theme). Re-run
  the installer after changing the face. Preview: `preview-sddm.sh`.
  Undo: restore `/etc/sddm.conf.d/theme.conf.bak-dash`.
- **Preview the lock without locking**: `LOCK_PREVIEW=1 qs -c lock`
  (`qs -c lock ipc call lock quit` closes it).
- **Wallpaper** is a copy at `face/assets/wallpaper.png` (SDDM can't read ~);
  re-copy + re-run the installer if you change it.

Fails closed: if the qs lock dies, Hyprland keeps the session locked
(`misc.allow_session_lock_restore = true`). Rescue from a TTY:
`~/.config/quickshell/lock/rescue.sh` (swaps in hyprlock).

### Right-side readouts (added 2026-12-21)
Layout: bar gauges top-left; clock, date, weather top-right; password in the
hollow of the wave, inside the spiral's outer arm.
`face/Readouts.qml` draws a golden spiral (r = r0 * phi^(-t/90), 8 steps)
fitted to the figure's curl, constant. It's also the day: sunrise at the wave
tail, sunset over his head (outer sweep, gold); night is the inner coil to the
eye (silver); the passed part is lit and the sun / moon sits at "now".
Streaks of light run along the spiral's whirling-square construction lines
(exactly horizontal/vertical, invisible) in the spiral's turning direction,
at random. Preview: `LOCK_PREVIEW=1 qs -c lock` (Esc closes; add
LOCK_RING_ONLY=1 for the spiral alone; `ipc call lock fakeDay` for a daytime
look; `ipc call lock spiral ex ey r0 start sweep` to move it).
- Lock: data from `lockstats.sh` (dash `sysinfo.sh` + `wpctl get-volume` +
  backlight + the dash's weather CACHE; no network, never wakes the dGPU).
- Login: Main.qml reads world-readable /proc and /sys itself (XHR, enabled by
  `QML_XHR_ALLOW_FILE_READ=1` in GreeterEnvironment, set by install-sddm.sh).
  No disk/volume/weather at login (no session yet).
- Never shown: notifications, media titles, window titles, network names/IPs,
  Bluetooth/audio device names, clipboard, apps using mic/screen.
- Lock IPC helpers (setMessage/setCaps/shake/testAuth/state/quit) only act in
  LOCK_PREVIEW mode; nothing over IPC can unlock.

### Fallback (2026-12-21)
hypridle's `lock_cmd` is `~/.config/quickshell/lock/lock.sh`: it starts the
qs lock and waits up to 3 s for logind's LockedHint; if the qs lock didn't come
up (e.g. a QML error while editing the face), it kills it and runs hyprlock.
A broken lock screen never means an unlocked session.

Note: `face/assets/wallpaper.png` (a copy of ~/Pictures/lower-abyss.png) is NOT
in the dotfiles repo (third-party art). On a fresh checkout:
`cp ~/Pictures/lower-abyss.png ~/.config/quickshell/lock/face/assets/wallpaper.png`
(without it the lock/login face falls back to plain navy).
