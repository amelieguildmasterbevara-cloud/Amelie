-- UnitFrames.lua: Custom Faded-Glass Player & Target Unit Frames + Glowing Round Class Orbs
local addonName, ns = ...

local DEFAULT_UF_WIDTH = 220
local DEFAULT_UF_HEIGHT = 36
ns.DEFAULT_UF_WIDTH = DEFAULT_UF_WIDTH
ns.DEFAULT_UF_HEIGHT = DEFAULT_UF_HEIGHT

local playerHolder, targetHolder
local playerFrame, targetFrame
ns.unitFrameTestMode = false

function ns.GetCustomUnitFrame(unit)
    if unit == "player" then return playerFrame end
    if unit == "target" then return targetFrame end
    return nil
end

local function IsCustomUnitFramesEnabled()
    return true
end
ns.IsCustomUnitFramesEnabled = IsCustomUnitFramesEnabled

local function GetUnitNameColor(unit)
    if UnitIsPlayer(unit) then
        local _, classFile = UnitClass(unit)
        local c = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
        if c then
            return c.r, c.g, c.b
        end
    end
    local reaction = UnitReaction(unit, "player")
    if reaction then
        if reaction >= 5 then
            return 0.45, 0.96, 0.65
        elseif reaction == 4 then
            return 1.0, 0.88, 0.35
        else
            return 1.0, 0.45, 0.45
        end
    end
    return 1, 1, 1
end

local function SetBlizzardUnitFramesHidden(hide)
    if InCombatLockdown() then return end
    for _, frame in ipairs({ PlayerFrame, TargetFrame }) do
        if frame then
            if hide then
                frame:SetAlpha(0)
                frame:EnableMouse(false)
            else
                frame:SetAlpha(1)
                frame:EnableMouse(true)
            end
        end
    end
end

local function CreateGlassUnitFrame(name, unit, holder)
    -- Keep SecureUnitButtonTemplate always shown; toggle Visual alpha on target change to avoid SecureStateDriver taint in 12.1.7
    local f = CreateFrame("Button", name, UIParent, "SecureUnitButtonTemplate")
    f:SetAllPoints(holder)
    f:SetFrameStrata("LOW")
    f:SetAttribute("unit", unit)
    f:SetAttribute("*type1", "target")
    f:SetAttribute("*type2", "togglemenu")
    f:RegisterForClicks("AnyUp")
    f.unit = unit
    f:Show()

    -- Pure visual child frame so BackdropTemplate never taints the SecureUnitButtonTemplate
    local visual = CreateFrame("Frame", nil, f, "BackdropTemplate")
    visual:SetAllPoints(f)
    visual:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    visual:SetBackdropColor(0.05, 0.08, 0.12, 0.72)
    visual:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.85)
    f.Visual = visual

    local topSheen = visual:CreateTexture(nil, "ARTWORK")
    topSheen:SetHeight(1)
    topSheen:SetPoint("TOPLEFT", visual, "TOPLEFT", 1, -1)
    topSheen:SetPoint("TOPRIGHT", visual, "TOPRIGHT", -1, -1)
    topSheen:SetColorTexture(0.55, 0.96, 1.0, 0.45)

    -- Health StatusBar (full height when no PowerBar on target)
    local hp = CreateFrame("StatusBar", nil, visual)
    hp:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    hp:SetStatusBarColor(0.20, 0.76, 0.94, 0.78)
    hp:SetPoint("TOPLEFT", visual, "TOPLEFT", 2, -2)
    hp:SetPoint("BOTTOMRIGHT", visual, "BOTTOMRIGHT", -2, unit == "player" and 8 or 2)
    f.HealthBar = hp

    local hpBG = hp:CreateTexture(nil, "BACKGROUND")
    hpBG:SetAllPoints(hp)
    hpBG:SetColorTexture(0.04, 0.07, 0.11, 0.55)

    local glassGrad = hp:CreateTexture(nil, "ARTWORK")
    glassGrad:SetAllPoints(hp)
    glassGrad:SetTexture("Interface\\Buttons\\WHITE8X8")
    if glassGrad.SetGradient and CreateColor then
        glassGrad:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.18), CreateColor(1, 1, 1, 0.14))
    else
        glassGrad:SetVertexColor(1, 1, 1, 0.08)
    end

    if unit == "player" then
        local divider = visual:CreateTexture(nil, "ARTWORK")
        divider:SetHeight(1)
        divider:SetPoint("TOPLEFT", hp, "BOTTOMLEFT", 0, 0)
        divider:SetPoint("TOPRIGHT", hp, "BOTTOMRIGHT", 0, 0)
        divider:SetColorTexture(0.28, 0.88, 0.94, 0.45)

        -- Power StatusBar (Player only)
        local power = CreateFrame("StatusBar", nil, visual)
        power:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        power:SetStatusBarColor(0.93, 0.87, 0.77, 0.91)
        power:SetPoint("TOPLEFT", divider, "BOTTOMLEFT", 0, 0)
        power:SetPoint("BOTTOMRIGHT", visual, "BOTTOMRIGHT", -2, 2)
        f.PowerBar = power

        local powerBG = power:CreateTexture(nil, "BACKGROUND")
        powerBG:SetAllPoints(power)
        powerBG:SetColorTexture(0.03, 0.05, 0.08, 0.65)
    end


    -- Text Overlay
    local textOverlay = CreateFrame("Frame", nil, visual)
    textOverlay:SetAllPoints(hp)
    textOverlay:SetFrameLevel(hp:GetFrameLevel() + 5)

    local nameText = textOverlay:CreateFontString(nil, "OVERLAY")
    nameText:SetPoint("LEFT", textOverlay, "LEFT", 7, 0)
    nameText:SetPoint("RIGHT", textOverlay, "RIGHT", -68, 0)
    nameText:SetJustifyH("LEFT")
    nameText:SetWordWrap(false)
    nameText:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
    nameText:SetTextColor(1, 1, 1, 1)
    f.NameText = nameText

    local hpText = textOverlay:CreateFontString(nil, "OVERLAY")
    hpText:SetPoint("RIGHT", textOverlay, "RIGHT", -7, 0)
    hpText:SetJustifyH("RIGHT")
    hpText:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
    hpText:SetTextColor(0.82, 0.98, 1.0, 1)
    f.HealthText = hpText

    -- Raid Target Icon
    local raidIcon = textOverlay:CreateTexture(nil, "OVERLAY")
    raidIcon:SetSize(16, 16)
    raidIcon:SetPoint("TOP", visual, "TOP", 0, 8)
    raidIcon:Hide()
    f.RaidIcon = raidIcon

    -- Combat Indicator & Glowing Round Orbs for Player
    if unit == "player" then
        local combatIcon = textOverlay:CreateTexture(nil, "OVERLAY")
        combatIcon:SetSize(15, 15)
        combatIcon:SetPoint("BOTTOMLEFT", visual, "TOPLEFT", 2, 2)
        combatIcon:SetTexture("Interface\\CharacterFrame\\UI-StateIcon")
        combatIcon:SetTexCoord(0.5, 1.0, 0.0, 0.49)
        combatIcon:Hide()
        f.CombatIcon = combatIcon

        local cpContainer = CreateFrame("Frame", nil, visual)
        cpContainer:SetHeight(16)
        cpContainer:SetPoint("TOPLEFT", visual, "BOTTOMLEFT", 0, -4)
        cpContainer:SetPoint("TOPRIGHT", visual, "BOTTOMRIGHT", 0, -4)
        cpContainer:Hide()

        cpContainer.Orbs = {}
        for i = 1, 10 do
            local orb = CreateFrame("Frame", nil, cpContainer)
            orb:SetSize(15, 15)

            -- Dark glass ring/socket behind each round ball
            local bgRing = orb:CreateTexture(nil, "BACKGROUND")
            bgRing:SetAllPoints(orb)
            bgRing:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMaskSmall")
            bgRing:SetVertexColor(0.05, 0.09, 0.14, 0.92)

            -- Cyan-ice outer rim
            local rim = orb:CreateTexture(nil, "BORDER")
            rim:SetPoint("TOPLEFT", orb, "TOPLEFT", -1, 1)
            rim:SetPoint("BOTTOMRIGHT", orb, "BOTTOMRIGHT", 1, -1)
            rim:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMaskSmall")
            rim:SetVertexColor(0.28, 0.88, 0.94, 0.70)

            -- Colored round orb fill
            local fill = orb:CreateTexture(nil, "ARTWORK")
            fill:SetPoint("TOPLEFT", orb, "TOPLEFT", 1.5, -1.5)
            fill:SetPoint("BOTTOMRIGHT", orb, "BOTTOMRIGHT", -1.5, 1.5)
            fill:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMaskSmall")
            fill:SetVertexColor(0.22, 0.94, 0.72, 1)

            -- Soft additive glass highlight/glow when active
            local glow = orb:CreateTexture(nil, "OVERLAY")
            glow:SetPoint("TOPLEFT", orb, "TOPLEFT", -2, 2)
            glow:SetPoint("BOTTOMRIGHT", orb, "BOTTOMRIGHT", 2, -2)
            glow:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMaskSmall")
            glow:SetBlendMode("ADD")
            glow:SetVertexColor(0.35, 1.0, 0.85, 0.35)

            orb.Fill = fill
            orb.Glow = glow
            orb.Rim = rim
            orb:Hide()
            cpContainer.Orbs[i] = orb
        end
                        f.ClassPowerFrame = cpContainer
    end

    return f

end

local function GetActiveClassPowerInfo()
    local _, classFile = UnitClass("player")
    local spec = GetSpecialization and GetSpecialization()

    if classFile == "MONK" then
        if spec == 3 and Enum and Enum.PowerType and Enum.PowerType.Chi then -- Windwalker
            return Enum.PowerType.Chi, 0.22, 0.94, 0.72
        end
    elseif classFile == "ROGUE" or classFile == "DRUID" then
        if Enum and Enum.PowerType and Enum.PowerType.ComboPoints then
            local maxCP = UnitPowerMax("player", Enum.PowerType.ComboPoints)
            if maxCP and maxCP > 0 then
                return Enum.PowerType.ComboPoints, 0.98, 0.78, 0.22
            end
        end
    elseif classFile == "PALADIN" then
        if Enum and Enum.PowerType and Enum.PowerType.HolyPower then
            return Enum.PowerType.HolyPower, 0.96, 0.86, 0.30
        end
    elseif classFile == "WARLOCK" then
        if Enum and Enum.PowerType and Enum.PowerType.SoulShards then
            return Enum.PowerType.SoulShards, 0.68, 0.42, 0.96
        end
    elseif classFile == "MAGE" then
        if spec == 1 and Enum and Enum.PowerType and Enum.PowerType.ArcaneCharges then -- Arcane
            return Enum.PowerType.ArcaneCharges, 0.35, 0.78, 1.00
        end
    elseif classFile == "EVOKER" then
        if Enum and Enum.PowerType and Enum.PowerType.Essence then
            return Enum.PowerType.Essence, 0.24, 0.85, 0.78
        end
		elseif classFile == "DEATHKNIGHT" then
return "RUNES", 0.35, 0.85, 0.98
end
return nil
end
local function GetChargedComboPointsSet(pType)
    local charged = {}
    if not Enum or not Enum.PowerType or pType ~= Enum.PowerType.ComboPoints then
        return charged
    end
    if not GetUnitChargedPowerPoints then
        return charged
    end

    local ok, list = pcall(GetUnitChargedPowerPoints, "player", pType)
    if not ok or type(list) ~= "table" then
        ok, list = pcall(GetUnitChargedPowerPoints, "player")
    end

    if ok and type(list) == "table" then
        for k, v in pairs(list) do
            if type(v) == "number" then
                charged[v] = true
            elseif type(k) == "number" and v == true then
                charged[k] = true
            end
        end
    end
    return charged
end

local function EnsureChargeCore(orb)
    if orb.ChargeCore then return end
    local core = orb:CreateTexture(nil, "OVERLAY")
    core:SetPoint("CENTER", orb, "CENTER", 0, 0)
    core:SetSize(7, 7)
    core:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMaskSmall")
    core:SetBlendMode("ADD")
    core:SetVertexColor(0.85, 1.0, 1.0, 0.95)
    core:Hide()
    orb.ChargeCore = core
end

local function LayoutOrbs(cpFrame, maxPips, activeCount, r, g, b, chargedSet)
    local orbSize = 15
    local gap = 6
    local totalRowW = (maxPips * orbSize) + ((maxPips - 1) * gap)
    local startX = math.floor((cpFrame:GetWidth() - totalRowW) * 0.5)
    chargedSet = chargedSet or {}

    for i = 1, 10 do
        local orb = cpFrame.Orbs[i]
        if i <= maxPips then
            EnsureChargeCore(orb)
            local isCharged = chargedSet[i] == true
            local isFilled = i <= activeCount

            orb:ClearAllPoints()
            orb:SetSize(orbSize, orbSize)
            orb:SetPoint("LEFT", cpFrame, "LEFT", startX + (i - 1) * (orbSize + gap), 0)

            if isCharged then
                if isFilled then
                    orb.Fill:SetVertexColor(0.15, 0.92, 1.00, 1)
                    orb.Glow:SetVertexColor(0.25, 0.96, 1.00, 0.95)
                    orb.Glow:Show()
                    orb.Rim:SetVertexColor(1.00, 1.00, 1.00, 1.00)
                    orb.ChargeCore:SetVertexColor(1.00, 0.35, 0.95, 1.00)
                    orb.ChargeCore:Show()
                else
                    orb.Fill:SetVertexColor(0.12, 0.45, 0.65, 0.65)
                    orb.Glow:SetVertexColor(0.20, 0.85, 1.00, 0.45)
                    orb.Glow:Show()
                    orb.Rim:SetVertexColor(0.95, 0.45, 0.95, 0.95)
                    orb.ChargeCore:SetVertexColor(0.95, 0.45, 0.95, 0.75)
                    orb.ChargeCore:Show()
                end
            elseif isFilled then
                orb.Fill:SetVertexColor(r, g, b, 1)
                orb.Glow:SetVertexColor(r, g, b, 0.42)
                orb.Glow:Show()
                orb.Rim:SetVertexColor(0.45, 0.96, 1.0, 0.90)
                orb.ChargeCore:Hide()
            else
                orb.Fill:SetVertexColor(r * 0.35, g * 0.35, b * 0.35, 0.30)
                orb.Glow:Hide()
                orb.Rim:SetVertexColor(0.28, 0.88, 0.94, 0.45)
                orb.ChargeCore:Hide()
            end
            orb:Show()
        else
            orb:Hide()
        end
    end
end

local function UpdatePlayerClassPower()
    if not playerFrame or not playerFrame.ClassPowerFrame then return end
    local cpFrame = playerFrame.ClassPowerFrame
    if not IsCustomUnitFramesEnabled() then
        cpFrame:Hide()
        return
    end
    if ns.unitFrameTestMode and ns.uiUnlocked then
        cpFrame:Show()
        LayoutOrbs(cpFrame, 5, 4, 0.22, 0.94, 0.72, { [2] = true, [5] = true })
        return
    end

    local pType, r, g, b = GetActiveClassPowerInfo()
    if not pType then
        cpFrame:Hide()
        return
    end

    if pType == "RUNES" then
        local readyCount = 0
        for i = 1, 6 do
            local _, _, runeReady = GetRuneCooldown(i)
            if runeReady then readyCount = readyCount + 1 end
        end
        cpFrame:Show()
        LayoutOrbs(cpFrame, 6, readyCount, r, g, b)
        return
    end

    local maxPips = UnitPowerMax("player", pType)
    local curPips = UnitPower("player", pType)
    if not maxPips or maxPips <= 0 or (issecretvalue and (issecretvalue(maxPips) or issecretvalue(curPips))) then
        cpFrame:Hide()
        return
    end

    local chargedSet = GetChargedComboPointsSet(pType)
    cpFrame:Show()
    LayoutOrbs(cpFrame, maxPips, curPips, r, g, b, chargedSet)
end
local function GetUnitClassColor(unit)
    if not unit or not UnitIsPlayer(unit) then return nil end
    local _, classFile = UnitClass(unit)
    if not classFile or (issecretvalue and issecretvalue(classFile)) then return nil end
    if C_ClassColor and C_ClassColor.GetClassColor then
        local ok, c = pcall(C_ClassColor.GetClassColor, classFile)
        if ok and c and c.r then return c.r, c.g, c.b end
    end
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
    if c then return c.r, c.g, c.b end
    return nil
end

local function UpdateUnitFrameData(f)
if not f then return end
local unit = f.unit
if ns.unitFrameTestMode and ns.uiUnlocked then
f.HealthBar:SetMinMaxValues(0, 100)
f.HealthBar:SetValue(unit == "player" and 84 or 62)
f.HealthBar:SetStatusBarColor(0.20, 0.76, 0.94, 0.78)
if f.PowerBar then
    f.PowerBar:SetMinMaxValues(0, 100)
    f.PowerBar:SetValue(75)
    f.PowerBar:SetStatusBarColor(0.93, 0.87, 0.77, 0.91)
end

f.NameText:SetText(unit == "player" and "Amelie (Player)" or "Target Preview")
f.NameText:SetTextColor(1, 1, 1, 1)
f.HealthText:SetText(unit == "player" and "4.2M" or "8.6M")
f.HealthText:Show()
if not InCombatLockdown() then f:Show() end
return
end
if not UnitExists(unit) then
        if unit == "target" and f.Visual then
            f.Visual:SetAlpha(0)
            if not InCombatLockdown() then
                f:EnableMouse(false)
            end
        end
        return
    end

    if unit == "target" and f.Visual and IsCustomUnitFramesEnabled() then
        f.Visual:SetAlpha(1)
        if not InCombatLockdown() then
            f:EnableMouse(true)
        end
    end
local uName = UnitName(unit)
    pcall(function() f.NameText:SetText(uName or "") end)
    f.NameText:SetTextColor(1, 1, 1, 1)
local r, g, b = GetUnitClassColor(unit)
if r then
    f.HealthBar:SetStatusBarColor(r, g, b, 0.78)
elseif unit == "target" and UnitIsEnemy("player", "target") then
    f.HealthBar:SetStatusBarColor(0.86, 0.26, 0.30, 0.78)
else
    f.HealthBar:SetStatusBarColor(0.20, 0.76, 0.94, 0.78)
end
local curHP = UnitHealth(unit)
local maxHP = UnitHealthMax(unit)
pcall(function()
f.HealthBar:SetMinMaxValues(0, maxHP)
f.HealthBar:SetValue(curHP)
end)
if UnitIsDeadOrGhost(unit) then
f.HealthText:SetText("|cffff5555Dead|r")
f.HealthText:Show()
elseif ns.ApplyHealthNumberToFontString then
ns.ApplyHealthNumberToFontString(f.HealthText, unit)
end
if f.PowerBar then
    local _, classFile = UnitClass("player")
    local spec = GetSpecialization and GetSpecialization()
    if classFile == "MONK" and spec == 1 then
        -- Brewmaster Monk: Show Stagger (Green -> Yellow -> Red) in bottom strip
        local ok = pcall(function()
            local curStagger = UnitStagger("player") or 0
            local maxHP = UnitHealthMax("player") or 1
            if issecretvalue and (issecretvalue(curStagger) or issecretvalue(maxHP)) then
                f.PowerBar:SetStatusBarColor(0.32, 0.92, 0.45, 0.92)
                f.PowerBar:SetMinMaxValues(0, maxHP)
                f.PowerBar:SetValue(curStagger)
            else
                local pct = maxHP > 0 and ((curStagger / maxHP) * 100) or 0
                if pct >= 60 then
                    f.PowerBar:SetStatusBarColor(0.96, 0.25, 0.25, 0.95)
                elseif pct >= 30 then
                    f.PowerBar:SetStatusBarColor(0.98, 0.78, 0.22, 0.92)
                else
                    f.PowerBar:SetStatusBarColor(0.32, 0.92, 0.45, 0.92)
                end
                f.PowerBar:SetMinMaxValues(0, math.max(1, maxHP))
                f.PowerBar:SetValue(curStagger)
            end
        end)
        if not ok then
            f.PowerBar:SetMinMaxValues(0, 1)
            f.PowerBar:SetValue(0)
        end
    else
        -- Shadow Priest (Insanity), Balance Druid (Astral Power), Elemental Shaman (Maelstrom), or default Power
        local overridePowerType
        if Enum and Enum.PowerType then
            if classFile == "PRIEST" and spec == 3 then
                overridePowerType = Enum.PowerType.Insanity
            elseif classFile == "DRUID" and spec == 1 then
                overridePowerType = Enum.PowerType.LunarPower
            elseif classFile == "SHAMAN" and spec == 1 then
                overridePowerType = Enum.PowerType.Maelstrom
            end
        end
        f.PowerBar:SetStatusBarColor(0.93, 0.87, 0.77, 0.91)
        local curP = overridePowerType and UnitPower(unit, overridePowerType) or UnitPower(unit)
        local maxP = overridePowerType and UnitPowerMax(unit, overridePowerType) or UnitPowerMax(unit)
        pcall(function()
            f.PowerBar:SetMinMaxValues(0, maxP)
            f.PowerBar:SetValue(curP)
        end)
    end
end


local idx = GetRaidTargetIndex(unit)
if idx and (not issecretvalue or not issecretvalue(idx)) then
SetRaidTargetIconTexture(f.RaidIcon, idx)
f.RaidIcon:Show()
else
f.RaidIcon:Hide()
end
if f.CombatIcon then
if InCombatLockdown() then
f.CombatIcon:Show()
else
f.CombatIcon:Hide()
end
end
end
local function ApplyUnitFrameSizes()
if InCombatLockdown() then return end
AmelieDB = AmelieDB or {}
local pw = AmelieDB.playerFrameWidth or DEFAULT_UF_WIDTH
local ph = AmelieDB.playerFrameHeight or DEFAULT_UF_HEIGHT
local tw = AmelieDB.targetFrameWidth or DEFAULT_UF_WIDTH
local th = AmelieDB.targetFrameHeight or DEFAULT_UF_HEIGHT
if playerHolder then
playerHolder:SetSize(pw, ph)
end
if targetHolder then
targetHolder:SetSize(tw, th)
end
if playerFrame then
local fontSize = math.max(10, math.floor(ph * 0.34))
playerFrame.NameText:SetFont(STANDARD_TEXT_FONT, fontSize, "OUTLINE")
playerFrame.HealthText:SetFont(STANDARD_TEXT_FONT, fontSize, "OUTLINE")
end
if targetFrame then
local fontSize = math.max(10, math.floor(th * 0.34))
targetFrame.NameText:SetFont(STANDARD_TEXT_FONT, fontSize, "OUTLINE")
targetFrame.HealthText:SetFont(STANDARD_TEXT_FONT, fontSize, "OUTLINE")
end
UpdatePlayerClassPower()
end
ns.ApplyUnitFrameSizes = ApplyUnitFrameSizes
local function UpdateUnitFrameTestPreview()
    if InCombatLockdown() then return end
    if targetFrame and targetFrame.Visual then
        if ns.unitFrameTestMode and ns.uiUnlocked then
            targetFrame.Visual:SetAlpha(1)
            targetFrame:EnableMouse(true)
        elseif IsCustomUnitFramesEnabled() and UnitExists("target") then
            targetFrame.Visual:SetAlpha(1)
            targetFrame:EnableMouse(true)
        else
            targetFrame.Visual:SetAlpha(0)
            targetFrame:EnableMouse(false)
        end
    end
    UpdateUnitFrameData(playerFrame)
    UpdateUnitFrameData(targetFrame)
    UpdatePlayerClassPower()
end
ns.UpdateUnitFrameTestPreview = UpdateUnitFrameTestPreview

local function RefreshCustomUnitFramesVisibility()
if InCombatLockdown() then return end
local enabled = IsCustomUnitFramesEnabled()
SetBlizzardUnitFramesHidden(enabled)
if playerFrame then
if enabled then
playerFrame:Show()
UpdateUnitFrameData(playerFrame)
else
playerFrame:Hide()
end
end
if targetFrame then
        if enabled then
            targetFrame:Show()
            if targetFrame.Visual then
                targetFrame.Visual:SetAlpha(UnitExists("target") and 1 or 0)
            end
            targetFrame:EnableMouse(UnitExists("target") and true or false)
            UpdateUnitFrameData(targetFrame)
        else
            if targetFrame.Visual then
                targetFrame.Visual:SetAlpha(0)
            end
            targetFrame:EnableMouse(false)
            targetFrame:Hide()
        end
    end
UpdatePlayerClassPower()
if ns.RefreshAllAbsorbOverlays then
ns.RefreshAllAbsorbOverlays()
end
end
ns.RefreshCustomUnitFramesVisibility = RefreshCustomUnitFramesVisibility
local function SetupUnitFrames()
if playerHolder or not ns.Amelie or not ns.AttachDragOverlay then return end
AmelieDB = AmelieDB or {}
local pCfg = {
id = "playerframe",
shortLabel = "Player",
label = "Player Unit Frame",
isBlizzMover = true,
defaultPoint = { "CENTER", "UIParent", "CENTER", -250, -185 },
}
playerHolder = CreateFrame("Frame", "AmeliePlayerFrameHolder", UIParent)
playerHolder:SetSize(AmelieDB.playerFrameWidth or DEFAULT_UF_WIDTH, AmelieDB.playerFrameHeight or DEFAULT_UF_HEIGHT)
playerHolder:SetMovable(true)
playerHolder:SetClampedToScreen(true)
playerHolder.config = pCfg
ns.Amelie["playerframe"] = playerHolder
if ns.ApplySavedHolderPosition then
ns.ApplySavedHolderPosition(playerHolder, pCfg)
else
playerHolder:SetPoint("CENTER", UIParent, "CENTER", -250, -185)
end
ns.AttachDragOverlay(playerHolder, pCfg)
playerFrame = CreateGlassUnitFrame("AmeliePlayerUnitFrame", "player", playerHolder)
local tCfg = {
id = "targetframe",
shortLabel = "Target",
label = "Target Unit Frame",
isBlizzMover = true,
defaultPoint = { "CENTER", "UIParent", "CENTER", 250, -185 },
}
targetHolder = CreateFrame("Frame", "AmelieTargetFrameHolder", UIParent)
targetHolder:SetSize(AmelieDB.targetFrameWidth or DEFAULT_UF_WIDTH, AmelieDB.targetFrameHeight or DEFAULT_UF_HEIGHT)
targetHolder:SetMovable(true)
targetHolder:SetClampedToScreen(true)
targetHolder.config = tCfg
ns.Amelie["targetframe"] = targetHolder
if ns.ApplySavedHolderPosition then
ns.ApplySavedHolderPosition(targetHolder, tCfg)
else
targetHolder:SetPoint("CENTER", UIParent, "CENTER", 250, -185)
end
ns.AttachDragOverlay(targetHolder, tCfg)
targetFrame = CreateGlassUnitFrame("AmelieTargetUnitFrame", "target", targetHolder)
ApplyUnitFrameSizes()
RefreshCustomUnitFramesVisibility()
UpdatePlayerClassPower()
if ns.RefreshAllAbsorbOverlays then
ns.RefreshAllAbsorbOverlays()
end
end
local ufEvents = CreateFrame("Frame")
ufEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
ufEvents:RegisterEvent("PLAYER_TARGET_CHANGED")
ufEvents:RegisterEvent("PLAYER_REGEN_DISABLED")
ufEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
ufEvents:RegisterEvent("RAID_TARGET_UPDATE")
ufEvents:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
ufEvents:RegisterEvent("UPDATE_SHAPESHIFT_FORM")
ufEvents:RegisterEvent("RUNE_POWER_UPDATE")
ufEvents:RegisterUnitEvent("UNIT_HEALTH", "player", "target")
ufEvents:RegisterUnitEvent("UNIT_MAXHEALTH", "player", "target")
ufEvents:RegisterUnitEvent("UNIT_POWER_UPDATE", "player", "target")
ufEvents:RegisterUnitEvent("UNIT_MAXPOWER", "player", "target")
ufEvents:RegisterUnitEvent("UNIT_DISPLAYPOWER", "player", "target")
ufEvents:RegisterUnitEvent("UNIT_POWER_POINT_CHARGE", "player")
ufEvents:RegisterUnitEvent("UNIT_NAME_UPDATE", "player", "target")
ufEvents:RegisterUnitEvent("UNIT_AURA", "player")

ufEvents:SetScript("OnEvent", function(_, event, unit)
if event == "PLAYER_ENTERING_WORLD" then
SetupUnitFrames()
UpdateUnitFrameData(playerFrame)
UpdateUnitFrameData(targetFrame)
UpdatePlayerClassPower()
elseif event == "PLAYER_TARGET_CHANGED" then
UpdateUnitFrameData(targetFrame)
elseif event == "PLAYER_SPECIALIZATION_CHANGED" or event == "UPDATE_SHAPESHIFT_FORM" or event == "RUNE_POWER_UPDATE" or event == "UNIT_POWER_POINT_CHARGE" then
UpdatePlayerClassPower()
elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
UpdateUnitFrameData(playerFrame)
UpdatePlayerClassPower()
if event == "PLAYER_REGEN_ENABLED" then
RefreshCustomUnitFramesVisibility()
end
elseif event == "RAID_TARGET_UPDATE" then
UpdateUnitFrameData(playerFrame)
UpdateUnitFrameData(targetFrame)
elseif unit == "player" then
UpdateUnitFrameData(playerFrame)
UpdatePlayerClassPower()
elseif unit == "target" then
UpdateUnitFrameData(targetFrame)
end
end)