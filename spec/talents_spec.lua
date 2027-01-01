local wow = require("spec.support.wow")

describe("reading your talents", function()
    local ns

    before_each(function()
        ns = wow.loadAddon("PALADIN")
        wow.setTalents({
            protection = { [20468] = 3, [20127] = 5, [20925] = 1 },
            retribution = { [20060] = 4 },
        })
    end)

    it("counts the points in each tree", function()
        assert.same({ holy = 0, protection = 9, retribution = 4 }, ns.readTreePoints())
    end)

    it("knows how many points are in one talent", function()
        assert.equal(3, ns.readTalent(ns.IMPROVED_FURY))
        assert.equal(4, ns.readTalent(20060))
    end)

    it("returns zero for a talent you didn't take", function()
        wow.setTalents({ protection = { [20468] = 0 } })
        assert.equal(0, ns.readTalent(ns.IMPROVED_FURY))
        assert.equal(0, ns.readTalent(20060))
        assert.same({ holy = 0, protection = 0, retribution = 0 }, ns.readTreePoints())
    end)

    it("returns nil if there are no talents to read yet", function()
        wow.setTalents(nil)
        assert.is_nil(ns.readTreePoints())
        assert.is_nil(ns.readTalent(ns.IMPROVED_FURY))
    end)
end)
