-- Warns you when Righteous Fury drops.
local _, ns = ...
if ns.dormant then return end

local RAID_WARNING_SOUND = 567397 -- the number of the game's own sound file
local TEXT_SECONDS = 10

local soundID, text, hideTimer, wasUp

-- In a fight, only the game knows when a buff drops. So we ask it once to play
-- the sound whenever that happens, and it does the rest.
local function updateSound(wanted)
    if wanted and not soundID then
        soundID = C_UnitAuras.AddAuraSound(Enum.UnitAuraSoundTrigger.Removed, {
            unitToken = "player",
            spellID = ns.RIGHTEOUS_FURY,
            soundFileID = RAID_WARNING_SOUND,
            outputChannel = "Master",
        })
    elseif soundID and not wanted then
        C_UnitAuras.RemoveAuraSound(soundID)
        soundID = nil
    end
end

-- Our own text, just above the raid warnings. We couldn't take a real raid
-- warning back without wiping everyone else's too.
local function buildText()
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetSize(1, 1)
    frame:SetPoint("TOP", 0, -150)
    frame:SetFrameStrata("HIGH")

    text = frame:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
    text:SetPoint("TOP")
    text:SetTextColor(1, 0.28, 0)
    text:SetText("Righteous Fury is down!")
end

local function hideText()
    if text then text:Hide() end
end

local function showText()
    if not text then buildText() end
    text:Show()

    if hideTimer then hideTimer:Cancel() end
    hideTimer = C_Timer.NewTimer(TEXT_SECONDS, hideText)
end

function ns.checkFury()
    -- Other paladins turn Righteous Fury off on purpose, so leave them alone
    local isTank = ns.holyShieldRank() ~= nil
    updateSound(isTank and ns.db.furySound)

    local buff = ns.readBuff("fury")
    if buff == nil then return end -- hidden, so the text has to wait for the end of the fight
    if buff then
        hideText()
    elseif wasUp and isTank then
        showText()
    end
    wasUp = buff ~= false
end
