-- Developer system panel for the stats widget popout.
-- CPU / GPU (with temperatures), memory + pressure, disk, network, host and uptime.
-- Only reads ctx.data that OmniWM already samples; it is built only while the popout is open.

local look = require("./look")
local status = require("./status")

local devstats = {}
local TRACK = "foreground/0.08"

local function uptime(seconds: number): string
    local total = math.floor(seconds)
    local days, hours, minutes = total // 86400, (total % 86400) // 3600, (total % 3600) // 60
    if days > 0 then
        return string.format("%dd %dh %dm", days, hours, minutes)
    end
    return if hours > 0 then string.format("%dh %dm", hours, minutes) else string.format("%dm", minutes)
end

local function temp(c: number?): string?
    return if c then string.format("%d°C", math.round(c)) else nil
end

-- Bits per second, like speed-test sites (fast.com etc.), so numbers are comparable.
local function rate(ctx, bytes: number?): string
    local bits = (bytes or 0) * 8
    if bits >= 1e6 then
        return string.format(if bits >= 1e8 then "%.0f Mbps" else "%.1f Mbps", bits / 1e6)
    end
    return string.format("%.0f kbps", bits / 1e3)
end

-- One metric: glyph · title · [temp] · value, then a thin bar coloured by status, then a detail line.
local function meter(inner: number, spec)
    local tint = spec.tint
    local title = { w = inner, gap = 8,
        look.glyph{ name = spec.symbol, w = 16, h = 16, color = tint or "secondaryForeground" },
        look.text{ text = spec.title, size = 13, grow = 1 } }
    if spec.temp then
        title[#title + 1] = look.text{ text = spec.temp, size = 12, color = "secondaryForeground" }
    end
    title[#title + 1] = look.text{ text = spec.value, size = 13, weight = "medium" }
    local column = { w = inner, gap = 6, center = false, ui.row(title) }
    if spec.fraction then
        column[#column + 1] = ui.progress{ value = math.clamp(spec.fraction, 0, 1), w = inner, h = 4, radius = 2,
            fill = TRACK, color = tint or "accent", animate = "ease" }
    end
    if spec.detail then
        column[#column + 1] = look.text{ text = spec.detail, size = 11, color = "secondaryForeground",
            maxWidth = inner, lines = 2 }
    end
    return ui.column(column)
end

local function line(symbol: string, label: string, value: string, inner: number)
    return ui.row{ w = inner, gap = 8,
        look.glyph{ name = symbol, w = 16, h = 16, color = "secondaryForeground" },
        look.text{ text = label, size = 13, color = "secondaryForeground", grow = 1 },
        look.text{ text = value, size = 12, weight = "medium" } }
end

function devstats.popout(ctx)
    local width = look.panelWidth and look.panelWidth("system-stats") or look.width
    local inner = width - 24
    local data = ctx.data
    local system = data.system
    local thermal = data.thermal or {}
    local props = { w = width + 32, pad = 16, gap = 12, scroll = true }

    -- Header: host, chip, uptime
    if system then
        props[#props + 1] = ui.row{ w = width, gap = 10,
            look.glyph{ name = "laptopcomputer", w = 22, h = 22 },
            ui.column{ gap = 2, center = false, grow = 1,
                look.text{ text = system.host.chip, size = 14, weight = "semibold", maxWidth = width - 110 },
                look.text{ text = system.host.os, size = 11, color = "secondaryForeground", maxWidth = width - 110 } },
            ui.column{ gap = 2,
                look.text{ text = "up", size = 10, color = "secondaryForeground" },
                look.text{ text = uptime(system.uptime), size = 12, weight = "medium" } } }
    else
        props[#props + 1] = look.heading(omniwm.l10n("System"), width)
    end

    -- Compute
    local compute = { w = width, gap = 14 }
    compute[#compute + 1] = meter(inner, { symbol = "cpu", title = "CPU",
        value = if data.cpu then string.format("%d%%", math.round(data.cpu)) else "—",
        fraction = data.cpu and data.cpu / 100, temp = temp(thermal.cpu),
        tint = status.cpu(data.cpu, thermal.cpu) })
    compute[#compute + 1] = meter(inner, { symbol = "cube", title = "GPU",
        value = if data.gpu then string.format("%d%%", math.round(data.gpu)) else "—",
        fraction = data.gpu and data.gpu / 100, temp = temp(thermal.gpu), detail = thermal.gpuName,
        tint = status.cpu(data.gpu, thermal.gpu) })
    props[#props + 1] = look.group(compute)

    -- Storage
    local storage = { w = width, gap = 14 }
    if system then
        local mem, disk = system.memory, system.disk
        local pressure = mem.pressure
        storage[#storage + 1] = meter(inner, { symbol = "memorychip", title = "Memory",
            value = string.format("%s / %s", ctx.format.bytes(mem.used), ctx.format.bytes(mem.total)),
            fraction = mem.total > 0 and mem.used / mem.total or 0,
            detail = if pressure then "Pressure: " .. pressure else nil,
            tint = status.memory(pressure) })
        storage[#storage + 1] = meter(inner, { symbol = "internaldrive", title = "Disk",
            value = ctx.format.bytes(math.max(disk.total - disk.used, 0), "file") .. " free",
            fraction = disk.total > 0 and disk.used / disk.total or 0,
            detail = string.format("%s used of %s", ctx.format.bytes(disk.used, "file"),
                ctx.format.bytes(disk.total, "file")),
            tint = status.disk(disk.used, disk.total) })
    else
        storage[#storage + 1] = look.text{ text = omniwm.l10n("Loading…"), size = 13, color = "secondaryForeground" }
    end
    props[#props + 1] = look.group(storage)

    -- Network
    local net = { w = width, gap = 8 }
    net[#net + 1] = line("arrow.down", "Download", rate(ctx, data.network and data.network.down), inner)
    net[#net + 1] = line("arrow.up", "Upload", rate(ctx, data.network and data.network.up), inner)
    props[#props + 1] = look.group(net)

    return look.panel(ctx, props)
end

return table.freeze(devstats)
