-- Local override of default/lib/notification-style.luau (look of the stock notifications widget).
-- Adds an UNREAD indicator: an accent dot + count on the bell for notifications that arrived after
-- you last opened the notifications panel. Opening the panel marks everything seen.
--  * No access (needs Full Disk Access for OmniWM) = dimmed bell.slash, not the old "badge" bell
--    that looked like unread.
--  * Seen = the IDs that were in the list while the panel was open (omniwm.store, so it survives
--    restarts; pruned to what's still in Notification Center). Works even for items without a date.
--    Nothing runs in the background: it only reads ctx.data.notifications.
-- Delete this file to restore the stock look.

local look = require("./look")

local SEEN_KEY = "notifications.seenIds"

-- Items still in Notification Center (same filter as the stock widget's visibleItems).
local function items(ctx)
    local value = ctx.data.notifications
    if not value then
        return {}
    end
    local dispatched = {}
    for _, id in value.dispatched or {} do
        dispatched[string.lower(id)] = true
    end
    local list = {}
    for _, item in value.items or {} do
        if not dispatched[string.lower(item.id)] then
            list[#list + 1] = item
        end
    end
    return list
end

local function unread(ctx): number
    local seen = omniwm.store.get(SEEN_KEY)
    seen = if type(seen) == "table" then seen else {}
    local count = 0
    for _, item in items(ctx) do
        if not seen[item.id] then
            count += 1
        end
    end
    return count
end

local function denied(ctx): boolean
    local value = ctx.data.notifications
    return value ~= nil and (value.state == "accessDenied" or value.state == "unavailable")
end

return require("./notification-presentation")({
    scale = look.scale,
    icon = function(_, size, ctx)
        if denied(ctx) then
            return look.barGlyph(ctx, { name = "bell.slash", size = size, color = "secondaryForeground" })
        end
        return look.barGlyph(ctx, { name = "bell", size = size })
    end,
    -- The stock render passes { icon, total count? }. Show the dot + unread count instead.
    bar = function(ctx, props)
        props[2] = nil
        local count = if denied(ctx) then 0 else unread(ctx)
        if count > 0 then
            local scale = look.scale(ctx)
            -- A stack centres its children (align is ignored), so place the dot by offset from
            -- the centre of a fixed box the size of the bell: top-right corner, half outside.
            local box, dot = 16 * scale, 7 * scale
            props[1] = ui.stack{ key = "bell", w = box, h = box,
                props[1],
                ui.box{ key = "unread-dot", w = dot, h = dot, radius = dot / 2, fill = "accent",
                    border = "background", borderWidth = 1.5 * scale,
                    dx = box / 2 - dot / 2 + 1 * scale, dy = -(box / 2 - dot / 2) - 1 * scale,
                    appear = { scale = 0.2, opacity = 0, animate = { response = 0.3, bounce = 0.3 } } } }
            props[2] = look.text{ text = tostring(count), size = 12 * scale }
            props.gap = 5 * scale
        end
        return look.bar(ctx, props)
    end,
    hover = look.hover,
    buttonRadius = 7,
    group = look.group,
    -- Called while the notifications panel is open: everything shown is now seen.
    panel = function(ctx, props)
        if unread(ctx) > 0 then
            local seen = {}
            for _, item in items(ctx) do
                seen[item.id] = true
            end
            omniwm.store.set(SEEN_KEY, seen)
        end
        return if look.panel then look.panel(ctx, props) else ui.column(props)
    end,
})
