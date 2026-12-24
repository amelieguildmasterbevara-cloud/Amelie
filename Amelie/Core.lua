-- ============================================================================
-- 1. Midnight (12.0+) Specialization API Compatibility Helpers
-- ============================================================================

local addonName, ns = ...
-- One-time settings migration from the old addon name (CMABDB -> AmelieDB).
-- Works if the old SavedVariables file was copied to Amelie.lua in WTF (see instructions).
if type(CMABDB) == "table" and (type(AmelieDB) ~= "table" or next(AmelieDB) == nil) then
    AmelieDB = CMABDB
end
CMABDB = nil
AmelieDB = AmelieDB or {}

local dbInitFrame = CreateFrame("Frame")
dbInitFrame:RegisterEvent("ADDON_LOADED")
dbInitFrame:SetScript("OnEvent", function(self, _, loadedAddon)
    if loadedAddon ~= addonName then return end
    self:UnregisterEvent("ADDON_LOADED")
    AmelieDB = AmelieDB or {}
    if AmelieDB.bar4StancePaging == nil then AmelieDB.bar4StancePaging = false end
    if AmelieDB.bar4SkyridingPaging == nil then AmelieDB.bar4SkyridingPaging = false end
    if AmelieDB.bar5Horizontal == nil then AmelieDB.bar5Horizontal = false end
    if AmelieDB.cdViewerEndCaps == nil then AmelieDB.cdViewerEndCaps = true end
    if AmelieDB.cdViewerCapStyle == nil then AmelieDB.cdViewerCapStyle = "AUTO" end
    if AmelieDB.hideButtonBG == nil then AmelieDB.hideButtonBG = true end
    if AmelieDB.autoSkipCinematics == nil then AmelieDB.autoSkipCinematics = true end
    if AmelieDB.autoQuestGossip == nil then AmelieDB.autoQuestGossip = true end
    if AmelieDB.autoGroupUtils == nil then AmelieDB.autoGroupUtils = true end
    if AmelieDB.autoTagAlong == nil then AmelieDB.autoTagAlong = true end
    if AmelieDB.thankBuffWhisper == nil then AmelieDB.thankBuffWhisper = true end
	if AmelieDB.tabPlayerOnly == nil then AmelieDB.tabPlayerOnly = false end
	if AmelieDB.friendlyArenaCellWidth == nil then AmelieDB.friendlyArenaCellWidth = 140 end
	if AmelieDB.friendlyArenaCellHeight == nil then AmelieDB.friendlyArenaCellHeight = 38 end
	if AmelieDB.showArenaCastBars == nil then AmelieDB.showArenaCastBars = true end
	if AmelieDB.arenaCastbarWidth == nil then AmelieDB.arenaCastbarWidth = 140 end
	if AmelieDB.arenaCastbarHeight == nil then AmelieDB.arenaCastbarHeight = 14 end
	if AmelieDB.nameplateCastbarWidth == nil then AmelieDB.nameplateCastbarWidth = 156 end
	if AmelieDB.nameplateCastbarHeight == nil then AmelieDB.nameplateCastbarHeight = 14 end
	if AmelieDB.nameplateCastbarOffsetX == nil then AmelieDB.nameplateCastbarOffsetX = 0 end
	if AmelieDB.nameplateCastbarOffsetY == nil then AmelieDB.nameplateCastbarOffsetY = -4 end
	if AmelieDB.hideDefaultNameplateCastbar == nil then AmelieDB.hideDefaultNameplateCastbar = true end
end)
ns.Amelie_UpdateBar4BinderDriver = nil
ns.Amelie_ApplyBar4PageDriver = nil

-- Compatibility helpers for Midnight (12.0+) Specialization APIs
local function GetActiveSpecIndex()
    if C_SpecializationInfo and C_SpecializationInfo.GetSpecialization then
        return C_SpecializationInfo.GetSpecialization()
    elseif GetSpecialization then
        return GetSpecialization()
    end
    return nil
end
ns.GetActiveSpecIndex = GetActiveSpecIndex

local function SetActiveSpecIndex(specIndex)
    if C_SpecializationInfo and C_SpecializationInfo.SetSpecialization then
        C_SpecializationInfo.SetSpecialization(specIndex)
    elseif SetSpecialization then
        SetSpecialization(specIndex)
    end
end
ns.SetActiveSpecIndex = SetActiveSpecIndex

local function GetSpecDisplayName(specIndex)
    if C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo then
        local _, specName = C_SpecializationInfo.GetSpecializationInfo(specIndex)
        return specName or ("Spec " .. tostring(specIndex))
    elseif GetSpecializationInfo then
        local _, specName = GetSpecializationInfo(specIndex)
        return specName or ("Spec " .. tostring(specIndex))
    end
    return "Spec " .. tostring(specIndex)
end
ns.GetSpecDisplayName = GetSpecDisplayName

local function GetSpecCount()
    if C_SpecializationInfo and C_SpecializationInfo.GetNumSpecializations then
        return C_SpecializationInfo.GetNumSpecializations() or 3
    elseif GetNumSpecializations then
        return GetNumSpecializations() or 3
    end
    return 3
end
ns.GetSpecCount = GetSpecCount
