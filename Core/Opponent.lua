-- Picks who your numbers are measured against.
local _, ns = ...
if ns.dormant then return end

local BOSS = 3 -- a skull boss counts as this many levels above you

-- Returns a level and a name, or nil when the game is hiding your target.
local function findOpponent(myLevel)
    local noTarget = myLevel + ns.db.offset
    if not ns.db.useTarget then return noTarget, "mob" end

    -- With no target at all, UnitCanAttack says false
    local hostile, dead = UnitCanAttack("player", "target"), UnitIsDead("target")
    if issecretvalue(hostile) or issecretvalue(dead) then return nil end
    if not hostile or dead then return noTarget, "mob" end

    local level, kind = UnitLevel("target"), UnitClassification("target")
    if issecretvalue(level) or issecretvalue(kind) then return nil end
    -- The game says -1 when it shows a skull instead of a level
    if level < 1 or kind == "worldboss" then level = myLevel + BOSS end

    -- Not the last name we saw: that could be another mob
    local name = UnitName("target")
    if issecretvalue(name) then name = "target" end
    return level, name
end

-- Returns the level and name of your target if you can fight it. Without one,
-- it's a mob a few levels above you, which is up to the settings.
function ns.readOpponent()
    local myLevel = ns.readStat("level", UnitLevel("player"))
    if not myLevel then return nil end -- hidden since you logged in
    if ns.db.alwaysBoss then return myLevel + BOSS, "boss" end

    -- If the target is hidden, readStat stays with the last one it saw
    local level, name = findOpponent(myLevel)
    return ns.readStat("opponentLevel", level) or myLevel + ns.db.offset,
        ns.readStat("opponentName", name) or "target"
end
