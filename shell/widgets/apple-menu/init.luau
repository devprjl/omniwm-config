-- Local override of the bundled apple-menu widget: a pickable logo for whatever setup you're larping.
-- Pick the logo in OmniWM Settings (this widget's "Logo" option) or in shell.luau:
--     widgets = { ["apple-menu"] = { logo = "omarchy" } }
-- Clicking always opens the Apple menu. Delete this folder to go back to the stock widget.

local logos = require("../lib/logos")

-- logo option -> { path key, colour }
local LOGOS = {
    apple = { "apple", "foreground" },
    arch = { "archlinux", "#1793D1" },
    omarchy = { "omarchy", "#A8CD76" }, -- green of Omarchy's boot logo (default/plymouth/logo.png)
    nixos = { "nixos", "#7EBAE4" },
    debian = { "debian", "#D70A53" },
    fedora = { "fedora", "#51A2DA" },
    ubuntu = { "ubuntu", "#E95420" },
    gentoo = { "gentoo", "#DDDAEC" },
    tux = { "linux", "#FCC624" },
    freebsd = { "freebsd", "#EB0028" },
    void = { "voidlinux", "#4FA36B" },
}

local function logo(choice: string, size: number)
    if choice == "rainbow-apple" or LOGOS[choice] == nil then
        local layers = { w = size, h = size }
        for _, band in ipairs(logos.rainbowApple) do
            layers[#layers + 1] = ui.path{ w = size, h = size, viewBox = { 0, 0, 24, 24 }, d = band.d, fill = band.color }
        end
        return ui.stack(layers)
    end
    local entry = LOGOS[choice]
    return ui.path{ w = size, h = size, viewBox = { 0, 0, 24, 24 }, d = logos.paths[entry[1]], fill = entry[2] }
end

function render(ctx: Context)
    local settings = ctx.data.settings or {}
    local style = ctx.data.bar.style
    local size = math.max(16, style.height - 4)
    local icon = math.min(20, math.max(13, size - 10))
    local capsule = style.transparent and style.backgrounds
    return ui.stack{ w = size, h = size, onClick = "menu apple", help = omniwm.l10n("Apple Menu"),
        radius = if capsule then size / 2 else 4, hover = "foreground/0.12",
        fill = if capsule then "surface" else nil, border = if capsule then "border" else nil, borderWidth = 0.5,
        logo(settings.logo or "rainbow-apple", icon) }
end
