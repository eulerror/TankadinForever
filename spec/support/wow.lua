-- Stands in for WoW, so the addon can run without the game. It only knows
-- the functions the addon calls: add to it when the addon needs another one.
local wow = {}

local frames
local myLevel, units, inFight
local sounds, played, texts, timers, clock

wow.CLOCK_START = 1000000 -- what time() says when the addon loads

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

-- For how things look, which you can only judge in the game
local function ignore() end

local function createText()
    local text = { shown = true, SetPoint = ignore, SetTextColor = ignore }
    function text:SetText(words)
        self.words = words
    end
    function text:Show()
        self.shown = true
    end
    function text:Hide()
        self.shown = false
    end
    table.insert(texts, text)
    return text
end

local function createFrame()
    local frame = { events = {} }
    function frame:RegisterEvent(event)
        self.events[event] = true
    end
    frame.RegisterUnitEvent = frame.RegisterEvent
    function frame:UnregisterEvent(event)
        self.events[event] = nil
    end
    function frame:UnregisterAllEvents()
        self.events = {}
    end
    function frame:SetScript(_, handler)
        self.onEvent = handler
    end
    frame.CreateFontString = createText
    frame.SetSize = ignore
    frame.SetPoint = ignore
    frame.SetFrameStrata = ignore
    table.insert(frames, frame)
    return frame
end

-- Runs the files listed in the .toc, in that order, like the game does.
-- Returns the table they share.
function wow.loadAddon(class)
    frames = {}
    sounds, played, texts, timers, clock = {}, {}, {}, {}, 0
    _G.GetTime = function()
        return clock
    end
    _G.time = function()
        return wow.CLOCK_START + clock
    end
    _G.UnitGUID = function(unit)
        return unit == "player" and "Player-1-00000001" or nil
    end
    units, inFight = {}, false
    _G.InCombatLockdown = function()
        return inFight
    end
    _G.Tankadin = nil
    _G.SLASH_TANKADIN1, _G.SLASH_TANKADIN2 = nil, nil
    _G.SlashCmdList = {}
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
    _G.C_Timer = {
        NewTimer = function(seconds, run)
            local timer = { left = seconds, run = run }
            function timer:Cancel()
                self.left = nil
            end
            table.insert(timers, timer)
            return timer
        end,
        After = function(seconds, run)
            table.insert(timers, { left = seconds, run = run })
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

-- The game's options window, which only remembers what's on the page. Logs you in, opens the
-- page and returns its controls by their label: read() and write(value) are what the player
-- sees and does, and default is what the game goes back to if they reset everything.
function wow.openOptionsPage()
    local controls = {}
    local category = { opened = 0 }
    function category.GetID()
        return 7
    end

    _G.CreateFrame = function(_, _, _, template)
        assert(template == "SettingsListTemplate")
        category.page = {
            Hide = ignore,
            Header = { Title = { SetText = ignore }, DefaultsButton = createText() },
            Display = function(_, rows)
                for _, row in ipairs(rows) do
                    if row.label then controls[row.label] = row end
                end
            end,
        }
        return category.page
    end
    _G.MinimalSliderWithSteppersMixin = { Label = { Right = 2 } }
    _G.CreateSettingsListSectionHeaderInitializer = function()
        return {}
    end
    _G.CreateSettingsButtonInitializer = function(label, _, click)
        return { label = label, click = click }
    end
    local function keep(control, options)
        control.format = options and options.format
        return control
    end
    _G.Settings = {
        RegisterCanvasLayoutCategory = function()
            return category
        end,
        RegisterProxySetting = function(_, _, kind, label, default, read, write)
            assert(kind == type(default))
            return { label = label, default = default, read = read, write = write }
        end,
        CreateSliderOptions = function()
            return {
                SetLabelFormatter = function(self, _, format)
                    self.format = format
                end,
            }
        end,
        CreateCheckboxInitializer = keep,
        CreateSliderInitializer = keep,
        CreateDropdownInitializer = function(control)
            return control
        end,
        RegisterAddOnCategory = ignore,
        OpenToCategory = function(id)
            assert(id == category.GetID())
            category.opened = category.opened + 1
        end,
    }
    wow.fire("PLAYER_LOGIN")
    _G.CreateFrame = createFrame
    category.page:OnRefresh()
    return controls, category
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

-- Gives every atlas the same spot in a big picture, and makes an icon readable:
-- "<name left-right top-bottom>", in pixels.
function wow.setIcons()
    _G.C_Texture = {
        GetAtlasInfo = function(name)
            return {
                file = name:match("%a+$"),
                leftTexCoord = 0.5,
                rightTexCoord = 0.75,
                topTexCoord = 0,
                bottomTexCoord = 0.5,
            }
        end,
    }
    _G.CreateTextureMarkup = function(file, width, height, _, _, left, right, top, bottom)
        local edges = { left * width, right * width, top * height, bottom * height }
        return ("<%s %d-%d %d-%d>"):format(file, unpack(edges))
    end
end

-- Your resistances, by the game's number: 2 is fire, then nature, frost, shadow and
-- arcane. The character sheet shows the third number it gives.
function wow.setResistances(resistances)
    _G.UnitResistance = function(who, school)
        assert(who == "player")
        return 1, 2, resistances[school] or 0, 3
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

-- Your Holy damage and expertise, and your hit in the two parts the game gives you:
-- hitRating is from gear, and hit is the rest. The same goes for spellHit.
function wow.setThreat(stats)
    _G.CR_HIT_MELEE, _G.CR_HIT_SPELL = 6, 8
    _G.GetSpellBonusDamage = function(school)
        return school == 2 and stats.holyDamage or 0
    end
    _G.GetCombatRatingBonus = function(rating)
        if rating == 6 then return stats.hitRating end
        return rating == 8 and stats.spellHitRating or 0
    end
    _G.GetHitModifier = function()
        return stats.hit
    end
    _G.GetSpellHitModifier = function()
        return stats.spellHit
    end
    _G.GetExpertisePercent = function()
        return stats.expertise, 99, 99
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
        AddAuraSound = function(trigger, sound)
            assert(trigger == "when it drops" and sound.unitToken == "player")
            table.insert(sounds, sound.spellID)
            return #sounds
        end,
        RemoveAuraSound = function(id)
            table.remove(sounds, id)
        end,
    }
    _G.Enum = { UnitAuraSoundTrigger = { Removed = "when it drops" } }
    _G.SOUNDKIT = { RAID_WARNING = "raid warning" }
    _G.PlaySound = function(sound)
        table.insert(played, sound)
    end
end

-- The texts on your screen right now.
function wow.textsOnScreen()
    local words = {}
    for _, text in ipairs(texts) do
        if text.shown then table.insert(words, text.words) end
    end
    return words
end

-- Lets time pass, for the timers.
function wow.wait(seconds)
    clock = clock + seconds
    for _, timer in ipairs(timers) do
        if timer.left then
            timer.left = timer.left - seconds
            if timer.left <= 0 then
                timer.left = nil
                timer.run()
            end
        end
    end
end

-- The buffs the game plays a sound for, by number.
function wow.auraSounds()
    return sounds
end

-- The sounds the addon has played itself.
function wow.playedSounds()
    return played
end

-- Your points in each talent, by tree and number, like { protection = { [20468] = 3 } },
-- or nil for a paladin without talents. The game keeps them all in one big tree, and
-- has nothing to say about a tree without points.
function wow.setTalents(trees)
    local groups = { { 594, "holy" }, { 267, "protection" }, { 184, "retribution" } }
    local nodes, spent = {}, {}
    for group, tree in ipairs(groups) do
        for spell, rank in pairs(trees and trees[tree[2]] or {}) do
            table.insert(nodes, { activeRank = rank, entryIDs = { spell + 1000000 } })
            spent[group] = (spent[group] or 0) + rank
        end
    end

    _G.C_ClassTalents = {
        GetActiveConfigID = function()
            return trees and 77
        end,
    }
    _G.C_Traits = {
        GetConfigInfo = function(config)
            return config == 77 and { treeIDs = { 1100 } } or nil
        end,
        GetGroupDisplayInfoByTreeID = function(bigTree)
            assert(bigTree == 1100)
            local infos = {}
            for group, tree in ipairs(groups) do
                table.insert(infos, { groupID = group, skillLineID = tree[1] })
            end
            return infos
        end,
        GetGroupCurrencyInfo = function(config, ids)
            assert(config == 77)
            local points = spent[ids[1]]
            if not points or points == 0 then return {} end
            return { { currencyInfos = { { spent = points } } } }
        end,
        GetTreeNodes = function(bigTree)
            assert(bigTree == 1100)
            local ids = {}
            for id in ipairs(nodes) do
                table.insert(ids, id)
            end
            return ids
        end,
        GetNodeInfo = function(config, id)
            return config == 77 and nodes[id] or nil
        end,
        GetEntryInfo = function(_, entry)
            return { definitionID = entry + 1000000 }
        end,
        GetDefinitionInfo = function(definition)
            return { spellID = definition - 2000000 }
        end,
    }
end

function wow.setKnownSpells(ids)
    _G.C_SpellBook = {
        IsSpellKnown = function(id)
            for _, known in ipairs(ids) do
                if known == id then return true end
            end
            return false
        end,
    }
end

function wow.setLevel(level)
    myLevel = level
    _G.UnitLevel = function(who)
        if who == "player" then return myLevel end
        return units[who] and units[who].level or 0
    end
end

-- Your target, like { level = 58 }, or nil for none. It's a hostile mob that's
-- alive, unless you add friendly, dead, kind, name or player. Any of them can be hidden.
function wow.setTarget(mob)
    units.target = mob
    _G.UnitExists = function(who)
        return units[who] ~= nil
    end
    _G.UnitClassification = function(who)
        return units[who] and units[who].kind or "normal"
    end
    _G.UnitName = function(who)
        return units[who] and units[who].name
    end
    _G.UnitIsDead = function(who)
        return units[who] and units[who].dead or false
    end
    _G.UnitIsPlayer = function(who)
        return units[who] and units[who].player or false
    end
    _G.UnitCanAttack = function(_, who)
        if not units[who] then return false end
        if issecretvalue(units[who].friendly) then return units[who].friendly end
        return not units[who].friendly
    end
    _G.UnitThreatSituation = function(_, who)
        return units[who] and units[who].threat
    end
end

-- The mobs with a nameplate, like { { level = 58, threat = 3 } }. Threat goes from 0
-- to 3, and the mob is hitting you at 2 and 3.
function wow.setNameplates(mobs)
    for i = 1, 40 do
        units["nameplate" .. i] = mobs[i]
    end
end

function wow.setFighting(fighting)
    inFight = fighting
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

-- Types a command in the chat, like "/tkd debug", and returns what it prints.
function wow.type(command)
    local slash, rest = command:match("^(%S+)%s?(.*)$")
    local known = slash == _G.SLASH_TANKADIN1 or slash == _G.SLASH_TANKADIN2
    assert(known, "no such command: " .. slash)

    local lines, realPrint = {}, print
    _G.print = function(line)
        table.insert(lines, line .. "\n")
    end
    local ok, problem = pcall(_G.SlashCmdList.TANKADIN, rest)
    _G.print = realPrint
    assert(ok, problem)
    return table.concat(lines)
end

-- Cuts off the frames there are so far, so a test only hears from its own.
function wow.forgetFrames()
    frames = {}
end

function wow.frameCount()
    return #frames
end

return wow
