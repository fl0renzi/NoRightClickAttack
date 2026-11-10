-- NoRightClickAttack - NoRightClickAttack.lua
-- Over an attackable unit (or any living unit in combat, if combat mode is on),
-- the right mouse button turns the camera instead of targeting and attacking
-- that unit. Friendly players, NPCs, corpses and empty ground keep the game's
-- own right-click, so looting, unit menus and NPC interaction all keep working.
--
-- Ported from the Midnight addon RightClickBlocker, which began as the
-- "MouselookStop - Disable Right Click Targeting" WeakAura
-- (https://wago.io/pXEazW1cq). The technique is that aura's: a secure state
-- driver watches the mouseover unit, and while one matches it override-binds
-- BUTTON2 to a hidden button that starts and stops mouselook. Nothing here
-- touches the world frame or any Blizzard code.
--
-- By default only attackable units (@mouseover,exists,harm,nodead) are
-- intercepted, so right-click never targets or attacks a mob, while friendly
-- players, vendors, quest givers and corpses behave normally in and out of
-- combat. /nrca combat on also blocks friendly units while in combat;
-- /nrca all blocks every living unit at all times.
--
-- Cost: one state driver, one hidden button and one event. No OnUpdate, no
-- hooks, no XML, no libraries, and no per-frame work beyond what the game's
-- own SecureStateDriverManager already does for every addon.

local addonName, ns = ...

--------------------------------------------------------------------------------
-- Client gate
--------------------------------------------------------------------------------
-- This addon targets World of Warcraft: Forever, whose toc is 16001. On any
-- other client it stays inert, so it can sit in a shared AddOns folder and do
-- nothing on Retail or Classic. It fails open when the interface number
-- cannot be read, so a healthy client is never blocked.

local FOREVER_INTERFACE = 16001

local iface = select(4, GetBuildInfo())
if type(iface) == "number" and iface ~= FOREVER_INTERFACE then
    print(("NoRightClickAttack targets WoW Forever (interface %d) and is disabled on this client (interface %d).")
        :format(FOREVER_INTERFACE, iface))
    return
end

--------------------------------------------------------------------------------
-- Constants
--------------------------------------------------------------------------------

-- The name the secure handler knows the button by. Both are globals, as the
-- restricted environment can only find frames by name.
local HANDLER_NAME = "NRCA_MouseoverBlocker"
local BUTTON_NAME  = "NRCA_MouselookButton"

-- Every living unit. `nodead` leaves corpses to the game, so a right-click on
-- a lootable body still loots in every mode; the addon is about living units.
local MOUSEOVER = "@mouseover,exists,nodead"

-- Narrowed to what a right-click could attack. `harm` is the macro conditional
-- for "attackable by the player": it covers hostile and neutral mobs, and it
-- is false for friendly players and friendly NPCs.
local ATTACKABLE = "@mouseover,exists,harm,nodead"

--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------

local function Print(text)
    print("|cffffd200NoRightClickAttack:|r " .. text)
end

--------------------------------------------------------------------------------
-- Settings
--------------------------------------------------------------------------------
-- Account-wide, like BeastXP's: the Forever client writes a per-character
-- SavedVariables file but never loads it back, so defaults are applied fresh
-- at every login and the values are kept live for the session.

local DEFAULTS = {
    enabled = true,      -- false leaves the game's right-click alone
    combatOnly = false,  -- true also blocks friendly units while in combat
    blockAll = false,    -- true blocks every living unit at all times
}

-- Bumped when a default changes. 4 is the enemies-only default (no right-click
-- attack, while friendly units and corpses keep normal right-click everywhere).
local SETTINGS_VERSION = 4

local db

local function InitDB()
    if type(NoRightClickAttackDB) ~= "table" then NoRightClickAttackDB = {} end
    db = NoRightClickAttackDB

    for key, value in pairs(DEFAULTS) do
        if type(db[key]) ~= type(value) then db[key] = value end
    end

    if db.version ~= SETTINGS_VERSION then
        db.version = SETTINGS_VERSION
        db.combatOnly = false
        db.blockAll = false
    end
end

--------------------------------------------------------------------------------
-- The secure side
--------------------------------------------------------------------------------
-- A macro conditional is evaluated by the game's own secure state driver
-- manager, so the binding can change in combat where /setbinding may not run.
-- The handler below runs in the restricted environment: only code there is
-- allowed to move an override binding while the player is in combat.

local handler       -- the SecureHandlerStateTemplate frame
local applyPending  -- a settings change that had to wait for combat to end

-- What the driver should resolve to right now. `0` clears the binding.
-- Default (enemies only): only attackable living units (`harm,nodead`) are
-- intercepted, so right-click never targets or attacks a mob, while friendly
-- players, NPCs and corpses always behave normally.
-- Combat mode (`combatOnly`): in combat every living unit is blocked; out of
-- combat only attackable units are.
-- All mode (`blockAll`): every living unit is blocked at all times.
local function DriverCondition()
    if not db.enabled then return "0" end

    if db.blockAll then
        return "[" .. MOUSEOVER .. "]1;0"
    end
    if db.combatOnly then
        return "[combat," .. MOUSEOVER .. "]1;[" .. ATTACKABLE .. "]1;0"
    end
    return "[" .. ATTACKABLE .. "]1;0"
end

-- Registers the driver, or defers it to PLAYER_REGEN_ENABLED. A secure frame's
-- attributes and bindings may not be changed by normal Lua during combat, and
-- the driver manager writes exactly those. Returns true when it applied now.
local function ApplyDriver()
    if not handler then return true end

    if InCombatLockdown() then
        applyPending = true
        return false
    end

    applyPending = false
    RegisterStateDriver(handler, "mouseunitexist", DriverCondition())
    return true
end

-- Builds the two frames the driver needs. Done once, at login, out of combat.
local function BuildSecureFrames()
    -- The button the binding clicks. It is never shown: an override binding
    -- delivers the click to it anyway, exactly as the WeakAura and the
    -- Midnight addon did. With no size and no anchor it is invisible.
    local button = CreateFrame("Button", BUTTON_NAME)
    button:RegisterForClicks("AnyDown", "AnyUp")
    button:SetScript("OnClick", function(_, mouseButton, down)
        if mouseButton ~= "RightButton" then return end

        -- The camera calls are plain, not protected, so they are allowed in
        -- combat. They are still pcall'd: a client bug in MouselookStart over
        -- certain frames must not break the click or print an error.
        if down then
            if type(MouselookStart) == "function" then pcall(MouselookStart) end
        else
            if type(MouselookStop) == "function" then pcall(MouselookStop) end
        end
    end)

    -- The secure frame. Its only job is to own the override binding.
    local frame = CreateFrame("Frame", HANDLER_NAME, UIParent, "SecureHandlerStateTemplate")
    frame:SetAttribute("_onstate-mouseunitexist", [[
        if newstate == 1 then
            self:SetBindingClick(1, "BUTTON2", "NRCA_MouselookButton")
        else
            self:ClearBindings()
        end
    ]])

    return frame
end

--------------------------------------------------------------------------------
-- Reporting
--------------------------------------------------------------------------------

local function Report()
    if not db.enabled then
        Print("off: right-click behaves exactly as the game does it.")
    elseif db.blockAll then
        Print("on, all units: right-click over any living unit only moves the camera; NPCs and friendly players need the interact key.")
    elseif db.combatOnly then
        Print("on, combat + enemies: in combat every living unit is blocked; out of combat only attackable units are. Friendly NPCs, players and corpses work out of combat.")
    else
        Print("on, enemies only: right-click on attackable units only moves the camera (no right-click attack). Friendly players, NPCs and corpses work normally.")
    end
end

local function ApplyAndReport()
    local immediate = ApplyDriver()
    Report()
    if not immediate then
        Print("the change takes effect when combat ends.")
    end
end

--------------------------------------------------------------------------------
-- Slash command
--------------------------------------------------------------------------------

local HELP = {
    "/nrca - the current setting",
    "/nrca on | off - turn the blocker on or off",
    "/nrca toggle - flip it",
    "/nrca enemies - only block attackable units (default: no right-click attack)",
    "/nrca combat on | off - also block friendly units while in combat",
    "/nrca all - block every living unit at all times",
    "/nrca help - this list",
}

SLASH_NORIGHTCLICKATTACK1 = "/nrca"
SLASH_NORIGHTCLICKATTACK2 = "/norightclickattack"
SlashCmdList["NORIGHTCLICKATTACK"] = function(msg)
    if not db then return end -- before PLAYER_LOGIN

    local command, word = strtrim(msg or ""):lower():match("^(%S*)%s*(.-)$")

    if command == "" or command == "status" then
        Report()
    elseif command == "on" or command == "off" then
        db.enabled = command == "on"
        ApplyAndReport()
    elseif command == "toggle" then
        db.enabled = not db.enabled
        ApplyAndReport()
    elseif command == "enemies" then
        db.enabled = true
        db.combatOnly = false
        db.blockAll = false
        ApplyAndReport()
    elseif command == "all" then
        db.enabled = true
        db.combatOnly = false
        db.blockAll = true
        ApplyAndReport()
    elseif command == "combat" then
        if word == "on" or word == "off" then
            db.enabled = true
            db.blockAll = false
            db.combatOnly = word == "on"
            ApplyAndReport()
        else
            Print("use /nrca combat on or /nrca combat off.")
        end
    elseif command == "help" then
        for _, line in ipairs(HELP) do print(line) end
    else
        Print(("unknown command '%s'. /nrca help."):format(command))
    end
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")

events:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")

        if type(_G.MouselookStart) ~= "function" or type(_G.MouselookStop) ~= "function" then
            Print("this client has no mouselook API, so the addon stays off.")
            return
        end

        InitDB()

        if type(RegisterStateDriver) ~= "function" then
            Print("this client has no state driver, so the addon stays off.")
            return
        end

        handler = BuildSecureFrames()

        -- The client's driver manager deliberately ignores mouseover because
        -- it changes so often. Registering it here turns each change into an
        -- immediate rescan instead of waiting for the 0.2s throttle; without
        -- it a right-click just after entering a unit could still target it.
        if SecureStateDriverManager and SecureStateDriverManager.RegisterEvent then
            SecureStateDriverManager:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
        end

        ApplyDriver()
        Print("loaded: right-click on attackable units only moves the camera (no right-click attack). /nrca for options.")

    elseif event == "PLAYER_REGEN_ENABLED" then
        if applyPending then ApplyDriver() end
    end
end)
