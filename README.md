# Tankadin Forever

[![Checks](https://github.com/eulerror/TankadinForever/actions/workflows/checks.yml/badge.svg?branch=main)](https://github.com/eulerror/TankadinForever/actions/workflows/checks.yml)
[![Release](https://img.shields.io/github/v/release/eulerror/TankadinForever)](https://github.com/eulerror/TankadinForever/releases/latest)

Can the boss crit me? Can it crush me? How many hits do I have before the healer starts typing in caps?

Tankadin Forever is a little panel for protection paladins on World of Warcraft: Forever that tells you before you pull. If you remember the old Tankadin WeakAura from Burning Crusade, that's where the idea comes from.

## I just want to tank

Get it from [CurseForge](https://www.curseforge.com/wow/addons/tankadin-forever). It shows you:

- Your miss, dodge, parry and block
- How much defense you still need before you can't be crit
- How close you are to pushing crushing blows off the table
- Your armor, block value and effective health
- Your Holy damage and hit, for threat
- A big warning when Righteous Fury drops or you pull without it, before the mage finds out for you

It's all worked out against your target's level, so it's just as handy in the Deadmines as it is in front of Onyxia. That's also why it won't match your character sheet, which assumes you're fighting something your own level. Hover over the panel to see both.

Curious where the numbers come from? They're all on [one page](docs/combat-rules.md), sources included.

## So what's in here?

The same addon, rebuilt from scratch, one piece at a time. **The panel is back, but it's still leveling.** So far it shows your miss, dodge, parry and block, how often you get crit, how far you are from the crush cap, how much of a beating you can take, and your Holy damage and hit for threat, against your target. Without one, it's against the strongest mob that's hitting you, or one three levels above you if nothing is. An icon above the panel turns red when Righteous Fury is down, and you'll hear it when it drops. Next to it, you can see how long Holy Shield has left. In a fight, the game hides most of your stats from addons: blue numbers are live anyway, and grey ones are from before the pull. Stick with CurseForge until 1.0, and see the [milestones](https://github.com/eulerror/TankadinForever/milestones) for what's coming.

It only wakes up on paladins, and only in Protection. Your other characters won't even know it's there, and it won't yell about Righteous Fury while you're healing.

## Trying it anyway

It uses the same folder as the CurseForge version, so move that one out of `AddOns` first. Then, with WoW closed:

1. Download the zip from the [latest release](https://github.com/eulerror/TankadinForever/releases/latest). Take the one that starts with `TankadinForever-v`, not "Source code". WoW won't load that one.
2. Unpack it into `<your WoW folder>\_forever_\Interface\AddOns`.

Log in on your paladin, and the panel shows up to the right of your character. Drag it wherever you like, and right-click it for the options. To update, do the same again with the new zip.

Want the newest changes before they're released? Clone it into that folder instead, and run `git pull` to update:

```shell
git clone https://github.com/eulerror/TankadinForever.git
```

## Things to type

| Command | What it does |
| --- | --- |
| `/tkd` | Opens the options |
| `/tkd lock` and `/tkd unlock` | Keeps the panel where it is, or lets you drag it again |
| `/tkd hide` and `/tkd show` | Hides the panel, or brings it back. You still hear about Righteous Fury |
| `/tkd boss` | Always measures against a boss. Type it again to stop |
| `/tkd reset` | Puts the panel back where it started |
| `/tkd debug` | What to send me if a number looks wrong |

## Poking around in the code

| File | What it does |
| --- | --- |
| `TankadinForever.toc` | Tells WoW which files to load, and in what order |
| `Core/Init.lua` | Runs first, and goes back to sleep if you're not a paladin |
| `Core/Settings.lua` | The default settings, and loading the ones you saved |
| `Core/Stats.lua` | Reads your stats, and remembers them when the game hides them in a fight |
| `Core/Buffs.lua` | Finds out if Righteous Fury, Holy Shield and Redoubt are up |
| `Core/Talents.lua` | Reads your talents, and how many points you have in each tree |
| `Core/Sleep.lua` | Keeps the addon asleep while you're Holy or Retribution |
| `Core/HolyShield.lua` | Keeps track of Holy Shield and your block while the game hides them |
| `Core/Opponent.lua` | Picks who your numbers are measured against |
| `Core/AttackTable.lua` | Works out miss, dodge, parry, block, crit and the crush cap against that level |
| `Core/Toughness.lua` | Works out how much damage your armor stops, and your effective health |
| `Core/Threat.lua` | Reads your Holy damage and hit, and knows the hit caps |
| `Core/Pulls.lua` | Saves your stats at the start of each fight, to check the numbers against a combat log later |
| `Core/Slash.lua` | What you can type in the chat, like `/tkd lock` |
| `UI/Tooltip.lua` | Shows your character sheet's numbers when you hover over the panel |
| `UI/Icons.lua` | Draws the icons above the panel |
| `UI/FuryWarning.lua` | Warns you when Righteous Fury drops, or when you pull without it |
| `UI/Panel.lua` | Draws the panel, and keeps it up to date |
| `UI/Options.lua` | The options page |
| `spec/` | Tests that run outside the game |
| `docs/combat-rules.md` | Every formula and spell number, and where it comes from |

The files share one table, called `ns`. Anything one file needs from another goes in there.

## Something look wrong?

[Open an issue](https://github.com/eulerror/TankadinForever/issues) and tell me what you saw. Type `/tkd debug` in the chat first, and add what it says. Ideas are welcome too.

Want to fix it yourself? The [contributing guide](CONTRIBUTING.md) gets you started.

## License

[MIT](LICENSE), so do what you like with it.
