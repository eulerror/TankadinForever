-- What you can type in the chat, like /tkd debug.
local _, ns = ...
if ns.dormant then return end

function ns.say(text)
    print("|cffccaa44Tankadin Forever:|r " .. text)
end

-- Turns { dodge = true, armor = true } into "armor, dodge".
local function list(stats)
    local names = {}
    for name in pairs(stats) do
        table.insert(names, name)
    end
    table.sort(names) -- pairs goes through them in any order it likes
    return #names > 0 and table.concat(names, ", ") or "nothing"
end

-- Your points in each tree, like the talent window shows them.
local function describeTalents()
    local points = ns.readTreePoints()
    if not points then return "none that I can read" end
    return ("%s holy, %s protection, %s retribution, with %s in Improved Righteous Fury"):format(
        points.holy or "?",
        points.protection or "?",
        points.retribution or "?",
        ns.readTalent(ns.IMPROVED_FURY)
    )
end

-- What we'd like to know when somebody says a number is wrong.
local function debug()
    local myLevel = ns.readSheet().level -- this also looks up what's hidden right now
    local level, name = ns.readOpponent()
    if issecretvalue(name) then name = "(its name is hidden)" end
    ns.say("version " .. ns.version)
    ns.say(("you're level %s, against level %s %s"):format(myLevel or "?", level or "?", name))
    ns.say("talents: " .. describeTalents())
    if ns.shouldSleep() then ns.say("asleep, because you're not Protection") end
    ns.say("hidden right now: " .. list(ns.hidden))
    ns.say("hidden since you logged in: " .. list(ns.everHidden))
end

SLASH_TANKADIN1 = "/tkd"
SLASH_TANKADIN2 = "/tankadin"
function SlashCmdList.TANKADIN(typed)
    if typed:lower():match("^%s*(%S*)") == "debug" then
        debug()
    else
        ns.say("type /tkd debug if a number looks wrong, and send me what it says.")
    end
end
