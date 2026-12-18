-- DmToggle.lua: /dmtoggle - Damage Meter, Bars, Cooldown Manager and Quest tracker toggles
-- (split from Amelie.lua, original lines 254-410)
local addonName, ns = ...

-- ============================================================================
-- 5. /dmtoggle — Damage Meter (Normal) | Bars (Shift) | CDM (Ctrl) | Quests (Alt)
-- ============================================================================
local qtHooked = false

local function SetTrackerState(tracker, hidden)
    if hidden then
        tracker:SetAlpha(0)
        if not InCombatLockdown() then
            tracker:EnableMouse(false)
            tracker:SetScale(0.0001)
        end
    else
        tracker:SetAlpha(1)
        if not InCombatLockdown() then
            tracker:SetScale(1)
            tracker:EnableMouse(true)
            tracker:Show()
        end
    end
end

local function ApplyQuestTrackerVisibility()
    local tracker = ObjectiveTrackerFrame
    if not tracker then return end

    if not qtHooked then
        qtHooked = true
        hooksecurefunc(tracker, "Show", function(self)
            if AmelieDB and AmelieDB.hideQuestTracker then
                SetTrackerState(self, true)
            end
        end)
        hooksecurefunc(tracker, "SetShown", function(self, shown)
            if shown and AmelieDB and AmelieDB.hideQuestTracker then
                SetTrackerState(self, true)
            end
        end)
        hooksecurefunc(tracker, "SetAlpha", function(self, alpha)
            if alpha > 0 and AmelieDB and AmelieDB.hideQuestTracker then
                self:SetAlpha(0)
            end
        end)
    end

    local shouldHide = AmelieDB and AmelieDB.hideQuestTracker
    SetTrackerState(tracker, shouldHide)
end
ns.ApplyQuestTrackerVisibility = ApplyQuestTrackerVisibility

local qtAutoKeeper = CreateFrame("Frame")
qtAutoKeeper:RegisterEvent("PLAYER_LOGIN")
qtAutoKeeper:RegisterEvent("PLAYER_ENTERING_WORLD")
qtAutoKeeper:RegisterEvent("PLAYER_REGEN_ENABLED")
qtAutoKeeper:SetScript("OnEvent", function()
    ApplyQuestTrackerVisibility()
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
    if ns.ToggleAmelieDamageMeter then
        ns.ToggleAmelieDamageMeter()
    end
end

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
