# Changelog

What's new in each version, for the people playing with it.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

This is a rebuild from scratch, so the numbers start over at 0.1.0. Everything up to 0.3.3 is the old version on [CurseForge](https://www.curseforge.com/wow/addons/tankadin-forever).

## [Unreleased]

### Added

- A warning when you start a fight without Righteous Fury ([#119](https://github.com/eulerror/TankadinForever/issues/119))

### Fixed

- If you turned off the Righteous Fury warning in the CurseForge version, the big text stays off too ([#49](https://github.com/eulerror/TankadinForever/issues/49))
- The crush cap doesn't count against enemy players, because they can't crush you ([#118](https://github.com/eulerror/TankadinForever/issues/118))

## [0.7.0] - 2027-01-02

### Added

- An options page. Right-click the panel, or look under Options > AddOns ([#42](https://github.com/eulerror/TankadinForever/issues/42))
- Chat commands: `/tkd` opens the options, and there's `lock`, `unlock`, `show`, `hide`, `boss` and `reset`. Type `/tkd help` to see what they do ([#43](https://github.com/eulerror/TankadinForever/issues/43))
- A setting to only show the panel in combat, once you've locked it in place ([#108](https://github.com/eulerror/TankadinForever/issues/108))
- A setting for the big Righteous Fury text, so you can have just the sound, or just the text ([#82](https://github.com/eulerror/TankadinForever/issues/82))
- Your Holy damage, and your melee and spell hit next to what you need against your target. If you have expertise, it's in the tooltip ([#39](https://github.com/eulerror/TankadinForever/issues/39))
- Your resistances, all five on one line. Off by default, so turn them on when the boss breathes fire ([#40](https://github.com/eulerror/TankadinForever/issues/40))

### Changed

- Thin lines between the sections of the panel, so you find a number faster ([#103](https://github.com/eulerror/TankadinForever/issues/103))
- The panel looks like the old one again: colors, your target next to the title, and your avoidance, armor and health. The crush cap also says how far you are with Holy Shield ([#105](https://github.com/eulerror/TankadinForever/issues/105))

## [0.6.0] - 2027-01-02

### Added

- The addon goes to sleep in Holy and Retribution, and wakes up when you switch back to Protection ([#37](https://github.com/eulerror/TankadinForever/issues/37))
- Hover over the panel to see how tough you are right after a Holy Strike, if you have Iron Creed ([#97](https://github.com/eulerror/TankadinForever/issues/97))
- Hover over the panel to see if your gear can reach the crush cap against a boss: on its own, with Holy Shield, and when Redoubt procs ([#85](https://github.com/eulerror/TankadinForever/issues/85))

### Changed

- Your effective health counts Improved Righteous Fury, as long as Righteous Fury is up ([#36](https://github.com/eulerror/TankadinForever/issues/36))
- `/tkd debug` also says where your talent points are ([#35](https://github.com/eulerror/TankadinForever/issues/35))

## [0.5.0] - 2027-01-01

### Added

- The panel shows the mob's name in a fight too, even though the game hides it from addons ([#92](https://github.com/eulerror/TankadinForever/issues/92))
- `/tkd debug` says which stats the game is hiding, which version you have and who you're measured against. Handy if a number looks wrong ([#33](https://github.com/eulerror/TankadinForever/issues/33))
- Without a target, the panel measures against the highest level mob that's hitting you. It finds them by their nameplates ([#31](https://github.com/eulerror/TankadinForever/issues/31))
- Dodge, parry, block and block value keep moving in a fight, in blue. Redoubt counts too. Numbers that are still from before the pull turn grey ([#30](https://github.com/eulerror/TankadinForever/issues/30))

### Changed

- The panel does a lot less work in a busy fight ([#32](https://github.com/eulerror/TankadinForever/issues/32))

## [0.4.0] - 2027-01-01

### Added

- The panel counts Holy Shield's 30% block in a fight too, for ten seconds after you cast it ([#27](https://github.com/eulerror/TankadinForever/issues/27))
- A Holy Shield icon that shows the time and charges left, and the cooldown while it's down ([#26](https://github.com/eulerror/TankadinForever/issues/26))
- A warning when Righteous Fury drops. You hear it right away, even in the middle of a fight ([#25](https://github.com/eulerror/TankadinForever/issues/25))
- An icon above the panel that turns red when Righteous Fury is down, even in the middle of a fight ([#24](https://github.com/eulerror/TankadinForever/issues/24))

### Fixed

- Redoubt no longer gets stuck in your block when it's up as a fight starts ([#28](https://github.com/eulerror/TankadinForever/issues/28))

## [0.3.0] - 2027-01-01

### Added

- Hover over the panel to see your character sheet's numbers, and why they're different ([#21](https://github.com/eulerror/TankadinForever/issues/21))
- Your effective health, which is how much physical damage it takes to kill you, and how much each block takes off ([#20](https://github.com/eulerror/TankadinForever/issues/20))
- How much physical damage your armor stops, against your target's level ([#19](https://github.com/eulerror/TankadinForever/issues/19))
- How far you are from pushing crushing blows off the table ([#18](https://github.com/eulerror/TankadinForever/issues/18))
- The chance to get crit, and how much defense you're missing until it's gone ([#17](https://github.com/eulerror/TankadinForever/issues/17))

## [0.2.0] - 2026-12-31

### Added

- Each release comes with a zip you can unpack straight into `AddOns` ([#63](https://github.com/eulerror/TankadinForever/issues/63))
- Drag the panel wherever you like, and it stays there ([#15](https://github.com/eulerror/TankadinForever/issues/15))
- A panel with your miss, dodge, parry and block, measured against your target's level ([#14](https://github.com/eulerror/TankadinForever/issues/14))

## [0.1.0] - 2026-12-30

### Added

- Your settings are saved between sessions ([#2](https://github.com/eulerror/TankadinForever/issues/2))
- The addon loads on paladins, and stays asleep on everyone else ([#1](https://github.com/eulerror/TankadinForever/issues/1))

[Unreleased]: https://github.com/eulerror/TankadinForever/compare/v0.7.0...HEAD
[0.7.0]: https://github.com/eulerror/TankadinForever/compare/v0.6.0...v0.7.0
[0.6.0]: https://github.com/eulerror/TankadinForever/compare/v0.5.0...v0.6.0
[0.5.0]: https://github.com/eulerror/TankadinForever/compare/v0.4.0...v0.5.0
[0.4.0]: https://github.com/eulerror/TankadinForever/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/eulerror/TankadinForever/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/eulerror/TankadinForever/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/eulerror/TankadinForever/releases/tag/v0.1.0
