local swingcheck = dofile("tools/swingcheck.lua")

-- Nobody in here is real
local YOU = "Player-1-0000000A"
local BANDIT = "Creature-0-1-1-1-777-0000000001"
local OTHER_BANDIT = "Creature-0-1-1-1-777-0000000002"
local BOSS = "Creature-0-1-1-1-888-0000000003"
local NOBODY = "0000000000000000"

local START = 1767225600 -- January 1, 2026 in UTC

-- Writes a combat log, one line for each call. Every second has its own line.
local function newLog()
    local log = { lines = {}, second = 0 }

    function log.add(...)
        local stamp = ("1/1/2026 00:00:%06.3f+0"):format(log.second)
        table.insert(log.lines, stamp .. "  " .. table.concat({ ... }, ","))
        log.second = log.second + 1
    end

    local function names(from, to)
        return from .. ',"Somebody, the First",0xa48,0x0,' .. to .. ',"Somebody",0x511,0x0'
    end

    -- Who it is, a lot we don't read, x, y, the map, where it's looking, and its level
    local function details(who, x, facing, level)
        return who .. "," .. NOBODY .. (",0"):rep(12) .. (",%s,0,1,%s,%s"):format(x, facing, level)
    end

    -- A hit on you, which the log has twice. The mob is in front of you, unless you say so.
    function log.hit(mob, options)
        options = options or {}
        local damage = ("100,150,-1,1,0,%d,0,%s,nil,%s"):format(
            options.blocked or 0,
            options.crit and "1" or "nil",
            options.crush and "1" or "nil"
        )
        local mobDetails = details(mob, options.behind and -3 or 3, 0, options.level or 60)
        log.add("SWING_DAMAGE", names(mob, YOU), mobDetails, damage)
        log.second = log.second - 1
        log.add("SWING_DAMAGE_LANDED", names(mob, YOU), details(YOU, 0, 0, 60), damage)
    end

    function log.miss(mob, kind, offHand)
        log.add("SWING_MISSED", names(mob, YOU), kind, offHand and "1" or "nil")
    end

    function log.aura(event, spell, name, kind)
        log.add(event, names(BANDIT, YOU), spell, '"' .. name .. '"', "0x1", kind or "BUFF")
    end

    function log.cast(event, spell)
        log.add(event, names(YOU, NOBODY), spell, '"A spell"', "0x1")
    end

    function log.read()
        local i = 0
        return swingcheck.readSwings(function()
            i = i + 1
            return log.lines[i]
        end, YOU)
    end

    return log
end

local function outcomes(swings)
    local list = {}
    for _, swing in ipairs(swings) do
        table.insert(list, swing.outcome)
    end
    return list
end

describe("reading the time in a log", function()
    it("knows how far your clock is from UTC", function()
        assert.equal(START, swingcheck.readTime("1/1/2026 00:00:00.000+0"))
        assert.equal(START + 6 * 3600, swingcheck.readTime("1/1/2026 00:00:00.000-6"))
        assert.equal(START - 5.5 * 3600, swingcheck.readTime("1/1/2026 00:00:00.000+5.5"))
    end)

    it("knows about leap years", function()
        local day = 86400
        local before = swingcheck.readTime("2/28/2028 12:00:00.000+0")
        assert.equal(before + day, swingcheck.readTime("2/29/2028 12:00:00.000+0"))
        assert.equal(before + 2 * day, swingcheck.readTime("3/1/2028 12:00:00.000+0"))
        assert.equal(START + 365 * day, swingcheck.readTime("1/1/2027 00:00:00.000+0"))
    end)

    it("doesn't trip over something else", function()
        assert.is_nil(swingcheck.readTime("yesterday"))
    end)
end)

describe("reading the swings in a log", function()
    local log

    before_each(function()
        log = newLog()
    end)

    it("sees how each one landed, and counts a hit once", function()
        log.hit(BANDIT)
        log.hit(BANDIT, { blocked = 50 })
        log.hit(BANDIT, { crit = true })
        log.hit(BANDIT, { crush = true })
        log.miss(BANDIT, "MISS")
        log.miss(BANDIT, "DODGE")
        log.miss(BANDIT, "PARRY")
        log.miss(BANDIT, "BLOCK")
        assert.same(
            { "hit", "block", "crit", "crush", "miss", "dodge", "parry", "block" },
            outcomes(log.read())
        )
    end)

    it("leaves out what isn't a swing that could have landed", function()
        -- An absorbed one has its own SWING_DAMAGE_LANDED
        log.miss(BANDIT, "ABSORB")
        log.miss(BANDIT, "IMMUNE")
        log.miss("Player-1-0000000B", "DODGE") -- a duel
        log.add("ZONE_CHANGE", "1", '"Kalimdor"', "0")
        assert.same({}, log.read())
    end)

    it("learns a mob's level from a later line", function()
        log.miss(BANDIT, "MISS")
        log.miss(OTHER_BANDIT, "MISS")
        log.hit(BANDIT, { level = 58 })
        local swings = log.read()
        assert.equal(58, swings[1].level)
        assert.is_nil(swings[2].level)
    end)

    it("follows Holy Shield and Redoubt", function()
        log.miss(BANDIT, "MISS")
        log.aura("SPELL_AURA_APPLIED", "20928", "Holy Shield")
        log.miss(BANDIT, "MISS")
        log.aura("SPELL_AURA_APPLIED", "20128", "Redoubt")
        log.aura("SPELL_AURA_REMOVED_DOSE", "20928", "Holy Shield") -- it still has charges
        log.miss(BANDIT, "MISS")
        log.aura("SPELL_AURA_REMOVED", "20928", "Holy Shield")
        log.miss(BANDIT, "MISS")
        local swings = log.read()
        local shield, redoubt = {}, {}
        for i, swing in ipairs(swings) do
            shield[i], redoubt[i] = swing.holyShield, swing.redoubt
        end
        assert.same({ false, true, true, false }, shield)
        assert.same({ false, false, true, true }, redoubt)
    end)

    it("knows when a mob is behind you", function()
        log.hit(BANDIT, { behind = true })
        log.hit(BANDIT)
        local swings = log.read()
        assert.equal("from behind you", swings[1].helpless)
        assert.is_nil(swings[2].helpless)
    end)

    it("knows when you're stunned", function()
        log.aura("SPELL_AURA_APPLIED", "11428", "Knockdown", "DEBUFF")
        log.hit(BANDIT)
        log.aura("SPELL_AURA_REMOVED", "11428", "Knockdown", "DEBUFF")
        log.hit(BANDIT)
        local swings = log.read()
        assert.equal("while you were stunned", swings[1].helpless)
        assert.is_nil(swings[2].helpless)
    end)

    it("knows when you're casting", function()
        log.cast("SPELL_CAST_START", "635")
        log.cast("SPELL_CAST_SUCCESS", "20154") -- something else going off
        log.hit(BANDIT)
        log.cast("SPELL_CAST_SUCCESS", "635")
        log.hit(BANDIT)
        log.cast("SPELL_CAST_START", "635")
        log.second = log.second + 10 -- the log never said how it ended
        log.hit(BANDIT)
        local swings = log.read()
        assert.equal("while you were casting", swings[1].helpless)
        assert.is_nil(swings[2].helpless)
        assert.is_nil(swings[3].helpless)
    end)

    it("spots every mob of a kind that has two weapons", function()
        log.hit(BANDIT)
        log.hit(BOSS)
        log.miss(OTHER_BANDIT, "MISS", true)
        local swings = log.read()
        assert.is_true(swings[1].twoWeapons)
        assert.is_false(swings[2].twoWeapons)
    end)

    it("says so if Advanced Combat Logging was off", function()
        log.add(
            "SWING_DAMAGE_LANDED",
            BANDIT .. ',"A",0x1,0x0,' .. YOU .. ',"B",0x1,0x0,100,150,-1,1,0,0,0,nil,nil,nil'
        )
        assert.has_error(log.read, nil)
    end)
end)

describe("comparing the swings with your stats", function()
    local function newPull(seconds, changes)
        local pull = {
            time = START + seconds,
            player = YOU,
            level = 60,
            defense = 400,
            dodge = 10,
            parry = 10,
            block = 15,
            redoubt = 30,
        }
        for key, value in pairs(changes or {}) do
            pull[key] = value
        end
        return pull
    end

    it("uses the last pull before the swing", function()
        local pulls = { newPull(0), newPull(50), newPull(60, { player = "Player-1-0000000B" }) }
        local function find(seconds)
            return swingcheck.findPull(pulls, YOU, START + seconds)
        end
        assert.equal(pulls[1], find(49 - 1))
        assert.equal(pulls[2], find(49.5)) -- the swing that started the fight
        assert.equal(pulls[2], find(100))
        assert.is_nil(find(-10))
    end)

    it("expects what the panel says", function()
        local expected = swingcheck.expect(newPull(0), { level = 63 })
        assert.near(8.4, expected.miss, 0.001)
        assert.near(9.4, expected.dodge, 0.001)
        assert.near(9.4, expected.parry, 0.001)
        assert.near(14.4, expected.block, 0.001)
        assert.near(1.6, expected.crit, 0.001)
        assert.near(15, expected.crush, 0.001)
        assert.near(41.8, expected.hit, 0.001)
    end)

    it("only expects crushes from 3 levels above you", function()
        assert.equal(0, swingcheck.expect(newPull(0), { level = 62 }).crush)
    end)

    it("pushes crushes off the table once you block enough", function()
        local swing = { level = 63, holyShield = true, redoubt = true }
        local expected = swingcheck.expect(newPull(0, { block = 7 }), swing)
        assert.near(66.4, expected.block, 0.001)
        assert.near(4.8, expected.crush, 0.001) -- all that's left
        assert.near(0, expected.hit, 0.001)

        expected = swingcheck.expect(newPull(0), swing)
        assert.near(0, expected.crush, 0.001)
    end)

    it("doesn't add Holy Shield if you don't have a shield on", function()
        local swing = { level = 60, holyShield = true, redoubt = true }
        assert.equal(0, swingcheck.expect(newPull(0, { block = 0 }), swing).block)
    end)

    it("counts them by level and buffs, and says what it left out", function()
        local log = newLog()
        log.hit(BOSS, { level = 63 })
        log.miss(BOSS, "DODGE")
        log.hit(BOSS, { level = 63, behind = true })
        log.miss(BANDIT, "MISS")
        log.miss(OTHER_BANDIT, "MISS", true)
        log.aura("SPELL_AURA_APPLIED", "20928", "Holy Shield")
        log.miss(BOSS, "PARRY")

        local all, groups, skipped = swingcheck.compare(log.read(), { newPull(0) }, YOU)
        assert.equal(3, all.swings)
        assert.equal(1, all.rows.dodge.counted)
        assert.near(3 * 0.094, all.rows.dodge.expected, 0.001)
        assert.equal(2, #groups)
        assert.equal("3 or more levels above you, Holy Shield", groups[1].title)
        assert.equal(1, groups[1].swings)
        assert.equal("3 or more levels above you, no block buffs", groups[2].title)
        assert.equal(2, groups[2].swings)
        assert.same({ ["from behind you"] = 1, ["from mobs with two weapons"] = 2 }, skipped)

        local _, _, early = swingcheck.compare(log.read(), { newPull(1000) }, YOU)
        assert.equal(3, early["from before your first saved pull"])
    end)

    it("asks about a debuff that could be a stun", function()
        local log = newLog()
        log.aura("SPELL_AURA_APPLIED", "1", "Big Bonk", "DEBUFF")
        for _ = 1, 10 do
            log.hit(BOSS)
        end
        log.aura("SPELL_AURA_APPLIED", "2", "Itchy Nose", "DEBUFF")
        log.hit(BOSS)
        assert.same(
            { ["1"] = { name = "Big Bonk", swings = 11, avoided = 0 } },
            swingcheck.findStuns(log.read())
        )
        log.miss(BOSS, "DODGE")
        assert.same({}, swingcheck.findStuns(log.read()))
    end)

    it("knows a bit of bad luck when it sees it", function()
        local function judge(counted)
            return swingcheck.judge({ counted = counted, expected = 100, variance = 100 })
        end
        assert.equal("ok", judge(119))
        assert.equal("ok", judge(81))
        assert.equal("hm", judge(125))
        assert.equal("OFF", judge(131))
        -- Nothing to be off by
        assert.equal("ok", swingcheck.judge({ counted = 0, expected = 0, variance = 0 }))
        assert.equal("OFF", swingcheck.judge({ counted = 1, expected = 0, variance = 0 }))
    end)
end)
