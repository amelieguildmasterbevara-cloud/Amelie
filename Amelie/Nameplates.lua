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

local function SuppressBlizzardRareMarker(nameplate)
    local uf = nameplate and nameplate.UnitFrame
    if not uf then return end

    local candidates = {
        uf.ClassificationFrame,
        uf.classificationFrame,
        uf.RareIcon,
        uf.rareIcon,
        uf.EliteIcon,
        uf.eliteIcon,
        uf.LevelFrame and uf.LevelFrame.classificationIndicator,
        uf.LevelFrame and uf.LevelFrame.RareTexture,
    }

    for _, region in ipairs(candidates) do
        if region and region.Hide and not region._amelieRareHooked then
            region._amelieRareHooked = true
            region:Hide()
            hooksecurefunc(region, "Show", function(self)
                if not (AmelieDB and AmelieDB.hideRareMarker) then
                    self:Hide()
                end
            end)
        end
    end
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

    SuppressBlizzardRareMarker(nameplate)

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
    local showRare = not (AmelieDB and AmelieDB.hideRareMarker)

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

    if showRare then
        local classif = UnitClassification(unit)
        local isRare = (classif == "rare" or classif == "rareelite")
        ext.RareBadge:SetShown(isRare)
    else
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
-- QUEST_LOG_UPDATE removed (quest marker disabled)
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
else
        RefreshAllNameplate3Features()
    end
end)

local DEFAULT_NP_CAST_W = 156
local DEFAULT_NP_CAST_H = 14
ns.DEFAULT_NP_CAST_W = DEFAULT_NP_CAST_W
ns.DEFAULT_NP_CAST_H = DEFAULT_NP_CAST_H
ns.nameplateCastSimMode = false

local function HideSingleBlizzardCastbar(cb)
    if not cb then return end
    if cb.UnregisterAllEvents then pcall(cb.UnregisterAllEvents, cb) end
    cb._amelieForcingAlpha = true
    pcall(cb.SetAlpha, cb, 0)
    cb._amelieForcingAlpha = false
    if cb.Hide then pcall(cb.Hide, cb) end

    if not cb._amelieCastHooked then
        cb._amelieCastHooked = true
        if cb.Show then
            hooksecurefunc(cb, "Show", function(self)
                if AmelieDB == nil or AmelieDB.hideDefaultNameplateCastbar ~= false then
                    self._amelieForcingAlpha = true
                    pcall(self.SetAlpha, self, 0)
                    self._amelieForcingAlpha = false
                    pcall(self.Hide, self)
                end
            end)
        end
        if cb.SetAlpha then
            hooksecurefunc(cb, "SetAlpha", function(self, alpha)
                if self._amelieForcingAlpha then return end
                if AmelieDB == nil or AmelieDB.hideDefaultNameplateCastbar ~= false then
                    if alpha and alpha > 0 then
                        self._amelieForcingAlpha = true
                        pcall(self.SetAlpha, self, 0)
                        self._amelieForcingAlpha = false
                    end
                end
            end)
        end
    end
end

local function SuppressFrameTreeCastbars(root, depth)
    if not root or (depth or 0) > 3 then return end
    if root.GetChildren then
        for _, child in ipairs({ root:GetChildren() }) do
            local name = child.GetName and child:GetName()
            local isCastBar = (child.SetTimerDuration ~= nil or child.casting ~= nil or child.channeling ~= nil)
                and (name and name:lower():find("cast") ~= nil)
            if isCastBar and not child._amelieLiveCastBar and not child._amelieSimCastBar then
                HideSingleBlizzardCastbar(child)
            end
            SuppressFrameTreeCastbars(child, (depth or 0) + 1)
        end
    end
end

local function SuppressBlizzardNameplateCastbars()
    if not (AmelieDB == nil or AmelieDB.hideDefaultNameplateCastbar ~= false) then return end
    if not C_NamePlate or not C_NamePlate.GetNamePlates then return end
    for _, plate in pairs(C_NamePlate.GetNamePlates()) do
        local uf = plate and plate.UnitFrame
        local cbc = uf and uf.CastBarsContainer
        local candidates = {
            cbc and cbc.castBar,
            cbc and cbc.CastBar,
            cbc,
            uf and uf.castBar,
            uf and uf.CastBar,
            uf and uf.Castbar,
            uf and uf.CastingBarFrame,
            uf and uf.castingBar,
            uf and uf.spellBar,
            uf and uf.SpellBar,
            uf and uf.CastBarFrame,
            plate and plate.castBar,
            plate and plate.CastBar,
        }
        for _, cb in ipairs(candidates) do
            HideSingleBlizzardCastbar(cb)
        end
        if uf then SuppressFrameTreeCastbars(uf, 1) end
    end
end

ns.nameplateCastSimMode = false
ns.nameplateTestMode = false

local SIM_CASTS = {
    { label = "Chaos Bolt (Sim)",    dur = 2.6, channel = false, icon = 135724, unint = false },
    { label = "Mind Flay (Sim)",     dur = 3.0, channel = true,  icon = 135940, unint = false },
    { label = "Greater Heal (Sim)",  dur = 2.2, channel = false, icon = 135915, unint = true  },
    { label = "Shadow Volley (Sim)", dur = 2.8, channel = false, icon = 136197, unint = false },
    { label = "Drain Life (Sim)",    dur = 3.4, channel = true,  icon = 136169, unint = true  },
    { label = "Pyroblast (Sim)",     dur = 3.2, channel = false, icon = 135808, unint = false },
}

-- Weighted pool so Paladin shows up frequently while still rotating classes
local SIM_CLASS_POOL = {
    { file = "PALADIN", r = 0.96, g = 0.55, b = 0.73 },
    { file = "PALADIN", r = 0.96, g = 0.55, b = 0.73 },
    { file = "PALADIN", r = 0.96, g = 0.55, b = 0.73 },
    { file = "MAGE",    r = 0.25, g = 0.78, b = 0.92 },
    { file = "PRIEST",  r = 1.00, g = 1.00, b = 1.00 },
    { file = "ROGUE",   r = 1.00, g = 0.96, b = 0.41 },
    { file = "WARLOCK", r = 0.53, g = 0.53, b = 0.93 },
    { file = "WARRIOR", r = 0.78, g = 0.61, b = 0.43 },
    { file = "DRUID",   r = 1.00, g = 0.49, b = 0.04 },
}

local plateSimClassCache = setmetatable({}, { __mode = "k" })

local function PickSimClassForPlate(plate, slotIndex)
    if slotIndex == 1 then
        plateSimClassCache[plate] = SIM_CLASS_POOL[1] -- keep at least one Paladin showcase plate
        return plateSimClassCache[plate]
    end
    local now = GetTime and GetTime() or 0
    if not plateSimClassCache[plate] or (now - (plateSimClassCache[plate]._rolledAt or 0)) > 8 then
        local idx = math.random(1, #SIM_CLASS_POOL)
        local chosen = SIM_CLASS_POOL[idx]
        plateSimClassCache[plate] = { file = chosen.file, r = chosen.r, g = chosen.g, b = chosen.b, _rolledAt = now }
    end
    return plateSimClassCache[plate]
end

local function GetNameplateCastSimCount()
    AmelieDB = AmelieDB or {}
    local n = tonumber(AmelieDB.nameplateCastSimCount) or #SIM_CASTS
    return math.max(1, math.min(#SIM_CASTS, math.floor(n + 0.5)))
end
ns.GetNameplateCastSimCount = GetNameplateCastSimCount

local function GetOrCreatePlateSimCastbar(plate, simIndex)
    local cb = plate._amelieSimCastBar
    if cb then return cb end

    local anchor = (plate.UnitFrame and plate.UnitFrame.healthBar) or plate.UnitFrame or plate
    cb = CreateFrame("StatusBar", nil, anchor)
    cb:SetFrameStrata(anchor:GetFrameStrata())
    cb:SetFrameLevel(anchor:GetFrameLevel() + 8)
    cb:SetMinMaxValues(0, 1)
    cb:Hide()

    local bg = CreateFrame("Frame", nil, cb, "BackdropTemplate")
    bg:SetPoint("TOPLEFT", cb, "TOPLEFT", -2, 2)
    bg:SetPoint("BOTTOMRIGHT", cb, "BOTTOMRIGHT", 2, -2)
    bg:SetFrameLevel(math.max(1, cb:GetFrameLevel() - 1))
    bg:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    bg:SetBackdropColor(0.05, 0.08, 0.12, 0.72)
    bg:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.85)
    cb.BG = bg

    local topSheen = bg:CreateTexture(nil, "ARTWORK")
    topSheen:SetHeight(1)
    topSheen:SetPoint("TOPLEFT", bg, "TOPLEFT", 1, -1)
    topSheen:SetPoint("TOPRIGHT", bg, "TOPRIGHT", -1, -1)
    topSheen:SetColorTexture(0.55, 0.96, 1.0, 0.45)
    cb.TopSheen = topSheen

    local barBG = cb:CreateTexture(nil, "BACKGROUND")
    barBG:SetAllPoints(cb)
    barBG:SetColorTexture(0.04, 0.07, 0.11, 0.55)
    cb.BarBG = barBG

    local glassGrad = cb:CreateTexture(nil, "ARTWORK")
    glassGrad:SetAllPoints(cb)
    glassGrad:SetTexture("Interface\\Buttons\\WHITE8X8")
    if glassGrad.SetGradient and CreateColor then
        glassGrad:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.18), CreateColor(1, 1, 1, 0.14))
    else
        glassGrad:SetVertexColor(1, 1, 1, 0.08)
    end
    cb.GlassGrad = glassGrad

    local iconFrame = CreateFrame("Frame", nil, cb, "BackdropTemplate")
    iconFrame:SetPoint("RIGHT", cb, "LEFT", -4, 0)
    iconFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    iconFrame:SetBackdropColor(0.05, 0.08, 0.12, 0.78)
    iconFrame:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.85)
    cb.IconFrame = iconFrame

    local icon = iconFrame:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", iconFrame, "TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", iconFrame, "BOTTOMRIGHT", -1, 1)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    cb.Icon = icon

    local overlay = CreateFrame("Frame", nil, cb)
    overlay:SetAllPoints(cb)
    overlay:SetFrameLevel(cb:GetFrameLevel() + 5)

    local text = overlay:CreateFontString(nil, "OVERLAY")
    text:SetPoint("LEFT", overlay, "LEFT", 6, 0)
    text:SetPoint("RIGHT", overlay, "RIGHT", -40, 0)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    text:SetTextColor(1, 1, 1, 1)
    cb.Text = text

    local timeText = overlay:CreateFontString(nil, "OVERLAY")
    timeText:SetPoint("RIGHT", overlay, "RIGHT", -6, 0)
    timeText:SetJustifyH("RIGHT")
    timeText:SetTextColor(0.82, 0.98, 1.0, 1)
    cb.TimeText = timeText

    cb.simPhase = ((simIndex or 1) - 1) * 0.65
    plate._amelieSimCastBar = cb
    return cb
end

local function GetNameplateCastOffsets()
    AmelieDB = AmelieDB or {}
    local ox = tonumber(AmelieDB.nameplateCastbarOffsetX) or 0
    local oy = tonumber(AmelieDB.nameplateCastbarOffsetY) or -4
    return ox, oy
end
ns.GetNameplateCastOffsets = GetNameplateCastOffsets

local function ApplyNameplateCastbarStyle(cb)
    AmelieDB = AmelieDB or {}
    local w = AmelieDB.nameplateCastbarWidth or DEFAULT_NP_CAST_W
    local h = AmelieDB.nameplateCastbarHeight or DEFAULT_NP_CAST_H
    cb:SetSize(w, h)
    cb:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    if cb.IconFrame then
        cb.IconFrame:ClearAllPoints()
        cb.IconFrame:SetPoint("RIGHT", cb, "LEFT", -2, 0)
    end
    if cb.Text then
        cb.Text:ClearAllPoints()
        cb.Text:SetPoint("LEFT", cb, "LEFT", 4, 0)
        cb.Text:SetPoint("RIGHT", cb, "RIGHT", -34, 0)
    end
    if cb.TimeText then
        cb.TimeText:ClearAllPoints()
        cb.TimeText:SetPoint("RIGHT", cb, "RIGHT", -4, 0)
    end

    local isChannel = cb.channeling == true
    local isUnint = cb.notInterruptible == true
    if isUnint then
        cb:SetStatusBarColor(0.86, 0.26, 0.30, 0.85)
    elseif isChannel then
        cb:SetStatusBarColor(0.22, 0.90, 0.75, 0.85)
    else
        cb:SetStatusBarColor(0.20, 0.76, 0.94, 0.82)
    end

    if cb.BG then
        cb.BG:SetBackdropColor(0.05, 0.08, 0.12, 0.72)
        cb.BG:SetBackdropBorderColor(
            isUnint and 0.95 or 0.28,
            isUnint and 0.35 or 0.88,
            isUnint and 0.40 or 0.94,
            0.85
        )
    end
    if cb.TopSheen then
        if isUnint then
            cb.TopSheen:SetColorTexture(1.0, 0.45, 0.50, 0.45)
        else
            cb.TopSheen:SetColorTexture(0.55, 0.96, 1.0, 0.45)
        end
    end
    if cb.IconFrame then
        cb.IconFrame:SetSize(h + 4, h + 4)
        cb.IconFrame:SetBackdropBorderColor(
            isUnint and 0.95 or 0.28,
            isUnint and 0.35 or 0.88,
            isUnint and 0.40 or 0.94,
            0.85
        )
        if cb.Icon then
            cb.Icon:SetAlpha(1)
            cb.Icon:Show()
        end
    end
    if cb.Text then
        local ok = cb.Text:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", math.max(9, math.floor(h * 0.54)), "OUTLINE")
        if ok == false then cb.Text:SetFontObject(GameFontNormalSmall) end
    end
    if cb.TimeText then
        local ok = cb.TimeText:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", math.max(9, math.floor(h * 0.52)), "OUTLINE")
        if ok == false then cb.TimeText:SetFontObject(GameFontNormalSmall) end
        cb.TimeText:SetTextColor(0.82, 0.98, 1.0, 1)
    end
end

local npCastSimBars = {}
local npCastSimTicker = nil

local function HideAllNameplateSimCastbars()
    if type(npCastSimBars) ~= "table" then
        npCastSimBars = {}
        return
    end
    for _, cb in ipairs(npCastSimBars) do
        if cb then
            cb:Hide()
        end
    end
    wipe(npCastSimBars)
end

local function CollectNearbyNameplates(limit)
    local list = {}
    if not (C_NamePlate and C_NamePlate.GetNamePlates) then return list end
    for _, plate in pairs(C_NamePlate.GetNamePlates()) do
        if plate and plate:IsShown() then
            local unit = (plate.UnitFrame and plate.UnitFrame.unit) or plate.namePlateUnitToken
            if not unit or not UnitIsUnit(unit, "player") then
                list[#list + 1] = plate
                if #list >= limit then break end
            end
        end
    end
    return list
end

local function EnsureNameplateCastSimTicker()
    if npCastSimTicker then return end
    npCastSimTicker = CreateFrame("Frame")
    npCastSimTicker:SetScript("OnUpdate", function(_, elapsed)
        if not ns.nameplateCastSimMode then
            HideAllNameplateSimCastbars()
            npCastSimTicker:Hide()
            return
        end

        if type(npCastSimBars) ~= "table" then
            npCastSimBars = {}
        end

        local maxCount = GetNameplateCastSimCount()
        local plates = CollectNearbyNameplates(maxCount)
        local activeMap = {}

        for i, plate in ipairs(plates) do
            local info = SIM_CASTS[((i - 1) % #SIM_CASTS) + 1]
            local anchor = (plate.UnitFrame and plate.UnitFrame.healthBar) or plate.UnitFrame or plate
            local cb = GetOrCreatePlateSimCastbar(plate, i)
            local cls = PickSimClassForPlate(plate, i)
            cb.channeling = info.channel
            cb.notInterruptible = info.unint
            local ox, oy = GetNameplateCastOffsets()
            cb:ClearAllPoints()
            cb:SetPoint("TOP", anchor, "BOTTOM", ox, oy)
            ApplyNameplateCastbarStyle(cb)
            if cb.BG then
                cb.BG:SetBackdropBorderColor(cls.r, cls.g, cls.b, 0.90)
            end

            cb.simPhase = ((cb.simPhase or 0) + elapsed) % info.dur
            local rem = info.dur - cb.simPhase
            cb:SetMinMaxValues(0, info.dur)
            cb:SetValue(info.channel and rem or cb.simPhase)
            if cb.Icon then cb.Icon:SetTexture(info.icon) end
            if cb.Text then cb.Text:SetText(string.format("[%s] %s", cls.file, info.label)) end
            if cb.TimeText then cb.TimeText:SetText(string.format("%.1fs", rem)) end
            cb:Show()

            activeMap[cb] = true
            npCastSimBars[i] = cb
        end

        for _, cb in ipairs(npCastSimBars) do
            if cb and not activeMap[cb] then
                cb:Hide()
            end
        end
    end)
end

local function ApplyNameplateCastbarLayout()
    SuppressBlizzardNameplateCastbars()
    if ns.nameplateCastSimMode then
        if HideAllNameplateLiveCastbars then HideAllNameplateLiveCastbars() end
        EnsureNameplateCastSimTicker()
        npCastSimTicker:Show()
        for _, cb in ipairs(npCastSimBars) do
            if cb then ApplyNameplateCastbarStyle(cb) end
        end
    else
        HideAllNameplateSimCastbars()
        if npCastSimTicker then npCastSimTicker:Hide() end
    end
end
ns.ApplyNameplateCastbarLayout = ApplyNameplateCastbarLayout

local function SetNameplateCastSimEnabled(enabled)
    ns.nameplateCastSimMode = enabled and true or false
    ApplyNameplateCastbarLayout()
end
ns.SetNameplateCastSimEnabled = SetNameplateCastSimEnabled

local function ToggleNameplateCastSim()
    SetNameplateCastSimEnabled(not ns.nameplateCastSimMode)
end
ns.ToggleNameplateCastSim = ToggleNameplateCastSim

local function HidePlateLiveCastbar(plate)
    local cb = plate and plate._amelieLiveCastBar
    if not cb then return end
    cb.casting = false
    cb.channeling = false
    cb.durationObj = nil
    cb.startTimeSec, cb.endTimeSec = nil, nil
    cb:SetScript("OnUpdate", nil)
    cb:Hide()
end

local function HideAllNameplateLiveCastbars()
    if not (C_NamePlate and C_NamePlate.GetNamePlates) then return end
    for _, plate in pairs(C_NamePlate.GetNamePlates()) do
        HidePlateLiveCastbar(plate)
    end
end
ns.HideAllNameplateLiveCastbars = HideAllNameplateLiveCastbars

local function RefreshNameplateLiveCastbar(unit, interrupted)
    if not unit or (issecretvalue and issecretvalue(unit)) then return end
    if type(unit) ~= "string" or not unit:match("^nameplate%d+$") then return end

    local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
    if not plate then return end

    if ns.nameplateCastSimMode then
        HidePlateLiveCastbar(plate)
        return
    end
    if not UnitExists(unit) or UnitIsFriend("player", unit) or not UnitCanAttack("player", unit) then
        HidePlateLiveCastbar(plate)
        return
    end
    if UnitIsUnit(unit, "player") or UnitIsUnit(unit, "pet") then
        HidePlateLiveCastbar(plate)
        return
    end

    if interrupted then
        local cb = plate._amelieLiveCastBar
        if cb and cb:IsShown() then
            cb.casting = false
            cb.channeling = false
            cb.durationObj = nil
            cb.startTimeSec, cb.endTimeSec = nil, nil
            cb:SetScript("OnUpdate", nil)
            cb:SetStatusBarColor(0.95, 0.25, 0.25, 0.95)
            if cb.Text then pcall(cb.Text.SetText, cb.Text, "Interrupted") end
            if cb.TimeText then cb.TimeText:SetText("") end
            cb._intToken = (cb._intToken or 0) + 1
            local token = cb._intToken
            C_Timer.After(0.35, function()
                if cb._intToken == token and not cb.casting and not cb.channeling then
                    cb:Hide()
                end
            end)
            return
        end
    end

    local name, _, texture, startTimeMS, endTimeMS, _, _, notInterruptible = UnitCastingInfo(unit)
    local isChannel = false
    if not name then
        name, _, texture, startTimeMS, endTimeMS, _, notInterruptible = UnitChannelInfo(unit)
        isChannel = (name ~= nil)
    end

    if not name then
        HidePlateLiveCastbar(plate)
        return
    end

    local anchor = (plate.UnitFrame and plate.UnitFrame.healthBar) or plate.UnitFrame or plate
    local cb = plate._amelieLiveCastBar
    if not cb then
        local savedSim = plate._amelieSimCastBar
        plate._amelieSimCastBar = nil
        cb = GetOrCreatePlateSimCastbar(plate, 1)
        plate._amelieSimCastBar = savedSim
        plate._amelieLiveCastBar = cb
    end

    cb:SetParent(anchor)
    cb:SetFrameStrata(anchor:GetFrameStrata())
    cb:SetFrameLevel(anchor:GetFrameLevel() + 8)
    cb.channeling = isChannel
    cb.notInterruptible = (not issecretvalue or not issecretvalue(notInterruptible)) and (notInterruptible == true) or false
    cb.casting = not isChannel

    local ox, oy = GetNameplateCastOffsets()
    cb:ClearAllPoints()
    cb:SetPoint("TOP", anchor, "BOTTOM", ox, oy)
    ApplyNameplateCastbarStyle(cb)

    if cb.Icon then
        cb.Icon:SetTexture(nil)
        if texture ~= nil then
            pcall(cb.Icon.SetTexture, cb.Icon, texture)
        end
        if cb.IconFrame then cb.IconFrame:Show() end
    end
    if cb.Text then pcall(cb.Text.SetText, cb.Text, name) end

    cb.durationObj = nil
    cb.startTimeSec, cb.endTimeSec = nil, nil
    if isChannel and UnitChannelDuration then
        local ok, dur = pcall(UnitChannelDuration, unit)
        if ok and dur then cb.durationObj = dur end
    elseif not isChannel and UnitCastingDuration then
        local ok, dur = pcall(UnitCastingDuration, unit)
        if ok and dur then cb.durationObj = dur end
    end

    if cb.durationObj and cb.SetTimerDuration then
        local dir = isChannel
            and (Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime or 1)
            or (Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.ElapsedTime or 0)
        pcall(cb.SetTimerDuration, cb, cb.durationObj, nil, dir)
    elseif startTimeMS and endTimeMS and (not issecretvalue or (not issecretvalue(startTimeMS) and not issecretvalue(endTimeMS))) then
        local durSec = math.max(0.01, (endTimeMS - startTimeMS) / 1000)
        cb:SetMinMaxValues(0, durSec)
        cb.startTimeSec = startTimeMS / 1000
        cb.endTimeSec = endTimeMS / 1000
    end

    cb:SetScript("OnUpdate", function(self)
        if ns.nameplateCastSimMode then
            HidePlateLiveCastbar(plate)
            return
        end
        if self.durationObj and self.durationObj.GetRemainingDuration then
            local ok, rem = pcall(self.durationObj.GetRemainingDuration, self.durationObj)
            if ok and rem and self.TimeText then
                pcall(self.TimeText.SetText, self.TimeText, string.format("%.1fs", rem))
            end
        elseif self.endTimeSec and self.startTimeSec then
            local now = GetTime()
            local rem = math.max(0, self.endTimeSec - now)
            self:SetValue(self.channeling and rem or math.max(0, now - self.startTimeSec))
            if self.TimeText then self.TimeText:SetText(string.format("%.1fs", rem)) end
            if now >= self.endTimeSec then
                HidePlateLiveCastbar(plate)
            end
        end
    end)

    cb:Show()
end

local npCastSuppressWatcher = CreateFrame("Frame")
npCastSuppressWatcher:RegisterEvent("NAME_PLATE_UNIT_ADDED")
npCastSuppressWatcher:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
npCastSuppressWatcher:RegisterEvent("UNIT_SPELLCAST_START")
npCastSuppressWatcher:RegisterEvent("UNIT_SPELLCAST_DELAYED")
npCastSuppressWatcher:RegisterEvent("UNIT_SPELLCAST_STOP")
npCastSuppressWatcher:RegisterEvent("UNIT_SPELLCAST_FAILED")
npCastSuppressWatcher:RegisterEvent("UNIT_SPELLCAST_INTERRUPTED")
npCastSuppressWatcher:RegisterEvent("UNIT_SPELLCAST_INTERRUPTIBLE")
npCastSuppressWatcher:RegisterEvent("UNIT_SPELLCAST_NOT_INTERRUPTIBLE")
npCastSuppressWatcher:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
npCastSuppressWatcher:RegisterEvent("UNIT_SPELLCAST_CHANNEL_UPDATE")
npCastSuppressWatcher:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
npCastSuppressWatcher:SetScript("OnEvent", function(_, event, unit)
    SuppressBlizzardNameplateCastbars()
    if event == "NAME_PLATE_UNIT_REMOVED" then
        local plate = unit and C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
        HidePlateLiveCastbar(plate)
    elseif event == "UNIT_SPELLCAST_INTERRUPTED" then
        RefreshNameplateLiveCastbar(unit, true)
    else
        RefreshNameplateLiveCastbar(unit, false)
    end
end)
ns.nameplateTestMode = false