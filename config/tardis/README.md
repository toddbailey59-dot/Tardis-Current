# tardis

One source of truth for the TARDIS desktop: a **theme generator** and a single
**control CLI**, replacing the palette copies and ad-hoc `qs ipc …` strings that
used to live in the Hyprland config, kitty, and the Quickshell shell.

## Layout

```
bin/tardis          the CLI (symlinked into ~/bin)
bin/welcome         welcome-window contents (kitty --class welcome)
theme/gen.py        palette -> Hyprland / kitty / QML generator
theme/palettes/     the palettes; each JSON is the whole theme
build/              reviewable copies of generated artifacts (tracked)
install.sh          symlink bin/tardis into ~/bin
```

## The palette pipeline

One file per theme under `theme/palettes/`. Applying one writes every surface:

| Output | Consumed by |
|---|---|
| `~/.config/hypr/theme.lua` | `require("theme")` in `doctor.lua` |
| `~/.config/kitty/theme.conf` | `include theme.conf` in `kitty.conf` |
| `~/.config/quickshell/tardis-shell/Palette.js` | `Settings.qml` (`import … as Palettes`) |
| `~/.local/state/tardis/current-theme` | the CLI's notion of "current" |

```sh
tardis theme list
tardis theme set midnight     # Hyprland + kitty + shell
tardis theme show
```

The Settings panel's theme buttons and `settingsSet theme` both call
`Settings.applyTheme()`, which runs `tardis theme generate`. So switching the
palette from inside the shell now recolors Hyprland borders/shadows and kitty
as well — the QML theme setting can no longer drift from the rest of the
desktop.

## The CLI

```sh
tardis shell launcher          # was: qs ipc -p … call tardis toggleLauncher
tardis shot region             # was: ~/bin/shot-window (did not exist)
tardis scratchpad              # was: ~/bin/toggle-scratchpad (did not exist)
tardis cam                     # front door via Reolink P2P (bairelay + mpv)
tardis ai ask "task..."        # local AI via jarvis (agent loop: tools + answer)
tardis ai code "task..." --out f.py   # local AI: write + compile + run + self-correct
tardis wp next
tardis welcome                 # was: ~/bin/welcome (did not exist)
tardis reload
tardis status
tardis doctor      # bind binaries exist, units healthy, theme files in sync
```

## Install

```sh
./install.sh
```

This only creates `~/bin/tardis`. It does not touch the live config; the
generator does that on first `tardis theme apply`.

## Backups

The project is included in `~/tardis-backup` (`config/tardis/`). `~/bin/tardis`
is a symlink into this repo, so the repo is the thing to restore.

This repo also has its own mirrors:

| Remote | Location |
|---|---|
| `origin` (fetch) | `rassilon:tardis.git` |
| `origin` (push) | Rassilon + `/home/doctor/backups/tardis.git` |
| `usb` | `/run/media/doctor/KINGSTON/Tardis-Stuff/tardis.git` |

`tardis push` pushes to `origin` and, when the KINGSTON drive is mounted, `usb`.
GitHub is not configured yet; once the empty repo exists, add it with:

```sh
git remote set-url --add --push origin https://github.com/toddbailey59-dot/tardis.git
```

## Front door cam

The front door is a Reolink **Argus Pro** battery camera. Reolink does not
expose RTSP/ONVIF or a web UI in battery mode, and the camera listens on no
LAN port at all (`10.13.13.20:9000` is refused even while the app is
streaming). What it *does* do is register with Reolink's P2P relay, so it can
be reached over UDP through a discovered relay address.

`bairelay` speaks that Baichuan/P2P protocol and republishes a normal RTSP
stream on loopback. `tardis cam` then opens it in mpv:

```sh
tardis cam            # toggle the floating front-door window
tardis cam stop
tardis cam status
```

`SUPER + SHIFT + D` does the same, and it is listed in the `SUPER + H` overlay.
It also appears in the shell launcher as **Front Door Camera**. The window rule
`tardis-cam` opens it as a
floating 960×536 window **centred on workspace 10** (not pinned, so it stays on
that workspace and the other workspaces are untouched).

Pieces:

| Piece | Path / unit |
|---|---|
| bridge binary | `~/bin/bairelay` (v1.1.2, third-party) |
| camera config | `~/.config/bairelay/config.toml` (0600, admin password) |
| service | `bairelay.service` (user unit, `rtsp`, enabled at login) |
| stream | `rtsp://127.0.0.1:8554/frontdoor/main` (H.264 1920×1072 + AAC) |

### Installing / replacing the bridge

`bairelay` is not stored in this repo (18 MB, not our code). It is upstream,
AGPL-3.0-or-later: <https://github.com/mgc8/bairelay> (also on crates.io as
`bairelay`). Either take a prebuilt binary from the GitHub releases page, or:

```sh
rustup default stable        # crate needs Rust 1.93+; rustup has no default here
cargo install bairelay
```

Copy the result to `~/bin/bairelay` and check it with `bairelay --version`.

The camera must already be paired to a Reolink account in the phone app — that
account pairing is what puts it on the P2P relay that bairelay discovers.

### Operating it

```sh
systemctl --user status bairelay
systemctl --user restart bairelay    # after editing the config
journalctl --user -u bairelay -f     # discovery / login / stream
```

To change quality, edit `stream` in the config (`main` or `sub`) and restart
the unit; the RTSP paths are `/frontdoor/main` and `/frontdoor/sub`. The camera
sleeps when idle: `idle_disconnect = true` with a 45 s timeout, so it only
powers its radio while something is watching. A cold open takes roughly
10–30 s (relay discovery, login, first keyframe) — that is the camera, not the
desktop.

Passwords: the live config holds the camera's admin password in plaintext
(mode 0600). The backup repo ships it as `REDACTED`, so after a restore put the
real password back or the unit will fail to log in.

### Troubleshooting

- **Black window for ~10–30 s** — normal; the camera is waking. The journal
  line `Relay success …` marks the moment it is reachable.
- **`tardis cam status` says off but a window is open** — the window was closed
  outside the CLI; run `tardis cam` once to reopen (stale pidfile is ignored).
- **Login failures in the journal** — the password changed in the Reolink app,
  or the camera is flat. Update `~/.config/bairelay/config.toml` and restart
  the unit.
- **Do not chase LAN ports.** Port 9000 staying refused is correct for this
  camera in battery mode; traffic goes over the relay, not to `10.13.13.20`.

`tardis doctor` checks the binary, config mode, unit state and the 8554
listener.

### Second host: master

The same bridge runs on `master.gallifrey.home` (dwm/X11, `10.13.13.15`). No WM
rule is needed there because dwm's `rules[]` already floats every `mpv` window,
so the cam opens centred at 960×536. Instead of a Hyprland bind it has a rofi
drun entry (`~/.local/share/applications/front-door-cam.desktop`, shown as
**Front Door Camera** under `SUPER + A`) and the same toggle script installed
as `~/bin/cam`. Host-specific notes live in `~/.config/bairelay/README.md`
there.

## Session services

Autostart is systemd, not a pile of `sleep`s. Units live in
`~/.config/systemd/user/` and are pulled in by `graphical-session.target`:

| Unit | Does |
|---|---|
| `tardis-shell.service` | Quickshell shell, `Restart=on-failure` |
| `tardis-hyprpaper.service` | hyprpaper + wallpaper pair applied on start/restart |
| `tardis-welcome.service` | welcome window, after the shell |
| `hyprpolkitagent.service` | vendor polkit agent (enabled) |
| `bairelay.service` | front-door camera bridge (`default.target`, not Hyprland-bound) |
| `dunst.service` | **masked** — the shell owns notifications |

```sh
systemctl --user status tardis-shell
journalctl --user -u tardis-shell -f
tardis status            # includes the three unit states
tardis doctor            # catches binds pointing at missing binaries
```

Screen locking is manual (`SUPER + L`, `hyprlock`). No idle daemon is installed
on purpose; there is no auto-lock or lock-on-suspend.

## Local AI

The local brain is the TARDIS stack: llama.cpp (Vulkan) running
`qwen2.5-coder-7b-instruct-q4_k_m` behind the OpenAI-compatible proxy at
`http://127.0.0.1:8080/v1`, plus the `jarvis` agent
(`/home/doctor/Jarvis`) that fronts it.

Jarvis has real tools (write/read files, run shell, run Python, memory) and a
self-verifying code writer. This is the part that is supposed to *write code*,
not just talk about it:

```sh
tardis ai ask "task..."                     # agent loop: pick a tool, observe, answer
tardis ai code "task..." --out out.py      # generate -> compile -> run -> self-correct
```

The code path is what you want when you say "make it write code":

- `jarvis` brains speak an OpenAI-compatible `/chat/completions` endpoint; tool
  use goes through native `tools` + `tool_calls` (with a JSON fallback), so the
  model can actually act instead of just answering.
- The code writer generates a single runnable Python file, compiles it, runs it,
  and feeds failures back to the model for self-correction (max 3 iterations).

The local OpenCode provider (`local/qwen2.5-coder-7b` in
`~/.config/opencode/opencode.json`, backend `http://127.0.0.1:8080/v1`) gives
OpenCode the write/edit/bash tools for coding sessions (`SUPER + G`, or the shell
chat's **ASK OPENCODE** / **OPEN FULL SESSION**).

## Next

- `tardis theme set` on a per-monitor basis is out of scope; palettes are global.
- Plugin manifest for the shell's panels (`panel`/`overlay`/`service` types) once
  the flat QML files get unwieldy.
