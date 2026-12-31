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
