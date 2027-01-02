local wow = require("spec.support.wow")

describe("picking who to measure against", function()
    local ns

    before_each(function()
        ns = wow.loadAddon("PALADIN")
        wow.finishLoading()
        wow.setLevel(60)
        wow.setTarget(nil)
    end)

    it("uses your target's level", function()
        wow.setTarget({ level = 58 })
        assert.equal(58, ns.readOpponent())
    end)

    it("counts a skull as three levels above you", function()
        wow.setTarget({ level = -1 })
        assert.equal(63, ns.readOpponent())

        wow.setLevel(40)
        assert.equal(43, ns.readOpponent())
    end)

    it("counts a world boss the same, even if it shows a level", function()
        wow.setTarget({ level = 60, kind = "worldboss" })
        assert.equal(63, ns.readOpponent())
    end)

    it("uses the setting when there's nothing to fight", function()
        ns.db.offset = 2
        assert.equal(62, ns.readOpponent())

        wow.setTarget({ level = 10, friendly = true })
        assert.equal(62, ns.readOpponent())

        wow.setTarget({ level = 10, dead = true })
        assert.equal(62, ns.readOpponent())
    end)

    it("ignores your target if you turned that off", function()
        ns.db.useTarget = false
        wow.setTarget({ level = 58 })
        assert.equal(63, ns.readOpponent())
    end)

    it("always measures against a boss if you asked for it", function()
        ns.db.alwaysBoss = true
        ns.db.offset = 0
        wow.setTarget({ level = 58 })
        assert.equal(63, ns.readOpponent())
    end)

    -- The game may hide any part of it
    for _, part in ipairs({ "level", "kind", "dead", "friendly" }) do
        it("stays with the last level while the target's hidden: " .. part, function()
            wow.setTarget({ level = 58 })
            ns.readOpponent()

            wow.setTarget({ level = 61, [part] = wow.hiddenValue() })
            assert.equal(58, ns.readOpponent())
        end)
    end

    it("uses the setting if the first target is hidden", function()
        wow.setTarget({ level = wow.hiddenValue() })
        assert.equal(63, ns.readOpponent())
    end)

    it("uses the highest level mob that's hitting you when you have no target", function()
        wow.setFighting(true)
        wow.setNameplates({
            { level = 57, threat = 3, name = "Ghoul" },
            { level = 59, threat = 2, name = "Abomination" },
            { level = 58, threat = 3, name = "Necromancer" },
        })
        assert.same({ 59, "Abomination", false }, { ns.readOpponent() })

        wow.setTarget({ level = 60, friendly = true, name = "Your healer" })
        assert.equal(59, ns.readOpponent())

        wow.setTarget({ level = 57, name = "Ghoul" })
        assert.equal(57, ns.readOpponent())
    end)

    it("ignores mobs that are on somebody else", function()
        wow.setFighting(true)
        wow.setNameplates({
            { level = 57, threat = 3 },
            { level = 62, threat = 1 },
            { level = 62 },
            { level = 62, threat = wow.hiddenValue() },
            { level = wow.hiddenValue(), threat = 3 },
        })
        assert.equal(57, ns.readOpponent())
    end)

    it("counts a skull that's hitting you as three levels above you", function()
        wow.setNameplates({ { level = -1, threat = 3, name = "Ragnaros" } })
        assert.same({ 63, "Ragnaros", false }, { ns.readOpponent() })
    end)

    it("stays with your last target of the fight if it can't see who's on you", function()
        wow.setTarget({ level = 50, name = "Critter" })
        ns.readOpponent()
        wow.setTarget(nil)
        wow.setFighting(true)
        assert.equal(63, ns.readOpponent())

        wow.setTarget({ level = 58, name = "Ghoul" })
        ns.readOpponent()
        wow.setTarget({ level = 58, name = "Ghoul", dead = true })
        assert.same({ 58, "Ghoul", false }, { ns.readOpponent() })

        wow.setFighting(false)
        assert.equal(63, ns.readOpponent())
        wow.setFighting(true)
        assert.equal(63, ns.readOpponent())
    end)

    it("returns nil when it has never seen your own level", function()
        wow.setLevel(wow.hiddenValue())
        assert.is_nil(ns.readOpponent())
    end)

    it("names who it is", function()
        local function name()
            return (select(2, ns.readOpponent()))
        end
        assert.equal("mob", name())

        wow.setTarget({ level = -1, name = "Ragnaros" })
        assert.equal("Ragnaros", name())

        wow.setTarget({ level = 61 })
        assert.equal("mob", name())

        ns.db.alwaysBoss = true
        assert.equal("boss", name())
    end)

    it("passes a hidden name on, so the panel can show it", function()
        local target, attacker = wow.hiddenValue(), wow.hiddenValue()
        wow.setFighting(true)
        wow.setNameplates({ { level = 59, threat = 3, name = attacker } })
        wow.setTarget({ level = 61, name = target })
        local level, name = ns.readOpponent()
        assert.equal(61, level)
        assert.is_true(rawequal(target, name))

        wow.setTarget(nil)
        level, name = ns.readOpponent()
        assert.equal(59, level)
        assert.is_true(rawequal(attacker, name))

        -- Your last target of the fight
        wow.setNameplates({})
        level, name = ns.readOpponent()
        assert.equal(61, level)
        assert.is_true(rawequal(target, name))
    end)

    it("knows an enemy player from a mob", function()
        local function isPlayer()
            return (select(3, ns.readOpponent()))
        end
        wow.setFighting(true)
        wow.setTarget({ level = 63 })
        assert.is_false(isPlayer())

        wow.setTarget({ level = 63, player = true })
        assert.is_true(isPlayer())

        -- It still knows while they're hidden, and after they die
        wow.setTarget({ level = wow.hiddenValue() })
        assert.is_true(isPlayer())
        wow.setTarget({ level = 63, player = true, dead = true })
        assert.is_true(isPlayer())

        wow.setNameplates({ { level = 60, threat = 3 } })
        assert.is_false(isPlayer())
        wow.setNameplates({ { level = 60, threat = 3, player = true } })
        assert.is_true(isPlayer())
    end)

    it("takes it for a mob if the game won't say", function()
        wow.setTarget({ level = 63, player = wow.hiddenValue() })
        assert.same({ 63, "mob", false }, { ns.readOpponent() })
    end)

    it("keeps the name with the level while the target's hidden", function()
        wow.setTarget({ level = 35, name = "Stitches" })
        ns.readOpponent()

        wow.setTarget({ level = wow.hiddenValue(), name = "Mor'Ladim" })
        assert.same({ 35, "Stitches", false }, { ns.readOpponent() })
    end)
end)
