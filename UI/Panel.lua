-- The panel on your screen.
local _, ns = ...
if ns.dormant then return end

local WIDTH, LINE_HEIGHT, PADDING = 214, 14, 8
local SECTION_GAP, INDENT = 7, 10
local ICON_LINE_HEIGHT = 20 -- the icons are bigger than the text

local GOLD, WHITE, GREY = { 1, 0.82, 0 }, { 1, 1, 1 }, { 0.6, 0.6, 0.6 }
local GREEN, RED, YELLOW = { 0.3, 1, 0.3 }, { 1, 0.3, 0.3 }, { 1, 0.85, 0.2 }
local PINK = { 0.96, 0.55, 0.73 } -- the paladin one

local PERCENT, NUMBER = "%.2f%%", "%d"
local PERCENT_OF, NUMBER_OF = "%.2f%% / %g%%", "%d / %d"
local ROUNDING = 0.005 -- a 7.996% says 8.00%, so it should count as 8

local DEFENSE = { "defense", "defenseBonus" }
local AVOIDANCE = { "defense", "defenseBonus", "dodge", "parry" }
local CRUSH = { "defense", "defenseBonus", "dodge", "parry", "block" }

local function readArmor()
    local _, armor = UnitArmor("player")
    return armor
end

-- What's on the panel, from top to bottom. What the less obvious words mean:
--   second       the number after the slash
--   goal         the line turns green when the first number reaches the second
--   zeroIsGood   it's green at zero, and red above it
--   live         in a fight, show what this function returns, even if it's hidden
--   from         in a fight, turn grey if the game hides any of these
--   newSection   draw a thin line above it
--   sub          it belongs to the line above, so it's grey and a bit to the right
--   setting      only show it if this setting is on
--   needs        only show it if this function returns something
-- Without a label, the value goes in the middle, with room for icons.
local LINES = {
    {
        label = "Miss",
        key = "miss",
        format = PERCENT,
        color = GREEN,
        from = DEFENSE,
        newSection = true,
    },
    { label = "Dodge", key = "dodge", format = PERCENT, color = GREEN, live = GetDodgeChance },
    { label = "Parry", key = "parry", format = PERCENT, color = GREEN, live = GetParryChance },
    { label = "Block", key = "block", format = PERCENT, color = GREEN, live = GetBlockChance },
    { label = "Avoidance", key = "avoidance", format = PERCENT, color = GREEN, from = AVOIDANCE },

    {
        label = "Crit taken",
        key = "crit",
        format = PERCENT,
        from = DEFENSE,
        zeroIsGood = true,
        newSection = true,
    },
    {
        label = "Defense",
        key = "defense",
        second = "neededDefense",
        goal = true,
        format = NUMBER_OF,
        from = DEFENSE,
        sub = true,
    },
    {
        label = "Short of crush cap",
        key = "crushGap",
        format = PERCENT,
        from = CRUSH,
        zeroIsGood = true,
    },
    {
        label = "With Holy Shield",
        key = "crushGapWithHolyShield",
        format = PERCENT,
        from = CRUSH,
        zeroIsGood = true,
        sub = true,
        needs = ns.holyShieldRank,
    },

    {
        label = "Block value",
        key = "blockValue",
        format = NUMBER,
        live = GetShieldBlock,
        newSection = true,
    },
    { label = "Armor", key = "armor", format = NUMBER, live = readArmor },
    {
        label = "Damage reduction",
        key = "damageReduction",
        format = PERCENT,
        color = YELLOW,
        from = { "armor" },
    },
    {
        label = "EHP / HP",
        key = "effectiveHealth",
        second = "health",
        format = NUMBER_OF,
        color = YELLOW,
        from = { "armor", "health" },
    },

    {
        label = "Holy damage",
        key = "holyDamage",
        format = NUMBER,
        color = PINK,
        live = ns.holyDamage,
        setting = "showThreat",
        newSection = true,
    },
    {
        label = "Hit",
        key = "hit",
        second = "hitCap",
        goal = true,
        format = PERCENT_OF,
        from = { "hit", "hitRating" },
        setting = "showThreat",
    },
    {
        label = "Spell hit",
        key = "spellHit",
        second = "spellHitCap",
        goal = true,
        format = PERCENT_OF,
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
local shownLevel, shownPlayer -- who the numbers are for: their level, and if it's a player
local rows = {} -- what's on the screen for each of LINES
local ticker -- only runs while the addon is awake
local shownScale -- the size the panel has right now
local changedInFight = false -- a setting that has to wait for the end of it
local fighting = false

local function addText(font, color)
    local text = panel:CreateFontString(nil, "ARTWORK", font)
    text:SetTextColor(unpack(color))
    return text
end

local function addDivider()
    local divider = panel:CreateTexture(nil, "ARTWORK")
    divider:SetColorTexture(0.8, 0.65, 0.25, 0.4) -- the gold of the border, but fainter
    divider:SetHeight(1)
    return divider
end

local function addRow(line)
    local row = { line = line }
    if line.label then
        row.label = addText("GameFontNormalSmall", line.sub and GREY or GOLD)
        row.label:SetText(line.label)
    end
    row.value = addText("GameFontHighlightSmall", WHITE)
    if line.newSection then row.divider = addDivider() end
    table.insert(rows, row)
end

local function isWanted(line)
    if line.setting and not ns.db[line.setting] then return false end
    return not line.needs or line.needs() ~= nil
end

-- Puts every line you want to see in its place, and makes the panel fit. Don't call it
-- in a fight, because then the game may not let us change the size.
local function arrange()
    local y = -PADDING - LINE_HEIGHT -- below the title
    for _, row in ipairs(rows) do
        row.shown = isWanted(row.line)
        row.value:SetShown(row.shown)
        if row.label then row.label:SetShown(row.shown) end
        if row.divider then row.divider:SetShown(row.shown) end

        if row.shown then
            if row.divider then
                -- Two pixels down is halfway between the texts, as there's air below each
                row.divider:SetPoint("TOPLEFT", PADDING, y - 2)
                row.divider:SetPoint("TOPRIGHT", -PADDING, y - 2)
                y = y - SECTION_GAP
            end
            if row.label then
                row.label:SetPoint("TOPLEFT", PADDING + (row.line.sub and INDENT or 0), y)
                row.value:SetPoint("TOPRIGHT", -PADDING, y)
                y = y - LINE_HEIGHT
            else
                row.value:SetPoint("CENTER", panel, "TOP", 0, y - ICON_LINE_HEIGHT / 2)
                y = y - ICON_LINE_HEIGHT
            end
        end
    end
    panel:SetSize(WIDTH, PADDING - y)
end

-- Do your settings want the panel on the screen right now? An unlocked one always shows,
-- or you couldn't move it.
function ns.wantsPanel(inFight)
    if ns.db.hidden then return false end
    return inFight or not ns.db.combatOnly or not ns.db.locked
end

local function updateShown()
    panel:SetShown(ticker ~= nil and ns.wantsPanel(fighting))
end

-- Makes the panel look like your settings say. Not in a fight either.
local function applyLook()
    changedInFight = false

    -- The game measures the distance to the edge of your screen in the panel's own size. So
    -- without this, the panel would wander off when you make it bigger.
    local scale = ns.db.scale
    if shownScale and shownScale ~= scale then
        local point, screenPoint, x, y = unpack(ns.db.point)
        local change = shownScale / scale
        ns.db.point = { point, screenPoint, x * change, y * change }
    end
    shownScale = scale

    local point, screenPoint, x, y = unpack(ns.db.point)
    panel:SetScale(scale)
    panel:ClearAllPoints()
    panel:SetPoint(point, UIParent, screenPoint, x, y)
    panel:SetBackdropColor(0.05, 0.05, 0.07, ns.db.bgAlpha)
    arrange()
    updateShown()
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
    makeMovable()
    panel:SetScript("OnEnter", ns.showTooltip)
    panel:SetScript("OnLeave", GameTooltip_Hide)
    panel:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then ns.openOptions() end
    end)

    panel:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    panel:SetBackdropBorderColor(0.8, 0.65, 0.25)

    local title = addText("GameFontNormal", PINK)
    title:SetPoint("TOPLEFT", PADDING, -PADDING)
    title:SetText("Tankadin")

    -- Long names get cut off instead of running into the title
    opponentText = addText("GameFontHighlightSmall", WHITE)
    opponentText:SetPoint("TOPRIGHT", -PADDING, -PADDING - 1)
    opponentText:SetWidth(WIDTH - 2 * PADDING - 60)
    opponentText:SetJustifyH("RIGHT")
    opponentText:SetWordWrap(false)

    for _, line in ipairs(LINES) do
        addRow(line)
    end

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

-- Picks the color for a number the game isn't hiding.
local function pickColor(line, value, second)
    if line.from and ns.isFrozen(line.from) then return ns.FROZEN end
    if not value then return WHITE end
    if line.goal and second and value >= second - ROUNDING then return GREEN end
    if line.zeroIsGood then return value == 0 and GREEN or RED end
    return line.color or WHITE
end

local function drawLine(line, text, value, second)
    if drawLive(line, text) then return end
    local known = value and (second or not line.second)
    text:SetText(known and line.format:format(value, second) or "?")
    text:SetTextColor(unpack(pickColor(line, value, second)))
end

-- Draws the line that says who you're up against, and returns their level and if they're a
-- player. The name can be a hidden one, so all we can do with it is show it.
local function drawOpponent()
    local level, name, isPlayer = ns.readOpponent()
    opponentText:SetText(("vs level %s %s"):format(level or "?", name))
    return level, isPlayer
end

local function draw()
    if not ticker then return end -- somebody asked for it just before we fell asleep

    local level, isPlayer = drawOpponent()
    shownLevel, shownPlayer = level, isPlayer

    local sheet = ns.readSheet()
    local values = ns.attackTable(sheet, level, isPlayer)
    values.damageReduction = ns.damageReduction(sheet.armor, level)
    values.effectiveHealth =
        ns.effectiveHealth(sheet.health, values.damageReduction, ns.furyReduction())
    values.blockValue, values.armor = sheet.blockValue, sheet.armor
    values.defense, values.health = sheet.defense, sheet.health
    values.crushGapWithHolyShield = ns.crushGapWithHolyShield(sheet, level, isPlayer)

    local threat = ns.readThreat()
    values.holyDamage, values.hit, values.spellHit = threat.holyDamage, threat.hit, threat.spellHit
    values.hitCap, values.spellHitCap = ns.hitCaps(sheet.level, level)
    values.resistances = ns.readResistances()

    for _, row in ipairs(rows) do
        local line = row.line
        if row.shown then drawLine(line, row.value, values[line.key], values[line.second]) end
    end

    ns.drawIcons()
    ns.checkFury()
end

-- Gearing up or getting buffed sends a pile of events at once, and one drawing is
-- enough for all of them. The wait also helps at the pull: the game tells us just
-- before it starts hiding your stats, so drawing right away would be too early.
local redraw = ns.oncePerFrame(draw)

-- The numbers only depend on the level, and on whether it's a player. We can't tell if a
-- hidden name has changed, so the line with the name is drawn every time.
local function checkOpponent()
    local level, isPlayer = drawOpponent()
    if level ~= shownLevel or isPlayer ~= shownPlayer then redraw() end
end

-- Most events mean that a number has changed. Two of them come all the time, and
-- usually change nothing.
local function onEvent(_, event)
    -- You may have just learned Holy Shield
    if event == "SPELLS_CHANGED" and not InCombatLockdown() then arrange() end

    if event == "PLAYER_REGEN_DISABLED" then
        -- The fight starts right after this, so it's our last chance to show the panel
        fighting = true
        updateShown()
        ns.savePull()
        ns.checkFuryAtPull()
    elseif event == "PLAYER_REGEN_ENABLED" then
        fighting = false
        if changedInFight then applyLook() end
        updateShown()
    end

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
    for _, row in ipairs(rows) do
        if row.shown then drawLive(row.line, row.value) end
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

    frame:RegisterEvent("PLAYER_REGEN_DISABLED") -- a fight starts
    -- The fight is over, so the game shows its numbers again
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED")
end

local events = CreateFrame("Frame")
events:SetScript("OnEvent", onEvent)

local function wake()
    if not panel then buildPanel() end
    ticker = C_Timer.NewTicker(0.2, lookAgain)
    fighting = InCombatLockdown() -- you can log in or reload in the middle of one
    applyLook()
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

local checkSpec = ns.watchSpec(wake, fallAsleep)

-- Call this after changing a setting, so you see it right away.
function ns.applySettings()
    checkSpec()
    redraw()
    if not panel then return end -- you've been Holy since you logged in
    if InCombatLockdown() then
        changedInFight = true
    else
        applyLook()
    end
end

-- Puts the panel back where it was when you first logged in.
function ns.resetPosition()
    ns.db.point = { unpack(ns.defaults.point) }
    ns.applySettings()
end
