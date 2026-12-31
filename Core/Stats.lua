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

    lastKnown[name] = value
    return value
end
