-- Status colours for bar icons and popout meters.
-- Every function returns a theme colour token ("success" / "warning" / "error"), or nil when
-- things are fine, so the bar stays neutral and only lights up when something needs attention.
-- Pure functions over data OmniWM already provides: nothing here runs anything.

local status = {}

function status.battery(level: number?, charging: boolean?): string?
    if charging then
        return "success"
    end
    if not level then
        return nil
    end
    if level <= 10 then
        return "error"
    end
    return if level <= 20 then "warning" else nil
end

function status.signal(rssi: number?): string?
    if not rssi then
        return nil
    end
    if rssi < -80 then
        return "error"
    end
    return if rssi < -70 then "warning" else nil
end

-- pct is 0..100, temp in °C
function status.cpu(pct: number?, temp: number?): string?
    if (pct and pct > 90) or (temp and temp > 95) then
        return "error"
    end
    if (pct and pct > 70) or (temp and temp > 85) then
        return "warning"
    end
    return nil
end

function status.memory(pressure: string?): string?
    if pressure == "critical" then
        return "error"
    end
    return if pressure == "warning" then "warning" else nil
end

function status.disk(used: number?, total: number?): string?
    if not used or not total or total <= 0 then
        return nil
    end
    local fraction = used / total
    if fraction > 0.95 then
        return "error"
    end
    return if fraction > 0.85 then "warning" else nil
end

-- Battery temperature (°C)
function status.batteryTemp(c: number?): string?
    if not c then
        return nil
    end
    if c > 45 then
        return "error"
    end
    return if c > 40 then "warning" else nil
end

-- Chip temperature (°C)
function status.chipTemp(c: number?): string?
    if not c then
        return nil
    end
    if c > 95 then
        return "error"
    end
    return if c > 85 then "warning" else nil
end

return table.freeze(status)
