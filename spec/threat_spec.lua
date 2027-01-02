local wow = require("spec.support.wow")

describe("the hit caps", function()
    local ns

    before_each(function()
        ns = wow.loadAddon("PALADIN")
    end)

    it("are the ones from the game's tooltip", function()
        assert.same({ 5, 4 }, { ns.hitCaps(60, 60) })
        assert.same({ 8, 17 }, { ns.hitCaps(60, 63) })
    end)

    it("go up with the mob's level", function()
        assert.same({ 5.5, 5 }, { ns.hitCaps(53, 54) })
        assert.same({ 6, 6 }, { ns.hitCaps(53, 55) })
    end)

    it("stop at a boss, and at your own level", function()
        assert.same({ 8, 17 }, { ns.hitCaps(50, 63) })
        assert.same({ 5, 4 }, { ns.hitCaps(60, 12) })
    end)

    it("are unknown if a level is", function()
        assert.is_nil(ns.hitCaps(nil, 63))
        assert.is_nil(ns.hitCaps(60, nil))
    end)
end)

describe("reading your threat stats", function()
    local ns

    before_each(function()
        ns = wow.loadAddon("PALADIN")
        wow.setThreat({
            holyDamage = 120,
            hitRating = 2,
            hit = 3,
            spellHitRating = 1,
            spellHit = 4,
            expertise = 1.5,
        })
    end)

    it("adds the hit from your gear to the rest", function()
        assert.same({ holyDamage = 120, hit = 5, spellHit = 5, expertise = 1.5 }, ns.readThreat())
    end)

    it("stays with what it saw before the pull", function()
        ns.readThreat()
        wow.setThreat({
            holyDamage = wow.hiddenValue(),
            hitRating = wow.hiddenValue(),
            hit = wow.hiddenValue(),
            spellHitRating = wow.hiddenValue(),
            spellHit = wow.hiddenValue(),
            expertise = wow.hiddenValue(),
        })
        assert.same({ holyDamage = 120, hit = 5, spellHit = 5, expertise = 1.5 }, ns.readThreat())
        assert.is_true(ns.isFrozen({ "hit" }))
        assert.is_true(ns.isFrozen({ "spellHitRating" }))
    end)

    it("doesn't guess your hit with half of it missing", function()
        wow.setThreat({ hitRating = 2, spellHitRating = 1, spellHit = 4 })
        assert.is_nil(ns.readThreat().hit)
        assert.equal(5, ns.readThreat().spellHit)
    end)
end)
