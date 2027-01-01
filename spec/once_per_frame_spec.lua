local wow = require("spec.support.wow")

describe("running once per frame", function()
    local ns, runs

    before_each(function()
        ns = wow.loadAddon("PALADIN")
        runs = 0
    end)

    it("runs once, on the next frame, however often you call it", function()
        local run = ns.oncePerFrame(function()
            runs = runs + 1
        end)
        run()
        run()
        run()
        assert.equal(0, runs)

        wow.wait(0)
        assert.equal(1, runs)
        wow.wait(0)
        assert.equal(1, runs)

        run()
        wow.wait(0)
        assert.equal(2, runs)
    end)

    it("still runs after an error", function()
        local run = ns.oncePerFrame(function()
            runs = runs + 1
            if runs == 1 then error("oops") end
        end)
        run()
        assert.has_error(function()
            wow.wait(0)
        end)

        run()
        wow.wait(0)
        assert.equal(2, runs)
    end)

    it("keeps two functions apart", function()
        local other = 0
        ns.oncePerFrame(function()
            runs = runs + 1
        end)()
        ns.oncePerFrame(function()
            other = other + 1
        end)()
        wow.wait(0)
        assert.same({ 1, 1 }, { runs, other })
    end)
end)
