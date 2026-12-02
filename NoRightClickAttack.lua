-- NoRightClickAttack: Blocks accidental right-click attacks and wrong-target
-- pulls on enemies while keeping camera turning, NPCs, looting, and UI untouched.
--
-- By default only attackable living units (@mouseover,exists,harm,nodead) are
-- intercepted, so right-clicking a hostile or neutral mob turns the camera
-- instead of targeting or starting auto-attack. Friendly NPCs, vendors, quest
-- givers, friendly players, corpses, and empty ground all keep WoW's native
-- right-click behavior.

local addonName = ...
addonName = addonName or "NoRightClickAttack"

local HANDLER_NAME = "NRCA_MouseoverBlocker"
local BUTTON_NAME  = "NRCA_MouselookButton"

local MOUSEOVER  = "@mouseover,exists,nodead"
local ATTACKABLE = "@mouseover,exists,harm,nodead"

local DEFAULTS = {
    enabled = true,
    combatOnly = false,
    blockAll = false,
}

local SETTINGS_VERSION = 4

local db
local handler
local mlookButton
local mouselookActive = false
local applyPending = false
local mouseoverEventRegistered = false

local eventFrame = CreateFrame("Frame")

local function Print(text)
    print("|cffffd200" .. addonName .. ":|r " .. text)
end

local function stopMouselook()
    mouselookActive = false
    if mlookButton then
        mlookButton:SetScript("OnUpdate", nil)
    end
    if IsMouselooking() then
        pcall(MouselookStop)
    end
end

local function watchMouselookRelease(self)
    if not mouselookActive then
        self:SetScript("OnUpdate", nil)
        return
    end
    if not IsMouseButtonDown("RightButton") then
        stopMouselook()
    end
end

local function InitDB()
    if type(NoRightClickAttackDB) ~= "table" then
        NoRightClickAttackDB = {}
    end
    db = NoRightClickAttackDB

    for key, value in pairs(DEFAULTS) do
        if type(db[key]) ~= type(value) then
            db[key] = value
        end
    end

    if db.version ~= SETTINGS_VERSION then
        db.version = SETTINGS_VERSION
        db.combatOnly = false
        db.blockAll = false
    end
end

local function DriverCondition()
    if not db.enabled then
        return "0"
    end
    if db.blockAll then
        return "[" .. MOUSEOVER .. "]1;0"
    end
    if db.combatOnly then
        return "[combat," .. MOUSEOVER .. "]1;[" .. ATTACKABLE .. "]1;0"
    end
    return "[" .. ATTACKABLE .. "]1;0"
end

local function EnsureFrames()
    if not mlookButton then
        mlookButton = CreateFrame("Button", BUTTON_NAME)
        mlookButton:RegisterForClicks("AnyDown", "AnyUp")
        mlookButton:SetScript("OnClick", function(self, _, down)
            if down then
                mouselookActive = true
                pcall(MouselookStart)
                self:SetScript("OnUpdate", watchMouselookRelease)
            else
                stopMouselook()
            end
        end)
    end

    if not handler then
        handler = CreateFrame("Frame", HANDLER_NAME, UIParent, "SecureHandlerStateTemplate")
        handler:SetAttribute("_onstate-mouseunitexist", [[
            if newstate == 1 then
                self:SetBindingClick(true, "BUTTON2", "NRCA_MouselookButton")
                self:SetBindingClick(true, "SHIFT-BUTTON2", "NRCA_MouselookButton")
                self:SetBindingClick(true, "CTRL-BUTTON2", "NRCA_MouselookButton")
                self:SetBindingClick(true, "ALT-BUTTON2", "NRCA_MouselookButton")
                self:SetBindingClick(true, "CTRL-SHIFT-BUTTON2", "NRCA_MouselookButton")
                self:SetBindingClick(true, "ALT-SHIFT-BUTTON2", "NRCA_MouselookButton")
                self:SetBindingClick(true, "ALT-CTRL-BUTTON2", "NRCA_MouselookButton")
                self:SetBindingClick(true, "ALT-CTRL-SHIFT-BUTTON2", "NRCA_MouselookButton")
            else
                self:ClearBindings()
            end
        ]])
    end
end

local function ApplyDriver()
    if InCombatLockdown() then
        applyPending = true
        return false
    end

    applyPending = false
    EnsureFrames()

    if db.enabled then
        if not mouseoverEventRegistered
            and SecureStateDriverManager and SecureStateDriverManager.RegisterEvent then
            SecureStateDriverManager:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
            mouseoverEventRegistered = true
        end
        RegisterStateDriver(handler, "mouseunitexist", DriverCondition())
    else
        UnregisterStateDriver(handler, "mouseunitexist")
        handler:SetAttribute("state-mouseunitexist", nil)
        ClearOverrideBindings(handler)
        if mouselookActive then
            stopMouselook()
        end
    end

    return true
end

local function Report()
    if not db.enabled then
        Print("off: right-click behaves normally everywhere.")
    elseif db.blockAll then
        Print("on (all): right-click over any living unit only turns the camera; corpses stay lootable.")
    elseif db.combatOnly then
        Print("on (combat + enemies): in combat all living units are blocked; out of combat only attackable enemies are blocked.")
    else
        Print("on (enemies): right-click on attackable units only turns the camera (no right-click attack). Friendly NPCs, players, and corpses work normally.")
    end
end

local function ApplyAndReport()
    local immediate = ApplyDriver()
    Report()
    if not immediate then
        Print("In combat; change queued and will apply when combat ends.")
    end
end

local HELP = {
    "/nrca — show current setting",
    "/nrca on | off | toggle — enable, disable, or flip",
    "/nrca enemies — block attackable units only (default)",
    "/nrca combat on | off — also block friendly units while in combat",
    "/nrca all — block every living unit at all times",
    "/nrca help — show this list",
}

SLASH_NORIGHTCLICKATTACK1 = "/nrca"
SLASH_NORIGHTCLICKATTACK2 = "/norightclickattack"

SlashCmdList["NORIGHTCLICKATTACK"] = function(msg)
    if not db then
        InitDB()
    end

    local command, word = strtrim(msg or ""):lower():match("^(%S*)%s*(.-)$")

    if command == "" or command == "status" then
        Report()
    elseif command == "on" or command == "off" then
        db.enabled = (command == "on")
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
        if word == "" or word == "on" or word == "off" then
            db.enabled = true
            db.blockAll = false
            db.combatOnly = (word ~= "off")
            ApplyAndReport()
        else
            Print("Use /nrca combat on or /nrca combat off.")
        end
    elseif command == "help" then
        for _, line in ipairs(HELP) do
            print("  " .. line)
        end
    else
        Print(("Unknown command '%s'. Type /nrca help."):format(command))
    end
end

eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:RegisterEvent("GLOBAL_MOUSE_UP")

eventFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        InitDB()
        self:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")

        if type(_G.MouselookStart) ~= "function" or type(_G.MouselookStop) ~= "function" then
            Print("This client has no mouselook API; addon stays off.")
            return
        end
        if type(RegisterStateDriver) ~= "function" then
            Print("This client has no state driver API; addon stays off.")
            return
        end

        if not db then
            InitDB()
        end

        ApplyDriver()
        Report()
    elseif event == "PLAYER_REGEN_ENABLED" then
        if applyPending then
            ApplyDriver()
            Report()
        end
    elseif event == "GLOBAL_MOUSE_UP" then
        if arg1 == "RightButton" and mouselookActive then
            stopMouselook()
        end
    end
end)
