local wow = require("spec.support.wow")

describe("reading a stat", function()
    local ns

    before_each(function()
        ns = wow.loadAddon("PALADIN")
    end)

    it("returns the number when the game shows it", function()
        assert.equal(12.5, ns.readStat("dodge", 12.5))
    end)

    it("keeps the last number while the game hides it", function()
        ns.readStat("dodge", 10)
        ns.readStat("dodge", 12.5)

        assert.equal(12.5, ns.readStat("dodge", wow.hiddenValue()))
        assert.equal(12.5, ns.readStat("dodge", wow.hiddenValue()))
    end)

    it("goes back to the real number when it can", function()
        ns.readStat("dodge", 12.5)
        ns.readStat("dodge", wow.hiddenValue())

        assert.equal(14, ns.readStat("dodge", 14))
    end)

    it("keeps the stats apart", function()
        ns.readStat("dodge", 12.5)
        ns.readStat("parry", 9)

        assert.equal(12.5, ns.readStat("dodge", wow.hiddenValue()))
        assert.equal(9, ns.readStat("parry", wow.hiddenValue()))
    end)

    it("returns nil when it has never seen the number", function()
        assert.is_nil(ns.readStat("dodge", wow.hiddenValue()))
    end)

    it("keeps the last number when the game has no answer", function()
        ns.readStat("dodge", 12.5)

        assert.equal(12.5, ns.readStat("dodge", nil))
        assert.equal(12.5, ns.readStat("dodge", nil))
    end)

    it("remembers a zero", function()
        ns.readStat("block", 0)
        assert.equal(0, ns.readStat("block", wow.hiddenValue()))
    end)
end)

describe("knowing what's hidden", function()
    local ns

    before_each(function()
        ns = wow.loadAddon("PALADIN")
    end)

    it("is frozen while the game hides one of the stats", function()
        ns.readStat("armor", 5000)
        ns.readStat("health", 4000)
        assert.is_false(ns.isFrozen({ "armor", "health" }))

        ns.readStat("armor", wow.hiddenValue())
        assert.is_true(ns.isFrozen({ "armor", "health" }))
        assert.is_false(ns.isFrozen({ "health" }))

        ns.readStat("armor", 5000)
        assert.is_false(ns.isFrozen({ "armor", "health" }))
    end)

    it("knows when your whole defense skill is hidden", function()
        wow.setDefense(wow.hiddenValue(), 40)
        ns.readDefense()
        assert.is_true(ns.isFrozen({ "defense" }))
    end)
end)

describe("reading defense", function()
    local ns

    before_each(function()
        ns = wow.loadAddon("PALADIN")
    end)

    it("returns the skill, and the bonus on top", function()
        wow.setDefense({ rank = 300 }, 40)
        assert.same({ 300, 40 }, { ns.readDefense() })
    end)

    it("follows a change of gear", function()
        wow.setDefense({ rank = 300 }, 40)
        ns.readDefense()

        wow.setDefense({ rank = 300 }, 52)
        assert.same({ 300, 52 }, { ns.readDefense() })
    end)

    it("keeps the last numbers while the game hides them", function()
        wow.setDefense({ rank = 300 }, 40)
        ns.readDefense()

        wow.setDefense({ rank = wow.hiddenValue() }, wow.hiddenValue())
        assert.same({ 300, 40 }, { ns.readDefense() })
    end)

    it("keeps them when the whole entry is hidden or missing", function()
        wow.setDefense({ rank = 300 }, 40)
        ns.readDefense()

        wow.setDefense(wow.hiddenValue(), 40)
        assert.same({ 300, 40 }, { ns.readDefense() })

        wow.setDefense(nil, 40)
        assert.same({ 300, 40 }, { ns.readDefense() })
    end)
end)

describe("reading the character sheet", function()
    local ns

    before_each(function()
        ns = wow.loadAddon("PALADIN")
        wow.setLevel(60)
        wow.setDefense({ rank = 300 }, 40)
        wow.setChances({ dodge = 10, parry = 12, block = 20 })
        wow.setShield(true)
        wow.setArmor(5000)
        wow.setBlockValue(90)
        wow.setHealth(4000)
        wow.setBuffs({})
    end)

    it("collects the numbers, with defense added up", function()
        assert.same({
            level = 60,
            defense = 340,
            dodge = 10,
            parry = 12,
            block = 20,
            usualBlock = 20,
            blockValue = 90,
            armor = 5000,
            health = 4000,
        }, ns.readSheet())
    end)

    it("has no block without a shield", function()
        wow.setShield(false)
        assert.equal(0, ns.readSheet().block)
        assert.equal(0, ns.readSheet().blockValue)
    end)

    it("isn't hiding your block if you have no shield", function()
        wow.setChances({ dodge = 10, parry = 12, block = wow.hiddenValue() })
        wow.setBlockValue(wow.hiddenValue())
        ns.readSheet()
        assert.is_true(ns.isFrozen({ "block" }))
        assert.is_true(ns.isFrozen({ "blockValue" }))

        wow.setShield(false)
        ns.readSheet()
        assert.is_false(ns.isFrozen({ "block", "blockValue" }))
    end)

    it("remembers your block when you swap the shield back in during a fight", function()
        ns.readSheet()
        wow.setShield(false)
        wow.setChances({ dodge = 10, parry = 12, block = 0 })
        wow.setBlockValue(0)
        ns.readSheet()

        wow.setShield(true)
        wow.setChances({ dodge = 10, parry = 12, block = wow.hiddenValue() })
        wow.setBlockValue(wow.hiddenValue())
        assert.equal(20, ns.readSheet().block)
        assert.equal(90, ns.readSheet().blockValue)
    end)

    it("counts a Holy Shield you cast in a fight", function()
        ns.followHolyShield(function() end)
        ns.readSheet()
        wow.setBuffs({}, { hidden = true })
        wow.setChances({ dodge = 10, parry = 12, block = wow.hiddenValue() })
        wow.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "the cast's own number", 20928)
        assert.equal(50, ns.readSheet().block)
    end)

    it("leaves out what the game has always hidden", function()
        local hidden = wow.hiddenValue()
        wow.setDefense({ rank = 300 }, hidden)
        wow.setChances({ dodge = hidden, parry = hidden, block = hidden })
        wow.setArmor(hidden)
        wow.setBlockValue(hidden)
        wow.setHealth(hidden)

        assert.same({ level = 60 }, ns.readSheet())
    end)
end)

describe("reading your resistances", function()
    it("puts all five in one text", function()
        local ns = wow.loadAddon("PALADIN")
        wow.setResistances({ [2] = 20, [4] = 115, [6] = 5 })
        wow.setIcons()
        -- Leave out everything about the icons but the school
        local text = ns.readResistances():gsub("<(%a+).->", "%1")
        assert.equal("Fire 20   Nature 0   Frost 115   Shadow 0   Arcane 5", text)
        assert.is_false(ns.isFrozen({ "resistances" }))
    end)

    it("cuts the frame off the icons", function()
        local ns = wow.loadAddon("PALADIN")
        wow.setResistances({})
        wow.setIcons()
        -- The icon is 512 wide and 1024 high, and a bit over a fifth goes on each side
        assert.truthy(ns.readResistances():find("<Fire 1131-1428 215-808>", 1, true))
    end)

    it("uses words if the game doesn't have the icons", function()
        local ns = wow.loadAddon("PALADIN")
        wow.setResistances({})
        wow.setIcons()
        _G.C_Texture.GetAtlasInfo = function() end
        assert.equal("Fire 0   Nature 0   Frost 0   Shadow 0   Arcane 0", ns.readResistances())
    end)
end)
