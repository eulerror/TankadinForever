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
local REDOUBT_PER_POINT = 6 -- how much block it adds for each point, in percent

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
local function crushGap(chances, levelsAbove, isPlayer)
    if isPlayer or levelsAbove < CRUSH_LEVELS then return 0 end

    local miss, dodge, parry, block = chances.miss, chances.dodge, chances.parry, chances.block
    if not (miss and dodge and parry and block) then return nil end
    return math.max(0, 100 - miss - dodge - parry - block)
end

-- Takes what ns.readSheet() returns, the level you're up against, and true if that's a
-- player. They can't crush you. A chance is nil if the game has hidden what it needs since
-- you logged in.
function ns.attackTable(sheet, opponentLevel, isPlayer)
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
        neededDefense = mobSkill + CRIT_CAP, -- with this much, it can't crit you
    }
    if chances.miss and chances.dodge and chances.parry then
        chances.avoidance = chances.miss + chances.dodge + chances.parry
    end
    chances.crushGap = crushGap(chances, opponentLevel - sheet.level, isPlayer)
    return chances
end

-- Returns how much your gear alone is short of the crush cap, even while Holy Shield or
-- Redoubt is up.
local function usualCrushGap(sheet, opponentLevel, isPlayer)
    return ns.attackTable({
        level = sheet.level,
        defense = sheet.defense,
        dodge = sheet.dodge,
        parry = sheet.parry,
        block = sheet.usualBlock,
    }, opponentLevel, isPlayer).crushGap
end

-- Returns how much you're short of the crush cap with Holy Shield up, whether it is or not.
function ns.crushGapWithHolyShield(sheet, opponentLevel, isPlayer)
    local gap = usualCrushGap(sheet, opponentLevel, isPlayer)
    if not gap or sheet.usualBlock == 0 then return gap end -- you can't cast it without a shield
    return math.max(0, gap - ns.HOLY_SHIELD_BLOCK)
end

-- Returns how much block Redoubt adds when it procs, in percent.
function ns.redoubtBlock()
    return (ns.readTalent(ns.REDOUBT) or 0) * REDOUBT_PER_POINT
end

-- Can your gear reach the crush cap against a boss? Returns how much is still missing with
-- your gear alone, with Holy Shield, and with Redoubt on top, like
-- { { label = "Your gear", gap = 68.64 }, ... }. It leaves out what you haven't learned.
function ns.crushPlan(sheet)
    local gap = usualCrushGap(sheet, sheet.level and sheet.level + ns.BOSS)
    local plan = { { label = "Your gear", gap = gap } }
    if sheet.usualBlock == 0 then return plan end -- no shield, so nothing to add to

    local function add(label, block)
        gap = gap and math.max(0, gap - block)
        table.insert(plan, { label = label, gap = gap })
    end

    local hasHolyShield = ns.holyShieldRank() ~= nil
    if hasHolyShield then add("With Holy Shield", ns.HOLY_SHIELD_BLOCK) end

    local redoubt = ns.redoubtBlock()
    if redoubt > 0 then
        local label = hasHolyShield and "If Redoubt procs too" or "If Redoubt procs"
        add(label, redoubt)
    end
    return plan
end
