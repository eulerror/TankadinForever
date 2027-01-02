-- Reads what helps you hold threat, and how much hit you need.
local _, ns = ...
if ns.dormant then return end

local HOLY = 2 -- the school's number

-- How often you miss a mob of your own level, and of one, two and three levels above you,
-- in percent. The game's own hit tooltip has the first and the last ones. It doesn't say
-- anything about the two in between, and those are from WoWSims.
local MELEE_CAPS = { [0] = 5, 5.5, 6, 8 }
local SPELL_CAPS = { [0] = 4, 5, 6, 17 }

-- Returns how much melee and spell hit you need to never miss.
function ns.hitCaps(myLevel, opponentLevel)
    if not myLevel or not opponentLevel then return nil end
    local above = math.max(0, math.min(3, opponentLevel - myLevel))
    return MELEE_CAPS[above], SPELL_CAPS[above]
end

-- Righteous Fury only works on Holy damage, so that's the one that counts. In a fight it
-- can be a hidden number.
function ns.holyDamage()
    return GetSpellBonusDamage(HOLY)
end

-- The character sheet adds these up the same way: hit from your gear, and hit from
-- talents and buffs.
local function readHit(name, rating, modifier)
    local gear = ns.readStat(name .. "Rating", GetCombatRatingBonus(rating))
    local rest = ns.readStat(name, modifier)
    return gear and rest and gear + rest
end

-- Returns your Holy damage, hit, spell hit and expertise. A number is nil if the game has
-- been hiding it since you logged in.
function ns.readThreat()
    local expertise = GetExpertisePercent() -- there are more, but this one is your weapon's
    return {
        holyDamage = ns.readStat("holyDamage", ns.holyDamage()),
        hit = readHit("hit", CR_HIT_MELEE, GetHitModifier()),
        spellHit = readHit("spellHit", CR_HIT_SPELL, GetSpellHitModifier()),
        expertise = ns.readStat("expertise", expertise),
    }
end
