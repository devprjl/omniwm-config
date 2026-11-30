-- SPDX-License-Identifier: GPL-2.0-only
-- Local override of the bundled stats widget: minimal mini-ring gauges  ◔ 7%   ◕ 69%
-- Ring arc is soft accent blue, turning yellow/red only when CPU is busy or memory is under
-- pressure (lib/status.luau). Click for the developer panel (lib/devstats.luau).
-- Delete this folder to go back to the stock widget.

local look = require("../lib/look")
local stats = require("../lib/stats")
local status = require("../lib/status")
local devstats = require("../lib/devstats")

local GIB = 1024 * 1024 * 1024

local function tint(ctx, entry): string?
    if entry.key == "cpu" then
        return status.cpu(entry.value) -- temps are only read in the popout
    elseif entry.key == "memory" then
        return status.memory(ctx.data.system and ctx.data.system.memory.pressure)
    end
    return if entry.hot then "warning" else nil
end

local function meter(ctx, entry)
    local scale = look.scale(ctx)
    local ring = stats.gauge(entry.value, 14 * scale, tint(ctx, entry) or "accent")
    local pct = string.format("%d%%", math.round(entry.value))
    if ctx.data.bar.style.vertical then
        return ui.column{ gap = 2 * scale, ring, look.text{ text = pct, size = 10 * scale } }
    end
    local tag = if entry.key == "cpu" then "CPU" elseif entry.key == "memory" then "MEM" else string.upper(entry.key)
    return ui.row{ gap = 5 * scale,
        look.text{ text = tag, size = 9.5 * scale, weight = "semibold", color = "secondaryForeground/0.7" },
        ring, look.text{ text = pct, size = 12 * scale, reserve = "100%" } }
end

local function tooltip(ctx): string
    local parts = {}
    if ctx.data.cpu then
        parts[#parts + 1] = string.format("CPU %d%%", math.round(ctx.data.cpu))
    end
    local mem = ctx.data.system and ctx.data.system.memory
    if mem and mem.total > 0 then
        parts[#parts + 1] = string.format("Memory %.1f / %.0f GB", mem.used / GIB, mem.total / GIB)
    end
    return table.concat(parts, " · ")
end

function render(ctx)
    local state = stats.state(ctx)
    local props = { gap = (if ctx.data.bar.style.vertical then 6 else 12) * look.scale(ctx) }
    for _, entry in state.meters do
        props[#props + 1] = meter(ctx, entry)
    end
    local button = look.bar(ctx, props)
    button.onClick, button.help = ui.popout, tooltip(ctx)
    return button
end

function popout(ctx)
    return devstats.popout(ctx)
end
