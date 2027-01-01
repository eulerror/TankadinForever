-- Works out how much of a hit you soak up.
local _, ns = ...
if ns.dormant then return end

local CAP = 75 -- armor never stops more than this, in percent

-- This much armor stops half of a hit, like 5755 against a boss. Burning Crusade
-- made it go up faster from level 60. Forever doesn't: the game's own
-- C_PaperDollInfo.GetArmorEffectiveness(5000, 63) says 0.4649.
local function armorForHalf(attackerLevel)
    return 400 + 85 * attackerLevel
end

-- Returns how much physical damage your armor stops, in percent. It's nil if
-- the game has hidden your armor or the level since you logged in.
function ns.damageReduction(armor, attackerLevel)
    if not armor or not attackerLevel then return nil end
    return math.min(CAP, 100 * armor / (armor + armorForHalf(attackerLevel)))
end
