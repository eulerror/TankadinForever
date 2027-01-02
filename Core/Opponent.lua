-- Picks who your numbers are measured against.
local _, ns = ...
if ns.dormant then return end

ns.BOSS = 3 -- a skull boss counts as this many levels above you
local NAMEPLATES = 40 -- the most the game can show
local ON_YOU = 2 -- from this threat on, a mob is hitting you and not somebody else

local fought -- your last target in this fight
local last -- the last one we could read

-- Returns a mob's level and name, and true if it's an enemy player. It's nil when the game
-- is hiding its level.
local function readMob(unit, myLevel)
    local level, kind = UnitLevel(unit), UnitClassification(unit)
    if issecretvalue(level) or issecretvalue(kind) then return nil end
    -- The game says -1 when it shows a skull instead of a level
    if level < 1 or kind == "worldboss" then level = myLevel + ns.BOSS end

    local name = UnitName(unit)
    if not issecretvalue(name) and not name then name = "mob" end
    local isPlayer = UnitIsPlayer(unit)
    if issecretvalue(isPlayer) then isPlayer = false end -- better to warn about a crush too often
    return level, name, isPlayer
end

-- Returns the highest level mob that's hitting you, or nil if there isn't one. The
-- game hides who a mob is targeting, but not your threat. It needs nameplates.
local function strongestOnYou(myLevel)
    local level, name, isPlayer
    for i = 1, NAMEPLATES do
        local unit = "nameplate" .. i
        local threat = UnitExists(unit) and UnitThreatSituation("player", unit)
        if not issecretvalue(threat) and threat and threat >= ON_YOU then
            local mobLevel, mobName, mobIsPlayer = readMob(unit, myLevel)
            if mobLevel and (not level or mobLevel > level) then
                level, name, isPlayer = mobLevel, mobName, mobIsPlayer
            end
        end
    end
    return level, name, isPlayer
end

-- Returns the same as readMob, or nil when the game is hiding your target.
local function findOpponent(myLevel)
    local inFight = InCombatLockdown()
    if not inFight then fought = nil end
    if not ns.db.useTarget then return myLevel + ns.db.offset, "mob" end

    -- With no target at all, UnitCanAttack says false
    local hostile, dead = UnitCanAttack("player", "target"), UnitIsDead("target")
    if issecretvalue(hostile) or issecretvalue(dead) then return nil end
    if hostile and not dead then
        local level, name, isPlayer = readMob("target", myLevel)
        if inFight and level then fought = { level = level, name = name, isPlayer = isPlayer } end
        return level, name, isPlayer
    end

    local level, name, isPlayer = strongestOnYou(myLevel)
    if level then return level, name, isPlayer end
    if fought then return fought.level, fought.name, fought.isPlayer end
    return myLevel + ns.db.offset, "mob"
end

-- Returns the level and name of your target if you can fight it, and true if it's a
-- player, because those can't crush you. Without a target, it's what's hitting you, or the
-- last thing you targeted in this fight. Otherwise it's a mob a few levels above you, which
-- is up to the settings. In a fight the name can be hidden: you can put it on the screen,
-- but even "if name then" is an error.
function ns.readOpponent()
    local myLevel = ns.readStat("level", UnitLevel("player"))
    if not myLevel then return nil, "mob" end -- hidden since you logged in
    if ns.db.alwaysBoss then return myLevel + ns.BOSS, "boss" end

    local level, name, isPlayer = findOpponent(myLevel)
    if level then last = { level = level, name = name, isPlayer = isPlayer } end
    -- If your target is hidden, stay with the last one
    if last then return last.level, last.name, last.isPlayer end
    return myLevel + ns.db.offset, "target"
end
