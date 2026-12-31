local wow = require("spec.support.wow")

describe("picking a level to measure against", function()
    local ns

    before_each(function()
        ns = wow.loadAddon("PALADIN")
        wow.finishLoading()
        wow.setLevel(60)
        wow.setTarget(nil)
    end)

    it("uses your target's level", function()
        wow.setTarget({ level = 58 })
        assert.equal(58, ns.readOpponentLevel())
    end)

    it("counts a skull as three levels above you", function()
        wow.setTarget({ level = -1 })
        assert.equal(63, ns.readOpponentLevel())

        wow.setLevel(40)
        assert.equal(43, ns.readOpponentLevel())
    end)

    it("counts a world boss the same, even if it shows a level", function()
        wow.setTarget({ level = 60, kind = "worldboss" })
        assert.equal(63, ns.readOpponentLevel())
    end)

    it("uses the setting when there's nothing to fight", function()
        ns.db.offset = 2
        assert.equal(62, ns.readOpponentLevel())

        wow.setTarget({ level = 10, friendly = true })
        assert.equal(62, ns.readOpponentLevel())

        wow.setTarget({ level = 10, dead = true })
        assert.equal(62, ns.readOpponentLevel())
    end)

    it("ignores your target if you turned that off", function()
        ns.db.useTarget = false
        wow.setTarget({ level = 58 })
        assert.equal(63, ns.readOpponentLevel())
    end)

    it("always measures against a boss if you asked for it", function()
        ns.db.alwaysBoss = true
        ns.db.offset = 0
        wow.setTarget({ level = 58 })
        assert.equal(63, ns.readOpponentLevel())
    end)

    -- The game may hide any part of it
    for _, part in ipairs({ "level", "kind", "dead", "friendly" }) do
        it("stays with the last level while the target's hidden: " .. part, function()
            wow.setTarget({ level = 58 })
            ns.readOpponentLevel()

            wow.setTarget({ level = 61, [part] = wow.hiddenValue() })
            assert.equal(58, ns.readOpponentLevel())
        end)
    end

    it("uses the setting if the first target is hidden", function()
        wow.setTarget({ level = wow.hiddenValue() })
        assert.equal(63, ns.readOpponentLevel())
    end)

    it("returns nil when it has never seen your own level", function()
        wow.setLevel(wow.hiddenValue())
        assert.is_nil(ns.readOpponentLevel())
    end)
end)
