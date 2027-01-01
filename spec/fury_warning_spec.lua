local wow = require("spec.support.wow")

describe("the Righteous Fury warning", function()
    local ns
    local up, down = { [25780] = {} }, {}
    local hidden = { hidden = true }

    -- Changes your buffs, and lets the addon look at them like it does in the game
    local function setFury(buffs, options)
        wow.setBuffs(buffs, options)
        ns.checkFury()
    end

    local function assertWarned()
        assert.same({ "Righteous Fury is down!" }, wow.textsOnScreen())
    end

    local function assertQuiet()
        assert.same({}, wow.textsOnScreen())
    end

    before_each(function()
        ns = wow.loadAddon("PALADIN")
        wow.finishLoading()
        wow.setKnownSpells({ 20925 })
    end)

    it("shows a text when it drops", function()
        setFury(up)
        assertQuiet()
        setFury(down)
        assertWarned()
    end)

    it("takes the text away when you cast it again", function()
        setFury(up)
        setFury(down)
        setFury(up)
        assertQuiet()
        setFury(down)
        assertWarned()
    end)

    it("takes the text away after a while, and doesn't bring it back", function()
        setFury(up)
        setFury(down)
        wow.wait(10)
        assertQuiet()
        ns.checkFury()
        assertQuiet()
    end)

    it("gives a second drop its full time", function()
        setFury(up)
        setFury(down)
        wow.wait(8)
        setFury(up)
        setFury(down)
        wow.wait(8)
        assertWarned()
    end)

    it("is quiet when you log in without it", function()
        setFury(down)
        assertQuiet()
    end)

    it("is quiet when the game starts hiding it", function()
        setFury(up)
        setFury(up, hidden)
        setFury(up)
        assertQuiet()
    end)

    it("shows the text after the fight if it dropped during one", function()
        setFury(up)
        setFury(down, hidden)
        assertQuiet()
        setFury(down)
        assertWarned()
    end)

    it("is quiet after a fight you started without it", function()
        setFury(down)
        setFury(down, hidden)
        setFury(down)
        assertQuiet()
    end)

    it("asks the game for the sound only once", function()
        setFury(up)
        ns.checkFury()
        assert.same({ 25780 }, wow.auraSounds())
    end)

    it("leaves you alone without Holy Shield", function()
        wow.setKnownSpells({})
        setFury(up)
        setFury(down)
        assertQuiet()
        assert.same({}, wow.auraSounds())
    end)

    it("still shows the text when you turn the sound off", function()
        setFury(up)
        ns.db.furySound = false
        setFury(down)
        assert.same({}, wow.auraSounds())
        assertWarned()
    end)
end)
