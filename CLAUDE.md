# OmniWM config

Personal config for OmniWM (tiling WM + scriptable menu-bar "shell" in Luau). Git repo; backups (`*.bak*`) and OmniWM's bundled `shell/default/` are gitignored. OmniWM 0.8 reads only `.luau` config; the old `.toml` files were migrated and removed, so don't recreate them.

## Layout
- `settings.luau`: main settings. **Written by the OmniWM Settings UI.** Only make targeted one-line edits; it rejects edits made while its UI is saving.
- `shell/shell.luau`: bar layout: `leading` / `center` / `trailing` widget lists, `priority` (what survives when the notch side overflows; first = kept longest), theme, per-widget options.
- `shell/widgets/<name>/init.luau`: **local overrides** of `shell/default/widgets/<name>/`. Deleting a folder restores the stock widget. Current overrides: `apple-menu` (logo = "omarchy"; logo paths in `lib/logos.luau`), `workspaces`, `stats`, `wifi`, `battery-details`, `media`. Also `lib/notification-style.luau` (unread dot on the notifications bell; needs Full Disk Access, which the user granted 2026-12-03).
- `shell/lib/`: shared code for overrides:
  - `look.luau`: skin (mono text, capsules)
  - `status.luau`: thresholds → colour tokens
  - `devstats.luau`: CPU/GPU/mem/disk/net panel
  - `logos.luau`
- `shell/default/`: bundled by OmniWM and overwritten on update. **Don't edit**; copy into `shell/widgets/` or `shell/lib/` instead. `require("../lib/x")` resolves user `shell/lib` first, then `default/lib`.
- `shell/omniwm.d.luau`: shell API types (`ctx.data`, `ui.*`, props). `omniwm-config.d.luau` in the app bundle covers `settings.luau`.

## Hard rules (from the user)
- **Nothing runs in the background.**
  - No `omniwm.launch`, `omniwm.after` timers, providers or programs, speed tests, or `init.luau` commands.
  - Only read data OmniWM already samples (`ctx.data.*`).
- **Detailed data only inside `popout()`**, so it's computed only while a panel is open. Bar `render()` stays cheap.
- **No Terminal / Automation / extra macOS permissions.** If a feature needs a program (e.g. `sudo pmset`, `ioreg`), ask first; the default answer has been no.
- **No graphs.** The user removed them; numbers only.
- **No speed test.** Providers keep a helper process running and bar widgets can't call them; the user uses fast.com instead. Wi‑Fi panel shows live traffic in Mbps only.
- **Look: soft, minimal.**
  - Colour only when it matters: neutral when fine; `warning` / `error` / `success` tokens via `shell/lib/status.luau`.
  - Colour goes on glyphs, rings and fills, not text.
- **Animations must not cost real CPU.** Prefer compositor transitions (`animate`, `appear`, keyed elements) over per-frame re-renders. Measure before and after.

## API gotchas learned
- `mask = true` on a container does **not** clip. Clip with a child `ui.path{ d = "M0 0 H1 V1 H0 Z", viewBox = {0,0,1,1}, mask = true }` (pattern from `default/widgets/focus-ribbon`).
- `#` on lists from `ctx.data` can return 0. Copy them into a plain table with a `for` loop first.
- `appear = { dx = … }` is an offset **relative** to the element's final position. A new `key` creates a fresh element.
- `omniwm.invokeFlexCommand` only works from a real mouse click.
- Images: `ui.image` ignores `blurRadius` and keeps its own fitted size. To blur, wrap it in a `ui.stack{ blurRadius = ≤64, scale = … }` (over 64 fails the whole widget). Use `scale` to make it cover an area.
- A bar pill that changes width (e.g. a title change, or a pause icon appearing) moves its open panel. Keep pills a fixed width.
- `omniwmctl query shell-widgets` can say "loaded" while a widget fails at render. A ⚠ in the bar means check the `error` field (state "failed").
- Album-art colours can't become the theme: OmniWM only generates palettes from the wallpaper (`theme = "wallpaper"`). A blurred-cover backdrop was tried and dropped: the user found it too blurry and it left inset edges. Don't bring it back.
- `ctx.data.power` on this Mac has no `health` or `temperature` (macOS doesn't publish them). Show "n/a" rather than hiding the row.
- Continuous bar animation costs **WindowServer** CPU, not OmniWM: `loop = {...}` ≈ +5–10%, `marquee = true` ≈ +10–15% (the bar redraws every frame). Measure with `top -pid $(pgrep -x WindowServer)`.
- Use a one-shot `pulse = { key, duration, dx/dy = {keyframes} }` instead. Keyframes are evenly spaced, relative to the resting `dx`/`dy`, and must end at exactly 0 (else "pulse.dx must end at zero"). It fires only when `key` changes in a live widget, not on reload.
- A `ui.stack` centres a child wider than itself (`align = "leading"` is ignored). Give the child an explicit `w` and shift it with `dx`.
- The notch splits the bar. The right side is ~664pt and full, and `priority` decides what drops (lowest first: `scratchpads`, `hidden-bar`, `notifications`). The left side has a little room.
- Tooltips: `help` is the native macOS tooltip, placed by macOS well below the cursor; it can't be moved. Opening a popout from `onHover` (`ui.popout(ctx)`) as a custom tooltip made the logo impossible to hover (user report, 2026-12-03). What works: `onHover` sets `ctx.state.hovered` and the pill widens to show the text in the bar (`widgets/apple-menu`).
- OmniWM moves bar pills to new slots instantly. `animate` on a widget's root doesn't make it glide (tested on `workspaces`: frames jump, no in-between). So when a pill changes width, its neighbours jump. Don't animate a pill's `w` either: later widgets draw on top, so a shrinking pill disappears under its neighbour while it animates.
- Lyrics: `shellPermissions.services.lyrics = true` in `settings.luau`; data in `ctx.data.lyrics` (LRCLIB-style synced lines).

## Verify a change
```sh
omniwmctl query shell-widgets            # each widget: "state": "loaded", no "error"
omniwmctl shell toggle <widget>          # open its panel (toggle again to close)
screencapture -x -R x,y,w,h out.png      # look at it (bar is y 0–40 on the built-in display)
ps -o %cpu= -p $(pgrep -x OmniWM)        # sample CPU; baseline is about 0–1% idle
```
Don't toggle panels while the user is actively using the machine. Close anything you open.
