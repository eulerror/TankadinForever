std = "lua51"
codes = true
max_line_length = 100

-- The addon's own globals. Everything else belongs in ns.
globals = {
    "Tankadin",
    "TankadinDB",
}

-- What the addon uses from WoW. Look a function up before adding it here:
-- Forever doesn't have everything Classic has.
read_globals = {
    "C_AddOns",
    "C_PaperDollInfo",
    "C_Secrets",
    "C_SkillInfo",
    "C_Spell",
    "C_SpellBook",
    "C_Timer",
    "C_UnitAuras",
    "CreateFrame",
    "Enum",
    "GameTooltip",
    "GameTooltip_Hide",
    "GetBlockChance",
    "GetDodgeChance",
    "GetParryChance",
    "GetShieldBlock",
    "GetTime",
    "UIParent",
    "UnitArmor",
    "UnitCanAttack",
    "UnitClass",
    "UnitClassification",
    "UnitDefenseSkill",
    "UnitHealthMax",
    "UnitIsDead",
    "UnitLevel",
    "UnitName",
    "issecretvalue",
}

files["spec"] = { std = "+busted" }
