-- The options page, under Options > AddOns. The game draws the controls, so they look and
-- work like its own.
local _, ns = ...
if ns.dormant then return end

local category
local rows = {} -- everything on the page, from top to bottom

-- Adds one setting to the page. The game wants to know how to read it, how to change it
-- and what it starts as. The name has to be different from every other addon's.
local function register(key, label, default, read, write)
    local name = "TankadinForever_" .. key
    return Settings.RegisterProxySetting(
        category,
        name,
        type(default),
        label,
        default,
        read,
        function(value)
            write(value)
            ns.applySettings()
        end
    )
end

local function addHeader(text)
    table.insert(rows, CreateSettingsListSectionHeaderInitializer(text))
end

local function addCheckbox(key, label, tooltip)
    local setting = register(key, label, ns.defaults[key], function()
        return ns.db[key]
    end, function(value)
        ns.db[key] = value
    end)
    table.insert(rows, Settings.CreateCheckboxInitializer(setting, nil, tooltip))
end

-- The slider only has whole numbers. So if it goes in percent, 75 is saved as 0.75.
local function addSlider(key, label, tooltip, range)
    local unit = range.percent and 100 or 1
    local function round(value)
        return math.floor(value + 0.5)
    end

    local setting = register(key, label, round(ns.defaults[key] * unit), function()
        return round(ns.db[key] * unit)
    end, function(value)
        ns.db[key] = round(value) / unit
    end)

    local options = Settings.CreateSliderOptions(range.from, range.to, range.step)
    options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        return range.format:format(value)
    end)
    table.insert(rows, Settings.CreateSliderInitializer(setting, options, tooltip))
end

-- Two settings in one list, because you can only measure against one thing at a time
local function addOpponentList()
    local function read()
        if ns.db.alwaysBoss then return "boss" end
        return ns.db.useTarget and "target" or "level"
    end
    local function write(choice)
        ns.db.alwaysBoss = choice == "boss"
        -- Leave this one alone for a boss, so you can go back to what you had
        if choice ~= "boss" then ns.db.useTarget = choice == "target" end
    end
    local function choices()
        local list = Settings.CreateControlTextContainer()
        list:Add("target", "Your target", "Or whatever is hitting you, if you have no target.")
        list:Add("boss", "Always a boss", "Three levels above you, whoever you're targeting.")
        list:Add("level", "Always the level below", "It doesn't look at your target at all.")
        return list:GetData()
    end

    local setting = register("opponent", "Compare your numbers with", "target", read, write)
    local tooltip = "Who the panel measures you against."
    table.insert(rows, Settings.CreateDropdownInitializer(setting, choices, tooltip))
end

local function addResetButton()
    local tooltip = "Puts the panel back where it started, in case you lost it."
    local button = CreateSettingsButtonInitializer(
        "Position",
        "Reset position",
        ns.resetPosition,
        tooltip,
        false -- the search box only looks at the game's own kind of page
    )
    table.insert(rows, button)
end

-- The game has an easier way to make a page, but that one comes with a Defaults button. One
-- wrong click there resets the whole game: your keybinds, your sound and your other addons.
-- So this is a page of our own, with the game's list on it and without the button.
local function buildFrame()
    local page = CreateFrame("Frame", nil, nil, "SettingsListTemplate")
    page:Hide()
    page.Header.Title:SetText("Tankadin Forever")
    page.Header.DefaultsButton:Hide()
    -- The game calls this each time you open the page
    function page:OnRefresh()
        self:Display(rows)
    end
    return page
end

local function buildPage()
    category = Settings.RegisterCanvasLayoutCategory(buildFrame(), "Tankadin Forever")

    addHeader("Measure against")
    addOpponentList()
    addSlider(
        "offset",
        "Without a target: levels above you",
        "Bosses count as three levels above you.",
        { from = 0, to = 3, step = 1, format = "+%d" }
    )

    addHeader("What you see")
    addCheckbox("showIcons", "Righteous Fury icon", "Turns red when Righteous Fury is down.")
    addCheckbox("showShieldIcon", "Holy Shield icon", "Shows how long it lasts, and its cooldown.")
    addCheckbox("showThreat", "Holy damage and hit", "What you need to keep the mob on you.")
    addCheckbox("showResist", "Resistances", "All five, on one line.")

    addHeader("Righteous Fury warning")
    addCheckbox(
        "furySound",
        "Play a sound when it drops",
        "The raid warning sound. Only once you've learned Holy Shield, so it won't nag healers."
    )
    addCheckbox(
        "furyText",
        "Show a big text when it drops",
        "If it drops in a fight, you get the text after it, because the game hides your buffs."
    )

    addHeader("The panel")
    addCheckbox(
        "anySpec",
        "Show it in every spec",
        "Normally it goes away when you switch to Holy or Retribution."
    )
    addCheckbox("locked", "Lock its position", "So you can't drag it away by accident.")
    addCheckbox(
        "combatOnly",
        "Only in combat, if it's locked",
        "While it's unlocked, the panel always shows, so you can still move it."
    )
    addSlider("scale", "Size", "How big the panel is, icons included.", {
        from = 60,
        to = 160,
        step = 5,
        format = "%d%%",
        percent = true,
    })
    addSlider("bgAlpha", "Background", "At 0%, you only see the numbers.", {
        from = 0,
        to = 100,
        step = 5,
        format = "%d%%",
        percent = true,
    })
    addResetButton()

    Settings.RegisterAddOnCategory(category)
end

function ns.openOptions()
    if InCombatLockdown() then
        -- The game doesn't let addons open its windows now
        ns.say("you're in a fight! The options can wait.")
        return
    end
    Settings.OpenToCategory(category:GetID())
end

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN") -- your settings are loaded by now
login:SetScript("OnEvent", buildPage)
