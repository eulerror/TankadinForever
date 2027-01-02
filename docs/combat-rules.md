# Forever's combat rules

Every number the addon counts on, and where it comes from. Forever isn't Classic and it isn't Burning Crusade, so some of these won't match the guide you grew up with.

Last checked against version 1.60.1 (build 71619) of the game. See a number that's wrong? [Open an issue](https://github.com/eulerror/TankadinForever/issues).

## When a mob swings at you

Your character sheet assumes a mob of your own level. Stronger ones have more skill, and that makes everything a little worse for you.

| Rule | Number | Where it's from |
| --- | --- | --- |
| A mob's skill | 5 for each level, so 315 for a boss | [Character sheet][sheet] |
| A skull instead of a level | Counts as 3 levels above you | [Character sheet][sheet] |
| Miss | 5%, plus 0.04% for each point of defense you have above its skill | [Character sheet][sheet] |
| Crit | 5%, minus 0.04% for each of those points | [Character sheet][sheet] |
| Dodge, parry and block | 0.2% less for each level it's above you | [WoWSims][attack-table] |
| Crushing blows | Only from mobs 3 or more levels above you. Extra defense doesn't change that | [Character sheet][sheet] |

Two famous numbers come out of that:

- **You can't be crit** with 125 more defense than the mob's skill. Against a boss that's 315 + 125 = **440**.
- **You can't be crushed** once miss, dodge, parry and block fill up the whole 100%. A boss takes 0.6% off each of the four, so you need **102.4%** on paper. The panel has already taken that off, and shows how much is missing.

## How much a hit hurts

| Rule | Number | Where it's from |
| --- | --- | --- |
| Damage your armor stops | armor / (armor + 400 + 85 × the mob's level) | Asked the game: 5000 armor stops 46.49% at level 63 |
| The most armor can stop | 75% | Asked the game: 20000 armor at level 13 gives exactly that |
| Effective health | health / (1 - armor's part) / (1 - Improved Righteous Fury's part) | Just math |

Half of a boss's hit is gone at 5755 armor. In Burning Crusade, armor gets worse faster from level 60 on. Here it doesn't, so don't trust a calculator made for that.

You can ask the game yourself. This prints 0.4649, or 46.49%:

```
/run print(C_PaperDollInfo.GetArmorEffectiveness(5000, 63))
```

## Hit

How much you need to never miss, with special attacks or with one weapon:

| The mob is | Melee | Spells | Where it's from |
| --- | --- | --- | --- |
| Your level | 5% | 4% | [The game's hit tooltip][hit-tooltip] |
| 1 level above you | 5.5% | 5% | [WoWSims][hit-table] |
| 2 levels above you | 6% | 6% | [WoWSims][hit-table] |
| A boss | 8% | 17% | [The game's hit tooltip][hit-tooltip] |

Ask Mr. Robot went through raid logs, and out of 15,047 melee abilities with 8% hit or more, [not one missed a boss][mr-robot].

## Spells and talents

The names go to Wowhead. The numbers are from the game's own files. You can look through those on wago.tools: [spells][spells], and what [each talent point][talents] gives.

| Spell | What we count on | Spell number |
| --- | --- | --- |
| [Righteous Fury](https://www.wowhead.com/forever/spell=25780) | More threat from Holy damage | 25780 |
| [Improved Righteous Fury](https://www.wowhead.com/forever/spell=20468) | 4% less damage for each point, while Righteous Fury is up | 20468 |
| [Iron Creed](https://www.wowhead.com/forever/spell=1311034) | 2% less damage for each point, for 6 seconds after a Holy Strike and only with Righteous Fury up | 1311034 |
| [Holy Shield](https://www.wowhead.com/forever/spell=1239570) | 30% block for 10 seconds or 4 blocks, the same for every rank | 20925, 20927, 20928 and 1239570 |
| [Redoubt](https://www.wowhead.com/forever/spell=20127) | 6% block for each point, for 10 seconds or 5 blocks | 20127, and 20128 for the buff |
| Switching specs | Righteous Fury drops, so the warning stays quiet | 63645 to your first one, 63644 to your second |

## What we're not sure about

- **Hit for 1 or 2 levels above you.** The character sheet's code also has a list that says 5.2% and 5.4%, but it never uses it, and it's wrong about bosses. We picked the higher numbers, so the panel never tells you you're done too early.
- **One roll for everything.** In Classic, a swing is a single roll, and crushing blows only get what miss, dodge, parry and block leave over. The crush cap depends on it. The game doesn't say so, but it looks right: out of 5,587 hits in my own logs, not a single crit was also blocked, and with separate rolls there should have been dozens. I haven't tanked enough bosses yet to see the same for crushing blows.
- **Holy Shield in a fight.** The game won't tell addons how many blocks are left. So the crush cap counts Holy Shield for the full 10 seconds, even if 4 quick blocks used it up. The icon is right, because the game draws that one.

[sheet]: https://github.com/Gethe/wow-ui-source/blob/2b3f09328bec9bc7ccc08aa3a15090d0307d86ac/Interface/AddOns/Blizzard_UIPanels_Game/Camelot/PaperDollFrameStats.lua#L52-L99
[attack-table]: https://github.com/wowsims/forever/blob/v1.0.185/sim/core/target.go#L533-L549
[hit-table]: https://github.com/wowsims/forever/blob/v1.0.185/sim/core/target.go#L558-L602
[hit-tooltip]: https://wago.tools/db2/GlobalStrings?build=1.60.1.71619&filter%5BID%5D=60054
[mr-robot]: https://www.askmrrobot.com/forever/mechanics/hit-cap
[spells]: https://wago.tools/db2/SpellEffect?build=1.60.1.71619
[talents]: https://wago.tools/db2/TraitDefinitionEffectPoints?build=1.60.1.71619
