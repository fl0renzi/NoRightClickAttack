# No Right-Click Attack

Right-click over an attackable unit turns the camera instead of targeting and
auto-attacking that unit. Friendly players, NPCs, corpses and empty ground keep
the game's own right-click, so looting, unit menus and NPC interaction all work
normally.

- **Enemies only by default** (`[@mouseover,exists,harm,nodead]`): right-click
  never targets or attacks a hostile or neutral mob, in or out of combat.
  Vendors, quest givers, friendly players and corpses always behave normally.
- `/nrca combat on` also blocks friendly units while in combat.
- `/nrca all` blocks every living unit at all times; NPCs then need the interact
  key.

A port of the Midnight addon **RightClickBlocker**, which began as the
**MouselookStop - Disable Right Click Targeting** WeakAura
([wago.io/pXEazW1cq](https://wago.io/pXEazW1cq)). The credit stays with the
original authors.

## Install

Copy this whole folder into:

```
World of Warcraft\_forever_\Interface\AddOns\NoRightClickAttack
```

The folder name must match the `.toc` file name. Targets World of Warcraft:
Forever, interface `16001`.

## Commands

| Command | What it does |
|---|---|
| `/nrca` | show the current setting |
| `/nrca on` / `/nrca off` | turn the blocker on or off |
| `/nrca toggle` | flip it |
| `/nrca enemies` | only block attackable units (default: no right-click attack) |
| `/nrca combat on` / `/nrca combat off` | also block friendly units while in combat |
| `/nrca all` | block every living unit at all times |
| `/nrca help` | the command list |

`/norightclickattack` works as the long form.

Changes made during combat take effect when combat ends, because a secure
binding cannot be moved mid-fight.

## Behaviour notes

- Only attackable living units (`harm,nodead`) are intercepted by default:
  right-clicking a hostile or neutral mob turns the camera instead of targeting
  it and starting auto-attack.
- Friendly players, vendors, quest givers and corpses are left to the game in
  and out of combat, so menus, NPC windows and looting work normally.
- Left-click targeting and your action buttons are untouched.
- Mouselook is started on the press and stopped on the release, exactly like
  holding the right button on empty ground.
- The addon does not touch the world frame or any Blizzard frame; it only owns
  an override binding for `BUTTON2` while a matching unit is under the cursor.
