-- Local override of the Wi-Fi widget.
--  * Bar: the signal fan turns yellow below -70 dBm and red below -80 dBm; otherwise neutral.
--  * Popout: stock panel plus a live Throughput card (current ↓/↑, a short graph, session totals).
-- The throughput figures are OmniWM's own interface counters, read only while this panel is open.
-- No speed test or other program ever runs. Delete this folder to go back to the stock widget.

local look = require("../lib/look")
local wifi = require("../lib/wifi")
local status = require("../lib/status")


function render(ctx)
    local state = wifi.state(ctx)
    if not state then
        return ui.box{ w = 0, h = 0 }
    end
    local size = look.px(ctx, "barSymbol")
    local glyph
    if state.wired then
        glyph = look.glyph{ name = "network", size = size, weight = look.barWeight }
    elseif not state.power then
        glyph = look.glyph{ name = "wifi.slash", size = size, weight = look.barWeight, color = "secondaryForeground" }
    else
        glyph = wifi.fan(state.level, size, status.signal(state.rssi) or "foreground")
    end
    local button = look.bar(ctx, { glyph })
    button.onClick, button.help = ui.popout, state.help
    return button
end

-- Bits per second, like speed-test sites (fast.com etc.), so numbers are comparable.
local function rate(ctx, bytes: number?): string
    local bits = (bytes or 0) * 8
    if bits >= 1e6 then
        return string.format(if bits >= 1e8 then "%.0f Mbps" else "%.1f Mbps", bits / 1e6)
    end
    return string.format("%.0f kbps", bits / 1e3)
end

local function line(symbol: string, label: string, value: string, inner: number, tint: string?)
    return ui.row{ w = inner, gap = 8,
        look.glyph{ name = symbol, w = 16, h = 16, color = tint or "secondaryForeground" },
        look.text{ text = label, size = 13, color = "secondaryForeground", grow = 1, maxWidth = 120 },
        look.text{ text = value, size = 12, weight = "medium" } }
end

local function throughput(ctx, width: number)
    local inner = width - 24
    local now = ctx.data.network
    local history = ctx.data.networkHistory
    local card = { w = width, gap = 8,
        ui.row{ w = inner,
            look.text{ text = "Traffic now", size = 11, weight = "medium", color = "secondaryForeground", grow = 1 },
            look.text{ text = "live", size = 11, color = "secondaryForeground" } } }
    card[#card + 1] = line("arrow.down", "Download", rate(ctx, now and now.down), inner, "accent")
    card[#card + 1] = line("arrow.up", "Upload", rate(ctx, now and now.up), inner)
    if history then
        card[#card + 1] = line("sum", "This session",
            string.format("↓ %s  ↑ %s", ctx.format.bytes(history.received, "file"),
                ctx.format.bytes(history.sent, "file")), inner)
    end
    return look.group(card)
end

function popout(ctx)
    local width = look.width
    local m = wifi.model(ctx)
    local sections = {}
    if m and (m.connected or m.wired) then
        sections[1] = throughput(ctx, width)
    end
    return look.panel(ctx, { w = width + 28, wifi.content(ctx, width, m, sections) })
end
