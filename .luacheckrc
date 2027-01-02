std = "lua51"
codes = true
max_line_length = 100

-- The addon's own globals. Everything else belongs in ns.
globals = {
    "SLASH_TANKADIN1",
    "SLASH_TANKADIN2",
    "Tankadin",
    "TankadinDB",
}

-- What the addon uses from WoW. Look a function up before adding it here:
-- Forever doesn't have everything Classic has.
read_globals = {
    "C_AddOns",
    "C_ClassTalents",
    "C_PaperDollInfo",
    "C_Secrets",
    "C_SkillInfo",
    "C_Spell",
    "C_SpellBook",
    "C_Texture",
    "C_Timer",
    "C_Traits",
    "C_UnitAuras",
    "CR_HIT_MELEE",
    "CR_HIT_SPELL",
    "CreateFrame",
    "CreateSettingsButtonInitializer",
    "CreateSettingsListSectionHeaderInitializer",
    "CreateTextureMarkup",
    "Enum",
    "GameTooltip",
    "GameTooltip_Hide",
    "GetBlockChance",
    "GetCombatRatingBonus",
    "GetDodgeChance",
    "GetExpertisePercent",
    "GetHitModifier",
    "GetParryChance",
    "GetShieldBlock",
    "GetSpellBonusDamage",
    "GetSpellHitModifier",
    "GetTime",
    "InCombatLockdown",
    "MinimalSliderWithSteppersMixin",
    "PlaySound",
    "SOUNDKIT",
    "Settings",
    "UIParent",
    "UnitArmor",
    "UnitCanAttack",
    "UnitClass",
    "UnitClassification",
    "UnitDefenseSkill",
    "UnitExists",
    "UnitGUID",
    "UnitHealthMax",
    "UnitIsDead",
    "UnitIsPlayer",
    "UnitLevel",
    "UnitName",
    "UnitResistance",
    "UnitThreatSituation",
    "issecretvalue",
    "time",
    SlashCmdList = { fields = { TANKADIN = { read_only = false } } },
}

files["spec"] = { std = "+busted" }
