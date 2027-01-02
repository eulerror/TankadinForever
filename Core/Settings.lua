-- The settings: what they start as, and loading what the player saved.
local addonName, ns = ...
if ns.dormant then return end

-- Players already have these names in their saved settings. Renaming one
-- resets it for everybody.
ns.defaults = {
    -- The panel
    point = { "CENTER", "CENTER", 260, -40 }, -- its anchor, the screen's anchor, x, y
    locked = false,
    hidden = false, -- you typed /tkd hide
    scale = 1,
    bgAlpha = 0.75,
    combatOnly = false, -- hide it out of combat, if it's locked
    anySpec = false, -- show it in Holy and Retribution too

    -- Who the numbers are measured against
    useTarget = true, -- your target, if it's hostile
    alwaysBoss = false, -- a boss, whoever you're targeting
    offset = 3, -- with no target, a mob this many levels above you

    -- What the panel shows
    showIcons = true, -- Righteous Fury
    showShieldIcon = true, -- Holy Shield
    showThreat = true, -- Holy damage and hit
    showResist = false,

    -- The warning when Righteous Fury drops
    furySound = true,
    furyText = true, -- the big one in the middle of your screen
    furyRepeat = false, -- keep playing it until Fury is back
    furyRepeatEvery = 3, -- seconds
}

-- Adds the settings that are missing, and leaves the rest alone.
function ns.fillDefaults(settings, defaults)
    for key, value in pairs(defaults) do
        -- Not "if not settings[key]": a box the player unticked is saved as
        -- false, and that would tick it again
        if settings[key] == nil then
            if type(value) == "table" then
                value = { unpack(value) } -- a copy, so the default never changes
            end
            settings[key] = value
        end
    end
end

-- Up to 0.3.3, furySound was for the text too. So if you turned that off, you don't want
-- either of them. Call this before filling in the defaults, or the text is on already.
local function keepWarningOff(settings)
    if settings.furySound == false and settings.furyText == nil then settings.furyText = false end
end

-- WoW reads the saved settings after it has run the addon's files, and then
-- fires ADDON_LOADED. Before that, TankadinDB is always empty.
local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, loadedName)
    -- It fires for every addon, not just this one
    if loadedName ~= addonName then return end
    self:UnregisterEvent("ADDON_LOADED")

    TankadinDB = TankadinDB or {}
    keepWarningOff(TankadinDB)
    ns.fillDefaults(TankadinDB, ns.defaults)
    ns.db = TankadinDB
end)
