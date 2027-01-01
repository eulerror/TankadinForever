-- The icons above the panel.
local _, ns = ...
if ns.dormant then return end

-- The game only loads this part of itself when somebody needs it
C_AddOns.LoadAddOn("Blizzard_AuraContainer")

local SIZE, BORDER, GAP = 34, 2, 4

local fury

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

-- In a fight, the game won't tell us whether a buff is up, but it will show it.
-- So we draw the red icon, and the game puts the normal one on top of it for as
-- long as you have the buff.
local function coverWhileUp(icon, spell)
    local container = CreateFrame("AuraContainer", nil, icon, "CustomAuraContainerTemplate")
    container:SetSize(1, 1)
    container:SetPoint("CENTER")
    container:SetUnit("player")
    container:AddAuraSlot("cover", "HELPFUL", {
        candidateFilters = { includeSpellIDs = { [spell] = true } },
        -- Our only chance to change the button. In a fight, touching it is an error.
        initializeFrame = function(button)
            button:SetAllPoints(icon)
            button:EnableMouse(false)
            addPicture(button, spell, 0, 0, 0)
        end,
    })
end

function ns.buildIcons(panel)
    fury = CreateFrame("Frame", nil, panel)
    fury:SetSize(SIZE, SIZE)
    fury:SetPoint("BOTTOM", panel, "TOP", 0, GAP)
    addPicture(fury, ns.RIGHTEOUS_FURY, 1, 0.1, 0.1):SetVertexColor(1, 0.35, 0.35)
    coverWhileUp(fury, ns.RIGHTEOUS_FURY)

    -- Keeps the icons on your screen too when you drag the panel to the top
    panel:SetClampRectInsets(0, 0, GAP + SIZE, 0)
end

function ns.drawIcons()
    -- You learn Righteous Fury a few levels in. Before that there's no icon.
    fury:SetShown(ns.db.showIcons and C_SpellBook.IsSpellKnown(ns.RIGHTEOUS_FURY))
end
