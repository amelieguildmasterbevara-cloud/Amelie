-- DmToggle.lua: /dmtoggle - Damage Meter, Bars, Cooldown Manager and Quest tracker toggles
-- (split from Amelie.lua, original lines 254-410)
local addonName, ns = ...

-- ============================================================================
-- 5. /dmtoggle — Damage Meter (Normal) | Bars (Shift) | CDM (Ctrl) | Quests (Alt)
-- ============================================================================
local qtHooked = false

local function ApplyQuestTrackerVisibility()
    local tracker = ObjectiveTrackerFrame
    if not tracker then return end

    if not qtHooked then
        qtHooked = true
        tracker:HookScript("OnShow", function(self)
            if AmelieDB and AmelieDB.hideQuestTracker and not InCombatLockdown() then
                self:Hide()
            end
        end)
        hooksecurefunc(tracker, "SetShown", function(self, shown)
            if shown and AmelieDB and AmelieDB.hideQuestTracker and not InCombatLockdown() then
                self:Hide()
            end
        end)
        if tracker.Update then
            hooksecurefunc(tracker, "Update", function(self)
                if AmelieDB and AmelieDB.hideQuestTracker and not InCombatLockdown() then
                    self:Hide()
                end
            end)
        end
    end

    if InCombatLockdown() then return end

    if AmelieDB and AmelieDB.hideQuestTracker then
        tracker:Hide()
    else
        tracker:Show()
    end
end
ns.ApplyQuestTrackerVisibility = ApplyQuestTrackerVisibility

local qtAutoKeeper = CreateFrame("Frame")
qtAutoKeeper:RegisterEvent("PLAYER_LOGIN")
qtAutoKeeper:RegisterEvent("PLAYER_ENTERING_WORLD")
qtAutoKeeper:RegisterEvent("ZONE_CHANGED_NEW_AREA")
qtAutoKeeper:RegisterEvent("QUEST_LOG_UPDATE")
qtAutoKeeper:RegisterEvent("PLAYER_REGEN_ENABLED")
qtAutoKeeper:SetScript("OnEvent", function()
    if AmelieDB and AmelieDB.hideQuestTracker then
        ApplyQuestTrackerVisibility()
        C_Timer.After(0.2, ApplyQuestTrackerVisibility)
    end
end)

local function ApplyCooldownManagerVisibility()
    local hidden = AmelieDB and AmelieDB.hideCooldownManager or false
local viewers = {
"EssentialCooldownViewer",
"UtilityCooldownViewer",
"BuffIconCooldownViewer",
"BuffBarCooldownViewer",
}
for _, name in ipairs(viewers) do
local f = _G[name]
if f then
if not f.AmelieCDMHooked then
f:HookScript("OnShow", function(self)
if AmelieDB and AmelieDB.hideCooldownManager then
self:SetAlpha(0)
end
end)
f.AmelieCDMHooked = true
end
f:SetAlpha(hidden and 0 or 1)
end
end
if GetCVar("cooldownViewerEnabled") ~= nil then
SetCVar("cooldownViewerEnabled", hidden and "0" or "1")
end
end
ns.ApplyCooldownManagerVisibility = ApplyCooldownManagerVisibility
SLASH_DMTOGGLE1 = "/dmtoggle"
SlashCmdList["DMTOGGLE"] = function()
if IsControlKeyDown() then
if ns.ToggleTabPlayerOnly then
ns.ToggleTabPlayerOnly()
end
return
end
if IsAltKeyDown() then
if InCombatLockdown() then
print("|cffff0000Cannot toggle quest log while in combat!|r")
return
end
AmelieDB = AmelieDB or {}
AmelieDB.hideQuestTracker = not AmelieDB.hideQuestTracker
ApplyQuestTrackerVisibility()
local status = (not AmelieDB.hideQuestTracker) and "|cff00ff00[SHOWN]|r" or "|cffff3333[HIDDEN]|r"
print("|cffffd100[UI Toggle]|r Quest Tracker: " .. status)
return
end
if IsShiftKeyDown() then
if Amelie_ToggleActionBars then
Amelie_ToggleActionBars()
end
return
end
    AmelieDB = AmelieDB or {}
    local shouldHide = false
    if DamageMeter and DamageMeter:IsShown() then
        shouldHide = true
    elseif _G["DetailsBaseFrame1"] and _G["DetailsBaseFrame1"]:IsShown() then
        shouldHide = true
    end
    AmelieDB.hideDamageMeter = shouldHide

    local toggledAny = false

    if DamageMeter then
        toggledAny = true
        if shouldHide then
            DamageMeter:Hide()
        else
            DamageMeter:Show()
        end
    end

    if _G["DetailsBaseFrame1"] then
        toggledAny = true
        for i = 1, 10 do
            local f = _G["DetailsBaseFrame" .. i]
            if f then
                if shouldHide then f:Hide() else f:Show() end
            end
        end
        local status = shouldHide and "|cffff3333[OFF]|r" or "|cff00ff00[ON]|r"
        print("|cffffd100[UI Toggle]|r Details!: " .. status)
    end

    if not toggledAny then
        local current = GetCVarBool("damageMeterEnabled")
        SetCVar("damageMeterEnabled", current and "0" or "1")
    end
end

local dmKeeper = CreateFrame("Frame")
dmKeeper:RegisterEvent("PLAYER_ENTERING_WORLD")
dmKeeper:RegisterEvent("ZONE_CHANGED_NEW_AREA")
dmKeeper:SetScript("OnEvent", function()
    if not (AmelieDB and AmelieDB.hideDamageMeter) then return end
    local function EnforceHideDM()
        if not (AmelieDB and AmelieDB.hideDamageMeter) or InCombatLockdown() then return end
        if DamageMeter and DamageMeter:IsShown() then
            DamageMeter:Hide()
        end
        for i = 1, 10 do
            local f = _G["DetailsBaseFrame" .. i]
            if f and f:IsShown() then
                f:Hide()
            end
        end
    end
    EnforceHideDM()
    C_Timer.After(0.5, EnforceHideDM)
    C_Timer.After(1.5, EnforceHideDM)
end)
-- ============================================================================
-- 6. /tabtoggle (/tabpvp) — Toggle Tab between Enemy Players Only & All Enemies
-- ============================================================================
local function ApplyTabTargetMode()
    if InCombatLockdown() then return end
    local playerOnly = AmelieDB and AmelieDB.tabPlayerOnly or false
    if playerOnly then
        SetBinding("TAB", "TARGETNEARESTENEMYPLAYER")
    else
        SetBinding("TAB", "TARGETNEARESTENEMY")
    end
    SaveBindings(GetCurrentBindingSet())
end
ns.ApplyTabTargetMode = ApplyTabTargetMode

local function ToggleTabPlayerOnly()
    if InCombatLockdown() then
        print("|cffff0000Cannot toggle Tab target mode while in combat!|r")
        return
    end
    AmelieDB = AmelieDB or {}
    AmelieDB.tabPlayerOnly = not AmelieDB.tabPlayerOnly
    ApplyTabTargetMode()
    local status = AmelieDB.tabPlayerOnly and "|cff00ff00[ON]|r" or "|cffff3333[OFF]|r"
    print("|cffffd100[UI Toggle]|r PvP Tab Targeting: " .. status)
end
ns.ToggleTabPlayerOnly = ToggleTabPlayerOnly
_G.Amelie_ToggleTabPlayerOnly = ToggleTabPlayerOnly

SLASH_AmelieTABTOGGLE1 = "/tabtoggle"
SLASH_AmelieTABTOGGLE2 = "/tabpvp"
SlashCmdList["AmelieTABTOGGLE"] = function()
    ToggleTabPlayerOnly()
end

local tabKeeper = CreateFrame("Frame")
tabKeeper:RegisterEvent("PLAYER_LOGIN")
tabKeeper:RegisterEvent("PLAYER_REGEN_ENABLED")
tabKeeper:SetScript("OnEvent", function()
    if AmelieDB and AmelieDB.tabPlayerOnly ~= nil then
        ApplyTabTargetMode()
    end
end)
