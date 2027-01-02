-- The panel on your screen.
local _, ns = ...
if ns.dormant then return end

local WIDTH, LINE_HEIGHT, PADDING = 190, 14, 8

local PERCENT, NUMBER = "%.2f%%", "%d"
local ROUNDING = 0.005 -- a 7.996% says 8.00%, so it should count as 8

local DEFENSE = { "defense", "defenseBonus" }
local CRUSH = { "defense", "defenseBonus", "dodge", "parry", "block" }

-- With zeroIsGood, a line is green at zero and red above it. While the game hides
-- your stats, a line with live keeps showing what that function returns, and the
-- others turn grey if they're worked out from a hidden one. With cap, a line also says
-- how much you need. With setting, it's only there if that setting is on. Without a
-- label, the value gets the whole line. With newSection, there's a thin line above it.
local LINES = {
    { label = "Miss", key = "miss", format = PERCENT, from = DEFENSE },
    { label = "Dodge", key = "dodge", format = PERCENT, live = GetDodgeChance },
    { label = "Parry", key = "parry", format = PERCENT, live = GetParryChance },
    { label = "Block", key = "block", format = PERCENT, live = GetBlockChance },
    {
        label = "Crit taken",
        key = "crit",
        format = PERCENT,
        from = DEFENSE,
        zeroIsGood = true,
        newSection = true,
    },
    {
        label = "Defense missing",
        key = "missingDefense",
        format = NUMBER,
        from = DEFENSE,
        zeroIsGood = true,
    },
    {
        label = "Short of crush cap",
        key = "crushGap",
        format = PERCENT,
        from = CRUSH,
        zeroIsGood = true,
    },
    {
        label = "Damage reduction",
        key = "damageReduction",
        format = PERCENT,
        from = { "armor" },
        newSection = true,
    },
    {
        label = "Effective health",
        key = "effectiveHealth",
        format = NUMBER,
        from = { "armor", "health" },
    },
    { label = "Block value", key = "blockValue", format = NUMBER, live = GetShieldBlock },
    {
        label = "Holy damage",
        key = "holyDamage",
        format = NUMBER,
        live = ns.holyDamage,
        setting = "showThreat",
        newSection = true,
    },
    {
        label = "Hit",
        key = "hit",
        cap = "hitCap",
        format = PERCENT,
        from = { "hit", "hitRating" },
        setting = "showThreat",
    },
    {
        label = "Spell hit",
        key = "spellHit",
        cap = "spellHitCap",
        format = PERCENT,
        from = { "spellHit", "spellHitRating" },
        setting = "showThreat",
    },
    {
        key = "resistances",
        format = "%s",
        live = ns.readResistances,
        setting = "showResist",
        newSection = true,
    },
}

local panel, opponentText
local shownLevel -- the one the numbers are for
local shownLines = {} -- the ones your settings ask for
local valueTexts = {}
local ticker -- only runs while the addon is awake

-- Adds a piece of text on one side of a line. The lines count from 0.
local function addText(line, side, font)
    local text = panel:CreateFontString(nil, "ARTWORK", font)
    local x = side == "LEFT" and PADDING or -PADDING
    text:SetPoint("TOP" .. side, x, -PADDING - line * LINE_HEIGHT)
    return text
end

-- Draws a thin line across the panel, in the gap above a new section.
local function addDivider(line)
    local divider = panel:CreateTexture(nil, "ARTWORK")
    divider:SetColorTexture(0.8, 0.65, 0.25, 0.4) -- the gold of the border, but fainter
    divider:SetHeight(1)
    -- Two pixels down is halfway between the texts, because there's some air below each
    local y = -PADDING - line * LINE_HEIGHT - 2
    divider:SetPoint("TOPLEFT", PADDING, y)
    divider:SetPoint("TOPRIGHT", -PADDING, y)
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
    for _, line in ipairs(LINES) do
        if not line.setting or ns.db[line.setting] then table.insert(shownLines, line) end
    end

    panel = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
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

    local place = 2 -- below the title and your opponent
    for i, line in ipairs(shownLines) do
        if line.newSection then
            addDivider(place)
            place = place + 0.5 -- the gap is half a line
        end
        if line.label then addText(place, "LEFT", "GameFontNormalSmall"):SetText(line.label) end
        valueTexts[i] = addText(place, line.label and "RIGHT" or "LEFT", "GameFontHighlightSmall")
        place = place + 1
    end
    panel:SetSize(WIDTH, 2 * PADDING + place * LINE_HEIGHT)

    ns.buildIcons(panel)
end

-- Shows a hidden number without knowing what it is: we can put it on the screen,
-- but not do maths with it. So it's your character sheet's number, against a mob
-- of your own level. Returns false if the game isn't hiding it.
local function drawLive(line, text)
    local value = line.live and line.live()
    if not issecretvalue(value) then return false end
    text:SetText(line.format:format(value))
    text:SetTextColor(unpack(ns.LIVE))
    return true
end

local function drawLine(line, text, value, cap)
    if drawLive(line, text) then return end
    local words = value and line.format:format(value) or "?"
    if cap then words = ("%s / %g%%"):format(words, cap) end
    text:SetText(words)

    if line.from and ns.isFrozen(line.from) then
        text:SetTextColor(unpack(ns.FROZEN))
    elseif value and cap and value >= cap - ROUNDING then
        text:SetTextColor(0.3, 1, 0.3)
    elseif not value or not line.zeroIsGood then
        text:SetTextColor(1, 1, 1)
    elseif value == 0 then
        text:SetTextColor(0.3, 1, 0.3)
    else
        text:SetTextColor(1, 0.3, 0.3)
    end
end

-- Draws the line that says who you're up against, and returns their level. The name
-- can be a hidden one, so all we can do with it is show it.
local function drawOpponent()
    local level, name = ns.readOpponent()
    opponentText:SetText(("vs level %s %s"):format(level or "?", name))
    return level
end

local function draw()
    if not ticker then return end -- somebody asked for it just before we fell asleep

    local level = drawOpponent()
    shownLevel = level

    local sheet = ns.readSheet()
    local values = ns.attackTable(sheet, level)
    values.damageReduction = ns.damageReduction(sheet.armor, level)
    values.effectiveHealth =
        ns.effectiveHealth(sheet.health, values.damageReduction, ns.furyReduction())
    values.blockValue = sheet.blockValue

    local threat = ns.readThreat()
    values.holyDamage, values.hit, values.spellHit = threat.holyDamage, threat.hit, threat.spellHit
    values.hitCap, values.spellHitCap = ns.hitCaps(sheet.level, level)
    values.resistances = ns.readResistances()

    for i, line in ipairs(shownLines) do
        drawLine(line, valueTexts[i], values[line.key], values[line.cap])
    end

    ns.drawIcons()
    ns.checkFury()
end

-- Gearing up or getting buffed sends a pile of events at once, and one drawing is
-- enough for all of them. The wait also helps at the pull: the game tells us just
-- before it starts hiding your stats, so drawing right away would be too early.
local redraw = ns.oncePerFrame(draw)

-- The numbers only depend on the level. We can't tell if a hidden name has changed, so
-- the line with the name is drawn every time.
local function checkOpponent()
    if drawOpponent() ~= shownLevel then redraw() end
end

-- Most events mean that a number has changed. Two of them come all the time, and
-- usually change nothing.
local function onEvent(_, event)
    if event == "PLAYER_TARGET_CHANGED" then
        checkOpponent()
    elseif event ~= "UNIT_AURA" or ns.canSeeBuffs() then
        -- If your buffs are hidden, we wouldn't learn anything from looking again
        redraw()
    end
end

-- The game doesn't tell us everything in a fight: a buff changes your block a moment
-- later, and another mob can turn on you. So keep looking.
local function lookAgain()
    checkOpponent()
    for i, line in ipairs(shownLines) do
        drawLive(line, valueTexts[i])
    end
end

-- Everything that can change a number on the panel
local function listen(frame)
    frame:RegisterEvent("PLAYER_ENTERING_WORLD") -- after a loading screen
    frame:RegisterEvent("PLAYER_TARGET_CHANGED")
    frame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    frame:RegisterEvent("COMBAT_RATING_UPDATE")
    frame:RegisterEvent("SKILL_LINES_CHANGED")
    frame:RegisterEvent("SPELL_POWER_CHANGED")
    frame:RegisterEvent("PLAYER_DAMAGE_DONE_MODS")
    frame:RegisterEvent("SPELLS_CHANGED")
    frame:RegisterEvent("PLAYER_TALENT_UPDATE")
    frame:RegisterEvent("TRAIT_CONFIG_UPDATED") -- you spent a talent point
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

local events = CreateFrame("Frame")
events:SetScript("OnEvent", onEvent)

local function wake()
    if not panel then buildPanel() end
    panel:Show()
    ticker = C_Timer.NewTicker(0.2, lookAgain)
    draw()
    listen(events)
    ns.followHolyShield(redraw)
    ns.followCooldown()
    ns.startFuryWarning()
end

local function fallAsleep()
    panel:Hide()
    ticker:Cancel()
    ticker = nil
    events:UnregisterAllEvents()
    ns.stopFollowingHolyShield()
    ns.stopFollowingCooldown()
    ns.stopFuryWarning()
end

ns.watchSpec(wake, fallAsleep)
