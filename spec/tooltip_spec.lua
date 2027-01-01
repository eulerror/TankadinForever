local wow = require("spec.support.wow")

describe("explaining the character sheet", function()
    local ns

    before_each(function()
        ns = wow.loadAddon("PALADIN")
    end)

    it("says what a higher mob takes off", function()
        assert.equal(
            "That's against a mob of your own level. The panel is against level 63, "
                .. "so your dodge, parry and block are 0.6% lower, and your armor stops less.",
            ns.explainDifference(60, 63)
        )
    end)

    it("says what a lower mob adds", function()
        assert.equal(
            "That's against a mob of your own level. The panel is against level 50, "
                .. "so your dodge, parry and block are 2.0% higher, and your armor stops more.",
            ns.explainDifference(60, 50)
        )
    end)

    it("says they match against a mob of your level", function()
        assert.equal(
            "That's against a mob of your own level. So is the panel, so they match.",
            ns.explainDifference(60, 60)
        )
    end)

    it("takes off the same as the attack table", function()
        local sheet = { level = 60, dodge = 10 }
        assert.near(10 - 3 * ns.PER_LEVEL, ns.attackTable(sheet, 63).dodge, 0.0001)
    end)
end)
