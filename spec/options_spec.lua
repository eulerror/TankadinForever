local wow = require("spec.support.wow")

describe("the options page", function()
    local ns, controls, category, applied

    before_each(function()
        ns = wow.loadAddon("PALADIN")
        wow.finishLoading()
        controls, category = wow.openOptionsPage()
        applied = 0
        ns.applySettings = function()
            applied = applied + 1
        end
    end)

    it("starts with the default settings", function()
        local count = 0
        for label, control in pairs(controls) do
            if control.read then
                assert.equal(control.default, control.read(), label)
                count = count + 1
            end
        end
        assert.equal(13, count)
    end)

    it("doesn't have the button that resets the whole game", function()
        assert.is_false(category.page.Header.DefaultsButton.shown)
    end)

    it("saves each checkbox, and shows the change right away", function()
        local checkboxes = {
            ["Righteous Fury icon"] = "showIcons",
            ["Holy Shield icon"] = "showShieldIcon",
            ["Holy damage and hit"] = "showThreat",
            ["Resistances"] = "showResist",
            ["Play a sound when it drops"] = "furySound",
            ["Show a big text when it drops"] = "furyText",
            ["Show it in every spec"] = "anySpec",
            ["Lock its position"] = "locked",
            ["Only in combat, if it's locked"] = "combatOnly",
        }
        for label, key in pairs(checkboxes) do
            local before, count = ns.db[key], applied
            controls[label].write(not before)
            assert.equal(not before, ns.db[key], label)
            assert.equal(not before, controls[label].read(), label)
            assert.equal(count + 1, applied, label)
        end
    end)

    it("turns two settings into one list", function()
        local list = controls["Compare your numbers with"]
        list.write("level")
        assert.same({ false, false }, { ns.db.alwaysBoss, ns.db.useTarget })
        assert.equal("level", list.read())

        list.write("target")
        assert.same({ false, true }, { ns.db.alwaysBoss, ns.db.useTarget })
        assert.equal("target", list.read())
    end)

    it("remembers what you had before you picked a boss", function()
        local list = controls["Compare your numbers with"]
        for _, before in ipairs({ "target", "level" }) do
            list.write(before)
            list.write("boss")
            assert.equal("boss", list.read())
            ns.db.alwaysBoss = false
            assert.equal(before, list.read())
        end
    end)

    it("shows the size in percent, and saves it like before", function()
        local size = controls["Size"]
        ns.db.scale = 1.15 -- 1.15 * 100 is a tiny bit less than 115
        assert.equal(115, size.read())
        assert.equal("115%", size.format(size.read()))

        size.write(85)
        assert.equal(0.85, ns.db.scale)
        controls["Background"].write(0)
        assert.equal(0, ns.db.bgAlpha)
    end)

    it("says how many levels above you", function()
        local levels = controls["Without a target: levels above you"]
        assert.equal("+3", levels.format(3))
        levels.write(1)
        assert.equal(1, ns.db.offset)
    end)

    it("puts the panel back, without touching the default", function()
        ns.db.point = { "TOPLEFT", "TOPLEFT", 1, 2 }
        controls["Position"].click()
        assert.same(ns.defaults.point, ns.db.point)
        assert.is_false(rawequal(ns.defaults.point, ns.db.point))
        assert.equal(1, applied)
    end)

    it("opens, but not in a fight", function()
        ns.openOptions()
        assert.equal(1, category.opened)

        local said
        ns.say = function(text)
            said = text
        end
        wow.setFighting(true)
        ns.openOptions()
        assert.equal(1, category.opened)
        assert.truthy(said:find("in a fight", 1, true))
    end)
end)
