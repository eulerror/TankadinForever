local wow = require("spec.support.wow")

describe("deciding if the panel shows", function()
    local ns

    before_each(function()
        ns = wow.loadAddon("PALADIN")
        wow.finishLoading()
    end)

    local function assertWants(atRest, inFight)
        assert.equal(atRest, ns.wantsPanel(false))
        assert.equal(inFight, ns.wantsPanel(true))
    end

    it("always does at first", function()
        assertWants(true, true)
        ns.db.locked = true
        assertWants(true, true)
    end)

    it("waits for a fight if you asked for that", function()
        ns.db.combatOnly, ns.db.locked = true, true
        assertWants(false, true)
    end)

    it("stays while it's unlocked, so you can move it", function()
        ns.db.combatOnly = true
        assertWants(true, true)
    end)

    it("never does after /tkd hide", function()
        ns.db.hidden = true
        assertWants(false, false)
        ns.db.combatOnly, ns.db.locked = true, true
        assertWants(false, false)
    end)
end)
