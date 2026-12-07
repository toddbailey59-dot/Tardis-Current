# TARDIS Shell

Fresh Quickshell desktop shell for the Arch + Hyprland TARDIS setup. It replaces
Waybar and dunst with a single shell process and keeps the existing keybind
semantics.

## Launch

Hyprland autostarts it from `~/.config/hypr/doctor.lua`:

```sh
quickshell -p /home/doctor/.config/quickshell/tardis-shell
```

The explicit `-p` path is required because the IPC calls also use it.

## Keybinds

| Keys | Action |
| --- | --- |
| `SUPER + A` | Application launcher |
| `SUPER + D` | Quick settings / volume / DND |
| `SUPER + N` | Notification center |
| `SUPER + K` | Power menu |
| `SUPER + SHIFT + V` | Clipboard history |
| `SUPER + I` | JARVIS / OpenCode panel |
| `SUPER + H` | Keybinds overlay |
| `SUPER + TAB` | Workspace overview, cycle forward |
| `SUPER + SHIFT + TAB` | Workspace overview, cycle backward |
| `SUPER + G` | Floating OpenCode terminal session |
| `SUPER + ALT + A` | Local AI chat in Kitty (llama-chat) |
| `SUPER + O` | Open WebUI in the default browser |
| `SUPER + C` | TARDIS calendar in the default browser |
| `SUPER + R` | Spoken TARDIS morning brief |
| `SUPER + SHIFT + E` | VS Code (TARDIS workspace) |
| `Print` / `SHIFT + Print` | Full / region screenshot |

All other binds remain unchanged in `~/.config/hypr/keybinds.txt` and
`~/.config/hypr/doctor.lua`.

## Application icons

The launcher uses Qt's `hicolor` theme. Your user-level
`~/.local/share/icons/hicolor/index.theme` inherits `Papirus-Dark`, so app
icons are complete and consistent. To install or refresh them:

```sh
~/bin/tardis-icons install
~/bin/tardis-icons status
```

The icon theme data is large and is not stored in the git backup; the installer
script and Qt appearance config are.

## Bar icons

The top bar uses a live `iconStyle` setting:

- `papirus` (default): full-colour icons from the system icon theme, including
  weather, volume, notifications, the gear and the logo.
- `glyph`: the original monochrome unicode symbols (`◈`, `☀`, `◖`, `●`, `⚙`).
- `emoji`: Noto Color Emoji equivalents (`🛸`, `☀️`, `🔊`, `🔔`, `⚙️`).

Switch instantly from the APPEARANCE section of the settings panel, or with
`settingsSet iconStyle glyph|papirus|emoji`. `BarIcon.qml` renders all three
styles, so the rest of the bar keeps the same tooltips and click behaviour.

## Settings

GUI: click the gear in the bar, or use the `SETTINGS` button in quick settings.
The panel is grouped into APPEARANCE, BAR & TOOLTIPS, BEHAVIOUR, INTEGRATIONS and
PANEL. Sliders and text fields commit on change/Enter. Enable **Live preview** to
fade the backdrop so you can watch the bar change while editing.

CLI:

```sh
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis settingsList
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis settingsGet barHeight
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis settingsSet barHeight 40
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis settingsReset
```

Settings are stored in `settings.json` next to this README and are applied
immediately. Available keys:

- **Appearance**: `accent` (`blue`/`gold`/`green`/`red`), `accentCustom`
  (`#rrggbb` or `#rrggbbaa`, overrides `accent`), `theme` (`tardis`/`midnight`/
  `ember`/`nord`), `iconStyle` (`glyph`/`papirus`/`emoji`), `barOpacity`,
  `panelOpacity`, `scrimOpacity`, `fontFamily`, `fontScale`, `panelPadding`
- **Bar and tooltips**: `barHeight`, `cornerRadius`, `barMargin`, `barGap`
  (space between the bar and windows), `barSpacing`, `workspaceWidth`,
  `barPosition` (`top`/`bottom`), `barHidden`, `popupsEnabled` (click bar
  widgets to open their popups), `warningColors` (amber/red temp & memory
  thresholds), `showLogo`, `showAudio`,
  `showNotifications`, `showClock`, `showGear`, `showTooltips`, `tooltipDelay`,
  `animationSpeed`, `volumeStep`
- **Behaviour**: `launcherColumns`, `popupTimeout`, `clock24h`, `clockSeconds`,
  `clockShowDate`,
  `showWindowTitle`, `showWorkspaceNumbers`, `dnd`, `animate`
- **Integrations**: `showSysStats`, `showWeather`, `weatherLat`, `weatherLon`,
  `weatherUnit` (`C`/`F`), `weatherRefresh`, `wallpaperSlideshow`,
  `wallpaperSlideshowMinutes`

Examples:

```sh
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis settingsSet theme nord
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis settingsSet iconStyle papirus
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis settingsSet barPosition bottom
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis settingsSet accentCustom '#7dd3fc'
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis settingsSet fontScale 1.1
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis previewSettings true
```

Weather is set to Harrow, Ontario (`42.03339, -82.91654`) in °C. Change it from
the settings panel or with `settingsSet weatherLat` / `settingsSet weatherLon` /
`settingsSet weatherUnit`; the refresh happens automatically, no reload needed.

Weather comes from Open-Meteo (no API key). System stats are read from
`/proc/loadavg`, `free`, and hwmon/thermal sysfs nodes.

## IPC

```sh
qs ipc -p /home/doctor/.config/quickshell/tardis-shell show
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis toggleLauncher
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis togglePower
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis toggleNotifications
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis toggleQuick
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis toggleClipboard
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis toggleChat
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis toggleHelp
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis toggleWeather
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis toggleCalendar
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis toggleSystem
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis overviewCycle
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis overviewCycleBack
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis closeOverlays
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis reloadShell
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis previewSettings true
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis statsInfo
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis statsRefresh
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis wallpaperNext
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis wallpaperInfo
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis toggleWallpaperGallery
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis openEmail gmail
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis openEmail hotmail
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis openCalendar
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis pushBackups
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis suggestMovie cyberpunk
qs ipc -p /home/doctor/.config/quickshell/tardis-shell call tardis findOnYoutube "arrival 2016 trailer"
```

The assistant actions also live in `~/.local/bin/tardis-actions`, the JARVIS
panel buttons, Open WebUI tools, and the OpenCode `tardis` MCP server.
`pushBackups` commits and pushes to all configured backup remotes.

## Notes

- Bars are created per monitor; workspace buttons are filtered to that monitor.
- Hovering a bar widget (workspace, title, weather, stats, audio, notifications,
  clock, gear) shows a pill-shaped tooltip just below the bar with details about
  that indicator.
- Clicking the weather widget opens a forecast popup (`WeatherPopup.qml`):
  current conditions, feels-like, humidity, wind, sunrise/sunset, next hours
  and the 7-day outlook, with a REFRESH button. `weather.sh` requests the
  forecast fields from Open-Meteo in one call.
- Clicking the clock opens a month calendar popup (`CalendarPopup.qml`) with
  month navigation, today highlighted, and a button to open the TARDIS
  calendar. All popups are centred on the focused screen, render their
  content 15% larger than the base layout (`ui` scale in each popup), toggle
  from the bar, close each other, and close on Escape.
- Clicking the load/temp/memory widget opens a SYSTEM popup
  (`SystemPopup.qml`): memory bar (used + cache), swap, every hwmon sensor
  with its label, load averages and the top five processes by RSS.
  `sysstats.sh` emits all of it as one JSON line (every 5 s):
  `load/load5/load15`, `uptime`, memory totals in KiB, `cpuTemp`/`gpuTemp`
  and `sensors`/`procs` arrays.
- The bar's stats text turns gold when temp >= 75 °C or memory >= 75 %, and
  red when temp >= 85 °C or memory >= 90 %. `cpuTemp` is the hottest
  k10temp reading *excluding* Tctl (which carries AMD's offset), so the bar
  reflects the real die/CCD temperature.
- The shell owns `org.freedesktop.Notifications`; dunst is killed at startup.
- Volume/mute changes raise a brief notification (suppressed when DND is on).
- Live workspace previews use `ScreencopyView`.
- The wallpaper gallery enumerates pairs with `wallpapers.sh` and applies the
  selected pair through `~/bin/wp-apply` (dual-monitor, one IPC call each).
- The two icon warnings for `applications-system` and
  `preferences-system-network` come from missing icon-theme entries and are
  cosmetic.
