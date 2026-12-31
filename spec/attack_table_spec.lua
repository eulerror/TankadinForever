local wow = require("spec.support.wow")

describe("the attack table", function()
    local ns, sheet

    before_each(function()
        ns = wow.loadAddon("PALADIN")
        sheet = { level = 60, defense = 300, dodge = 10, parry = 12, block = 20 }
    end)

    local function assertChances(expected, opponentLevel)
        local chances = ns.attackTable(sheet, opponentLevel)
        for name, chance in pairs(expected) do
            assert.near(chance, chances[name], 0.0001, name)
        end
    end

    it("matches the character sheet against a mob of your level", function()
        assertChances({ miss = 5, dodge = 10, parry = 12, block = 20 }, 60)
    end)

    it("takes 0.6% off each against a boss", function()
        assertChances({ miss = 4.4, dodge = 9.4, parry = 11.4, block = 19.4 }, 63)
    end)

    it("adds a bit against a mob below you", function()
        assertChances({ miss = 5.4, dodge = 10.4, parry = 12.4, block = 20.4 }, 58)
    end)

    it("only counts your defense for miss, since the sheet has the rest", function()
        sheet.defense = 440
        assertChances({ miss = 10, dodge = 9.4, parry = 11.4, block = 19.4 }, 63)
    end)

    it("never goes below zero", function()
        sheet.dodge = 0.3
        assertChances({ dodge = 0 }, 63)
    end)

    it("keeps a zero at zero, whatever you're fighting", function()
        sheet.parry, sheet.block = 0, 0
        assertChances({ parry = 0, block = 0 }, 50)
    end)

    it("leaves out only what the game never showed", function()
        sheet.defense, sheet.dodge = nil, nil

        local chances = ns.attackTable(sheet, 60)
        assert.is_nil(chances.miss)
        assert.is_nil(chances.dodge)
        assert.equal(12, chances.parry)
    end)

    it("is empty when a level is unknown", function()
        assert.same({}, ns.attackTable(sheet, nil))

        sheet.level = nil
        assert.same({}, ns.attackTable(sheet, 60))
    end)
end)
