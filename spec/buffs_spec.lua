local wow = require("spec.support.wow")

describe("reading a buff", function()
    local ns

    before_each(function()
        ns = wow.loadAddon("PALADIN")
    end)

    it("returns the buff when it's up", function()
        local fury = { spellId = 25780 }
        wow.setBuffs({ [25780] = fury })
        assert.equal(fury, ns.readBuff("fury"))
    end)

    it("returns false when it's down", function()
        wow.setBuffs({})
        assert.is_false(ns.readBuff("fury"))
        assert.is_false(ns.readBuff("holyShield"))
        assert.is_false(ns.readBuff("redoubt"))
    end)

    it("returns nil when the game is hiding it, up or not", function()
        wow.setBuffs({ [25780] = { spellId = 25780 } }, { hidden = true })
        assert.is_nil(ns.readBuff("fury"))

        wow.setBuffs({}, { hidden = true })
        assert.is_nil(ns.readBuff("fury"))
    end)

    it("knows every rank of Holy Shield", function()
        for _, id in ipairs({ 20925, 20927, 20928, 1239570 }) do
            wow.setBuffs({ [id] = { spellId = id } })
            assert.equal(id, ns.readBuff("holyShield").spellId)
        end
    end)

    it("keeps the buffs apart", function()
        wow.setBuffs({ [20128] = { spellId = 20128 } })
        assert.equal(20128, ns.readBuff("redoubt").spellId)
        assert.is_false(ns.readBuff("fury"))
        assert.is_false(ns.readBuff("holyShield"))
    end)

    it("knows if you can see your buffs at all, up or not", function()
        wow.setBuffs({})
        assert.is_true(ns.canSeeBuffs())

        wow.setBuffs({ [25780] = { spellId = 25780 } }, { hidden = true })
        assert.is_false(ns.canSeeBuffs())
    end)
end)

describe("your highest Holy Shield", function()
    local ns

    before_each(function()
        ns = wow.loadAddon("PALADIN")
    end)

    it("is the last rank you learned", function()
        wow.setKnownSpells({ 20925, 20927 })
        assert.equal(20927, ns.holyShieldRank())
        wow.setKnownSpells({ 1239570 })
        assert.equal(1239570, ns.holyShieldRank())
    end)

    it("is missing until you learn it", function()
        wow.setKnownSpells({ 25780 })
        assert.is_nil(ns.holyShieldRank())
    end)
end)
