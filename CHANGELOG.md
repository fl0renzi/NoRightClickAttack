# NoRightClickAttack

## 1.0.2

- Target World of Warcraft: Forever (`16001` / `1.60.1`) only.

## 1.0.1

- Add CurseForge project metadata (`X-Curse-Project-ID`), in-game addon icon (`IconTexture`), MIT `LICENSE`, and automated CurseForge publishing.

## 1.0.0

- Block right-click targeting and auto-attacking on living attackable units (`[@mouseover,exists,harm,nodead]`) by redirecting right-click to camera mouselook while leaving friendly NPCs, players, corpses/looting, UI frames, and empty ground untouched.
- Fix `OnClick` button handling so `SetBindingClick` clicks always trigger `MouselookStart()` / `MouselookStop()` reliably.
- Bind `BUTTON2` and `SHIFT` / `CTRL` / `ALT` modifier combinations while hovering a matching unit so holding combat modifier keys cannot sneak a right-click attack through.
- Add `IsMouseButtonDown("RightButton")` + `GLOBAL_MOUSE_UP` safeguard so mouselook never gets stuck if `@mouseover` clears mid-drag.
- Add `/nrca` (`/norightclickattack`) commands with `enemies` (default), `combat on|off`, and `all` modes, plus combat-safe deferred updates.
- Support WoW Forever (`16001`), Classic, and Retail interface versions.
