-- Local override of battery-details: same bar icon as stock (fill is green while charging,
-- yellow at 20%, red at 10%), plus a popout with cycle count, health, temperature and power draw.
-- Everything is read from OmniWM's own battery data; nothing runs. Delete this folder to go back to stock.

local look = require("../lib/look")
local battery = require("../lib/battery")
local actions = require("../lib/actions")
local status = require("../lib/status")

function render(ctx)
    local state = battery.state(ctx)
    if not state then
        return ui.box{ w = 0, h = 0 }
    end
    local scale = look.scale(ctx)
    local props = { onClick = ui.popout, help = state.percent }
    if ctx.data.bar.style.vertical then
        props.gap = scale
        props.pad = 2 * scale
        props[#props + 1] = battery.cell(state, 17 * scale, 10 * scale)
        props[#props + 1] = look.text{ text = state.text, size = 10 * scale }
    elseif state.mode == "inside" then
        props[#props + 1] = battery.cell(state, 30 * scale, 15 * scale, state.text)
    else
        props[#props + 1] = battery.cell(state, 23 * scale, 12 * scale)
        if state.mode == "beside" then
            props[#props + 1] = look.text{ text = state.percent, size = 13 * scale, reserve = state.reserve }
        end
    end
    local button = look.bar(ctx, props)
    button.onClick, button.help = ui.popout, state.percent
    return button
end

local function row(symbol: string, label: string, value: string, inner: number, tint: string?)
    return ui.row{ w = inner, gap = 8,
        look.glyph{ name = symbol, w = 16, h = 16, color = tint or "secondaryForeground" },
        look.text{ text = label, size = 13, color = "secondaryForeground", grow = 1, maxWidth = 150 },
        look.text{ text = value, size = 13, weight = "medium", maxWidth = inner - 180 } }
end

local function percentOf(value: number): number
    return if value <= 1 then value * 100 else value
end

function popout(ctx)
    local width = look.width
    local inner = width - 24
    local m = battery.model(ctx)
    if not m then
        return look.panel(ctx, { w = width + 28, actions.notice(omniwm.l10n("Unavailable"), width) })
    end
    local power = ctx.data.power or {}
    local rows = { w = width, gap = 12, center = false,
        look.group{ w = width,
            ui.row{ w = inner, gap = 16,
                battery.cell(m, 58, 28),
                ui.column{ gap = 3, center = false,
                    look.text{ text = m.percent, size = 28, weight = "medium" },
                    look.text{ text = m.status, size = 13, color = "secondaryForeground", maxWidth = width - 108 } } } } }

    -- Power: source, time left / to full, draw, adapter, low power mode
    local usage = { w = width, gap = 8 }
    for _, detail in m.details do
        if detail.value == "0h 0m" or detail.label == omniwm.l10n("Low Power Mode") then
            continue -- stock row is meaningless while on the adapter
        end
        usage[#usage + 1] = row(if detail.label == omniwm.l10n("Power Source") then "powerplug" else "clock",
            detail.label, detail.value, inner)
    end
    if power.watts then
        usage[#usage + 1] = row("bolt", "Power Draw", string.format("%.1f W", math.abs(power.watts)), inner)
    end
    if power.adapter and power.source == "ac" then
        usage[#usage + 1] = row("powerplug", "Adapter", string.format("%d W", math.round(power.adapter)), inner)
    end
    -- Energy mode, read-only. OmniWM only reports Low Power on/off (it can't tell Automatic from
    -- High Power), so "off" shows as "Standard". Change it via "Battery Settings…" below.
    usage[#usage + 1] = row(if power.lowPower then "leaf" else "dial.medium", "Energy Mode",
        if power.lowPower then "Low Power" else "Standard", inner)
    if #usage > 0 then
        rows[#rows + 1] = look.group(usage)
    end

    -- Battery health: cycles, capacity, temperature
    local health = { w = width, gap = 8 }
    health[#health + 1] = row("arrow.triangle.2.circlepath", "Cycle Count",
        if power.cycles then tostring(power.cycles) else "—", inner)
    local pct = power.health and percentOf(power.health)
    health[#health + 1] = row("heart", "Health", if pct then string.format("%d%%", math.round(pct)) else "n/a", inner,
        if not pct then nil elseif pct < 70 then "error" elseif pct < 80 then "warning" else nil)
    -- macOS on this Mac doesn't publish a battery temperature; say so instead of hiding the row.
    health[#health + 1] = row("thermometer.medium", "Temperature",
        if power.temperature then string.format("%.1f °C", power.temperature) else "n/a",
        inner, status.batteryTemp(power.temperature))
    if #health > 0 then
        rows[#rows + 1] = look.group(health)
    end

    rows[#rows + 1] = actions.row("gearshape", omniwm.l10n("Battery Settings…"), m.settings, width)
    return look.panel(ctx, { w = width + 28, look.heading(omniwm.l10n("Battery"), width), ui.column(rows) })
end
