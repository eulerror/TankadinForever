-- Reads your talents. Forever keeps all three trees in one big one, like modern WoW,
-- and the functions from Classic don't know about it.
local _, ns = ...
if ns.dormant then return end

ns.IMPROVED_FURY = 20468
ns.IRON_CREED = 1311034
ns.REDOUBT = 20127

-- The trees by their skill number, which is the same in every language
local TREES = { [594] = "holy", [267] = "protection", [184] = "retribution" }

-- Returns the numbers of your active talents and of the big tree they're in. With dual
-- spec, each one has its own talents. It's nil if you don't have any yet.
local function findTalents()
    local config = C_ClassTalents.GetActiveConfigID()
    local info = config and C_Traits.GetConfigInfo(config)
    if info then return config, info.treeIDs[1] end
end

-- Returns how many points you have in each tree, like
-- { holy = 0, protection = 33, retribution = 16 }, or nil if there's nothing to read.
function ns.readTreePoints()
    local config, bigTree = findTalents()
    if not config then return nil end

    local points = {}
    for _, tree in ipairs(C_Traits.GetGroupDisplayInfoByTreeID(bigTree)) do
        -- For a tree without any points, the game has nothing to say
        local group = C_Traits.GetGroupCurrencyInfo(config, { tree.groupID })[1]
        local spent = group and group.currencyInfos[1]
        local name = TREES[tree.skillLineID]
        if name then points[name] = spent and spent.spent or 0 end
    end
    return points
end

-- Returns the spell number of a talent, or nil if the game has no answer.
local function spellOf(config, talent)
    local entry = C_Traits.GetEntryInfo(config, talent.entryIDs[1])
    local definition = entry and C_Traits.GetDefinitionInfo(entry.definitionID)
    return definition and definition.spellID
end

-- Returns how many points you have in one talent, or nil if there's nothing to read:
-- ns.readTalent(ns.IMPROVED_FURY)
function ns.readTalent(spell)
    local config, bigTree = findTalents()
    if not config then return nil end

    for _, id in ipairs(C_Traits.GetTreeNodes(bigTree) or {}) do
        local talent = C_Traits.GetNodeInfo(config, id)
        -- Most of them have no points, and then we don't need to know which one it is
        if talent and talent.activeRank > 0 and spellOf(config, talent) == spell then
            return talent.activeRank
        end
    end
    return 0
end
