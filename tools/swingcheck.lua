-- Checks the panel's numbers against a real fight. It counts how the mobs' swings landed
-- in a combat log, and puts that next to what the addon expects from your saved stats.
--
-- Turn on Advanced Combat Logging in the game's network options, type /combatlog, tank
-- something, type /combatlog again and log out. Then run this from the addon's folder:
--
--   lua5.1 tools/swingcheck.lua <TankadinForever.lua in SavedVariables> <one or more logs>

local swingcheck = {}

-- In the order of the table. The first ones push the last ones off.
local OUTCOMES = { "miss", "dodge", "parry", "block", "crit", "crush", "hit" }
local CRUSH = 15 -- how often a mob crushes you from 3 levels above, in percent
local BOSS = 3
local ENOUGH = 100 -- with fewer swings than this, a group is mostly luck

-- While you're stunned you can't dodge, parry or block, but the log doesn't say what a
-- stun is. These are the ones we've met. The script tells you if it finds another.
local STUNS = {
    ["11020"] = "Petrify",
    ["11428"] = "Knockdown",
    ["16790"] = "Knockdown",
    ["22592"] = "Knockdown",
    ["11876"] = "War Stomp",
    ["20549"] = "War Stomp",
    ["21749"] = "Thorn Volley",
}

-- Loads the addon's own formulas, so this can't be a check of something else.
local function loadAddon()
    local ns = {}
    local function createFrame()
        return { SetScript = function() end }
    end
    local world = setmetatable({ CreateFrame = createFrame }, { __index = _G })
    for _, name in ipairs({ "Buffs", "HolyShield", "AttackTable" }) do
        local run = assert(loadfile("Core/" .. name .. ".lua"))
        setfenv(run, world)("TankadinForever", ns)
    end
    return ns
end

local ns = loadAddon()

local HOLY_SHIELD, REDOUBT = {}, {}
for _, id in ipairs(ns.BUFFS.holyShield) do
    HOLY_SHIELD[tostring(id)] = true
end
for _, id in ipairs(ns.BUFFS.redoubt) do
    REDOUBT[tostring(id)] = true
end

-- Splits a line at its commas. Names are in quotes, because they can have one too.
local function split(line)
    line = line:gsub('"[^"]*"', function(name)
        return (name:sub(2, -2):gsub(",", " "))
    end)
    local fields = {}
    for field in (line .. ","):gmatch("([^,]*),") do
        table.insert(fields, field)
    end
    return fields
end

-- Turns "12/8/2026 04:12:50.604-6" into seconds since 1970, like the saved pulls have.
-- The last part is how far your clock is from UTC, in hours.
function swingcheck.readTime(text)
    local month, day, year, hour, minute, second, zone =
        text:match("^(%d+)/(%d+)/(%d+) (%d+):(%d+):(%d+%.?%d*)([+-][%d.]+)$")
    if not month then return nil end

    -- Counts the days as if a year starts in March, so that a leap day comes last
    month, year = tonumber(month), tonumber(year)
    if month < 3 then
        month, year = month + 12, year - 1
    end
    local leapDays = math.floor(year / 4) - math.floor(year / 100) + math.floor(year / 400)
    local days = 365 * year + leapDays + math.floor((153 * (month - 3) + 2) / 5) + day - 719469
    return days * 86400 + (hour - zone) * 3600 + minute * 60 + second
end

-- With Advanced Combat Logging, most lines have 19 more fields about one of the two in
-- the fight: who it is, its health, where it is and its level.
local ADVANCED = { X = 14, Y = 15, FACING = 17, LEVEL = 18 }
local FRESH = 1.5 -- seconds until we don't trust a place anymore

local function readAdvanced(fields)
    local event = fields[1]
    local first
    if event == "SWING_DAMAGE" or event == "SWING_DAMAGE_LANDED" then
        first = 10
    elseif event:find("^SPELL_") or event:find("^RANGE_") then
        first = 13 -- the spell comes first
    end
    local who = first and fields[first]
    if not who or not who:find("^%a+%-%d") then return nil end
    return {
        who = who,
        x = tonumber(fields[first + ADVANCED.X]),
        y = tonumber(fields[first + ADVANCED.Y]),
        facing = tonumber(fields[first + ADVANCED.FACING]),
        level = tonumber(fields[first + ADVANCED.LEVEL]),
    }
end

-- Returns what kind of mob this is. It's the same number for every Defias Bandit.
local function kindOf(mob)
    return mob:match("%-(%d+)%-%x+$") or mob
end

-- You can't dodge, parry or block what's behind you. Returns nil if the log doesn't say
-- where you both are.
local function isBehind(you, mob, now)
    if not you or not mob then return nil end
    if now - you.time > FRESH or now - mob.time > FRESH then return nil end
    local x, y = mob.x - you.x, mob.y - you.y
    return x * math.cos(you.facing) + y * math.sin(you.facing) < 0
end

-- Returns how a swing landed, or nil if the line isn't one. The log has every hit twice,
-- as SWING_DAMAGE and SWING_DAMAGE_LANDED. Only the second one is also there if something
-- absorbed it all.
local function readOutcome(fields)
    if fields[1] == "SWING_MISSED" then
        local kind = fields[10]:lower()
        local known = kind == "miss" or kind == "dodge" or kind == "parry" or kind == "block"
        return known and kind or nil
    elseif fields[1] == "SWING_DAMAGE_LANDED" then
        -- Don't ask the log's first line: it can say no when the details are all there
        assert(#fields >= 38, "turn on Advanced Combat Logging, this log is missing the details")
        if fields[38] == "1" then return "crush" end
        if fields[36] == "1" then return "crit" end
        if (tonumber(fields[34]) or 0) > 0 then return "block" end
        return "hit"
    end
end

-- Keeps track of what's on you, and of what you're casting.
local CAST_ENDS = { SPELL_CAST_SUCCESS = true, SPELL_CAST_FAILED = true }
local LONGEST_CAST = 5 -- seconds, in case the log never says how it ended

local function followYou(you, fields, player, now)
    local event, spell = fields[1], fields[10]
    if fields[2] == player then
        if event == "SPELL_CAST_START" then
            you.casting, you.castStart = spell, now
        elseif CAST_ENDS[event] and spell == you.casting then
            you.casting = nil
        end
    end
    if fields[6] == player and event:find("^SPELL_AURA_") and not event:find("BROKEN") then
        local isUp = event ~= "SPELL_AURA_REMOVED"
        if HOLY_SHIELD[spell] then you.holyShield = isUp end
        if REDOUBT[spell] then you.redoubt = isUp end
        if fields[13] == "DEBUFF" then you.debuffs[spell] = isUp and fields[11] or nil end
    end
end

-- Why you couldn't dodge, parry or block this one, or nil if you could.
local function whyHelpless(you, places, player, mob, now)
    if isBehind(places[player], places[mob], now) then return "from behind you" end
    for spell in pairs(you.debuffs) do
        if STUNS[spell] then return "while you were stunned" end
    end
    if you.casting and now - you.castStart < LONGEST_CAST then return "while you were casting" end
end

local function copy(list)
    local new = {}
    for key, value in pairs(list) do
        new[key] = value
    end
    return new
end

-- Reads the swings at you from a log. Give it something that returns the next line, like
-- io.lines does, and your number. Returns a list like
-- { { time = 1796790000, outcome = "dodge", level = 50, holyShield = true }, ... }.
function swingcheck.readSwings(lines, player)
    local swings, places, levels, hasOffHand = {}, {}, {}, {}
    local you = { debuffs = {}, holyShield = false, redoubt = false }

    for line in lines do
        local stamp, rest = line:match("^(.-)  (.-)\r?$")
        local now = stamp and swingcheck.readTime(stamp)
        local fields = now and split(rest) or {}

        -- This looks at every line, because most of them say where somebody is
        local advanced = now and readAdvanced(fields)
        if advanced then
            if advanced.level and advanced.level > 0 then levels[advanced.who] = advanced.level end
            if advanced.x and advanced.y and advanced.facing then
                advanced.time = now
                places[advanced.who] = advanced
            end
        end

        if now then followYou(you, fields, player, now) end
        if fields[1] == "SWING_MISSED" and fields[11] == "1" then
            hasOffHand[kindOf(fields[2])] = true
        end

        if fields[6] == player then
            local mob = fields[2]
            local outcome = not mob:find("^Player") and readOutcome(fields)
            if outcome then
                table.insert(swings, {
                    time = now,
                    outcome = outcome,
                    mob = mob,
                    helpless = whyHelpless(you, places, player, mob, now),
                    holyShield = you.holyShield,
                    redoubt = you.redoubt,
                    debuffs = copy(you.debuffs),
                })
            end
        end
    end

    -- A mob's first swing may be a miss, and then we only learn its level later
    for _, swing in ipairs(swings) do
        swing.level = levels[swing.mob]
        -- With two weapons, a mob misses a lot more. The log only says which hand it was
        -- if it's a miss, so we can't just leave out the off-hand.
        swing.twoWeapons = hasOffHand[kindOf(swing.mob)] or false
    end
    return swings
end

-- Returns your stats from the last pull before a swing. A pull is saved in whole seconds,
-- and the swing that starts the fight can come just before it.
function swingcheck.findPull(pulls, player, when)
    local found
    for _, pull in ipairs(pulls) do
        if pull.player == player and pull.time <= when + 1 then found = pull end
    end
    return found
end

-- Returns how often we expect each outcome, in percent. Nil if we can't tell.
function swingcheck.expect(pull, swing)
    local block = pull.block
    if not block then return nil end
    if block > 0 then
        if swing.holyShield then block = block + ns.HOLY_SHIELD_BLOCK end
        if swing.redoubt then
            if not pull.redoubt then return nil end
            block = block + pull.redoubt
        end
    end

    local chances = ns.attackTable({
        level = pull.level,
        defense = pull.defense,
        dodge = pull.dodge,
        parry = pull.parry,
        block = block,
    }, swing.level)
    chances.crush = swing.level - pull.level >= BOSS and CRUSH or 0
    chances.hit = 100

    -- One roll out of 100: each outcome gets its part of what's left
    local expected, left = {}, 100
    for _, outcome in ipairs(OUTCOMES) do
        expected[outcome] = math.min(left, chances[outcome])
        left = left - expected[outcome]
    end
    return expected
end

local function newGroup(title)
    local group = { title = title, swings = 0, rows = {} }
    for _, outcome in ipairs(OUTCOMES) do
        group.rows[outcome] = { counted = 0, expected = 0, variance = 0 }
    end
    return group
end

local function addSwing(group, swing, expected)
    group.swings = group.swings + 1
    for outcome, row in pairs(group.rows) do
        local chance = expected[outcome] / 100
        row.expected = row.expected + chance
        row.variance = row.variance + chance * (1 - chance)
    end
    local row = group.rows[swing.outcome]
    row.counted = row.counted + 1
end

local function describe(swing, pull)
    local above = swing.level - pull.level
    local who = above >= BOSS and "3 or more levels above you"
        or above > 0 and above .. " above you"
        or "your level or lower"
    local buffs = swing.holyShield and swing.redoubt and "Holy Shield and Redoubt"
        or swing.holyShield and "Holy Shield"
        or swing.redoubt and "Redoubt"
        or "no block buffs"
    return who .. ", " .. buffs
end

-- Compares the swings with what we expect from your stats. Returns one group for all of
-- them and a list of smaller ones, and how many swings we couldn't use and why.
function swingcheck.compare(swings, pulls, player)
    local all, groups, byTitle = newGroup("All swings"), {}, {}
    local skipped = {}
    local function skip(why)
        skipped[why] = (skipped[why] or 0) + 1
    end

    for _, swing in ipairs(swings) do
        local pull = swingcheck.findPull(pulls, player, swing.time)
        local expected = pull and swing.level and swingcheck.expect(pull, swing)
        if swing.helpless then
            skip(swing.helpless)
        elseif swing.twoWeapons then
            skip("from mobs with two weapons")
        elseif not pull then
            skip("from before your first saved pull")
        elseif not swing.level then
            skip("from a mob with no level in the log")
        elseif not expected then
            skip("with a block we don't know")
        else
            local title = describe(swing, pull)
            if not byTitle[title] then
                byTitle[title] = newGroup(title)
                table.insert(groups, byTitle[title])
            end
            addSwing(all, swing, expected)
            addSwing(byTitle[title], swing, expected)
        end
    end
    table.sort(groups, function(a, b)
        return a.title < b.title
    end)
    return all, groups, skipped
end

-- Returns the debuffs that look like a stun we don't know yet: you didn't dodge, parry or
-- block anything while you had one.
function swingcheck.findStuns(swings)
    local found = {}
    for _, swing in ipairs(swings) do
        local outcome = swing.outcome
        local avoided = outcome == "dodge" or outcome == "parry" or outcome == "block"
        for spell, name in pairs(not swing.helpless and swing.debuffs or {}) do
            local debuff = found[spell] or { name = name, swings = 0, avoided = 0 }
            found[spell] = debuff
            debuff.swings = debuff.swings + 1
            if avoided then debuff.avoided = debuff.avoided + 1 end
        end
    end
    for spell, debuff in pairs(found) do
        if debuff.avoided > 0 or debuff.swings < 10 then found[spell] = nil end
    end
    return found
end

-- Could the difference just be luck? It's "ok" for 95 out of 100 numbers that are right.
function swingcheck.judge(row)
    local gap = math.abs(row.counted - row.expected)
    local luck = math.sqrt(row.variance)
    if gap < 0.5 or gap <= 2 * luck then return "ok" end
    return gap <= 3 * luck and "hm" or "OFF"
end

local function printGroup(group)
    print(("\n%s: %d swings"):format(group.title, group.swings))
    print("           expected  counted   give or take")
    for _, outcome in ipairs(OUTCOMES) do
        local row = group.rows[outcome]
        local function percent(count)
            return 100 * count / group.swings
        end
        print(
            ("  %-7s %8.2f%% %7.2f%% %10.2f%%   %s"):format(
                outcome,
                percent(row.expected),
                percent(row.counted),
                percent(2 * math.sqrt(row.variance)),
                swingcheck.judge(row)
            )
        )
    end
end

local function readPulls(path)
    local run, settings = assert(loadfile(path)), {}
    setfenv(run, settings)() -- its own little world, so the file can't do anything else
    local pulls = settings.TankadinDB and settings.TankadinDB.pulls
    return assert(pulls, "there are no saved pulls in " .. path)
end

local function main(settingsPath, ...)
    if not settingsPath or select("#", ...) == 0 then
        print("usage: lua5.1 tools/swingcheck.lua <saved settings> <combat log> ...")
        os.exit(1)
    end

    local pulls = readPulls(settingsPath)
    local player = pulls[#pulls].player -- whoever pulled last
    local swings = {}
    for _, path in ipairs({ ... }) do
        for _, swing in ipairs(swingcheck.readSwings(io.lines(path), player)) do
            table.insert(swings, swing)
        end
    end

    local all, groups, skipped = swingcheck.compare(swings, pulls, player)
    if all.swings > 0 then printGroup(all) end
    local small = 0
    for _, group in ipairs(groups) do
        if group.swings >= ENOUGH then
            printGroup(group)
        else
            small = small + 1
        end
    end
    if small > 0 then
        print(("\n%d more with fewer than %d swings, which isn't enough"):format(small, ENOUGH))
    end
    print("\nLeft out:")
    for why, count in pairs(skipped) do
        print(("  %d %s"):format(count, why))
    end
    local question = "\nIs %s (%s) a stun? If so, add it to STUNS. You didn't dodge, parry or "
        .. "block any of %d swings with it on you."
    for spell, debuff in pairs(swingcheck.findStuns(swings)) do
        print(question:format(debuff.name, spell, debuff.swings))
    end
end

-- The tests load this file too, and they don't want it to start
if arg and arg[0] and arg[0]:find("swingcheck%.lua$") then main(...) end

return swingcheck
