local wow = require("spec.support.wow")

describe("sleeping outside Protection", function()
    local ns, calls
    local TANK = { protection = { [20468] = 3 }, holy = { [1] = 2 } }
    local HEALER = { protection = { [20468] = 3 }, holy = { [1] = 5 } }

    before_each(function()
        ns = wow.loadAddon("PALADIN")
        wow.finishLoading()
        wow.forgetFrames() -- without the real panel
        calls = {}
        ns.watchSpec(function()
            table.insert(calls, "wake")
        end, function()
            table.insert(calls, "sleep")
        end)
    end)

    local function switchTo(talents)
        wow.setTalents(talents)
        wow.fire("PLAYER_TALENT_UPDATE")
        wow.fire("SPELLS_CHANGED")
        wow.wait(0)
    end

    it("counts you as a tank if no other tree has more points", function()
        wow.setTalents(TANK)
        assert.is_true(ns.isProtection())
        wow.setTalents({ protection = { [1] = 5 }, retribution = { [2] = 5 } })
        assert.is_true(ns.isProtection())

        wow.setTalents(HEALER)
        assert.is_false(ns.isProtection())
        wow.setTalents({ retribution = { [2] = 1 } })
        assert.is_false(ns.isProtection())
    end)

    it("counts a paladin without talents as a tank", function()
        wow.setTalents(nil)
        assert.is_true(ns.isProtection())
        wow.setTalents({})
        assert.is_true(ns.isProtection())
    end)

    it("wakes up when you log in as a tank, and only once", function()
        wow.setTalents(TANK)
        wow.fire("SPELLS_CHANGED")
        wow.wait(0)
        assert.same({}, calls)

        wow.fire("PLAYER_ENTERING_WORLD")
        wow.fire("PLAYER_ENTERING_WORLD")
        switchTo(TANK)
        assert.same({ "wake" }, calls)
    end)

    it("falls asleep and wakes up when you switch specs", function()
        wow.setTalents(TANK)
        wow.fire("PLAYER_ENTERING_WORLD")
        switchTo(HEALER)
        assert.same({ "wake", "sleep" }, calls)
        switchTo(TANK)
        assert.same({ "wake", "sleep", "wake" }, calls)
    end)

    it("never wakes up if you log in as a healer", function()
        wow.setTalents(HEALER)
        wow.fire("PLAYER_ENTERING_WORLD")
        assert.same({}, calls)
    end)

    it("stays awake in any spec if you asked for it", function()
        ns.db.anySpec = true
        wow.setTalents(HEALER)
        wow.fire("PLAYER_ENTERING_WORLD")
        assert.same({ "wake" }, calls)
    end)

    it("waits for the end of a fight", function()
        wow.setTalents(nil) -- not ready yet when you log in
        wow.setFighting(true)
        wow.fire("PLAYER_ENTERING_WORLD")
        switchTo(HEALER)
        assert.same({ "wake" }, calls)

        wow.setFighting(false)
        wow.fire("PLAYER_REGEN_ENABLED")
        wow.wait(0)
        assert.same({ "wake", "sleep" }, calls)
    end)
end)
