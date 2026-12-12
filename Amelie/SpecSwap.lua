-- SpecSwap.lua: /specswap - specialization, talent loadout and equipment set switcher
-- (split from Amelie.lua, original lines 411-819)
local addonName, ns = ...

-- Shared from earlier files (see ns exports)
local GetActiveSpecIndex = ns.GetActiveSpecIndex
local SetActiveSpecIndex = ns.SetActiveSpecIndex
local GetSpecDisplayName = ns.GetSpecDisplayName
local GetSpecCount = ns.GetSpecCount

-- ============================================================================
-- 6. /specswap — Specialization, Talent Loadout & Equipment Set Switcher
-- ============================================================================
--   /specswap MONK:2-3/1 PRIEST:2-3/1 DRUID:1-4/2/3
-- Controls:
--   • Normal Click: Toggle primary spec pair (e.g., 2-3); tap again mid-cast to cycle loadouts
--   • Shift Click:  Switch to Shift spec (e.g., 1); hold Shift + tap mid-cast to cycle loadouts
--   • Alt Click:    Switch to 4th Druid spec (e.g., 3); does nothing if no 4th spec is set
--   • Ctrl Click:   Cycle talent loadouts & matching Equipment Set on current spec (persistent!)
--   • Moving:       Cancels active spec switch & clears queued loadout
-- ============================================================================
local pendingTargetSpec = nil
local pendingLoadoutIndex = nil
local pendingSpecModifier = nil -- "NONE", "SHIFT", or "ALT"
local pendingGearSetAfterTalent = nil

local function GetCurrentTriggerModifier()
    if IsShiftKeyDown() then
        return "SHIFT"
    elseif IsAltKeyDown() then
        return "ALT"
    end
    return "NONE"
end

local function ClearPendingSpecQueue(notifyCanceled)
    if pendingTargetSpec and notifyCanceled then
        print("|cffff5555[Spec Swap]|r Canceled spec/loadout switch.")
    end
    pendingTargetSpec = nil
    pendingLoadoutIndex = nil
    pendingSpecModifier = nil
end

local function GetSpecIDByIndex(specIndex)
    if not specIndex then return nil end
    if C_SpecializationInfo and C_SpecializationInfo.GetSpecializationInfo then
        return C_SpecializationInfo.GetSpecializationInfo(specIndex)
    elseif GetSpecializationInfo then
        return GetSpecializationInfo(specIndex)
    end
    return nil
end

local function SaveSpecLoadoutIndex(specID, index)
    if not specID or not index then return end
    AmelieDB = AmelieDB or {}
    AmelieDB.specLoadoutIndex = AmelieDB.specLoadoutIndex or {}
    AmelieDB.specLoadoutIndex[specID] = index
end

local function GetSavedSpecLoadoutIndex(specID, maxCount)
    if not specID or not maxCount or maxCount < 1 then return 1 end
    local saved = AmelieDB and AmelieDB.specLoadoutIndex and AmelieDB.specLoadoutIndex[specID]
    if saved and saved >= 1 and saved <= maxCount then
        return saved
    end
    return 1
end

local function GetOrderedLoadoutsForSpec(specIndex)
    local specID = GetSpecIDByIndex(specIndex)
    if not specID or not C_ClassTalents or not C_ClassTalents.GetConfigIDsBySpecID or not C_Traits then
        return {}
    end

    local configIDs = C_ClassTalents.GetConfigIDsBySpecID(specID)
    if not configIDs then return {} end

    local list = {}
    for _, cfgID in ipairs(configIDs) do
        local info = C_Traits.GetConfigInfo(cfgID)
        if info and info.name then
            table.insert(list, { configID = cfgID, name = info.name })
        end
    end
    return list
end

local queuedEquipSetID = nil
local queuedEquipSetName = nil

local function ExecuteQueuedEquipmentSet()
    if not queuedEquipSetID or InCombatLockdown() then return end
    -- Never attempt to equip while a spec-change or talent-change cast animation is still running!
    if UnitCastingInfo("player") or UnitChannelInfo("player") then
        return
    end

    local setID = queuedEquipSetID
    local setName = queuedEquipSetName
    queuedEquipSetID = nil
    queuedEquipSetName = nil

    local _, _, _, isEquipped = C_EquipmentSet.GetEquipmentSetInfo(setID)
    if not isEquipped then
        C_EquipmentSet.UseEquipmentSet(setID)
        print("|cff00ccff[Gear Set]|r Equipped |cffffffff" .. (setName or "Set") .. "|r.")

        -- Second pass after bag slot unlock so Off-Hand equips cleanly when swapping from a 2H weapon
        C_Timer.After(0.90, function()
            if not InCombatLockdown() and not UnitCastingInfo("player") and not UnitChannelInfo("player") then
                local _, _, _, nowEquipped = C_EquipmentSet.GetEquipmentSetInfo(setID)
                if not nowEquipped then
                    C_EquipmentSet.UseEquipmentSet(setID)
                end
            end
        end)
    end

    if Amelie_SyncAllCooldownViewers then
        C_Timer.After(0.20, Amelie_SyncAllCooldownViewers)
    end
end

local equipAfterCastFrame = CreateFrame("Frame")
equipAfterCastFrame:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player")
equipAfterCastFrame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
equipAfterCastFrame:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
equipAfterCastFrame:SetScript("OnEvent", function()
    if queuedEquipSetID then
        C_Timer.After(0.15, ExecuteQueuedEquipmentSet)
    end
end)

local function EquipMatchingEquipmentSet(loadoutName, specIndex)
    if not C_EquipmentSet or not C_EquipmentSet.GetEquipmentSetIDs then return end
    local setIDs = C_EquipmentSet.GetEquipmentSetIDs()
    if not setIDs or #setIDs == 0 then return end

    local specName = (GetSpecDisplayName(specIndex) or ""):lower()
    local lName = strtrim(loadoutName or ""):lower()
    if lName == "" then return end

    local bestSetID, bestSetName

    for _, setID in ipairs(setIDs) do
        local name = C_EquipmentSet.GetEquipmentSetInfo(setID)
        if name then
            local lower = strtrim(name):lower()
            if lower == lName then
                bestSetID = setID
                bestSetName = name
                break
            elseif lower:find(lName, 1, true) then
                bestSetID = setID
                bestSetName = name
                if specName ~= "" and lower:find(specName, 1, true) then
                    break
                end
            end
        end
    end

    if bestSetID then
        queuedEquipSetID = bestSetID
        queuedEquipSetName = bestSetName

        if UnitCastingInfo("player") or UnitChannelInfo("player") then
            -- Still in spec/talent animation: equipAfterCastFrame will trigger the moment the cast finishes!
            return
        end

        C_Timer.After(0.15, ExecuteQueuedEquipmentSet)
    end
end

local talentCommitFrame = CreateFrame("Frame")
talentCommitFrame:RegisterEvent("TRAIT_CONFIG_UPDATED")
talentCommitFrame:RegisterEvent("ACTIVE_TALENT_GROUP_CHANGED")
talentCommitFrame:SetScript("OnEvent", function()
    if pendingGearSetAfterTalent then
        local data = pendingGearSetAfterTalent
        pendingGearSetAfterTalent = nil
        EquipMatchingEquipmentSet(data.loadoutName, data.specIndex)
    end
end)

local function ApplySpecificLoadoutOnActiveSpec(targetConfigID, loadoutName, loadoutIndex, totalCount)
    if InCombatLockdown() then return end
    local activeSpec = GetActiveSpecIndex()
    local specID = GetSpecIDByIndex(activeSpec)
    if not specID or not targetConfigID then return end

    if loadoutIndex then
        SaveSpecLoadoutIndex(specID, loadoutIndex)
    end

    local counterText = (loadoutIndex and totalCount) and (" (" .. loadoutIndex .. "/" .. totalCount .. ")") or ""
    local activeConfigID = (C_ClassTalents.GetLastSelectedSavedConfigID and C_ClassTalents.GetLastSelectedSavedConfigID(specID))
        or (C_ClassTalents.GetActiveConfigID and C_ClassTalents.GetActiveConfigID())

    if activeConfigID ~= targetConfigID and C_ClassTalents.LoadConfig then
        pendingGearSetAfterTalent = { loadoutName = loadoutName, specIndex = activeSpec }
        local ok = C_ClassTalents.LoadConfig(targetConfigID, true)
        if ok ~= false then
            if C_ClassTalents.UpdateLastSelectedSavedConfigID then
                C_ClassTalents.UpdateLastSelectedSavedConfigID(specID, targetConfigID)
            end
            print("|cff00ff00[Loadout" .. counterText .. "]|r Switching talents to |cffffffff" .. (loadoutName or "Loadout") .. "|r...")
            C_Timer.After(2.0, function()
                if pendingGearSetAfterTalent then
                    local data = pendingGearSetAfterTalent
                    pendingGearSetAfterTalent = nil
                    EquipMatchingEquipmentSet(data.loadoutName, data.specIndex)
                end
            end)
            return
        else
            pendingGearSetAfterTalent = nil
        end
    end

    print("|cff00ff00[Loadout" .. counterText .. "]|r Active: |cffffffff" .. (loadoutName or "Loadout") .. "|r.")
    EquipMatchingEquipmentSet(loadoutName, activeSpec)
end

local function RecordSpecHistory(newSpec)
    if not newSpec or newSpec < 1 then return end
    AmelieDB = AmelieDB or {}
    AmelieDB.specHistory = AmelieDB.specHistory or {}
    local hist = AmelieDB.specHistory
    if hist.current and hist.current ~= newSpec then
        hist.previous = hist.current
    end
    hist.current = newSpec
    hist.lastUsedByPair = hist.lastUsedByPair or {}
end

local specCastCommitFrame = CreateFrame("Frame")
specCastCommitFrame:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
specCastCommitFrame:RegisterEvent("PLAYER_STARTED_MOVING")
specCastCommitFrame:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
specCastCommitFrame:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
specCastCommitFrame:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_SPECIALIZATION_CHANGED" then
        if unit == "player" or unit == nil then
            local activeSpec = GetActiveSpecIndex()
            RecordSpecHistory(activeSpec)
            if pendingTargetSpec then
                local targetSpec = pendingTargetSpec
                local savedIdx = pendingLoadoutIndex
                local loadouts = GetOrderedLoadoutsForSpec(targetSpec)
                local chosen = savedIdx and loadouts[savedIdx]
                ClearPendingSpecQueue(false)

                if chosen then
                    C_Timer.After(0.15, function()
                        ApplySpecificLoadoutOnActiveSpec(chosen.configID, chosen.name, savedIdx, #loadouts)
                    end)
                else
                    C_Timer.After(0.15, function()
                        EquipMatchingEquipmentSet(GetSpecDisplayName(targetSpec), targetSpec)
                    end)
                end
            else
                C_Timer.After(0.15, function()
                    EquipMatchingEquipmentSet(GetSpecDisplayName(activeSpec), activeSpec)
                end)
            end
        end
    elseif event == "PLAYER_STARTED_MOVING" then
        if pendingTargetSpec then
            ClearPendingSpecQueue(true)
        end
    else
        if pendingTargetSpec and not UnitCastingInfo("player") then
            ClearPendingSpecQueue(true)
        end
    end
end)

local function CycleLoadoutForSpec(specIndex, isPendingCast)
    local loadouts = GetOrderedLoadoutsForSpec(specIndex)
    if #loadouts == 0 then
        print("|cffffd100[Loadout]|r No saved talent loadouts found for |cffffffff" .. GetSpecDisplayName(specIndex) .. "|r.")
        return
    end

    local specID = GetSpecIDByIndex(specIndex)
    local currentIdx
    if isPendingCast and pendingLoadoutIndex then
        currentIdx = pendingLoadoutIndex
    else
        currentIdx = GetSavedSpecLoadoutIndex(specID, #loadouts)
        local activeCfg = specID and C_ClassTalents.GetLastSelectedSavedConfigID and C_ClassTalents.GetLastSelectedSavedConfigID(specID)
        for i, entry in ipairs(loadouts) do
            if entry.configID == activeCfg then
                currentIdx = i
                break
            end
        end
    end

    local nextIdx = (currentIdx % #loadouts) + 1
    local chosen = loadouts[nextIdx]
    SaveSpecLoadoutIndex(specID, nextIdx)

    if isPendingCast then
        pendingTargetSpec = specIndex
        pendingLoadoutIndex = nextIdx
print("|cff00ff00[Queued Loadout " .. nextIdx .. "/" .. #loadouts .. "]|r |cffffffff" .. chosen.name .. "|r")
PlaySound(850)
else
ApplySpecificLoadoutOnActiveSpec(chosen.configID, chosen.name, nextIdx, #loadouts)
end
end
SLASH_SPECSWAP1 = "/specswap"
SlashCmdList["SPECSWAP"] = function(msg)
if InCombatLockdown() then
print("|cffff0000Cannot switch specializations or loadouts while in combat!|r")
return
end
-- 1. Ctrl + Click cycles talent loadouts & matching Equipment Set on your CURRENT spec
if IsControlKeyDown() then
local activeSpec = GetActiveSpecIndex()
if activeSpec then
CycleLoadoutForSpec(activeSpec, false)
end
return
end
AmelieDB = AmelieDB or {}
AmelieDB.specHistory = AmelieDB.specHistory or {}
AmelieDB.specHistory.lastUsedByPair = AmelieDB.specHistory.lastUsedByPair or {}
local numSpecs = GetSpecCount()
local currentSpec = GetActiveSpecIndex() or 1
local _, playerClass = UnitClass("player")
local cleanMsg = strtrim(msg or "")
if cleanMsg == "" then
cleanMsg = (numSpecs == 4) and "1-4/2/3" or "1-2"
end
local classAliases = {
DK = "DEATHKNIGHT",
DH = "DEMONHUNTER",
}
local ruleStr
if cleanMsg:find(":") then
for token in cleanMsg:gmatch("%S+") do
local cls, rule = token:match("^([%a]+):([%d%-%/]+)$")
if cls and rule then
cls = classAliases[cls:upper()] or cls:upper()
if cls == playerClass then
ruleStr = rule
break
end
end
end
if not ruleStr then
print("|cffffd100[Spec Swap]|r No spec rule matched for |cffffffff" .. playerClass .. "|r in this macro.")
return
end
else
ruleStr = cleanMsg
end
local mainPart, shiftPart, altPart = strsplit("/", ruleStr)
local shiftSpec = shiftPart and shiftPart ~= "" and tonumber(shiftPart) or nil
local altSpec = altPart and altPart ~= "" and tonumber(altPart) or nil
local targetSpec
local pairKey
if IsAltKeyDown() then
if altSpec then
targetSpec = altSpec
else
return
end
elseif IsShiftKeyDown() and shiftSpec then
targetSpec = shiftSpec
elseif mainPart and mainPart ~= "" then
local a, b = mainPart:match("^(%d+)[%s%-]+(%d+)$")
if a and b then
local specA, specB = tonumber(a), tonumber(b)
if specA and specB and specA >= 1 and specA <= numSpecs and specB >= 1 and specB <= numSpecs then
pairKey = math.min(specA, specB) .. "-" .. math.max(specA, specB)
local lastInPair = AmelieDB.specHistory.lastUsedByPair[pairKey]
if currentSpec == specA then
targetSpec = specB
elseif currentSpec == specB then
targetSpec = specA
elseif lastInPair == specA or lastInPair == specB then
targetSpec = lastInPair
else
targetSpec = specA
end
else
print("|cffff3333[Spec Swap]|r Invalid spec numbers for this class (1-" .. numSpecs .. ").")
return
end
else
targetSpec = tonumber(mainPart)
end
else
print("|cffffd100[Spec Swap]|r Usage: |cffffffff/specswap MONK:2-3/1 PRIEST:2-3/1 DRUID:1-4/2/3|r")
return
end
if not targetSpec or targetSpec < 1 or targetSpec > numSpecs then
print("|cffff3333[Spec Swap]|r Invalid spec number for this class (1-" .. numSpecs .. ").")
return
end
if pairKey then
AmelieDB.specHistory.lastUsedByPair[pairKey] = targetSpec
end
if targetSpec ~= currentSpec then
local loadouts = GetOrderedLoadoutsForSpec(targetSpec)
local targetSpecID = GetSpecIDByIndex(targetSpec)
local startIdx = GetSavedSpecLoadoutIndex(targetSpecID, #loadouts)
pendingTargetSpec = targetSpec
pendingLoadoutIndex = (#loadouts > 0) and startIdx or nil
SetActiveSpecIndex(targetSpec)
local loadoutLabel = (#loadouts > 0 and loadouts[startIdx]) and loadouts[startIdx].name or nil
local extra = loadoutLabel and (" — |cff00ff00" .. loadoutLabel .. " (" .. startIdx .. "/" .. #loadouts .. ")|r") or ""
print("|cff00ccff[Spec Swap]|r Switching to |cffffffff" .. GetSpecDisplayName(targetSpec) .. "|r" .. extra)
end
end
