-- BarsInit.lua: /ui and /kb slash commands, bar initialization, pet battle handling, secure Bar 4 binder
-- (split from Amelie.lua, original lines 3547-3763)
local addonName, ns = ...

-- Shared from earlier files (see ns exports)
local BAR_CONFIGS = ns.BAR_CONFIGS
local Amelie = ns.Amelie
local HideBlizzardActionBarsAndArt = ns.HideBlizzardActionBarsAndArt
local ApplyBar5Orientation = ns.ApplyBar5Orientation
local RefreshAllHotkeyTexts = ns.RefreshAllHotkeyTexts
local SetupAmeliePetBar = ns.SetupAmeliePetBar
local SetupBlizzardBagAndMenuMovers = ns.SetupBlizzardBagAndMenuMovers
local SetupExtraBossAndLFGMovers = ns.SetupExtraBossAndLFGMovers
local SetupCooldownViewerMovers = ns.SetupCooldownViewerMovers
local CreateAmelieBar = ns.CreateAmelieBar
local ApplySavedHolderPosition = ns.ApplySavedHolderPosition
local SetKeybindMode = ns.SetKeybindMode
-- Shared mutable state accessed as ns.<name> in this file: Amelie_ApplyBar4PageDriver, Amelie_UpdateBar4BinderDriver, ToggleAmelieUI, keybindMode

SLASH_AmelieUI1 = "/ui"
SlashCmdList["AmelieUI"] = ns.ToggleAmelieUI
SLASH_AmelieKB1 = "/kb"
SlashCmdList["AmelieKB"] = function()
SetKeybindMode(not ns.keybindMode)
end
local AmelieInitialized = false
local hiddenBlizzBarParent = CreateFrame("Frame")
hiddenBlizzBarParent:Hide()

local function DisableBlizzardActionButtons()
    if InCombatLockdown() then return end
    local barNames = {
        "MainActionBar",
        "MultiBarBottomLeft",
        "MultiBarBottomRight",
        "MultiBarRight",
        "MultiBarLeft",
        "MultiBar5",
        "MultiBar6",
        "MultiBar7",
        "OverrideActionBar",
    }
    local buttonPrefixes = {
        "ActionButton",
        "MultiBarBottomLeftButton",
        "MultiBarBottomRightButton",
        "MultiBarRightButton",
        "MultiBarLeftButton",
        "MultiBar5Button",
        "MultiBar6Button",
        "MultiBar7Button",
        "OverrideActionBarButton",
    }
    for _, barName in ipairs(barNames) do
        local bar = _G[barName]
        if bar then
            bar:UnregisterAllEvents()
            bar:SetParent(hiddenBlizzBarParent)
            bar:SetAlpha(0)
            bar:Hide()
        end
    end
    for _, prefix in ipairs(buttonPrefixes) do
        for i = 1, 12 do
            local btn = _G[prefix .. i]
            if btn then
                btn:UnregisterAllEvents()
                if ActionBarButtonEventsFrame and ActionBarButtonEventsFrame.UnregisterFrame then
                    ActionBarButtonEventsFrame:UnregisterFrame(btn)
                end
                if ActionBarActionEventsFrame and ActionBarActionEventsFrame.UnregisterFrame then
                    ActionBarActionEventsFrame:UnregisterFrame(btn)
                end
            end
        end
    end
end



local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("PLAYER_LOGIN")
initFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
initFrame:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
initFrame:RegisterEvent("UPDATE_BINDINGS")
initFrame:RegisterEvent("ADDON_LOADED")
initFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "PLAYER_LOGIN" then
        DisableBlizzardActionButtons()
        return
    end
        if event == "ADDON_LOADED" and arg1 == "Blizzard_CooldownViewer" then
        SetupCooldownViewerMovers()
        return
    end
    if event == "PLAYER_SPECIALIZATION_CHANGED" then
        if AmelieInitialized and not InCombatLockdown() then
            for _, cfg in ipairs(BAR_CONFIGS) do
                if Amelie[cfg.id] then
                    ApplySavedHolderPosition(Amelie[cfg.id], cfg)
                end
            end
        end
        return
    end
if event == "PLAYER_ENTERING_WORLD" then

if AmelieInitialized then
if not InCombatLockdown() then
for _, cfg in ipairs(BAR_CONFIGS) do
if Amelie[cfg.id] then
ApplySavedHolderPosition(Amelie[cfg.id], cfg)
end
end
end
return
end
AmelieInitialized = true

LoadBindings(1)
HideBlizzardActionBarsAndArt()
for _, cfg in ipairs(BAR_CONFIGS) do
CreateAmelieBar(cfg)
end
DisableBlizzardActionButtons()
local bar4 = Amelie[4]
if Amelie[4] and ns.Amelie_ApplyBar4PageDriver then
  ns.Amelie_ApplyBar4PageDriver(Amelie[4])
end
ApplyBar5Orientation()
SetupAmeliePetBar()
SetupBlizzardBagAndMenuMovers()
SetupExtraBossAndLFGMovers()
SetupCooldownViewerMovers()
C_Timer.After(0.5, SetupCooldownViewerMovers)

for _, id in ipairs({ 1, 5, 6 }) do
    if Amelie[id] then
        RegisterStateDriver(Amelie[id], "visibility", "[petbattle][vehicleui][overridebar][possessbar] hide; show")
    end
end
local specialUIFix = CreateFrame("Frame")
specialUIFix:RegisterEvent("PET_BATTLE_OPENING_START")
specialUIFix:RegisterEvent("PET_BATTLE_CLOSE")
specialUIFix:RegisterEvent("UPDATE_OVERRIDE_ACTIONBAR")
specialUIFix:RegisterEvent("UNIT_ENTERED_VEHICLE")
specialUIFix:RegisterEvent("UNIT_EXITED_VEHICLE")
specialUIFix:SetScript("OnEvent", function(_, event)
    local inPetBattle = (event == "PET_BATTLE_OPENING_START")
        or (event ~= "PET_BATTLE_CLOSE" and C_PetBattles and C_PetBattles.IsInBattle())

    -- 1. Hide Micro Menu in Pet Battles
    local petMicroHolder = PetBattleFrame and PetBattleFrame.BottomFrame and PetBattleFrame.BottomFrame.MicroButtonFrame
    for _, frame in ipairs({ petMicroHolder, MicroMenuContainer, MicroMenu }) do
        if frame then
            if not frame._AmeliePetHooked then
                frame._AmeliePetHooked = true
                hooksecurefunc(frame, "Show", function(self)
                    if C_PetBattles and C_PetBattles.IsInBattle() then
                        self:Hide()
                    end
                end)
            end
            if inPetBattle then
                frame:Hide()
            end
        end
    end
    if not inPetBattle and event == "PET_BATTLE_CLOSE" and Amelie["menu"] then
        local menuContainer = MicroMenuContainer or MicroMenu
        if menuContainer then
            menuContainer:SetParent(Amelie["menu"])
            menuContainer:ClearAllPoints()
            menuContainer:SetPoint("CENTER", Amelie["menu"], "CENTER", 0, 0)
            menuContainer:Show()
        end
    end

    -- 2. Bars 2-4 auto-hide & auto-return in Pet Battles, Vehicles & Possess bars
    if InCombatLockdown() then return end
    local inSpecial = inPetBattle
        or (HasOverrideActionBar and HasOverrideActionBar())
        or (HasVehicleActionBar and HasVehicleActionBar())
        or (UnitHasVehicleUI and UnitHasVehicleUI("player"))
        or (IsPossessBarVisible and IsPossessBarVisible())

    for _, id in ipairs({ 2, 3, 4 }) do
        local bar = Amelie[id]
        if bar then
            if inSpecial then
                bar:Hide()
            elseif not (AmelieDB and AmelieDB.hideToggleBars) then
                bar:Show()
            end
        end
    end
end)
-- 3. Bar 4 (1-6) Keybind Mirroring -> Skyriding / Stance / Stealth (Only when enabled in /ui)
local secureBar4Binder = CreateFrame("Frame", "AmelieSecureBar4Binder", UIParent, "SecureHandlerStateTemplate")

local function GetBar4Keys(slot)
    local needle = "AmelieBar4Button" .. slot
    local keys, seen = {}, {}
    for _, k in ipairs({ "1", "2", "3", "4", "5", "6", "Q", "E", "R", "T", "F", "G", "Z", "X", "C", "V" }) do
        local a1 = GetBindingAction(k) or ""
        local a2 = GetBindingAction(k, true) or ""
        if (a1:find(needle, 1, true) or a2:find(needle, 1, true)) and not seen[k] then
            seen[k] = true
            table.insert(keys, k)
        end
    end
    return keys
end

local function RefreshSecureBar4Bindings()
    if InCombatLockdown() then return end
    local bindStr = ""
    for i = 1, 6 do
        for _, key in ipairs(GetBar4Keys(i)) do
            bindStr = bindStr .. key .. "=ACTIONBUTTON" .. i .. ";"
        end
    end
    secureBar4Binder:SetAttribute("specialBinds", bindStr)
    if secureBar4Binder:GetAttribute("state-mode") == "special" then
        ClearOverrideBindings(secureBar4Binder)
        for i = 1, 6 do
            for _, key in ipairs(GetBar4Keys(i)) do
                SetOverrideBinding(secureBar4Binder, true, key, "ACTIONBUTTON" .. i)
            end
        end
    end
end

secureBar4Binder:SetAttribute("_onstate-mode", [[
    self:ClearBindings()
    if newstate == "special" then
        local list = self:GetAttribute("specialBinds")
        while list and list ~= "" do
            local entry, rest = strmatch(list, "^([^;]+);(.*)$")
            if not entry then break end
            list = rest
            local key, action = strmatch(entry, "^([^=]+)=(.+)$")
            if key and action then
                self:SetBinding(true, key, action)
            end
        end
    end
]])

local function UpdateBar4BinderDriver()
    if InCombatLockdown() or not secureBar4Binder then return end
    local sky = AmelieDB and AmelieDB.bar4SkyridingPaging
    local stance = AmelieDB and AmelieDB.bar4StancePaging

    if sky and stance then
        secureBar4Binder._hasDriver = true
        RegisterStateDriver(secureBar4Binder, "mode", "[bonusbar:5][shapeshift][bonusbar:1][bonusbar:2][bonusbar:3][bonusbar:4] special; normal")
    elseif sky then
        secureBar4Binder._hasDriver = true
        RegisterStateDriver(secureBar4Binder, "mode", "[bonusbar:5] special; normal")
    elseif stance then
        secureBar4Binder._hasDriver = true
        RegisterStateDriver(secureBar4Binder, "mode", "[shapeshift][bonusbar:1][bonusbar:2][bonusbar:3][bonusbar:4] special; normal")
    elseif secureBar4Binder._hasDriver then
        secureBar4Binder._hasDriver = false
        UnregisterStateDriver(secureBar4Binder, "mode")
        secureBar4Binder:SetAttribute("state-mode", "normal")
        ClearOverrideBindings(secureBar4Binder)
    end
end
ns.Amelie_UpdateBar4BinderDriver = UpdateBar4BinderDriver

RefreshSecureBar4Bindings()
C_Timer.After(0.5, RefreshSecureBar4Bindings)
UpdateBar4BinderDriver()

secureBar4Binder:RegisterEvent("UPDATE_BINDINGS")
secureBar4Binder:SetScript("OnEvent", function()
    C_Timer.After(0.05, RefreshSecureBar4Bindings)
end)
RefreshAllHotkeyTexts()
end
end)
