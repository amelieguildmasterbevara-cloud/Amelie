-- ArenaFrames.lua: Independent Faded-Glass Enemy Arena Frames (arena1-arena3)
local addonName, ns = ...

local DEFAULT_ARENA_CELL_W = 140
local DEFAULT_ARENA_CELL_H = 38
local DEFAULT_ARENA_GAP = 0
local MAX_ARENA_CELLS = 3

ns.DEFAULT_ARENA_CELL_W = DEFAULT_ARENA_CELL_W
ns.DEFAULT_ARENA_CELL_H = DEFAULT_ARENA_CELL_H
ns.DEFAULT_ARENA_GAP = DEFAULT_ARENA_GAP

local arenaHolder = nil
local arenaCells = {}

ns.arenaFrameTestMode = false

local TEST_ARENA_DATA = {
    { name = "Mizzsix",  class = "ROGUE",   hp = 100, absorb = 0  },
    { name = "Fubinaca", class = "PRIEST",  hp = 78,  absorb = 30 },
    { name = "Kaelen",   class = "MAGE",    hp = 62,  absorb = 20 },
}

local function IsArenaClassColorEnabled()
    return AmelieDB == nil or AmelieDB.arenaClassColor ~= false
end

local function IsCustomArenaFramesEnabled()
    return AmelieDB == nil or AmelieDB.useCustomArenaFrames ~= false
end
ns.IsCustomArenaFramesEnabled = IsCustomArenaFramesEnabled

local function IsSecret(val)
    if val == nil then return false end
    if issecretvalue and issecretvalue(val) then return true end
    if canaccessvalue and not canaccessvalue(val) then return true end
    return false
end

local function GetClassColorTable(classFile)
    if not IsArenaClassColorEnabled() or not classFile or IsSecret(classFile) then
        return nil
    end
    if C_ClassColor and C_ClassColor.GetClassColor then
        local ok, color = pcall(C_ClassColor.GetClassColor, classFile)
        if ok and color and color.r then
            return color
        end
    end
    return RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile] or nil
end

local function SetBlizzardArenaFramesHidden(hide)
    if InCombatLockdown() then return end
    for _, frame in ipairs({ CompactArenaFrame, ArenaEnemyFramesContainer, ArenaEnemyMatchFramesContainer }) do
        if frame then
            frame:SetAlpha(hide and 0 or 1)
            frame:EnableMouse(not hide)
            if hide and frame.Hide then
                pcall(frame.Hide, frame)
            end
        end
    end
end

local function AttachEnergyDeflectorAbsorb(hb)
    if not hb then return nil end
    local sb = CreateFrame("StatusBar", nil, hb)
    if not sb then return nil end
    sb:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    sb:SetStatusBarColor(0.28, 0.88, 0.94, 0.45)
    sb:SetReverseFill(true)
    sb:SetFrameStrata(hb:GetFrameStrata())
    sb:SetFrameLevel(hb:GetFrameLevel() + 5)
    sb:SetAllPoints(hb)
    sb:SetMinMaxValues(0, 1)
    sb:SetValue(0)
    sb:EnableMouse(false)
    sb:Hide()
    return sb
end

local function CreateArenaCell(index)
    local unit = "arena" .. index
    local cell = CreateFrame("Button", "AmelieArenaCell" .. index, UIParent, "SecureUnitButtonTemplate")
    cell:SetFrameStrata("LOW")
    cell:SetAttribute("unit", unit)
    cell:SetAttribute("*type1", "target")
    cell:SetAttribute("*type2", "focus")
    cell:RegisterForClicks("AnyUp")
    cell.index = index
    cell.activeUnit = unit
    cell:Show()

    local visual = CreateFrame("Frame", nil, cell, "BackdropTemplate")
    visual:SetAllPoints(cell)
    visual:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    visual:SetBackdropColor(0.05, 0.08, 0.12, 0.75)
    visual:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.85)
    visual:SetAlpha(0)
    visual:Hide()
    cell.Visual = visual

    local hp = CreateFrame("StatusBar", nil, visual)
    hp:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    hp:SetStatusBarColor(0.86, 0.24, 0.24, 0.82)
    hp:SetPoint("TOPLEFT", visual, "TOPLEFT", 2, -2)
    hp:SetPoint("BOTTOMRIGHT", visual, "BOTTOMRIGHT", -2, 2)
    cell.HealthBar = hp

    local hpBG = hp:CreateTexture(nil, "BACKGROUND")
    hpBG:SetAllPoints(hp)
    hpBG:SetColorTexture(0.04, 0.07, 0.11, 0.58)

    cell.AbsorbBar = AttachEnergyDeflectorAbsorb(hp)

    local overlay = CreateFrame("Frame", nil, visual)
    overlay:SetAllPoints(hp)
    overlay:SetFrameLevel(hp:GetFrameLevel() + 8)

    local nameText = overlay:CreateFontString(nil, "OVERLAY")
    nameText:SetPoint("TOPLEFT", overlay, "TOPLEFT", 6, -4)
    nameText:SetPoint("RIGHT", overlay, "RIGHT", -6, 0)
    nameText:SetJustifyH("LEFT")
    nameText:SetWordWrap(false)
    nameText:SetFont("Fonts/ARIALN.TTF", 12, "OUTLINE")
    nameText:SetTextColor(1, 1, 1, 1)
    cell.NameText = nameText

    return cell
end

local function UpdateArenaCellAbsorb(cell, unit, isTest)
    local sb = cell.AbsorbBar
    if not sb then return end
    sb:SetValue(0)
    sb:Hide()
end

local function HideArenaCell(cell)
    if not cell then return end
    if cell.AbsorbBar and cell.AbsorbBar.Hide then
        pcall(cell.AbsorbBar.Hide, cell.AbsorbBar)
    end
    if cell.Visual then
        if cell.Visual.SetAlpha then
            pcall(cell.Visual.SetAlpha, cell.Visual, 0)
        end
        if cell.Visual.Hide then
            pcall(cell.Visual.Hide, cell.Visual)
        end
    end
    if not InCombatLockdown() and cell.EnableMouse then
        pcall(cell.EnableMouse, cell, false)
    end
end

local function UpdateSingleArenaCell(cell, isTest)
    if not cell then return end
    if not IsCustomArenaFramesEnabled() then
        HideArenaCell(cell)
        return
    end

    if isTest then
        local sample = TEST_ARENA_DATA[cell.index]
        if sample then
            cell.Visual:Show()
            cell.Visual:SetAlpha(1)
            if not InCombatLockdown() then cell:EnableMouse(true) end
            cell.HealthBar:SetMinMaxValues(0, 100)
            cell.HealthBar:SetValue(sample.hp)
            local cc = IsArenaClassColorEnabled() and sample.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[sample.class]
            if cc then
                cell.HealthBar:SetStatusBarColor(cc.r, cc.g, cc.b, 0.82)
            else
                cell.HealthBar:SetStatusBarColor(0.86, 0.24, 0.24, 0.82)
            end
            cell.NameText:SetText(sample.name)
            UpdateArenaCellAbsorb(cell, nil, true)
        end
        return
    end

    local inArena = IsActiveBattlefieldArena and IsActiveBattlefieldArena()
    local unit = cell.activeUnit
    local numPrep = (inArena and GetNumArenaOpponentSpecs) and GetNumArenaOpponentSpecs() or 0
    if (not unit or not UnitExists(unit)) and numPrep >= cell.index then
        local okSpec, specID = pcall(GetArenaOpponentSpec, cell.index)
        local specName, classFile
        if okSpec and specID and not IsSecret(specID) and type(specID) == "number" and specID > 0 and GetSpecializationInfoByID then
            local okInfo, _, sName, _, _, _, cFile = pcall(GetSpecializationInfoByID, specID)
            if okInfo then
                specName, classFile = sName, cFile
            end
        end
        cell.Visual:Show()
        cell.Visual:SetAlpha(1)
        cell.HealthBar:SetMinMaxValues(0, 1)
        cell.HealthBar:SetValue(1)
        local cc = GetClassColorTable(classFile)
        if cc then
            cell.HealthBar:SetStatusBarColor(cc.r, cc.g, cc.b, 0.82)
        else
            cell.HealthBar:SetStatusBarColor(0.20, 0.76, 0.94, 0.72)
        end
        if cell.AbsorbBar and cell.AbsorbBar.Hide then
            pcall(cell.AbsorbBar.Hide, cell.AbsorbBar)
        end
        cell.NameText:SetText("Arena " .. cell.index)
        return
    end
    if not unit or not UnitExists(unit) then
        HideArenaCell(cell)
        return
    end

    cell.Visual:Show()
    cell.Visual:SetAlpha(1)
    if not InCombatLockdown() then cell:EnableMouse(true) end

    local uName = UnitName(unit)
    pcall(function() cell.NameText:SetText((not IsSecret(uName) and uName) or ("Arena " .. cell.index)) end)

    if UnitIsDeadOrGhost(unit) then
        cell.HealthBar:SetMinMaxValues(0, 1)
        cell.HealthBar:SetValue(0)
        cell.HealthBar:SetStatusBarColor(0.45, 0.45, 0.45, 0.65)
    else
        local cc = nil
        if IsArenaClassColorEnabled() then
            local _, classFile = UnitClass(unit)
            cc = GetClassColorTable(classFile)
        end
        if cc then
            cell.HealthBar:SetStatusBarColor(cc.r, cc.g, cc.b, 0.82)
        else
            cell.HealthBar:SetStatusBarColor(0.20, 0.76, 0.94, 0.72)
        end
        local curHP = UnitHealth(unit)
        local maxHP = UnitHealthMax(unit)
        pcall(function()
            cell.HealthBar:SetMinMaxValues(0, maxHP)
            cell.HealthBar:SetValue(curHP)
        end)
    end
    UpdateArenaCellAbsorb(cell, unit, false)
end

local function RefreshAllCustomArenaCells()
    for i = 1, MAX_ARENA_CELLS do
        UpdateSingleArenaCell(arenaCells[i], ns.arenaFrameTestMode)
    end
end
ns.RefreshAllCustomArenaCells = RefreshAllCustomArenaCells

local function ApplyCustomArenaFrameLayout()
    if InCombatLockdown() or not arenaHolder then return end
    AmelieDB = AmelieDB or {}
    local cw = AmelieDB.arenaCellWidth or DEFAULT_ARENA_CELL_W
    local ch = AmelieDB.arenaCellHeight or DEFAULT_ARENA_CELL_H
    local gap = DEFAULT_ARENA_GAP
    local totalH = (MAX_ARENA_CELLS * ch) + ((MAX_ARENA_CELLS - 1) * gap)
    arenaHolder:SetSize(cw, totalH)

    local nameFont = math.max(9, math.floor(ch * 0.34))
    for i = 1, MAX_ARENA_CELLS do
        local cell = arenaCells[i]
        if cell then
            cell:ClearAllPoints()
            cell:SetSize(cw, ch)
            cell:SetPoint("TOPLEFT", arenaHolder, "TOPLEFT", 0, -((i - 1) * (ch + gap)))
            cell.NameText:ClearAllPoints()
            cell.NameText:SetPoint("TOPLEFT", cell.HealthBar, "TOPLEFT", 6, -4)
            cell.NameText:SetPoint("RIGHT", cell.HealthBar, "RIGHT", -6, 0)
            cell.NameText:SetFont("Fonts/ARIALN.TTF", nameFont, "OUTLINE")
            if cell.AbsorbBar then
                if cell.AbsorbBar.ShieldCrest then
                    cell.AbsorbBar.ShieldCrest:SetHeight(ch + 2)
                end
                if cell.AbsorbBar.ShieldBackCap then
                    cell.AbsorbBar.ShieldBackCap:SetHeight(ch + 2)
                end
            end
        end
    end
    RefreshAllCustomArenaCells()
end
ns.ApplyCustomArenaFrameLayout = ApplyCustomArenaFrameLayout

local function UpdateCustomArenaTestPreview()
    RefreshAllCustomArenaCells()
end
ns.UpdateCustomArenaTestPreview = UpdateCustomArenaTestPreview

local function RefreshCustomArenaFramesVisibility()
    if InCombatLockdown() then return end
    SetBlizzardArenaFramesHidden(IsCustomArenaFramesEnabled())
    RefreshAllCustomArenaCells()
end
ns.RefreshCustomArenaFramesVisibility = RefreshCustomArenaFramesVisibility

local function SetupCustomArenaFrames()
    if arenaHolder or not ns.Amelie or not ns.AttachDragOverlay then return end
    AmelieDB = AmelieDB or {}
    local cw = AmelieDB.arenaCellWidth or DEFAULT_ARENA_CELL_W
    local ch = AmelieDB.arenaCellHeight or DEFAULT_ARENA_CELL_H
    local gap = AmelieDB.arenaCellGap or DEFAULT_ARENA_GAP

    local arenaCfg = {
        id = "arenaframes",
        shortLabel = "Arena",
        label = "Arena Frames",
        isBlizzMover = true,
        defaultPoint = { "CENTER", "UIParent", "CENTER", 560, 120 },
    }

    arenaHolder = CreateFrame("Frame", "AmelieArenaFramesHolder", UIParent)
    arenaHolder:SetSize(cw, (MAX_ARENA_CELLS * ch) + ((MAX_ARENA_CELLS - 1) * gap))
    arenaHolder:SetMovable(true)
    arenaHolder:SetClampedToScreen(true)
    arenaHolder.config = arenaCfg
    ns.Amelie["arenaframes"] = arenaHolder
    ns.Amelie.SetArenaTestMode = function(enabled)
        ns.arenaFrameTestMode = enabled and true or false
        RefreshAllCustomArenaCells()
    end

    if ns.ApplySavedHolderPosition then
        ns.ApplySavedHolderPosition(arenaHolder, arenaCfg)
    else
        arenaHolder:SetPoint("CENTER", UIParent, "CENTER", 560, 120)
    end
    ns.AttachDragOverlay(arenaHolder, arenaCfg)

    for i = 1, MAX_ARENA_CELLS do
        arenaCells[i] = CreateArenaCell(i)
    end

    ApplyCustomArenaFrameLayout()
    RefreshCustomArenaFramesVisibility()
end

local arenaEvents = CreateFrame("Frame")
arenaEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
arenaEvents:RegisterEvent("ARENA_OPPONENT_UPDATE")
arenaEvents:RegisterEvent("ARENA_PREP_OPPONENT_SPECIALIZATIONS")
arenaEvents:RegisterEvent("PVP_MATCH_COMPLETE")
arenaEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
arenaEvents:RegisterEvent("UNIT_HEALTH")
arenaEvents:RegisterEvent("UNIT_MAXHEALTH")
arenaEvents:RegisterEvent("UNIT_ABSORB_AMOUNT_CHANGED")
arenaEvents:RegisterEvent("UNIT_NAME_UPDATE")
arenaEvents:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_ENTERING_WORLD" then
        SetupCustomArenaFrames()
        RefreshAllCustomArenaCells()
    elseif event == "PVP_MATCH_COMPLETE" then
        for i = 1, MAX_ARENA_CELLS do
            if arenaCells[i] then HideArenaCell(arenaCells[i]) end
        end
    elseif event == "ARENA_OPPONENT_UPDATE" or event == "ARENA_PREP_OPPONENT_SPECIALIZATIONS" or event == "PLAYER_REGEN_ENABLED" then
        RefreshCustomArenaFramesVisibility()
    elseif unit and unit:match("^arena%d+$") then
        local idx = tonumber(unit:match("%d+"))
        if idx and arenaCells[idx] then
            UpdateSingleArenaCell(arenaCells[idx], ns.arenaFrameTestMode)
        end
    end
end)