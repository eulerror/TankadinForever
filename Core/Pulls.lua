-- Saves your stats at the start of each fight. A combat log doesn't have them, and you
-- can't check the panel's numbers against a log without.
local _, ns = ...
if ns.dormant then return end

local KEEP = 200 -- enough for a long raid night

local function isSame(a, b)
    for key, value in pairs(a) do
        if key ~= "time" and b[key] ~= value then return false end
    end
    for key in pairs(b) do
        if a[key] == nil then return false end
    end
    return true
end

-- Call this when a fight starts. A pull only gets saved if something has changed, so
-- your stats in a fight are the last ones from before it.
function ns.savePull()
    local sheet = ns.readSheet()
    -- Hidden since you logged in, like after a /reload in the middle of a fight
    if not (sheet.level and sheet.defense and sheet.dodge and sheet.parry) then return end

    local pull = {
        time = time(),
        player = UnitGUID("player"), -- the log has this one too, next to your name
        level = sheet.level,
        defense = sheet.defense,
        dodge = sheet.dodge,
        parry = sheet.parry,
        block = sheet.usualBlock, -- the log says when Holy Shield and Redoubt were up
        redoubt = ns.redoubtBlock(), -- how much block a proc adds
        blockValue = sheet.blockValue,
        armor = sheet.armor,
        health = sheet.health,
        fury = ns.furyReduction(), -- how much damage Improved Righteous Fury takes off
    }

    local pulls = ns.db.pulls or {}
    ns.db.pulls = pulls
    if #pulls > 0 and isSame(pull, pulls[#pulls]) then return end
    table.insert(pulls, pull)
    while #pulls > KEEP do
        table.remove(pulls, 1)
    end
end
