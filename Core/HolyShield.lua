-- Keeps track of Holy Shield and your block while the game hides them.
local _, ns = ...
if ns.dormant then return end

local BLOCK, SECONDS = 30, 10 -- how much block it adds, and for how long
-- The game changes the buff first, and your block up to 0.2 seconds later. For
-- this long after a change we don't trust the block it gives us.
local SETTLE = 1

local endsAt, changedAt = 0, -SETTLE
local usualBlock -- without Holy Shield
local wasUp, redraw

-- In a fight the buff is hidden, but the game still tells us what you cast.
-- Give it the function that redraws the panel.
function ns.followHolyShield(redrawPanel)
    redraw = redrawPanel

    local ranks = {}
    for _, id in ipairs(ns.BUFFS.holyShield) do
        ranks[id] = true
    end

    local events = CreateFrame("Frame")
    events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    events:SetScript("OnEvent", function(_, _, _, _, spell)
        if issecretvalue(spell) or not ranks[spell] then return end
        changedAt = GetTime()
        endsAt = changedAt + SECONDS
        redraw()
        C_Timer.After(SECONDS, redraw)
    end)
end

-- Notices when Holy Shield goes up or down, and looks again once your block has
-- caught up.
local function noticeChange(isUp)
    if wasUp ~= nil and isUp ~= wasUp then
        changedAt = GetTime()
        if redraw then C_Timer.After(SETTLE, redraw) end
    end
    wasUp = isUp
end

-- Returns your block chance, with Holy Shield's part in it while that's up.
function ns.readBlock()
    local block = GetBlockChance()
    local buff = ns.readBuff("holyShield")
    local isUp = buff ~= false
    if buff == nil then isUp = GetTime() < endsAt end -- hidden, so go by your last cast
    noticeChange(isUp)

    local settled = GetTime() - changedAt >= SETTLE
    if not issecretvalue(block) and block and (settled or not usualBlock) then
        if settled and buff == false then
            usualBlock = block
        elseif settled and buff and not usualBlock then
            usualBlock = block - BLOCK -- you logged in with it up
        end
        return block
    end

    if usualBlock and isUp then return usualBlock + BLOCK end
    return usualBlock
end
