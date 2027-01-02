-- Reads your stats, including the ones the game hides in a fight.
local _, ns = ...
if ns.dormant then return end

local lastKnown = {}
ns.hidden = {} -- the stats the game is hiding right now, like { dodge = true }
ns.everHidden = {} -- and the ones it has hidden at any time since you logged in

-- Remembers whether the game is hiding this stat.
function ns.noteHidden(name, value)
    local hidden = issecretvalue(value)
    ns.hidden[name] = hidden or nil
    if hidden then ns.everHidden[name] = true end
end

-- Every stat goes through here: ns.readStat("dodge", GetDodgeChance())
-- In a fight the game can hand over a hidden value instead of a number, and
-- doing maths on one is an error. Then you get the last number we saw, or nil
-- if there wasn't one yet, like after a /reload in the middle of a pull.
function ns.readStat(name, value)
    ns.noteHidden(name, value)
    -- This has to come first. Even "if value then" is an error on a hidden one.
    if issecretvalue(value) then return lastKnown[name] end
    -- Sometimes the game has no answer. That's no reason to forget the last one.
    if value == nil then return lastKnown[name] end

    lastKnown[name] = value
    return value
end

-- Is the game hiding any of these? Then what we work out from them is from before
-- the pull: ns.isFrozen({ "armor", "health" })
function ns.isFrozen(stats)
    for _, name in ipairs(stats) do
        if ns.hidden[name] then return true end
    end
    return false
end

local DEFENSE = 95 -- its number in the skill list

-- Returns your defense skill, and the bonus from gear and talents on top.
-- They're the two numbers in your skill window, like 300 and +40.
function ns.readDefense()
    local skill = C_SkillInfo.GetSkillLineInfoByID(DEFENSE)
    local rank = skill
    if not issecretvalue(skill) and skill then rank = skill.rank end

    local _, bonus = UnitDefenseSkill("player")
    return ns.readStat("defense", rank), ns.readStat("defenseBonus", bonus)
end

-- Returns what your character sheet says. A number is nil if the game has been
-- hiding it since you logged in.
function ns.readSheet()
    local rank, bonus = ns.readDefense()

    -- Only read block with a shield on. If you swap one in during a fight, you
    -- want the block you had with it, not a zero.
    local block, usualBlock, blockValue = 0, 0, 0
    if C_PaperDollInfo.OffhandHasShield() then
        block = ns.readBlock()
        usualBlock = ns.usualBlock()
        blockValue = ns.readStat("blockValue", GetShieldBlock())
    else
        ns.hidden.block, ns.hidden.blockValue = nil, nil -- it's zero, and we know it
    end

    -- The second number is the armor you really have, buffs included
    local _, armor = UnitArmor("player")

    return {
        level = ns.readStat("level", UnitLevel("player")),
        defense = rank and bonus and rank + bonus,
        dodge = ns.readStat("dodge", GetDodgeChance()),
        parry = ns.readStat("parry", GetParryChance()),
        block = block,
        usualBlock = usualBlock, -- without Holy Shield or Redoubt
        blockValue = blockValue, -- how much damage each block takes off
        armor = ns.readStat("armor", armor),
        health = ns.readStat("health", UnitHealthMax("player")),
    }
end

-- The game numbers them from 2 to 6, in this order.
local RESISTANCES = { "Fire", "Nature", "Frost", "Shadow", "Arcane" }

-- The icons are the ones on your character panel. They have a wide frame around them, and
-- that leaves very little of the drawing when it's this small. So cut the frame off.
local ICON_SIZE = 18
local ICON_FRAME = 0.21 -- how much of the picture it takes up, on each side

local resistanceIcons = {}

-- Returns what to put in a text to get the icon of a school, like "Fire".
local function resistanceIcon(school)
    if resistanceIcons[school] then return resistanceIcons[school] end
    local info = C_Texture.GetAtlasInfo("UI-Character-Info-Resistance-" .. school)
    if not info then return school end

    -- The icon is a small part of a big picture. Left, right, top and bottom say where,
    -- from 0 to 1.
    local left, right = info.leftTexCoord, info.rightTexCoord
    local top, bottom = info.topTexCoord, info.bottomTexCoord
    local cutX, cutY = (right - left) * ICON_FRAME, (bottom - top) * ICON_FRAME
    -- The text wants whole pixels instead. Any size will do for the big picture, as long as
    -- it's large enough that rounding doesn't matter.
    local icon = CreateTextureMarkup(
        info.file or info.filename,
        2048,
        2048,
        ICON_SIZE,
        ICON_SIZE,
        left + cutX,
        right - cutX,
        top + cutY,
        bottom - cutY
    )
    resistanceIcons[school] = icon
    return icon
end

-- Returns your resistances as a text, each with its icon in front. If the game hides
-- them, the whole text is hidden too, but you can still put it on the screen.
function ns.readResistances()
    local parts, values = {}, {}
    for i, school in ipairs(RESISTANCES) do
        -- The third number is the one on your character sheet, with gear and buffs
        local _, _, resistance = UnitResistance("player", i + 1)
        table.insert(parts, resistanceIcon(school) .. " %d")
        table.insert(values, resistance)
    end
    local text = table.concat(parts, "   "):format(unpack(values))
    ns.noteHidden("resistances", text)
    return text
end
