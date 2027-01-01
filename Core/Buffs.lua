-- Finds out which of your own buffs are up.
local _, ns = ...
if ns.dormant then return end

ns.RIGHTEOUS_FURY = 25780

-- A buff has a different number for each rank, lowest first. Holy Shield's last
-- one is new in Forever, so the lists for Classic don't have it.
ns.BUFFS = {
    fury = { ns.RIGHTEOUS_FURY },
    holyShield = { 20925, 20927, 20928, 1239570 },
    redoubt = { 20128 },
}

-- Use it like ns.readBuff("fury"). It returns the buff if it's up, false if it
-- isn't, and nil if the game won't say.
function ns.readBuff(name)
    local hidden = false
    for _, id in ipairs(ns.BUFFS[name]) do
        -- In a fight, a hidden buff looks just like a missing one. Ask first, or
        -- Righteous Fury would seem to drop on every pull.
        if C_Secrets.ShouldSpellAuraBeSecret(id) then
            hidden = true
        else
            local buff = C_UnitAuras.GetPlayerAuraBySpellID(id)
            if buff then return buff end
        end
    end

    if hidden then return nil end
    return false
end

-- Can we see any of these buffs? In a fight, the game usually hides them all.
function ns.canSeeBuffs()
    for name in pairs(ns.BUFFS) do
        if ns.readBuff(name) ~= nil then return true end
    end
    return false
end

-- The number of the highest Holy Shield you know, or nil if you don't know it.
function ns.holyShieldRank()
    local ranks = ns.BUFFS.holyShield
    for i = #ranks, 1, -1 do
        if C_SpellBook.IsSpellKnown(ranks[i]) then return ranks[i] end
    end
end
