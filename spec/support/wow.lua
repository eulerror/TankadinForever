-- Stands in for WoW, so the addon can run without the game. It only knows
-- the functions the addon calls: add to it when the addon needs another one.
local wow = {}

local frames

local function createFrame()
    local frame = { events = {} }
    function frame:RegisterEvent(event)
        self.events[event] = true
    end
    function frame:UnregisterEvent(event)
        self.events[event] = nil
    end
    function frame:SetScript(_, handler)
        self.onEvent = handler
    end
    table.insert(frames, frame)
    return frame
end

-- Runs the files listed in the .toc, in that order, like the game does.
-- Returns the table they share.
function wow.loadAddon(class)
    frames = {}
    _G.Tankadin = nil
    _G.TankadinDB = nil
    _G.CreateFrame = createFrame
    _G.UnitClass = function()
        return "The class name in the player's language", class
    end
    _G.C_AddOns = {
        GetAddOnMetadata = function()
            return "1.2.3"
        end,
    }

    local ns = {}
    for line in io.lines("TankadinForever.toc") do
        local file = line:match("^[^#%s]+%.lua")
        if file then
            local run = assert(loadfile((file:gsub("\\", "/"))))
            run("TankadinForever", ns)
        end
    end
    return ns
end

-- Sends an event to every frame that listens for it.
function wow.fire(event, ...)
    for _, frame in ipairs(frames) do
        if frame.events[event] then frame:onEvent(event, ...) end
    end
end

-- What the game does next: it reads the saved settings, and says so. A new
-- player has none.
function wow.finishLoading(saved)
    _G.TankadinDB = saved
    wow.fire("ADDON_LOADED", "TankadinForever")
end

function wow.frameCount()
    return #frames
end

return wow
