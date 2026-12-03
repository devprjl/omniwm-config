-- Local override of the media widget (Spotify-style).
--  * Bar: album-art thumbnail + title in a FIXED-width pill, so pausing / skipping never resizes it
--    (a resizing pill moved the open panel). Paused = dimmed. Right-click toggles play/pause.
--  * Panel: theme colours (album-art backdrop was dropped: too blurry), fixed-height sections, truly centred controls, and smooth-scrolling synced lyrics.
-- Lyrics are only read inside popout(). Delete this folder to go back to the stock widget.

local look = require("../lib/look")
local media = require("../lib/media")

local WHITE = "foreground"
local SOFT = "secondaryForeground"
local FAINT = "secondaryForeground/0.7"
local PRESS = { response = 0.18, bounce = 0 }

-- macOS Now Playing often re-publishes without artwork on play/pause, which showed the
-- fallback icon. Remember the last cover per track and reuse it while it is missing.
local lastArt = { key = "", art = nil :: string? }
local function artwork(ctx): string?
    local playing = ctx.data.media
    if not playing then
        return nil
    end
    local key = playing.title .. "\0" .. (playing.artist or "")
    if playing.artwork then
        lastArt.key, lastArt.art = key, playing.artwork
        return playing.artwork
    end
    if lastArt.key == key then
        return lastArt.art
    end
    return nil
end

local function clip(key: string, w: number, h: number)
    return ui.path{ key = key, w = w, h = h, viewBox = { 0, 0, 1, 1 }, d = "M0 0 H1 V1 H0 Z", mask = true }
end

-- ── Bar ────────────────────────────────────────────────────────────────────────────────────

local function thumb(ctx, scale: number)
    local size = 18 * scale
    local art = artwork(ctx)
    if art then
        return ui.image{ image = art, w = size, h = size, radius = 4 * scale }
    end
    return ui.stack{ w = size, h = size, radius = 4 * scale, fill = "foreground/0.08",
        look.glyph{ name = "music.note", size = 10 * scale, color = "secondaryForeground" } }
end

local function barButton(symbol: string, command: string, scale: number)
    return ui.stack{ w = 20 * scale, h = 20 * scale, radius = 10 * scale, onClick = command,
        hover = "foreground/0.10", pressFill = "foreground/0.18", pressScale = 0.85, pressAnimate = PRESS,
        look.glyph{ name = symbol, size = 10 * scale, weight = "bold", color = "foreground" } }
end

function render(ctx)
    local m = media.state(ctx)
    if not m then
        return ui.box{ w = 0, h = 0 }
    end
    local scale = look.scale(ctx)
    local dim = if m.playing then 1 else 0.55
    local props = { gap = 7 * scale,
        ui.stack{ opacity = dim, animate = 0.25, thumb(ctx, scale) } }
    if not ctx.data.bar.style.vertical then
        -- Fixed widths (a resizing pill moves the open panel). Long titles end in "…";
        -- the full title is in the tooltip. (Scrolling titles cost +10–15% WindowServer CPU.)
        local titleW = 130 * scale
        props[#props + 1] = ui.row{ w = titleW, opacity = dim, animate = 0.25,
            look.text{ text = m.title, size = 13 * scale, maxWidth = titleW }, ui.box{ grow = 1 } }
        props[#props + 1] = ui.row{ gap = 0,
            barButton("backward.fill", "media previous", scale),
            barButton(if m.playing then "pause.fill" else "play.fill", m.toggle, scale),
            barButton("forward.fill", "media next", scale) }
    end
    local button = look.bar(ctx, props)
    button.onClick, button.onRightClick, button.help = ui.popout, m.toggle, m.help
    button.pressScale, button.pressAnimate = 0.96, PRESS
    return button
end

-- ── Panel ──────────────────────────────────────────────────────────────────────────────────

local W = 320            -- panel content width
local INNER = W
local COVER = 44         -- mini-player cover
local BIG_COVER = 150    -- shown in the lyrics area when a song has no synced lyrics
local CONTROLS_H = 48
local LYRICS_H = 216     -- visible lyrics window height (top of the panel)
local H = LYRICS_H + 14 + 1 + 16 + COVER + 12 + 30 + 4 + CONTROLS_H

local SCROLL = { response = 0.55, bounce = 0 }
local EASE = { response = 0.4, bounce = 0 }

local function cover(m, size: number)
    if m.artwork then
        return ui.image{ image = m.artwork, w = size, h = size, radius = look.radius(size >= 100 and 14 or 8) }
    end
    return ui.stack{ w = size, h = size, radius = look.radius(size >= 100 and 14 or 8), fill = "foreground/0.06",
        ui.icon{ app = m.bundle, w = size * 0.55, h = size * 0.55, placeholder = "music.note" } }
end

-- Mini-player info: small cover, title + artist.
local function info(m)
    local textW = INNER - COVER - 12
    return ui.row{ w = INNER, h = COVER, gap = 12,
        cover(m, COVER),
        ui.column{ w = textW, gap = 2, center = false,
            look.text{ text = m.title, size = 14, weight = "semibold", color = WHITE, maxWidth = textW, lines = 1 },
            look.text{ text = m.artist or "", size = 12, color = SOFT, maxWidth = textW, lines = 1 } },
 }
end

local function progress(m)
    if not m.duration then
        return ui.box{ w = INNER, h = 30 }
    end
    return ui.column{ w = INNER, h = 30, gap = 4,
        ui.slider{ value = m.fraction, w = INNER, h = 12, color = WHITE, onChange = m.seek },
        ui.row{ w = INNER,
            look.text{ text = m.elapsedText, size = 10, color = FAINT },
            ui.box{ grow = 1 },
            look.text{ text = m.durationText, size = 10, color = FAINT } } }
end

local function iconButton(symbol: string, command: string?, size: number, color: string)
    return ui.stack{ w = 36, h = 36, radius = 18, hover = "foreground/0.08", onClick = command,
        pressFill = "foreground/0.16", pressScale = 0.85, pressAnimate = PRESS,
        opacity = if command then 1 else 0,
        look.glyph{ name = symbol, size = size, weight = "semibold", color = color } }
end

-- Symmetric layout: [shuffle] ··· [prev] (PLAY) [next] ··· [repeat] — play is exactly centred.
local function controls(m)
    local play = ui.stack{ key = "play", w = 44, h = 44, radius = 22, fill = "foreground", onClick = m.toggle,
        hoverScale = 1.06, pressScale = 0.88, pressOpacity = 0.8, pressAnimate = PRESS, animate = 0.15,
        look.glyph{ name = m.playSymbol, size = 18, weight = "bold", color = "background" } }
    return ui.row{ w = INNER, h = CONTROLS_H,
        iconButton("shuffle", if m.shuffle ~= nil then m.shuffleCommand else nil, 14,
            if m.shuffle then "accent" else SOFT),
        ui.box{ grow = 1 },
        iconButton("backward.fill", m.previous, 18, WHITE),
        ui.box{ w = 10 },
        play,
        ui.box{ w = 10 },
        iconButton("forward.fill", m.next, 18, WHITE),
        ui.box{ grow = 1 },
        iconButton(m.repeatSymbol, if m.repeatMode ~= nil then m.repeatCommand else nil, 14,
            if m.repeating then "accent" else SOFT) }
end

-- Drop instrumental gaps (empty lines) so the view never shows lone ♪ marks.
local function sung(lyric)
    local lines, current = {}, 1
    for index, entry in lyric.lines do
        if entry.text ~= "" then
            lines[#lines + 1] = entry
            if index <= lyric.current then
                current = #lines
            end
        end
    end
    return lines, current
end

local function lyrics(ctx, m, lyric)
    local lines, current = {}, 1
    if lyric and lyric.lines and lyric.current then
        lines, current = sung(lyric)
    end
    if #lines == 0 then
        local message = if not lyric then ""
            elseif lyric.status == "none" then "No synced lyrics for this track"
            else lyric.message or ""
        return ui.stack{ key = "lyrics", w = INNER, h = LYRICS_H,
            ui.column{ gap = 12, cover(m, BIG_COVER),
                look.text{ text = message, size = 11, color = FAINT, maxWidth = INNER } } }
    end
    -- One tall column behind a clipped window; it springs up as the song moves on.
    -- Long lines wrap to two rows (like Spotify); each row is measured so the scroll stays exact.
    local textW = INNER - 4
    local heights, offsets, total = {}, {}, 0
    for index, entry in lines do
        local _, h = ctx.format.measure(entry.text, { size = 17, weight = "bold", maxWidth = textW, lines = 2 })
        heights[index] = math.ceil(h) + 10
        offsets[index] = total
        total += heights[index]
    end
    local lead = if current > 1 then heights[current - 1] else 0 -- keep one line above the current one
    local track = { key = "lyrics-track", w = INNER, h = total, gap = 0, align = "top",
        dy = lead - offsets[current], animate = SCROLL }
    for index, entry in lines do
        local now = index == current
        -- only whole lines inside the window are shown; the rest fade out (no half-cut lines)
        local top = offsets[current] - lead
        local inside = offsets[index] >= top - 0.5 and offsets[index] + heights[index] <= top + LYRICS_H + 0.5
        local opacity = if not inside then 0 elseif now then 1 else 0.3
        track[#track + 1] = ui.row{ key = "l" .. tostring(entry.time), w = INNER, h = heights[index],
            radius = look.radius(6), hover = "foreground/0.06", onClick = string.format("media seek %.1f", entry.time),
            opacity = opacity, animate = EASE,
            look.text{ text = entry.text, size = 17, weight = "bold", color = WHITE, maxWidth = textW, lines = 2 },
            ui.box{ grow = 1 } }
    end
    return ui.stack{ key = "lyrics", w = INNER, h = LYRICS_H, clip("lyrics-clip", INNER, LYRICS_H),
        ui.column(track) }
end

function popout(ctx)
    local m = media.model(ctx, false)
    if m then
        m.artwork = artwork(ctx)
    end
    if not m then
        return look.panel(ctx, { w = W + 28,
            ui.stack{ w = W, h = 80, look.text{ text = "Nothing is playing", size = 13, color = "secondaryForeground" } } })
    end
    return look.panel(ctx, { w = W + 28,
        ui.column{ key = "np-content", w = W, h = H, gap = 0, center = false,
            lyrics(ctx, m, m.lyrics),
            ui.box{ h = 14 },
            ui.box{ w = INNER, h = 1, fill = "foreground/0.07" },
            ui.box{ h = 16 },
            info(m),
            ui.box{ h = 12 },
            progress(m),
            ui.box{ h = 4 },
            controls(m) } })
end
