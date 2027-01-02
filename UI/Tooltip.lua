-- What you see when you hover over the panel: the numbers from your character
-- sheet, and why the panel says something else.
local _, ns = ...
if ns.dormant then return end

-- The colors for a fight, when the game hides your stats
ns.LIVE = { 0.45, 0.8, 1 }
ns.FROZEN = { 0.6, 0.6, 0.6 }

local LINES = {
    { label = "Defense", key = "defense", format = "%d", from = { "defense", "defenseBonus" } },
    { label = "Dodge", key = "dodge", format = "%.2f%%" },
    { label = "Parry", key = "parry", format = "%.2f%%" },
    { label = "Block", key = "block", format = "%.2f%%" },
    { label = "Armor", key = "armor", format = "%d" },
    { label = "Damage reduction", key = "damageReduction", format = "%.2f%%", from = { "armor" } },
    { label = "Health", key = "health", format = "%d" },
    { label = "Expertise", key = "expertise", format = "%.2f%%", hideZero = true },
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

-- Everything the crush cap is worked out from
local CRUSH = { "defense", "defenseBonus", "dodge", "parry", "block" }

local function addCrushPlan(sheet)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Crush cap against a boss")
    for _, step in ipairs(ns.crushPlan(sheet)) do
        local text = "?"
        local red, green, blue = 1, 0.3, 0.3
        if step.gap == 0 then
            text = "reached"
            red, green, blue = 0.3, 1, 0.3
        elseif step.gap then
            text = ("%.2f%% short"):format(step.gap)
        end
        if ns.isFrozen(CRUSH) then
            red, green, blue = unpack(ns.FROZEN)
        end
        GameTooltip:AddDoubleLine(step.label, text, 1, 0.82, 0, red, green, blue)
    end
end

-- Says how tough you are right after a Holy Strike. You can't count on that for every
-- hit, so the panel leaves it out. Returns nil if Iron Creed does nothing for you.
function ns.explainIronCreed(sheet, opponentLevel)
    local creed = ns.creedReduction()
    local armor = ns.damageReduction(sheet.armor, opponentLevel)
    local health = ns.effectiveHealth(sheet.health, armor, ns.furyReduction())
    if creed == 0 or not health then return nil end

    local text = "Iron Creed brings your effective health to %d for 6 seconds after each "
        .. "Holy Strike. The panel doesn't count that."
    return text:format(health / (1 - creed / 100))
end

-- During a fight, the colors need explaining more than the levels do.
local function addColors()
    local red, green, blue = unpack(ns.LIVE)
    local text = "Blue is live, straight from your character sheet. So it's against a mob of "
        .. "your own level."
    GameTooltip:AddLine(text, red, green, blue, true)

    red, green, blue = unpack(ns.FROZEN)
    text = "Grey is worked out from your stats before the pull, because the game hides them "
        .. "now. The crush cap counts Holy Shield for ten seconds after each cast."
    GameTooltip:AddLine(text, red, green, blue, true)
end

-- The game calls this with the panel when your mouse moves onto it.
function ns.showTooltip(panel)
    local sheet = ns.readSheet()
    sheet.damageReduction = ns.damageReduction(sheet.armor, sheet.level)
    sheet.expertise = ns.readThreat().expertise

    GameTooltip:SetOwner(panel, "ANCHOR_RIGHT") -- above the panel, it would cover the icons
    GameTooltip:AddLine("Your character sheet")
    for _, line in ipairs(LINES) do
        local value = sheet[line.key]
        local text = value and line.format:format(value) or "?"
        local red, green, blue = 1, 1, 1
        if ns.isFrozen(line.from or { line.key }) then
            red, green, blue = unpack(ns.FROZEN)
        end
        if value ~= 0 or not line.hideZero then
            GameTooltip:AddDoubleLine(line.label, text, 1, 0.82, 0, red, green, blue)
        end
    end

    GameTooltip:AddLine(" ")
    local level = ns.readOpponent()
    if next(ns.hidden) then
        addColors()
    elseif sheet.level and level then
        -- The last one wraps the text, so the tooltip doesn't get a mile wide
        GameTooltip:AddLine(ns.explainDifference(sheet.level, level), 0.8, 0.8, 0.8, true)
    end

    addCrushPlan(sheet)

    local creed = ns.explainIronCreed(sheet, level)
    if creed then
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(creed, 0.8, 0.8, 0.8, true)
    end

    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Right-click for the options", 0.6, 0.6, 0.6)
    GameTooltip:Show()
end
