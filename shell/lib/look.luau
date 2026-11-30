-- SPDX-License-Identifier: GPL-2.0-only
-- Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM
-- Local override: waybar-style look — all bar text in the monospaced system font.
-- Restore the stock file from look.luau.orig to undo.

return require("./skin")({
    capsules = true,
    barWeight = "bold",
    text = function(props)
        if props.color == nil and props.role == "secondary" then
            props.color = "secondaryForeground"
        end
        props.role = nil
        if props.style == nil and props.font == nil then
            props.style = "mono"
        end
        return ui.text(props)
    end,
    commandPalettePanel = function(_, props)
        props.radius = 28
        props.material = "glass"
        props.center = false
        return ui.column(props)
    end,
})
