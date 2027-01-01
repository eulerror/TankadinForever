-- What you see when you hover over the panel: the numbers from your character
-- sheet, and why the panel says something else.
local _, ns = ...
if ns.dormant then return end

local LINES = {
    { label = "Defense", key = "defense", format = "%d" },
    { label = "Dodge", key = "dodge", format = "%.2f%%" },
    { label = "Parry", key = "parry", format = "%.2f%%" },
    { label = "Block", key = "block", format = "%.2f%%" },
    { label = "Armor", key = "armor", format = "%d" },
    { label = "Damage reduction", key = "damageReduction", format = "%.2f%%" },
    { label = "Health", key = "health", format = "%d" },
}

function ns.explainDifference(myLevel, opponentLevel)
    local levels = opponentLevel - myLevel
    if levels == 0 then
        return "That's against a mob of your own level. So is the panel, so they match."
    end

    local text = "That's against a mob of your own level. The panel is against level %d, "
        .. "so your dodge, parry and block are %.1f%% %s, and your armor stops %s."
    local change = math.abs(levels) * ns.PER_LEVEL
    if levels > 0 then return text:format(opponentLevel, change, "lower", "less") end
    return text:format(opponentLevel, change, "higher", "more")
end

-- The game calls this with the panel when your mouse moves onto it.
function ns.showTooltip(panel)
    local sheet = ns.readSheet()
    sheet.damageReduction = ns.damageReduction(sheet.armor, sheet.level)

    GameTooltip:SetOwner(panel, "ANCHOR_RIGHT") -- above the panel, it would cover the icons
    GameTooltip:AddLine("Your character sheet")
    for _, line in ipairs(LINES) do
        local value = sheet[line.key]
        local text = value and line.format:format(value) or "?"
        GameTooltip:AddDoubleLine(line.label, text, 1, 0.82, 0, 1, 1, 1)
    end

    local level = ns.readOpponent()
    if sheet.level and level then
        GameTooltip:AddLine(" ")
        -- The last one wraps the text, so the tooltip doesn't get a mile wide
        GameTooltip:AddLine(ns.explainDifference(sheet.level, level), 0.8, 0.8, 0.8, true)
    end
    GameTooltip:Show()
end
