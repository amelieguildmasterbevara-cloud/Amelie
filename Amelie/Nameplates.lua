-- Nameplates.lua: Nameplate enhancements: target/mouseover, execute, quest/rare markers & numeric health
local addonName, ns = ...

local Amelie = ns.Amelie

local npEnhanceFrames = {}

local EXECUTE_SPELL_LOOKUP = {
    [32379]  = true, -- Shadow Word: Death (Priest)
    [163201] = true, -- Execute (Warrior Arms/Prot)
    [5308]   = true, -- Execute (Warrior Fury)
    [53351]  = true, -- Kill Shot (Hunter)
    [24275]  = true, -- Hammer of Wrath (Paladin)
    [322109] = true, -- Touch of Death (Monk)
    [17877]  = true, -- Shadowburn (Warlock)
    [343294] = true, -- Soul Reaper (Death Knight)
}

local activeExecuteGlowCount = 0

local function IsAnyExecuteSpellGlowing()
    if activeExecuteGlowCount > 0 then return true end
    local checkFn = (C_SpellActivationOverlay and C_SpellActivationOverlay.IsSpellOverlayed) or IsSpellOverlayed
    if not checkFn then return false end

    for spellID in pairs(EXECUTE_SPELL_LOOKUP) do
        local ok, lit = pcall(checkFn, spellID)
        if ok and lit then return true end
    end
    return false
end

local function CheckUnitHealthPercentExec(unit)
    if not UnitHealthPercent then return false end
    local pct = UnitHealthPercent(unit, true)
    if pct and (not issecretvalue or not issecretvalue(pct)) then
        if pct <= 1 then pct = pct * 100 end
        return pct > 0 and pct <= 20
    end
    return false
end

local function IsUnitInExecuteRange(unit)
    if not UnitExists(unit) or UnitIsDeadOrGhost(unit) or not UnitCanAttack("player", unit) then
        return false
    end

    if UnitIsUnit(unit, "target") and IsAnyExecuteSpellGlowing() then
        return true
    end

    local ok, inExec = pcall(CheckUnitHealthPercentExec, unit)
    return ok and inExec or false
end

local function GetOrCreateNameplateExtras(nameplate)
    local ext = npEnhanceFrames[nameplate]
    if ext then return ext end

    local anchor = (nameplate.UnitFrame and nameplate.UnitFrame.healthBar) or nameplate.UnitFrame or nameplate
    ext = CreateFrame("Frame", nil, anchor, "BackdropTemplate")
    ext:SetPoint("TOPLEFT", anchor, "TOPLEFT", -2, 2)
    ext:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 2, -2)
    ext:SetFrameLevel(anchor:GetFrameLevel() + 6)
    ext:SetBackdrop({
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1.5,
    })
    ext:SetBackdropBorderColor(0.28, 0.88, 0.94, 0)

    local leftArrow = ext:CreateFontString(nil, "OVERLAY")
    leftArrow:SetFont(STANDARD_TEXT_FONT, 13, "OUTLINE")
    leftArrow:SetPoint("RIGHT", ext, "LEFT", -2, 0)
    leftArrow:SetText("|cff38e8ff>|r")
    leftArrow:Hide()
    ext.LeftArrow = leftArrow

    local rightArrow = ext:CreateFontString(nil, "OVERLAY")
    rightArrow:SetFont(STANDARD_TEXT_FONT, 13, "OUTLINE")
    rightArrow:SetPoint("LEFT", ext, "RIGHT", 2, 0)
    rightArrow:SetText("|cff38e8ff<|r")
    rightArrow:Hide()
    ext.RightArrow = rightArrow

    local questBadge = ext:CreateFontString(nil, "OVERLAY")
    questBadge:SetFont(STANDARD_TEXT_FONT, 13, "OUTLINE")
    questBadge:SetPoint("RIGHT", leftArrow, "LEFT", -2, 0)
    questBadge:SetText("|cffffd100!|r")
    questBadge:Hide()
    ext.QuestBadge = questBadge

    local rareBadge = ext:CreateFontString(nil, "OVERLAY")
    rareBadge:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    rareBadge:SetPoint("BOTTOMRIGHT", ext, "TOPRIGHT", 0, 2)
    rareBadge:SetText("|cff66e0ff* RARE|r")
    rareBadge:Hide()
    ext.RareBadge = rareBadge

    local execTag = ext:CreateFontString(nil, "OVERLAY")
    execTag:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
    execTag:SetPoint("LEFT", rightArrow, "RIGHT", 3, 0)
    execTag:SetText("|cffd966ffSW:D|r")
    execTag:Hide()
    ext.ExecTag = execTag

    local hpText = ext:CreateFontString(nil, "OVERLAY")
    local nativeName = nameplate.UnitFrame and nameplate.UnitFrame.name
    if nativeName and nativeName.GetFont then
        local fontPath, fontSize, fontFlags = nativeName:GetFont()
        hpText:SetFont(fontPath or STANDARD_TEXT_FONT, fontSize or 10, fontFlags or "OUTLINE")
    else
        hpText:SetFontObject(SystemFont_NamePlate or GameFontNormalSmall)
    end
    hpText:SetPoint("TOP", ext, "BOTTOM", 0, -1)
    hpText:SetTextColor(1, 1, 1, 1)
    hpText:Hide()
    ext.HealthText = hpText

    npEnhanceFrames[nameplate] = ext
    return ext
end

local function ShouldHideEnemyPetNameplate(unit)
    if not (AmelieDB and AmelieDB.hideEnemyPetNames) then return false end
    if not unit or not UnitExists(unit) then return false end
    if UnitIsPlayer(unit) then return false end
    if not UnitCanAttack("player", unit) then return false end
    -- Keep target, focus, and mouseover visible so you can always click/track them
    if UnitIsUnit(unit, "target") or UnitIsUnit(unit, "focus") or UnitIsUnit(unit, "mouseover") then
        return false
    end
    if UnitIsOtherPlayersPet and UnitIsOtherPlayersPet(unit) then
        return true
    end
    if UnitCreatureFamily and UnitCreatureFamily(unit) ~= nil and UnitPlayerControlled and UnitPlayerControlled(unit) then
        return true
    end
    return false
end

local function UpdateNameplate3Features(unit)
    if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
    if not unit or (issecretvalue and issecretvalue(unit)) or type(unit) ~= "string" or not unit:match("^nameplate%d+$") then return end
    local nameplate = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
    if not nameplate then return end

    local ext = GetOrCreateNameplateExtras(nameplate)
    if not UnitExists(unit) or (UnitIsFriend("player", unit) and not UnitCanAttack("player", unit)) then
        ext:Hide()
        return
    end

    if ShouldHideEnemyPetNameplate(unit) then
        if nameplate.UnitFrame then
            nameplate.UnitFrame:SetAlpha(0)
        end
        ext:Hide()
        return
    elseif nameplate.UnitFrame and nameplate.UnitFrame:GetAlpha() == 0 then
        nameplate.UnitFrame:SetAlpha(1)
    end

    ext:Show()

    local isTarget = UnitIsUnit(unit, "target")
    local isMouseover = UnitIsUnit(unit, "mouseover")
    local showTargetGlow = not (AmelieDB and AmelieDB.hideTargetGlow)
    local showMouseoverGlow = not (AmelieDB and AmelieDB.hideMouseoverGlow)
    local showExecute = not (AmelieDB and AmelieDB.hideExecuteGlow)
    local showQuestRare = not (AmelieDB and AmelieDB.hideQuestRareMarkers)

    local inExec = showExecute and IsUnitInExecuteRange(unit)
    ext.ExecTag:SetShown(inExec)

    if inExec then
        ext:SetBackdropBorderColor(0.92, 0.35, 1.0, 1.0)
    elseif showTargetGlow and isTarget then
        ext:SetBackdropBorderColor(0.28, 0.92, 1.0, 1.0)
    elseif showMouseoverGlow and isMouseover then
        ext:SetBackdropBorderColor(0.55, 0.95, 1.0, 0.85)
    else
        ext:SetBackdropBorderColor(0.28, 0.88, 0.94, 0)
    end

    local showArrows = showTargetGlow and isTarget
    ext.LeftArrow:SetShown(showArrows)
    ext.RightArrow:SetShown(showArrows)

    if showQuestRare then
        local isQuest = false
        if C_QuestLog and C_QuestLog.UnitIsRelatedToActiveQuest then
            local ok, res = pcall(C_QuestLog.UnitIsRelatedToActiveQuest, unit)
            isQuest = ok and res and true or false
        end
        ext.QuestBadge:SetShown(isQuest)

        local classif = UnitClassification(unit)
        local isRare = (classif == "rare" or classif == "rareelite")
        ext.RareBadge:SetShown(isRare)
    else
        ext.QuestBadge:Hide()
        ext.RareBadge:Hide()
    end

    if ext.HealthText then
        if AmelieDB and AmelieDB.showUnitFrameHealth and ns.ApplyHealthNumberToFontString then
            ext._lastHpUpdate = GetTime()
            ns.ApplyHealthNumberToFontString(ext.HealthText, unit)
        else
            ext.HealthText:Hide()
        end
    end
end

local function RefreshAllNameplate3Features()
    if not C_NamePlate or not C_NamePlate.GetNamePlates then return end
    for _, plate in pairs(C_NamePlate.GetNamePlates()) do
        local unit = (plate.UnitFrame and plate.UnitFrame.unit) or plate.namePlateUnitToken
        if unit then
            UpdateNameplate3Features(unit)
        end
    end
end
ns.RefreshAllNameplate3Features = RefreshAllNameplate3Features

local execGlowWatcher = CreateFrame("Frame")
execGlowWatcher:RegisterEvent("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW")
execGlowWatcher:RegisterEvent("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE")
execGlowWatcher:SetScript("OnEvent", function(_, event, spellID)
    if spellID and (not issecretvalue or not issecretvalue(spellID)) and EXECUTE_SPELL_LOOKUP[spellID] then
        if event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" then
            activeExecuteGlowCount = activeExecuteGlowCount + 1
        else
            activeExecuteGlowCount = math.max(0, activeExecuteGlowCount - 1)
        end
        if UnitExists("target") then
            local targetPlate = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit("target")
            if targetPlate then
                local unit = (targetPlate.UnitFrame and targetPlate.UnitFrame.unit) or targetPlate.namePlateUnitToken
                if unit then UpdateNameplate3Features(unit) end
            end
        end
    end
end)

local questRefreshPending = false
local function RunThrottledQuestRefresh()
    questRefreshPending = false
    RefreshAllNameplate3Features()
end

local np3Watcher = CreateFrame("Frame")
np3Watcher:RegisterEvent("NAME_PLATE_UNIT_ADDED")
np3Watcher:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
np3Watcher:RegisterEvent("PLAYER_TARGET_CHANGED")
np3Watcher:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
np3Watcher:RegisterEvent("UNIT_HEALTH")
np3Watcher:RegisterEvent("QUEST_LOG_UPDATE")
np3Watcher:SetScript("OnEvent", function(_, event, unit)
    if event == "NAME_PLATE_UNIT_ADDED" then
        UpdateNameplate3Features(unit)
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        local np = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
        if np and npEnhanceFrames[np] then
            npEnhanceFrames[np]:Hide()
        end
    elseif event == "UNIT_HEALTH" then
        if not (AmelieDB and AmelieDB.showUnitFrameHealth) then return end
        if unit and type(unit) == "string" and unit:sub(1, 9) == "nameplate" then
            local np = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
            local ext = np and npEnhanceFrames[np]
            if ext and ext:IsShown() and ext.HealthText and ns.ApplyHealthNumberToFontString then
                local now = GetTime()
                if (now - (ext._lastHpUpdate or 0)) >= 0.12 then
                    ext._lastHpUpdate = now
                    ns.ApplyHealthNumberToFontString(ext.HealthText, unit)
                end
            end
        end
    elseif event == "QUEST_LOG_UPDATE" then
        if AmelieDB and AmelieDB.hideQuestRareMarkers then return end
        if not questRefreshPending then
            questRefreshPending = true
            C_Timer.After(0.5, RunThrottledQuestRefresh)
        end
    else
        RefreshAllNameplate3Features()
    end
end)
