-- The panel on your screen.
local _, ns = ...
if ns.dormant then return end

local WIDTH, LINE_HEIGHT, PADDING = 190, 14, 8

local PERCENT, NUMBER = "%.2f%%", "%d"

-- With zeroIsGood, a line is green at zero and red above it
local LINES = {
    { label = "Miss", key = "miss", format = PERCENT },
    { label = "Dodge", key = "dodge", format = PERCENT },
    { label = "Parry", key = "parry", format = PERCENT },
    { label = "Block", key = "block", format = PERCENT },
    { label = "Crit taken", key = "crit", format = PERCENT, zeroIsGood = true },
    { label = "Defense missing", key = "missingDefense", format = NUMBER, zeroIsGood = true },
    { label = "Short of crush cap", key = "crushGap", format = PERCENT, zeroIsGood = true },
    { label = "Damage reduction", key = "damageReduction", format = PERCENT },
    { label = "Effective health", key = "effectiveHealth", format = NUMBER },
    { label = "Block value", key = "blockValue", format = NUMBER },
}

local panel, opponentText
local valueTexts = {}

-- Adds a piece of text on one side of a line. The lines count from 0.
local function addText(line, side, font)
    local text = panel:CreateFontString(nil, "ARTWORK", font)
    local x = side == "LEFT" and PADDING or -PADDING
    text:SetPoint("TOP" .. side, x, -PADDING - line * LINE_HEIGHT)
    return text
end

-- Lets you drag the panel, and saves where you drop it.
local function makeMovable()
    panel:SetMovable(true)
    panel:SetClampedToScreen(true) -- so you can't lose it off the edge
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")

    panel:SetScript("OnDragStart", function()
        if not ns.db.locked then panel:StartMoving() end
    end)
    panel:SetScript("OnDragStop", function()
        panel:StopMovingOrSizing()
        -- The game now measures from the nearest corner of the screen
        local point, _, screenPoint, x, y = panel:GetPoint()
        ns.db.point = { point, screenPoint, x, y }
    end)
end

local function buildPanel()
    panel = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    panel:SetSize(WIDTH, 2 * PADDING + (2 + #LINES) * LINE_HEIGHT)
    panel:SetScale(ns.db.scale)
    local point, screenPoint, x, y = unpack(ns.db.point)
    panel:SetPoint(point, UIParent, screenPoint, x, y)
    makeMovable()
    panel:SetScript("OnEnter", ns.showTooltip)
    panel:SetScript("OnLeave", GameTooltip_Hide)

    panel:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    panel:SetBackdropColor(0.05, 0.05, 0.07, ns.db.bgAlpha)
    panel:SetBackdropBorderColor(0.8, 0.65, 0.25)

    addText(0, "LEFT", "GameFontNormal"):SetText("Tankadin Forever")

    -- Long names get cut off instead of running out of the panel
    opponentText = addText(1, "LEFT", "GameFontHighlightSmall")
    opponentText:SetWidth(WIDTH - 2 * PADDING)
    opponentText:SetJustifyH("LEFT")
    opponentText:SetWordWrap(false)

    for i, line in ipairs(LINES) do
        addText(1 + i, "LEFT", "GameFontNormalSmall"):SetText(line.label)
        valueTexts[i] = addText(1 + i, "RIGHT", "GameFontHighlightSmall")
    end

    ns.buildIcons(panel)
end

local function drawLine(line, text, value)
    text:SetText(value and line.format:format(value) or "?")

    if not value or not line.zeroIsGood then
        text:SetTextColor(1, 1, 1)
    elseif value == 0 then
        text:SetTextColor(0.3, 1, 0.3)
    else
        text:SetTextColor(1, 0.3, 0.3)
    end
end

local function draw()
    local level, name = ns.readOpponent()
    opponentText:SetText(("vs level %s %s"):format(level or "?", name or "target"))

    local sheet = ns.readSheet()
    local values = ns.attackTable(sheet, level)
    values.damageReduction = ns.damageReduction(sheet.armor, level)
    values.effectiveHealth = ns.effectiveHealth(sheet.health, values.damageReduction)
    values.blockValue = sheet.blockValue

    for i, line in ipairs(LINES) do
        drawLine(line, valueTexts[i], values[line.key])
    end

    ns.drawIcons()
    ns.checkFury()
end

-- Everything that can change a number on the panel
local function listen(frame)
    frame:RegisterEvent("PLAYER_TARGET_CHANGED")
    frame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    frame:RegisterEvent("COMBAT_RATING_UPDATE")
    frame:RegisterEvent("SKILL_LINES_CHANGED")
    frame:RegisterEvent("SPELLS_CHANGED")
    frame:RegisterEvent("PLAYER_TALENT_UPDATE")
    frame:RegisterUnitEvent("UNIT_STATS", "player")
    frame:RegisterUnitEvent("UNIT_AURA", "player")
    frame:RegisterUnitEvent("UNIT_RESISTANCES", "player") -- armor counts as one
    frame:RegisterUnitEvent("UNIT_MAXHEALTH", "player")
    frame:RegisterUnitEvent("UNIT_LEVEL", "player", "target")
    frame:RegisterUnitEvent("UNIT_FACTION", "target") -- a friendly one turns on you

    -- The fight is over, so the game shows its numbers again
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED")
end

-- Your stats aren't ready until you're in the world, so the panel waits for
-- that. The event fires again after each loading screen.
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(self)
    if not panel then
        buildPanel()
        listen(self)
        ns.followHolyShield(draw)
    end
    draw()
end)
