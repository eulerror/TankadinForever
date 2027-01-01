local wow = require("spec.support.wow")

describe("your block with Holy Shield", function()
    local ns, redraws
    local up, down = { [20928] = {} }, {}

    -- Out of a fight, the game shows your block and your buffs
    local function show(buffs, block)
        wow.setBuffs(buffs)
        wow.setChances({ block = block })
        return ns.readBlock()
    end

    -- In a fight, it hides both
    local function hide()
        wow.setBuffs(down, { hidden = true })
        wow.setChances({ block = wow.hiddenValue() })
        return ns.readBlock()
    end

    local function cast(spell)
        wow.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "the cast's own number", spell)
    end

    before_each(function()
        ns = wow.loadAddon("PALADIN")
        redraws = 0
        ns.followHolyShield(function()
            redraws = redraws + 1
        end)
    end)

    it("is what the game says while it shows it", function()
        assert.equal(20, show(down, 20))
        assert.equal(22, show(down, 22))
        show(up, 52)
        wow.wait(1)
        assert.equal(53, show(up, 53))
    end)

    it("is right even though the game changes your block a moment after the buff", function()
        show(down, 20)
        assert.equal(50, show(up, 20))
        wow.wait(0.1)
        assert.equal(50, show(up, 50))
        wow.wait(10)
        assert.equal(20, show(down, 50))
        wow.wait(0.2)
        assert.equal(20, show(down, 20))
    end)

    it("is right if the game changes your block before the buff", function()
        show(down, 20)
        cast(20928)
        show(down, 50)
        show(up, 50)
        assert.equal(50, hide())
        wow.wait(10)
        assert.equal(20, ns.readBlock())
    end)

    it("is right when Holy Shield runs out just as the fight ends", function()
        show(down, 20)
        hide()
        cast(20928)
        wow.wait(9)
        ns.readBlock()
        assert.equal(20, show(down, 50))
    end)

    it("doesn't save a block that's still changing, even if it's the first one", function()
        cast(20928)
        assert.equal(50, show(down, 50))
        assert.is_nil(hide())
    end)

    it("looks again once your block has caught up", function()
        show(down, 20)
        show(up, 50)
        show(up, 50)
        assert.equal(0, redraws)
        wow.wait(1)
        assert.equal(1, redraws)
    end)

    it("goes up for ten seconds when you cast it in a fight", function()
        show(down, 20)
        assert.equal(20, hide())

        cast(20928)
        assert.equal(50, ns.readBlock())
        wow.wait(9)
        assert.equal(50, ns.readBlock())
        wow.wait(1)
        assert.equal(20, ns.readBlock())
    end)

    it("starts over when you cast it again", function()
        show(down, 20)
        hide()
        cast(20928)
        wow.wait(8)
        cast(20928)
        wow.wait(8)
        assert.equal(50, ns.readBlock())
    end)

    it("doesn't count twice if you cast it just before the pull", function()
        show(down, 20)
        cast(20928)
        show(up, 50)
        wow.wait(5)
        assert.equal(50, hide())
        wow.wait(5)
        assert.equal(20, ns.readBlock())
    end)

    it("knows your usual block even if you logged in with it up", function()
        show(up, 50)
        assert.equal(20, hide())
    end)

    it("ignores your other spells", function()
        show(down, 20)
        hide()
        cast(25780)
        cast(wow.hiddenValue())
        assert.equal(20, ns.readBlock())
        assert.equal(0, redraws)
    end)

    it("stays unknown if the game never showed your block", function()
        assert.is_nil(hide())
        cast(20928)
        assert.is_nil(ns.readBlock())
    end)

    it("redraws the panel when it goes up, and when it's over", function()
        cast(20928)
        assert.equal(1, redraws)
        wow.wait(10)
        assert.equal(2, redraws)
    end)
end)
