local wow = require("spec.support.wow")

describe("filling in defaults", function()
    local ns

    before_each(function()
        ns = wow.loadAddon("PALADIN")
    end)

    it("adds a setting that's missing", function()
        local settings = {}
        ns.fillDefaults(settings, { scale = 1 })
        assert.equal(1, settings.scale)
    end)

    it("keeps what the player chose", function()
        local settings = { scale = 1.5 }
        ns.fillDefaults(settings, { scale = 1 })
        assert.equal(1.5, settings.scale)
    end)

    it("keeps a box the player unticked", function()
        local settings = { furySound = false }
        ns.fillDefaults(settings, { furySound = true })
        assert.is_false(settings.furySound)
    end)

    it("copies a table, so the default can't change", function()
        local defaults = { point = { "CENTER", "CENTER", 260, -40 } }
        local settings = {}
        ns.fillDefaults(settings, defaults)
        assert.same(defaults.point, settings.point)

        settings.point[3] = 0
        assert.equal(260, defaults.point[3])
    end)
end)

describe("loading the settings", function()
    it("starts a new player on the defaults", function()
        local ns = wow.loadAddon("PALADIN")
        wow.finishLoading()

        assert.same(ns.defaults, ns.db)
        assert.equal(TankadinDB, ns.db)
    end)

    it("uses the saved table itself, so changes get saved", function()
        local ns = wow.loadAddon("PALADIN")
        local saved = { scale = 1.5 }
        wow.finishLoading(saved)

        assert.equal(saved, ns.db)
        assert.equal(1.5, ns.db.scale)
        assert.is_true(ns.db.showThreat)
    end)

    it("waits for its own turn", function()
        local ns = wow.loadAddon("PALADIN")
        wow.fire("ADDON_LOADED", "Questie")
        assert.is_nil(ns.db)
    end)
end)
