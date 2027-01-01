-- Works out how a mob's swings land: miss, dodge, parry, block, crit or crush.
local _, ns = ...
if ns.dormant then return end

local PER_POINT = 0.04 -- what one point of skill is worth, in percent
ns.PER_LEVEL = 5 * PER_POINT -- mobs get 5 skill for each level
-- How often a mob misses or crits you if its skill equals your defense
local BASE_MISS, BASE_CRIT = 5, 5
-- This much defense above the mob's skill takes the whole 5% crit away
local CRIT_CAP = BASE_CRIT / PER_POINT
local CRUSH_LEVELS = 3 -- only mobs this far above you can crush

-- The character sheet assumes a mob of your own level. A higher one has more
-- skill, so it takes a bit off each chance.
local function shift(chance, points)
    if not chance then return nil end -- the game never showed it
    if chance == 0 then return 0 end -- no shield, or no Parry yet
    return math.max(0, chance - points * PER_POINT)
end

-- Every swing is one roll out of 100, and a crush only gets what miss, dodge,
-- parry and block leave over. Returns how much they still have to fill. Against
-- a boss each of them loses 0.6%, so you need 102.4% on the character sheet.
local function crushGap(chances, levelsAbove)
    if levelsAbove < CRUSH_LEVELS then return 0 end

    local miss, dodge, parry, block = chances.miss, chances.dodge, chances.parry, chances.block
    if not (miss and dodge and parry and block) then return nil end
    return math.max(0, 100 - miss - dodge - parry - block)
end

-- Takes what ns.readSheet() returns, and the level you're up against. A chance
-- is nil if the game has hidden what it needs since you logged in.
function ns.attackTable(sheet, opponentLevel)
    if not sheet.level or not opponentLevel then return {} end

    -- Mobs have 5 skill for each level, and so does your sheet's pretend mob
    local mobSkill = 5 * opponentLevel
    local points = mobSkill - 5 * sheet.level

    local chances = {
        -- The sheet doesn't show miss, so this one starts from your defense
        miss = sheet.defense and shift(BASE_MISS, mobSkill - sheet.defense),
        dodge = shift(sheet.dodge, points),
        parry = shift(sheet.parry, points),
        block = shift(sheet.block, points),
        -- The other way around: more defense means fewer crits
        crit = sheet.defense and shift(BASE_CRIT, sheet.defense - mobSkill),
        missingDefense = sheet.defense and math.max(0, mobSkill + CRIT_CAP - sheet.defense),
    }
    chances.crushGap = crushGap(chances, opponentLevel - sheet.level)
    return chances
end
