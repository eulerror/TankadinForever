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

    it("can still crit you at 439 defense against a boss, but not at 440", function()
        sheet.defense = 439
        assertChances({ crit = 0.04, neededDefense = 440 }, 63)

        sheet.defense = 440
        assert.equal(0, ns.attackTable(sheet, 63).crit)
    end)

    it("crits more the higher the mob is", function()
        assertChances({ crit = 5, neededDefense = 425 }, 60)
        assertChances({ crit = 5.6, neededDefense = 440 }, 63)
    end)

    it("doesn't go below zero with defense to spare", function()
        assertChances({ crit = 0, neededDefense = 225 }, 20)
    end)

    it("needs 102.4% on the character sheet to stop a boss from crushing", function()
        -- With 300 defense, the sheet's miss is 5%
        sheet.dodge, sheet.parry, sheet.block = 20, 20, 57
        assertChances({ crushGap = 0.4 }, 63)

        sheet.block = 58
        assert.equal(0, ns.attackTable(sheet, 63).crushGap)
    end)

    it("only worries about crushes from mobs 3 levels above you", function()
        assert.equal(0, ns.attackTable(sheet, 62).crushGap)
        assertChances({ crushGap = 100 - 4.4 - 9.4 - 11.4 - 19.4 }, 63)
        assertChances({ crushGap = 100 - 4.2 - 9.2 - 11.2 - 19.2 }, 64)
    end)

    it("doesn't worry about crushes from players", function()
        assert.equal(0, ns.attackTable(sheet, 63, true).crushGap)
        assert.equal(0, ns.crushGapWithHolyShield(sheet, 63, true))
    end)

    it("doesn't guess the crush cap with a number missing", function()
        sheet.parry = nil
        assert.is_nil(ns.attackTable(sheet, 63).crushGap)
        assert.equal(0, ns.attackTable(sheet, 60).crushGap)
    end)

    it("adds up what you avoid, without block", function()
        assertChances({ avoidance = 4.4 + 9.4 + 11.4 }, 63)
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
        assert.is_nil(chances.crit)
        assert.is_nil(chances.avoidance)
        assert.equal(12, chances.parry)
    end)

    it("is empty when a level is unknown", function()
        assert.same({}, ns.attackTable(sheet, nil))

        sheet.level = nil
        assert.same({}, ns.attackTable(sheet, 60))
    end)
end)

describe("the plan for the crush cap", function()
    local ns, sheet

    before_each(function()
        ns = wow.loadAddon("PALADIN")
        -- 300 defense misses 4.4% against a boss, so this adds up to 42.6%
        sheet = { level = 60, defense = 300, dodge = 10, parry = 12, block = 48, usualBlock = 18 }
        wow.setKnownSpells({ 20925 })
        wow.setTalents({ protection = { [20127] = 5 } })
    end)

    local function assertPlan(expected)
        local plan = ns.crushPlan(sheet)
        assert.equal(#expected, #plan)
        for i, step in ipairs(expected) do
            assert.equal(step[1], plan[i].label)
            assert.near(step[2], plan[i].gap, 0.0001)
        end
    end

    it("adds Holy Shield to your gear, and then Redoubt", function()
        assertPlan({
            { "Your gear", 57.4 },
            { "With Holy Shield", 27.4 },
            { "If Redoubt procs too", 0 },
        })
    end)

    it("goes by your points in Redoubt", function()
        wow.setTalents({ protection = { [20127] = 2 } })
        assertPlan({
            { "Your gear", 57.4 },
            { "With Holy Shield", 27.4 },
            { "If Redoubt procs too", 15.4 },
        })
    end)

    it("leaves out what you haven't learned", function()
        wow.setKnownSpells({})
        assertPlan({ { "Your gear", 57.4 }, { "If Redoubt procs", 27.4 } })

        wow.setTalents(nil)
        assertPlan({ { "Your gear", 57.4 } })
    end)

    it("only has your gear without a shield", function()
        sheet.block, sheet.usualBlock = 0, 0
        assertPlan({ { "Your gear", 74.8 } })
    end)

    it("knows the gap with Holy Shield against any mob, whether it's up or not", function()
        assert.near(27.4, ns.crushGapWithHolyShield(sheet, 63), 0.0001)
        assert.equal(0, ns.crushGapWithHolyShield(sheet, 62))

        sheet.usualBlock = 60
        assert.equal(0, ns.crushGapWithHolyShield(sheet, 63))
        sheet.usualBlock = nil
        assert.is_nil(ns.crushGapWithHolyShield(sheet, 63))
    end)

    it("doesn't count on Holy Shield without a shield", function()
        sheet.block, sheet.usualBlock = 0, 0
        assert.near(74.8, ns.crushGapWithHolyShield(sheet, 63), 0.0001)
    end)

    it("doesn't guess if your usual block is unknown", function()
        sheet.usualBlock = nil
        local plan = ns.crushPlan(sheet)
        assert.equal(3, #plan)
        for _, step in ipairs(plan) do
            assert.is_nil(step.gap)
        end
    end)
end)
