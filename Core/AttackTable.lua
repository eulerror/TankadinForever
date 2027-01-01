-- Works out how a mob's swings land: miss, dodge, parry, block or crit.
local _, ns = ...
if ns.dormant then return end

local PER_POINT = 0.04 -- what one point of skill is worth, in percent
-- How often a mob misses or crits you if its skill equals your defense
local BASE_MISS, BASE_CRIT = 5, 5
-- This much defense above the mob's skill takes the whole 5% crit away
local CRIT_CAP = BASE_CRIT / PER_POINT

-- The character sheet assumes a mob of your own level. A higher one has more
-- skill, so it takes a bit off each chance.
local function shift(chance, points)
    if not chance then return nil end -- the game never showed it
    if chance == 0 then return 0 end -- no shield, or no Parry yet
    return math.max(0, chance - points * PER_POINT)
end

-- Takes what ns.readSheet() returns, and the level you're up against. A chance
-- is nil if the game has hidden what it needs since you logged in.
function ns.attackTable(sheet, opponentLevel)
    if not sheet.level or not opponentLevel then return {} end

    -- Mobs have 5 skill for each level, and so does your sheet's pretend mob
    local mobSkill = 5 * opponentLevel
    local points = mobSkill - 5 * sheet.level

    return {
        -- The sheet doesn't show miss, so this one starts from your defense
        miss = sheet.defense and shift(BASE_MISS, mobSkill - sheet.defense),
        dodge = shift(sheet.dodge, points),
        parry = shift(sheet.parry, points),
        block = shift(sheet.block, points),
        -- The other way around: more defense means fewer crits
        crit = sheet.defense and shift(BASE_CRIT, sheet.defense - mobSkill),
        missingDefense = sheet.defense and math.max(0, mobSkill + CRIT_CAP - sheet.defense),
    }
end
