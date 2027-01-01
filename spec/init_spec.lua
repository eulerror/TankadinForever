local wow = require("spec.support.wow")

describe("loading the addon", function()
    it("starts for a paladin", function()
        local ns = wow.loadAddon("PALADIN")

        assert.is_nil(ns.dormant)
        assert.equal(ns, Tankadin)
        assert.equal("1.2.3", ns.version)
    end)

    it("stays asleep for any other class", function()
        local ns = wow.loadAddon("WARRIOR")

        assert.is_true(ns.dormant)
        assert.is_nil(Tankadin)
        assert.equal(0, wow.frameCount())
        assert.is_nil(SlashCmdList.TANKADIN)
    end)
end)
