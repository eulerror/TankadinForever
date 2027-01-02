-- Keeps the addon asleep while you're Holy or Retribution.
local _, ns = ...
if ns.dormant then return end

-- Are you a tank? You are if no other tree has more points than Protection. So a new
-- paladin without any talents counts as one too.
function ns.isProtection()
    local points = ns.readTreePoints()
    if not points then return true end
    local protection = points.protection or 0
    return protection >= (points.holy or 0) and protection >= (points.retribution or 0)
end

function ns.shouldSleep()
    return not ns.db.anySpec and not ns.isProtection()
end

-- Calls wake when you're a tank and fallAsleep when you stop being one, and then again
-- each time that changes. It starts out asleep. Returns a function that looks again, for
-- when you change the setting.
function ns.watchSpec(wake, fallAsleep)
    local awake = false
    local started = false

    local function check()
        -- You can't change talents in a fight, and the game may not let us hide the panel
        if started and InCombatLockdown() then return end
        started = true

        local wanted = not ns.shouldSleep()
        if wanted == awake then return end
        awake = wanted
        if awake then
            wake()
        else
            fallAsleep()
        end
    end

    -- A new spec sends several of these, and the last ones come when it's all done
    local checkSoon = ns.oncePerFrame(check)
    local events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_ENTERING_WORLD") -- before this, nothing is ready
    events:RegisterEvent("PLAYER_TALENT_UPDATE")
    events:RegisterEvent("TRAIT_CONFIG_UPDATED")
    events:RegisterEvent("ACTIVE_COMBAT_CONFIG_CHANGED")
    events:RegisterEvent("SPELLS_CHANGED")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_ENTERING_WORLD" then
            check()
        elseif started then
            checkSoon()
        end
    end)
    return checkSoon
end
