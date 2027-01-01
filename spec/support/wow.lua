-- Stands in for WoW, so the addon can run without the game. It only knows
-- the functions the addon calls: add to it when the addon needs another one.
local wow = {}

local frames
local myLevel, target

-- What the game hands over when it hides something. Doing maths on it, comparing
-- it, joining it to text or looking inside it is an error, like in the game.
local hidden = {}
for _, operation in ipairs({ "add", "sub", "mul", "div", "unm", "lt", "le", "concat", "index" }) do
    hidden["__" .. operation] = function()
        error("the addon used a hidden value")
    end
end

function wow.hiddenValue()
    return setmetatable({}, hidden)
end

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
    _G.issecretvalue = function(value)
        return getmetatable(value) == hidden
    end
    _G.C_AddOns = {
        GetAddOnMetadata = function()
            return "1.2.3"
        end,
        LoadAddOn = function() end,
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

-- What the game says about your defense: the entry in the skill list, and the
-- bonus on top. Either can be hidden, and the entry can be missing.
function wow.setDefense(skill, bonus)
    _G.C_SkillInfo = {
        GetSkillLineInfoByID = function(id)
            if id == 95 then return skill end
        end,
    }
    _G.UnitDefenseSkill = function()
        return 0, bonus
    end
end

-- The chances on your character sheet: dodge, parry and block.
function wow.setChances(chances)
    _G.GetDodgeChance = function()
        return chances.dodge
    end
    _G.GetParryChance = function()
        return chances.parry
    end
    _G.GetBlockChance = function()
        return chances.block
    end
end

function wow.setShield(equipped)
    _G.C_PaperDollInfo = {
        OffhandHasShield = function()
            return equipped
        end,
    }
end

-- Your armor, buffs included. The game also gives the part without them.
function wow.setArmor(armor)
    _G.UnitArmor = function()
        return 1, armor
    end
end

-- How much damage a block takes off.
function wow.setBlockValue(value)
    _G.GetShieldBlock = function()
        return value
    end
end

function wow.setHealth(health)
    _G.UnitHealthMax = function()
        return health
    end
end

-- The buffs on you, by number, like { [25780] = {} }. When the game hides them, it
-- acts as if you had none.
function wow.setBuffs(buffs, options)
    local isHidden = options and options.hidden or false
    _G.C_Secrets = {
        ShouldSpellAuraBeSecret = function()
            return isHidden
        end,
    }
    _G.C_UnitAuras = {
        GetPlayerAuraBySpellID = function(id)
            if not isHidden then return buffs[id] end
        end,
    }
end

function wow.setLevel(level)
    myLevel = level
    _G.UnitLevel = function(who)
        if who == "player" then return myLevel end
        return target and target.level or 0
    end
end

-- Your target, like { level = 58 }, or nil for none. It's a hostile mob that's
-- alive, unless you add friendly, dead, kind or name. Any of them can be hidden.
function wow.setTarget(unit)
    target = unit
    _G.UnitClassification = function()
        return target and target.kind or "normal"
    end
    _G.UnitName = function()
        return target and target.name
    end
    _G.UnitIsDead = function()
        return target and target.dead or false
    end
    _G.UnitCanAttack = function()
        if not target then return false end
        if issecretvalue(target.friendly) then return target.friendly end
        return not target.friendly
    end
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
