local wow = require("spec.support.wow")

describe("saving your stats at the pull", function()
    local ns

    before_each(function()
        ns = wow.loadAddon("PALADIN")
        wow.finishLoading()
        wow.setLevel(60)
        wow.setDefense({ rank = 300 }, 40)
        wow.setChances({ dodge = 12.5, parry = 10, block = 15 })
        wow.setShield(true)
        wow.setBlockValue(120)
        wow.setArmor(6000)
        wow.setHealth(5200)
        wow.setBuffs({})
        wow.setTalents({ protection = { [20127] = 5, [20468] = 3 } })
    end)

    it("saves what your character sheet says, and when", function()
        wow.wait(100)
        ns.savePull()
        assert.same({
            {
                time = wow.CLOCK_START + 100,
                player = "Player-1-00000001",
                level = 60,
                defense = 340,
                dodge = 12.5,
                parry = 10,
                block = 15,
                redoubt = 30,
                blockValue = 120,
                armor = 6000,
                health = 5200,
                fury = 0,
            },
        }, TankadinDB.pulls)
    end)

    it("leaves Holy Shield out of your block", function()
        ns.savePull()
        wow.setBuffs({ [20925] = {} })
        wow.setChances({ dodge = 12.5, parry = 10, block = 45 })
        wow.wait(5)
        ns.savePull()
        assert.equal(1, #ns.db.pulls)
        assert.equal(15, ns.db.pulls[1].block)
    end)

    it("saves another one only if something has changed", function()
        ns.savePull()
        wow.wait(60)
        ns.savePull()
        assert.equal(1, #ns.db.pulls)

        wow.setArmor(6500)
        ns.savePull()
        assert.equal(2, #ns.db.pulls)
        assert.equal(6000, ns.db.pulls[1].armor)
        assert.equal(6500, ns.db.pulls[2].armor)
    end)

    it("saves the last stats it saw if the game already hides them", function()
        ns.readSheet()
        wow.setArmor(wow.hiddenValue())
        ns.savePull()
        assert.equal(6000, ns.db.pulls[1].armor)
    end)

    it("doesn't save anything if they've been hidden all along", function()
        local secret = wow.hiddenValue()
        wow.setChances({ dodge = secret, parry = secret, block = secret })
        ns.savePull()
        assert.is_nil(ns.db.pulls)
    end)

    it("adds to the ones from before, and forgets the oldest", function()
        local old = {}
        for i = 1, 200 do
            old[i] = { time = i }
        end
        ns.db.pulls = old
        ns.savePull()
        assert.equal(200, #ns.db.pulls)
        assert.equal(2, ns.db.pulls[1].time)
        assert.equal(6000, ns.db.pulls[200].armor)
    end)
end)
