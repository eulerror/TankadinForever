local wow = require("spec.support.wow")

describe("damage reduction from armor", function()
    local ns

    before_each(function()
        ns = wow.loadAddon("PALADIN")
    end)

    it("is half at the armor the formula says", function()
        assert.near(50, ns.damageReduction(1250, 10), 0.0001)
        assert.near(50, ns.damageReduction(5500, 60), 0.0001)
        assert.near(50, ns.damageReduction(5755, 63), 0.0001)
    end)

    it("matches what the game itself says", function()
        assert.near(50.479555, ns.damageReduction(5000, 53), 0.0001)
        assert.near(46.490005, ns.damageReduction(5000, 63), 0.0001)
    end)

    it("needs more and more armor for each percent", function()
        assert.near(100 / 3, ns.damageReduction(5755 / 2, 63), 0.0001)
        assert.near(200 / 3, ns.damageReduction(5755 * 2, 63), 0.0001)
    end)

    it("stops at 75%", function()
        assert.near(74.99, ns.damageReduction(5755 * 2.9988, 63), 0.01)
        assert.equal(75, ns.damageReduction(5755 * 4, 63))
    end)

    it("is zero without armor", function()
        assert.equal(0, ns.damageReduction(0, 63))
    end)

    it("is unknown if the armor or the level is", function()
        assert.is_nil(ns.damageReduction(nil, 63))
        assert.is_nil(ns.damageReduction(5000, nil))
    end)
end)

describe("effective health", function()
    local ns

    before_each(function()
        ns = wow.loadAddon("PALADIN")
    end)

    it("is your own health without armor", function()
        assert.equal(4000, ns.effectiveHealth(4000, 0, 0))
    end)

    it("doubles when half the damage gets through", function()
        assert.equal(8000, ns.effectiveHealth(4000, 50, 0))
        assert.equal(16000, ns.effectiveHealth(4000, 75, 0))
    end)

    it("counts Righteous Fury after your armor", function()
        -- Half gets through your armor, and 88% of that gets through Fury
        assert.near(4000 / 0.44, ns.effectiveHealth(4000, 50, 12), 0.0001)
    end)

    it("is unknown if your health or the damage reduction is", function()
        assert.is_nil(ns.effectiveHealth(nil, 50, 0))
        assert.is_nil(ns.effectiveHealth(4000, nil, 0))
    end)
end)

describe("Improved Righteous Fury", function()
    local ns
    local FURY = { [25780] = { spellId = 25780 } }

    before_each(function()
        ns = wow.loadAddon("PALADIN")
        wow.setTalents({ protection = { [20468] = 3 } })
        wow.setBuffs(FURY)
    end)

    it("stops 4% for each point", function()
        assert.equal(12, ns.furyReduction())

        wow.setTalents({ protection = { [20468] = 1 } })
        assert.equal(4, ns.furyReduction())
    end)

    it("stops nothing without the talent, or any talents", function()
        wow.setTalents({ protection = { [20127] = 5 } })
        assert.equal(0, ns.furyReduction())

        wow.setTalents(nil)
        assert.equal(0, ns.furyReduction())
    end)

    it("stops nothing while Righteous Fury is down", function()
        ns.furyReduction()
        wow.setBuffs({})
        assert.equal(0, ns.furyReduction())
    end)

    it("stays with what it saw before the pull", function()
        ns.furyReduction()
        wow.setBuffs(FURY, { hidden = true })
        assert.equal(12, ns.furyReduction())

        wow.setBuffs({})
        ns.furyReduction()
        wow.setBuffs({}, { hidden = true })
        assert.equal(0, ns.furyReduction())
    end)
end)

describe("Iron Creed", function()
    local ns
    local FURY = { [25780] = { spellId = 25780 } }

    before_each(function()
        ns = wow.loadAddon("PALADIN")
        wow.setBuffs(FURY)
    end)

    it("stops 2% for each point", function()
        wow.setTalents({ protection = { [1311034] = 3 } })
        assert.equal(6, ns.creedReduction())
        assert.equal(0, ns.furyReduction())

        wow.setTalents({ protection = { [1311034] = 1 } })
        assert.equal(2, ns.creedReduction())
    end)

    it("stops nothing without the talent, or without Righteous Fury", function()
        wow.setTalents({ protection = { [20468] = 3 } })
        assert.equal(0, ns.creedReduction())

        wow.setTalents({ protection = { [1311034] = 3 } })
        wow.setBuffs({})
        assert.equal(0, ns.creedReduction())
    end)
end)
