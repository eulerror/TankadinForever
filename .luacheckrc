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
    "CreateFrame",
    "UnitClass",
    "issecretvalue",
}

files["spec"] = { std = "+busted" }
