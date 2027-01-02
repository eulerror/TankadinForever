-- Keeps track of Holy Shield and your block while the game hides them.
local _, ns = ...
if ns.dormant then return end

ns.HOLY_SHIELD_BLOCK = 30 -- how much block it adds, in percent
local SECONDS = 10 -- and for how long
-- The game changes the buff first, and your block up to 0.2 seconds later. For
-- this long after a change we don't trust the block it gives us.
local SETTLE = 1

local endsAt, changedAt = 0, -SETTLE
local usualBlock -- without Holy Shield or Redoubt
local seen, redraw

local ranks = {}
for _, id in ipairs(ns.BUFFS.holyShield) do
    ranks[id] = true
end

-- In a fight the buff is hidden, but the game still tells us what you cast.
local casts = CreateFrame("Frame")
casts:SetScript("OnEvent", function(_, _, _, _, spell)
    if issecretvalue(spell) or not ranks[spell] then return end
    changedAt = GetTime()
    endsAt = changedAt + SECONDS
    redraw()
    C_Timer.After(SECONDS, redraw)
end)

-- Give it the function that redraws the panel.
function ns.followHolyShield(redrawPanel)
    redraw = redrawPanel
    casts:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
end

function ns.stopFollowingHolyShield()
    casts:UnregisterAllEvents()
end

-- Is a buff up? True, false, or nil while the game hides it.
local function isUp(name)
    local buff = ns.readBuff(name)
    return buff and true or buff
end

-- Notices when the game says something new about either buff, and looks again once
-- your block has caught up. The end of a fight counts too, because a buff may have
-- dropped just before it.
local function noticeChange(shield, redoubt)
    if seen and (shield ~= seen.shield or redoubt ~= seen.redoubt) then
        changedAt = GetTime()
        if redraw then C_Timer.After(SETTLE, redraw) end
    end
    seen = { shield = shield, redoubt = redoubt }
end

-- Returns your block chance, with Holy Shield's part in it while that's up.
function ns.readBlock()
    local block = GetBlockChance()
    ns.noteHidden("block", block)
    local shield, redoubt = isUp("holyShield"), isUp("redoubt")
    noticeChange(shield, redoubt)

    local settled = GetTime() - changedAt >= SETTLE
    if not issecretvalue(block) and block and (settled or not usualBlock) then
        -- Redoubt raises your block too, so wait until it's gone
        if settled and redoubt == false then
            if shield == false then
                usualBlock = block
            elseif shield and not usualBlock then
                usualBlock = block - ns.HOLY_SHIELD_BLOCK -- you logged in with it up
            end
        end
        return block
    end

    if shield == nil then shield = GetTime() < endsAt end -- hidden, so go by your last cast
    if usualBlock and shield then return usualBlock + ns.HOLY_SHIELD_BLOCK end
    return usualBlock
end

-- Returns your block chance without Holy Shield or Redoubt, even while they're up. It's
-- nil until the game has shown us your block without Redoubt.
function ns.usualBlock()
    return usualBlock
end
