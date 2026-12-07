-- doctor.lua -- 4th Doctor / TARDIS theme for Hyprland
require("monitors")
require("workspaces")
require("theme")

-- One entry point for the desktop; absolute because ~/bin is not on the
-- session PATH inherited by Hyprland.
local TARDIS = "/home/doctor/bin/tardis"

-- ---------- look ----------
hl.config({
    ecosystem = {
        no_donation_nag = true,
    }
})

hl.config({
    general = {
        gaps_in      = 2,
        gaps_out     = 2,
        border_size  = 3,
        layout       = "dwindle",
    },
    decoration = {
        rounding         = 12,
        active_opacity   = 0.98,
        inactive_opacity = 0.92,
        shadow = {
            enabled      = true,
            range        = 12,
            render_power = 3,
        },
        blur = {
            enabled  = false,
            size     = 6,
            passes   = 2,
            vibrancy = 0.2,
            xray     = false,
        },
    },
    animations = { enabled = false },
})

hl.config({
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
    },
})

-- ---------- autostart ----------
-- Session services live in ~/.config/systemd/user and are pulled in by
-- graphical-session.target: tardis-shell, tardis-hyprpaper (which also
-- applies the current wallpaper pair), tardis-welcome and hyprpolkitagent.
-- dunst is masked because the Quickshell shell owns
-- org.freedesktop.Notifications.
-- Inspect with: systemctl --user status tardis-shell

local SUPER = "SUPER"

-- wallpaper switcher
hl.bind(SUPER .. " + W", hl.dsp.exec_cmd(TARDIS .. " wp next"))
hl.bind(SUPER .. " + SHIFT + W", hl.dsp.exec_cmd(TARDIS .. " shell gallery"))

-- extra terminals / apps
hl.bind(SUPER .. " + T", hl.dsp.exec_cmd("alacritty"))
hl.bind(SUPER .. " + A", hl.dsp.exec_cmd(TARDIS .. " shell launcher"))
hl.bind(SUPER .. " + F", hl.dsp.exec_cmd("firefox"))
hl.bind(SUPER .. " + B", hl.dsp.exec_cmd("librewolf "))
hl.bind(SUPER .. " + G", hl.dsp.exec_cmd("kitty --class ai -e opencode"))
hl.bind(SUPER .. " + ALT + A", hl.dsp.exec_cmd("kitty --class ai-chat -e /home/doctor/.local/bin/llama-chat"))
hl.bind(SUPER .. " + SHIFT + E", hl.dsp.exec_cmd("/home/doctor/.local/bin/code /home/doctor/Code/tardis.code-workspace"))
hl.bind(SUPER .. " + O", hl.dsp.exec_cmd("xdg-open http://127.0.0.1:3000"))
hl.bind(SUPER .. " + ALT + C", hl.dsp.exec_cmd("xdg-open http://127.0.0.1:3010"))
hl.bind(SUPER .. " + R", hl.dsp.exec_cmd("/home/doctor/.local/bin/morning-brief run --speak"))

-- system / theme
hl.bind(SUPER .. " + H", hl.dsp.exec_cmd(TARDIS .. " shell help"))
hl.bind(SUPER .. " + K", hl.dsp.exec_cmd(TARDIS .. " shell power"))
hl.bind(SUPER .. " + L", hl.dsp.exec_cmd("hyprlock"))

-- screenshots: all three go through the CLI so filenames (ms suffix), the
-- Pictures directory and error handling stay in one place.
hl.bind("Print",         hl.dsp.exec_cmd(TARDIS .. " shot"), { locked = true })
hl.bind("SHIFT + Print", hl.dsp.exec_cmd(TARDIS .. " shot region"), { locked = true })
hl.bind(SUPER .. " + Print", hl.dsp.exec_cmd(TARDIS .. " shot window"), { locked = true })

-- omasnap: capture, annotate and OCR (Omarchy app, native Hyprland overlay)
hl.bind(SUPER .. " + SHIFT + A", hl.dsp.exec_cmd("omasnap"))

-- color picker: pick any pixel, hex goes to clipboard (hyprpicker)
hl.bind(SUPER .. " + SHIFT + C", hl.dsp.exec_cmd("hyprpicker -a"))

-- quickshell panels
hl.bind(SUPER .. " + N", hl.dsp.exec_cmd(TARDIS .. " shell notifications"))
hl.bind(SUPER .. " + D", hl.dsp.exec_cmd(TARDIS .. " shell quick"))
-- front door cam: mirror the phone (battery doorbell has no LAN stream)
hl.bind(SUPER .. " + SHIFT + D", hl.dsp.exec_cmd(TARDIS .. " cam"))
hl.bind(SUPER .. " + SHIFT + V", hl.dsp.exec_cmd(TARDIS .. " shell clipboard"))
hl.bind(SUPER .. " + I", hl.dsp.exec_cmd(TARDIS .. " shell chat"))

-- workspace overview is built into the TARDIS shell
hl.bind(SUPER .. " + TAB", hl.dsp.exec_cmd(TARDIS .. " shell overview"))
hl.bind(SUPER .. " + SHIFT + TAB", hl.dsp.exec_cmd(TARDIS .. " shell overview-back"))

-- close window as SUPER+SHIFT+Q
hl.bind(SUPER .. " + SHIFT + Q", hl.dsp.window.close())

-- ---------- window rules ----------
hl.window_rule({
    name = "gnome-calendar-float",
    -- Hyprland matches these with regex, not Lua patterns: use \. not %.
    match = { class = "^org\\.gnome\\.Calendar$" },
    float = true,
    center = true,
    pin = true,
    size = { 1100, 800 },
})
hl.window_rule({
    name  = "ai-float",
    match = { class = "^ai$" },
    float = true,
    size  = { 1280, 800 },
})
hl.window_rule({
    name  = "welcome-float",
    match = { class = "^welcome$" },
    float = true,
    size  = { 1100, 660 },
    move  = "center center",
})
hl.window_rule({
    name  = "forecast-float",
    match = { class = "^forecast$" },
    float = true,
    pin   = true,
    size  = { 1100, 800 },
    center = true,
})
hl.window_rule({
    name  = "spotify-float",
    match = { class = "^spotify$" },
})

-- front door cam: live RTSP via bairelay, centred on workspace 10.
hl.window_rule({
    name      = "tardis-cam",
    match     = { class = "^tardis-cam$" },
    workspace = "10",
    float     = true,
    center    = true,
    size      = { 960, 536 },
})



