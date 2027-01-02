-- Warns you when Righteous Fury drops, or when you pull without it.
local _, ns = ...
if ns.dormant then return end

local RAID_WARNING_SOUND = 567397 -- the number of the game's own sound file
local TEXT_SECONDS = 10
-- Casting these switches you to your first or second set of talents
local SPEC_SWITCHES = { [63645] = true, [63644] = true }
local SWITCH_SECONDS = 1 -- how long after the cast we wait for the new talents

local soundID, text, hideTimer, wasUp
local switching, switchTimer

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

-- Other paladins turn Righteous Fury off on purpose, so leave them alone
local function isTank()
    return ns.holyShieldRank() ~= nil
end

function ns.checkFury()
    if switching then return end
    updateSound(isTank() and ns.db.furySound)

    local buff = ns.readBuff("fury")
    if buff == nil then return end -- hidden, so the text has to wait for the end of the fight
    if buff or not ns.db.furyText then
        hideText()
    elseif wasUp and isTank() then
        showText()
    end
    wasUp = buff ~= false
end

-- If it was already down before the fight, nothing drops, so the game won't play its sound.
-- Call this right at the pull, because a moment later the game hides your buffs.
function ns.checkFuryAtPull()
    if not isTank() or ns.readBuff("fury") ~= false then return end
    if ns.db.furySound then PlaySound(SOUNDKIT.RAID_WARNING, "Master") end
    if ns.db.furyText then showText() end
end

local function stopWaiting()
    if switchTimer then switchTimer:Cancel() end
    switchTimer = nil
end

-- Switching specs takes Righteous Fury away just before your talents change, and that's
-- no reason to yell at a healer. So go quiet when the cast starts, and look again a
-- moment after it's over, whether it worked or not.
local casts = CreateFrame("Frame")
casts:SetScript("OnEvent", function(_, event, _, _, spell)
    if issecretvalue(spell) then return end
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        -- In a fight, this is the only way to know that it's back
        if spell == ns.RIGHTEOUS_FURY then hideText() end
        return
    end

    if not SPEC_SWITCHES[spell] then return end
    stopWaiting()
    if event == "UNIT_SPELLCAST_START" then
        switching = true
        updateSound(false)
    else
        switchTimer = C_Timer.NewTimer(SWITCH_SECONDS, function()
            switching = false
            ns.checkFury()
        end)
    end
end)

function ns.startFuryWarning()
    casts:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
    casts:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player")
    casts:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
end

-- For when you stop being a tank
function ns.stopFuryWarning()
    casts:UnregisterAllEvents()
    stopWaiting()
    switching = false
    updateSound(false)
    hideText()
    wasUp = nil
end
