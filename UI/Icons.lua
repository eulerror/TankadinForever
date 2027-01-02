-- The icons above the panel.
local _, ns = ...
if ns.dormant then return end

-- The game only loads this part of itself when somebody needs it
C_AddOns.LoadAddOn("Blizzard_AuraContainer")

local SIZE, BORDER, GAP = 34, 2, 4

local fury, shield

-- Fills a frame with a spell's picture and a border around it.
local function addPicture(frame, spell, red, green, blue)
    local border = frame:CreateTexture(nil, "BACKGROUND")
    border:SetAllPoints()
    border:SetColorTexture(red, green, blue)

    local picture = frame:CreateTexture(nil, "ARTWORK")
    picture:SetPoint("TOPLEFT", BORDER, -BORDER)
    picture:SetPoint("BOTTOMRIGHT", -BORDER, BORDER)
    picture:SetTexture(C_Spell.GetSpellTexture(spell))
    picture:SetTexCoord(0.08, 0.92, 0.08, 0.92) -- cuts off the picture's own border
    return picture
end

local function buildIcon(panel)
    local icon = CreateFrame("Frame", nil, panel)
    icon:SetSize(SIZE, SIZE)
    return icon
end

-- In a fight, the game won't tell us whether a buff is up, but it will show it.
-- So we draw the icon for when it's down, and the game puts another one on top
-- of it for as long as you have the buff. Style that one in decorate.
local function coverWhileUp(icon, buff, decorate)
    local spells = {}
    for _, id in ipairs(ns.BUFFS[buff]) do
        spells[id] = true
    end

    local container = CreateFrame("AuraContainer", nil, icon, "CustomAuraContainerTemplate")
    container:SetSize(1, 1)
    container:SetPoint("CENTER")
    container:SetUnit("player")
    container:AddAuraSlot("cover", "HELPFUL", {
        candidateFilters = { includeSpellIDs = spells },
        -- Our only chance to change the button. In a fight, touching it is an error.
        initializeFrame = function(button)
            button:SetAllPoints(icon)
            button:EnableMouse(false)
            decorate(button)
        end,
    })
end

local function buildFury(panel)
    fury = buildIcon(panel)
    addPicture(fury, ns.RIGHTEOUS_FURY, 1, 0.1, 0.1):SetVertexColor(1, 0.35, 0.35)
    coverWhileUp(fury, "fury", function(button)
        addPicture(button, ns.RIGHTEOUS_FURY, 0, 0, 0)
    end)
end

local function buildShield(panel)
    local spell = ns.BUFFS.holyShield[1] -- every rank has the same picture
    shield = buildIcon(panel)
    addPicture(shield, spell, 0, 0, 0):SetDesaturated(true)
    shield.cooldown = CreateFrame("Cooldown", nil, shield, "CooldownFrameTemplate")
    shield.cooldown:SetAllPoints()

    coverWhileUp(shield, "holyShield", function(button)
        addPicture(button, spell, 0.3, 0.7, 1)

        -- The game fills these in, so they keep working in a fight
        local time = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightOutline")
        time:SetPoint("CENTER")
        button:SetDurationText(time)
        local charges = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        charges:SetPoint("BOTTOMRIGHT", -BORDER, BORDER)
        button:SetApplicationCount(charges)
    end)
end

-- The cooldown is hidden in a fight too. We get it in a box we can't open, but the
-- game can still draw what's inside.
local function drawCooldown()
    local spell = ns.holyShieldRank()
    local cooldown = spell and C_Spell.GetSpellCooldownDuration(spell, true)
    if cooldown then
        shield.cooldown:SetCooldownFromDurationObject(cooldown)
    else
        shield.cooldown:Clear()
    end
end

-- Fires all the time in a fight, so this only redraws the cooldown
local cooldowns = CreateFrame("Frame")
cooldowns:SetScript("OnEvent", ns.oncePerFrame(drawCooldown))

function ns.followCooldown()
    cooldowns:RegisterEvent("SPELL_UPDATE_COOLDOWN")
end

function ns.stopFollowingCooldown()
    cooldowns:UnregisterAllEvents()
end

function ns.buildIcons(panel)
    buildFury(panel)
    buildShield(panel)

    -- Keeps the icons on your screen too when you drag the panel to the top
    panel:SetClampRectInsets(0, 0, GAP + SIZE, 0)
end

-- Puts an icon above the panel, so many pixels from the middle.
local function place(icon, shown, x)
    icon:SetShown(shown)
    icon:SetPoint("BOTTOM", icon:GetParent(), "TOP", x, GAP)
end

function ns.drawIcons()
    -- You don't have these spells from the start. Before you do, there's no icon.
    local showFury = ns.db.showIcons and C_SpellBook.IsSpellKnown(ns.RIGHTEOUS_FURY)
    local showShield = ns.db.showShieldIcon
        and ns.holyShieldRank() ~= nil
        and C_PaperDollInfo.OffhandHasShield()

    -- Side by side, or in the middle when there's only one
    local x = showFury and showShield and (SIZE + GAP) / 2 or 0
    place(fury, showFury, -x)
    place(shield, showShield, x)
    drawCooldown()
end
