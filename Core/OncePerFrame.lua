-- Saves work when the game sends a lot of events at once.
local _, ns = ...
if ns.dormant then return end

-- Returns a function you can call as often as you like. However many calls come in,
-- yours runs once, on the next frame: local redraw = ns.oncePerFrame(draw)
function ns.oncePerFrame(run)
    local waiting = false
    local function runNow()
        waiting = false -- first, so that an error in run can't block the next one
        run()
    end

    return function()
        if waiting then return end
        waiting = true
        C_Timer.After(0, runNow)
    end
end
