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

    it("still plays the sound when you turn the text off", function()
        ns.db.furyText = false
        setFury(up)
        setFury(down)
        assertQuiet()
        assert.same({ 25780 }, wow.auraSounds())
    end)

    it("takes the text away when you turn it off", function()
        setFury(up)
        setFury(down)
        ns.db.furyText = false
        ns.checkFury()
        assertQuiet()

        -- Turning it on again is no reason to warn you about an old drop
        ns.db.furyText = true
        ns.checkFury()
        assertQuiet()
    end)

    it("goes quiet when you stop being a tank", function()
        setFury(up)
        setFury(down)
        assertWarned()
        ns.stopFuryWarning()
        assertQuiet()
        assert.same({}, wow.auraSounds())

        -- It drops while you're healing, and you switch back to Protection
        setFury(up)
        ns.stopFuryWarning()
        setFury(down)
        assertQuiet()
        assert.same({ 25780 }, wow.auraSounds())
    end)

    describe("when you pull", function()
        local function assertPlayed(sounds)
            assert.same(sounds, wow.playedSounds())
        end

        -- The game tells us just before it hides your buffs
        local function pull(buffs)
            setFury(buffs)
            ns.checkFuryAtPull()
            setFury(buffs, hidden)
        end

        it("warns you once if it's down", function()
            pull(down)
            assertWarned()
            assertPlayed({ "raid warning" })

            wow.wait(10)
            assertQuiet()
            setFury(down) -- the fight is over
            assertQuiet()
            assertPlayed({ "raid warning" })
        end)

        it("warns you again at the next pull", function()
            pull(down)
            pull(down)
            assertPlayed({ "raid warning", "raid warning" })
        end)

        it("is quiet if it's up", function()
            pull(up)
            assertQuiet()
            assertPlayed({})
        end)

        it("is quiet if the game is already hiding it", function()
            setFury(down, hidden)
            ns.checkFuryAtPull()
            assertQuiet()
            assertPlayed({})
        end)

        it("leaves you alone without Holy Shield", function()
            wow.setKnownSpells({})
            pull(down)
            assertQuiet()
            assertPlayed({})
        end)

        it("only plays the sound if that's all you want", function()
            ns.db.furyText = false
            pull(down)
            assertQuiet()
            assertPlayed({ "raid warning" })
        end)

        it("only shows the text if that's all you want", function()
            ns.db.furySound = false
            pull(down)
            assertWarned()
            assertPlayed({})
        end)

        it("takes the text away when you cast it, even though the buff is hidden", function()
            ns.startFuryWarning()
            pull(down)
            wow.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "the cast's own number", 635)
            assertWarned()
            wow.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "the cast's own number", 25780)
            assertQuiet()
        end)
    end)

    describe("when you switch specs", function()
        local function cast(event, spell)
            wow.fire(event, "player", "the cast's own number", spell or 63644)
        end

        before_each(function()
            ns.startFuryWarning()
            setFury(up)
            assert.same({ 25780 }, wow.auraSounds())
        end)

        it("stays quiet until you're a healer", function()
            cast("UNIT_SPELLCAST_START")
            assert.same({}, wow.auraSounds())
            wow.wait(5)
            cast("UNIT_SPELLCAST_STOP")
            setFury(down)
            assertQuiet()

            wow.wait(0.3)
            ns.stopFuryWarning()
            wow.wait(5)
            assertQuiet()
            assert.same({}, wow.auraSounds())
        end)

        it("goes on if you cancel it", function()
            cast("UNIT_SPELLCAST_START")
            cast("UNIT_SPELLCAST_STOP")
            wow.wait(1)
            assertQuiet()
            assert.same({ 25780 }, wow.auraSounds())
            setFury(down)
            assertWarned()
        end)

        it("isn't confused if you cancel it and try again right away", function()
            cast("UNIT_SPELLCAST_START")
            cast("UNIT_SPELLCAST_STOP")
            cast("UNIT_SPELLCAST_START")
            wow.wait(5)
            assert.same({}, wow.auraSounds())
        end)

        it("tells you to cast it again if you're still a tank", function()
            cast("UNIT_SPELLCAST_START")
            cast("UNIT_SPELLCAST_STOP")
            setFury(down)
            assertQuiet()
            wow.wait(1)
            assertWarned()
        end)

        it("doesn't mind your other spells", function()
            cast("UNIT_SPELLCAST_START", 635)
            assert.same({ 25780 }, wow.auraSounds())
            setFury(down)
            assertWarned()
        end)
    end)
end)
