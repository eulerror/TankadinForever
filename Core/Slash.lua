-- What you can type in the chat, like /tkd lock.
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

-- We can't touch the panel in a fight, so then it has to wait.
local function changePanel(answer)
    ns.applySettings()
    if InCombatLockdown() then answer = "okay, right after this fight." end
    ns.say(answer)
end

local function show()
    ns.db.hidden = false
    if ns.shouldSleep() then
        ns.say("you're not Protection, so the panel stays away. Type /tkd to change that.")
    elseif not ns.wantsPanel(InCombatLockdown()) then
        ns.applySettings()
        ns.say("the panel is back, but only in combat. Type /tkd to change that.")
    else
        changePanel("the panel is back.")
    end
end

local function hide()
    ns.db.hidden = true
    changePanel("the panel is hidden. Type /tkd show to bring it back.")
end

local function reset()
    ns.resetPosition()
    changePanel("the panel is back where it started.")
end

local function lock()
    ns.db.locked = true
    ns.applySettings()
    ns.say("the panel is locked.")
end

local function unlock()
    ns.db.locked = false
    ns.applySettings()
    ns.say("the panel is unlocked. Drag it where you like.")
end

local function toggleBoss()
    ns.db.alwaysBoss = not ns.db.alwaysBoss
    ns.applySettings()
    if ns.db.alwaysBoss then
        ns.say("always measuring against a boss.")
    elseif ns.db.useTarget then
        ns.say("measuring against your target again.")
    else
        ns.say("measuring against the level you picked again.")
    end
end

-- In the order you see them when you type something we don't know
local COMMANDS = {
    { name = "lock", run = lock, help = "keeps the panel where it is" },
    { name = "unlock", run = unlock, help = "lets you drag it again" },
    { name = "show", run = show, help = "brings the panel back" },
    { name = "hide", run = hide, help = "hides it. You still get the Righteous Fury warning" },
    {
        name = "boss",
        run = toggleBoss,
        help = "always measures against a boss, or stops doing that",
    },
    { name = "reset", run = reset, help = "puts the panel back where it started" },
    { name = "debug", run = debug, help = "what to send me if a number looks wrong" },
}

local function help()
    ns.say("type /tkd for the options, or one of these:")
    for _, command in ipairs(COMMANDS) do
        print(("  |cffffd100/tkd %s|r %s"):format(command.name, command.help))
    end
end

SLASH_TANKADIN1 = "/tkd"
SLASH_TANKADIN2 = "/tankadin"
function SlashCmdList.TANKADIN(typed)
    local name = typed:lower():match("^%s*(%S*)")
    if name == "" or name == "options" or name == "config" then
        ns.openOptions()
        return
    end
    for _, command in ipairs(COMMANDS) do
        if command.name == name then
            command.run()
            return
        end
    end
    help()
end
