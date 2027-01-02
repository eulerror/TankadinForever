-- Works out how much of a beating you can take.
local _, ns = ...
if ns.dormant then return end

local CAP = 75 -- armor never stops more than this, in percent
-- What each point in Improved Righteous Fury and in Iron Creed takes off, in percent
local FURY_PER_POINT = 4
local CREED_PER_POINT = 2

local furyUp = false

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

-- Returns how much damage a talent stops, in percent. Both of ours only work while
-- Righteous Fury is up. In a fight we can't see it, so then it's from before the pull.
local function talentReduction(talent, perPoint)
    local buff = ns.readBuff("fury")
    if buff ~= nil then furyUp = buff and true or false end
    if not furyUp then return 0 end
    return perPoint * (ns.readTalent(talent) or 0)
end

function ns.furyReduction()
    return talentReduction(ns.IMPROVED_FURY, FURY_PER_POINT)
end

-- Only counts for 6 seconds after each Holy Strike.
function ns.creedReduction()
    return talentReduction(ns.IRON_CREED, CREED_PER_POINT)
end

-- Returns how much physical damage it takes to kill you from full health, with your
-- armor and Improved Righteous Fury counted in. If half of every hit gets through, your
-- health lasts twice as long.
function ns.effectiveHealth(health, damageReduction, furyReduction)
    if not health or not damageReduction then return nil end
    -- Fury only takes something off what your armor lets through, so don't add them up
    return health / (1 - damageReduction / 100) / (1 - furyReduction / 100)
end
