local wow = require("spec.support.wow")

describe("typing /tkd debug", function()
    before_each(function()
        wow.loadAddon("PALADIN")
        wow.finishLoading()
        wow.setLevel(60)
        wow.setTarget({ level = 62, name = "Stitches" })
        wow.setDefense({ rank = 300 }, 40)
        wow.setChances({ dodge = 10, parry = 12, block = 20 })
        wow.setShield(true)
        wow.setBlockValue(61)
        wow.setArmor(5000)
        wow.setHealth(4000)
        wow.setBuffs({})
        wow.setTalents({ protection = { [20468] = 3, [20127] = 5 }, retribution = { [20060] = 2 } })
    end)

    it("says which version you have, and who you're measured against", function()
        local said = wow.type("/tkd debug")
        assert.truthy(said:find("version 1.2.3", 1, true))
        assert.truthy(said:find("you're level 60, against level 62 Stitches", 1, true))
    end)

    it("says where your talent points are", function()
        local expected = "talents: 0 holy, 8 protection, 2 retribution, with 3 in Improved"
        assert.truthy(wow.type("/tkd debug"):find(expected, 1, true))

        wow.setTalents(nil)
        assert.truthy(wow.type("/tkd debug"):find("talents: none that I can read", 1, true))
    end)

    it("says so if it's asleep", function()
        assert.is_nil(wow.type("/tkd debug"):find("asleep", 1, true))
        wow.setTalents({ holy = { [1] = 5 } })
        assert.truthy(wow.type("/tkd debug"):find("asleep, because you're not", 1, true))
    end)

    it("lists what's hidden now, and what has been since you logged in", function()
        local said = wow.type("/tkd debug")
        assert.truthy(said:find("hidden right now: nothing", 1, true))
        assert.truthy(said:find("hidden since you logged in: nothing", 1, true))

        local hidden = wow.hiddenValue()
        wow.setChances({ dodge = hidden, parry = hidden, block = hidden })
        wow.setBlockValue(hidden)
        wow.setArmor(hidden)
        said = wow.type("/tkd debug")
        assert.truthy(
            said:find("hidden right now: armor, block, blockValue, dodge, parry", 1, true)
        )

        wow.setChances({ dodge = 10, parry = 12, block = 20 })
        wow.setBlockValue(61)
        said = wow.type("/tkd debug")
        assert.truthy(said:find("hidden right now: armor\n", 1, true))
        assert.truthy(
            said:find("hidden since you logged in: armor, block, blockValue, dodge, parry", 1, true)
        )
    end)

    it("still works if the game has hidden your level all along", function()
        wow.setLevel(wow.hiddenValue())
        local said = wow.type("/tkd debug")
        assert.truthy(said:find("you're level ?, against level ?", 1, true))
    end)

    it("says so if the mob's name is hidden", function()
        wow.setTarget({ level = 62, name = wow.hiddenValue() })
        local said = wow.type("/tkd debug")
        assert.truthy(said:find("against level 62 (its name is hidden)", 1, true))
    end)

    it("doesn't mind capitals or spaces", function()
        assert.truthy(wow.type("/tkd  DEBUG "):find("version", 1, true))
    end)

    it("has a long name too", function()
        assert.truthy(wow.type("/tankadin debug"):find("version", 1, true))
    end)
end)

describe("typing other commands", function()
    local ns, applied

    before_each(function()
        ns = wow.loadAddon("PALADIN")
        wow.finishLoading()
        wow.setTalents({ protection = { [20127] = 5 } })
        applied = 0
        ns.applySettings = function()
            applied = applied + 1
        end
    end)

    local function says(command, words)
        local said = wow.type(command)
        assert.truthy(said:find(words, 1, true), said)
    end

    it("opens the options", function()
        local opened = 0
        ns.openOptions = function()
            opened = opened + 1
        end
        for _, command in ipairs({ "/tkd", "/tkd ", "/tkd options", "/tkd config" }) do
            assert.equal("", wow.type(command))
        end
        assert.equal(4, opened)
    end)

    it("locks and unlocks the panel", function()
        says("/tkd lock", "is locked")
        assert.is_true(ns.db.locked)
        assert.equal(1, applied)
        says("/tkd unlock", "is unlocked")
        assert.is_false(ns.db.locked)
        assert.equal(2, applied)
    end)

    it("hides and shows the panel", function()
        says("/tkd hide", "/tkd show")
        assert.is_true(ns.db.hidden)
        assert.equal(1, applied)
        says("/tkd show", "is back")
        assert.is_false(ns.db.hidden)
        assert.equal(2, applied)
    end)

    it("says it has to wait if you're in a fight", function()
        assert.is_nil(wow.type("/tkd hide"):find("after this fight", 1, true))
        wow.setFighting(true)
        for _, command in ipairs({ "/tkd hide", "/tkd show", "/tkd reset" }) do
            says(command, "after this fight")
        end
    end)

    it("explains why the panel doesn't show up when you're Holy", function()
        ns.db.hidden = true
        wow.setTalents({ holy = { [1] = 5 } })
        says("/tkd show", "not Protection")
        assert.is_false(ns.db.hidden)
    end)

    it("explains why the panel doesn't show up outside a fight", function()
        ns.db.combatOnly, ns.db.locked, ns.db.hidden = true, true, true
        says("/tkd show", "only in combat")
        assert.is_false(ns.db.hidden)
        assert.equal(1, applied)

        wow.setFighting(true)
        says("/tkd show", "after this fight")
    end)

    it("switches between a boss and what you had", function()
        says("/tkd boss", "against a boss")
        assert.is_true(ns.db.alwaysBoss)
        assert.equal(1, applied)
        says("/tkd boss", "against your target")
        assert.is_false(ns.db.alwaysBoss)

        ns.db.useTarget = false
        wow.type("/tkd boss")
        says("/tkd boss", "the level you picked")
    end)

    it("puts the panel back", function()
        ns.db.point = { "TOPLEFT", "TOPLEFT", 1, 2 }
        says("/tkd reset", "where it started")
        assert.same(ns.defaults.point, ns.db.point)
    end)

    it("lists them all if it doesn't know the command", function()
        local said = wow.type("/tkd dance")
        for _, name in ipairs({ "lock", "unlock", "show", "hide", "boss", "reset", "debug" }) do
            assert.truthy(said:find("/tkd " .. name .. "|r", 1, true), name)
        end
    end)
end)
