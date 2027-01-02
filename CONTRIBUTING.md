# Want to help?

Nice, the more the merrier. You don't have to write code: telling me a number looks off is just as useful.

## A number looks wrong

[Open an issue](https://github.com/eulerror/TankadinForever/issues/new) with as much of this as you have:

- A screenshot with the panel and your character sheet in it
- What `/tkd debug` says. Type it in the chat while the number looks wrong. It tells me your version, your level and talents, who you're measured against, and what the game is hiding.
- What you expected to see, and why

**Please don't attach a raw combat log.** It has the names of everyone who was around you, and they didn't sign up for that. If a line or two matters, paste those with the names taken out.

## You want to change something

For anything bigger than a small fix, open an issue first. It'd be a shame if you spent an evening on something that's already half done.

Then fork the repo, make a branch, and put your copy in your `AddOns` folder. The [README](README.md#installing-it-by-hand) shows how, just use your fork's address. In game, `/reload` picks up most changes. If you touched the `.toc`, restart WoW.

### Things to know about Forever

- It isn't Classic, and it isn't Burning Crusade. Spells and functions you'd expect can be missing or work differently, so check in game before you count on one.
- When you use a new WoW function, add it to the list in `.luacheckrc`.
- When you add a file, list it in the `.toc`, or WoW won't load it.
- Don't rename a setting or `TankadinDB`. Players would lose what they've set up.

### Before you open a PR

Run these three from the project folder:

```shell
busted
stylua .
luacheck .
```

[busted](https://lunarmodules.github.io/busted/) runs the tests and needs Lua 5.1, the version WoW uses. [StyLua](https://github.com/JohnnyMorganz/StyLua/releases) tidies up the formatting. [luacheck](https://github.com/lunarmodules/luacheck/releases) looks for typos and other slips.

On Arch Linux, this gets you all of them:

```shell
sudo pacman -S busted lua51-busted stylua luacheck
```

On Windows, busted takes some work to set up. Feel free to skip it, since the PR runs the same checks for you.

### The PR itself

- One change per PR. Two small ones are easier to look at than one big one.
- Say what it changes and why, and what you tried in game.
- If you change how a number is worked out, add a test for it, and put the formula and where it comes from on the [combat rules page](docs/combat-rules.md).
- If players will notice it, add a line under `[Unreleased]` in the [changelog](CHANGELOG.md).

If it's your first PR here, the checks wait until I've had a look. After that they run on their own, and all of them have to be green before it can go in.

Thanks for helping out. May your blocks be many and your healers awake.
