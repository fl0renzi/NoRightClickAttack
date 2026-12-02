# No Right-Click Attack

World of Warcraft addon that blocks accidental right-click attacks and wrong-target pulls. Right-clicking over an attackable enemy turns the camera instead of targeting or starting auto-attack, while friendly NPCs, vendors, quest givers, friendly players, corpses/looting, UI frames, and empty ground all keep WoW's native right-click behavior.

## Features

- **Blocks right-click attack on enemies by default (`[@mouseover,exists,harm,nodead]`):** Never accidentally target or auto-attack the wrong hostile or neutral mob when turning the camera — including while holding `Shift`, `Ctrl`, or `Alt` for combat keybinds.
- **Nothing else changed:** Friendly NPCs, vendors, quest givers, friendly players, corpses/looting, bags, action bars, unit frames, and empty ground (including Left+Right-Click movement) all work natively.
- **No stuck mouselook:** Watches `IsMouseButtonDown("RightButton")` and `GLOBAL_MOUSE_UP` while mouselook is active so releasing right-click always exits mouselook cleanly even if `@mouseover` clears mid-drag.
- **Combat-safe settings:** Changes made during combat are queued and applied automatically when combat ends.

## Slash Commands

Use `/nrca` or `/norightclickattack`:

| Command | What it does |
|---|---|
| `/nrca` | Show the current setting |
| `/nrca on` / `/nrca off` | Turn the blocker on or off |
| `/nrca toggle` | Flip enabled state |
| `/nrca enemies` | Block attackable units only *(default)* |
| `/nrca combat on` / `/nrca combat off` | Also block friendly units while in combat (prevents target swaps mid-fight while keeping NPCs working out of combat) |
| `/nrca all` | Block every living unit at all times (corpses stay lootable) |
| `/nrca help` | Show the command list |

## Installation

Download the latest zip from [Releases](https://github.com/fl0renzi/NoRightClickAttack/releases) and extract the `NoRightClickAttack` folder into your `World of Warcraft\_forever_\Interface\AddOns\` directory (targets World of Warcraft: Forever, interface `16001`).

## Credits

Built on the secure state-driver mouselook technique popularized by the **MouselookStop - Disable Right Click Targeting** WeakAura ([wago.io/pXEazW1cq](https://wago.io/pXEazW1cq)) and consolidated from **RightClickBlocker**.
