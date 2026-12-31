-- Reads your stats, including the ones the game hides in a fight.
local _, ns = ...
if ns.dormant then return end

local lastKnown = {}

-- Every stat goes through here: ns.readStat("dodge", GetDodgeChance())
-- In a fight the game can hand over a hidden value instead of a number, and
-- doing maths on one is an error. Then you get the last number we saw, or nil
-- if there wasn't one yet, like after a /reload in the middle of a pull.
function ns.readStat(name, value)
    -- This has to come first. Even "if value then" is an error on a hidden one.
    if issecretvalue(value) then return lastKnown[name] end
    -- Sometimes the game has no answer. That's no reason to forget the last one.
    if value == nil then return lastKnown[name] end

    lastKnown[name] = value
    return value
end

local DEFENSE = 95 -- its number in the skill list

-- Returns your defense skill, and the bonus from gear and talents on top.
-- They're the two numbers in your skill window, like 300 and +40.
function ns.readDefense()
    local skill = C_SkillInfo.GetSkillLineInfoByID(DEFENSE)
    local rank
    if not issecretvalue(skill) and skill then rank = skill.rank end

    local _, bonus = UnitDefenseSkill("player")
    return ns.readStat("defense", rank), ns.readStat("defenseBonus", bonus)
end
