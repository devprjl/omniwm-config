# omniwm-config

My [OmniWM](https://omniwm.app) setup for macOS: a dwindle tiling layout and a minimal Luau menu bar.

![bar](screenshots/bar.png)

- **Status-aware icons**: neutral when things are fine; they turn yellow or red only when CPU is busy, memory is under pressure, Wi‑Fi is weak or the battery is low (green while charging).
- **Now playing**: album art, title and previous / play-pause / next buttons right in the bar; click for Spotify-style synced lyrics that scroll smoothly.
- **Unread notifications**: a dot and count on the bell for notifications you haven't seen yet (needs Full Disk Access for OmniWM).
- **Battery**: charge, power draw, energy mode and cycle count.
- **Dev stats**: CPU/GPU temperatures, memory pressure, disk and live network speed, read only when a panel is open (nothing runs in the background).

| Now playing | Dev stats |
|---|---|
| ![media](screenshots/media.png) | ![stats](screenshots/stats.png) |
| **Battery** | **Wi‑Fi** |
| ![battery](screenshots/battery-details.png) | ![wifi](screenshots/wifi.png) |

Hotkeys: see [HOTKEYS.md](HOTKEYS.md).

Install: clone to `~/.config/omniwm` (or symlink it there) and reload OmniWM. Widget overrides are in `shell/widgets/`; delete a folder to go back to the stock widget.
