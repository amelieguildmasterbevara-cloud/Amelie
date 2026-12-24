-- Absorbs.lua: Absorb shields, nameplate aura scale and combat cursor ring
-- (split from Amelie.lua, original lines 4177-4437)
local addonName, ns = ...

-- 12. Absorb Shields (Player, Target & Nameplates), Nameplate Aura Scale & Combat Cursor Ring
local absorbBars = {}

local function FindModernUnitHealthBar(unitFrame)
    if not unitFrame then return nil end
    local content = unitFrame.PlayerFrameContent or unitFrame.TargetFrameContent
    local main = content and (content.PlayerFrameContentMain or content.TargetFrameContentMain)
    local hbContainer = main and main.HealthBarsContainer
    if hbContainer then
        return hbContainer.HealthBar or hbContainer.healthBar
    end
    if unitFrame.HealthBarsContainer then
        return unitFrame.HealthBarsContainer.HealthBar or unitFrame.HealthBarsContainer.healthBar
    end
    return unitFrame.healthbar
end

local function UpdateUnitAbsorbBar(unit)
    if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
    if unit ~= "player" and unit ~= "target" then return end
    if AmelieDB and AmelieDB.showCustomAbsorbs == false then
        if absorbBars[unit] then absorbBars[unit]:Hide() end
        return
    end

    -- Prefer custom Amelie faded-glass unit frames when enabled
    local customUF = ns.GetCustomUnitFrame and ns.GetCustomUnitFrame(unit)
    local hb
    if customUF and customUF.HealthBar and (AmelieDB == nil or AmelieDB.useCustomUnitFrames ~= false) then
        hb = customUF.HealthBar
    else
        local unitFrame = (unit == "player") and PlayerFrame or TargetFrame
        if not unitFrame then return end
        hb = FindModernUnitHealthBar(unitFrame)
    end
    if not hb then return end

    -- Re-parent existing absorb bar if user toggled between custom and Blizzard frames
    if absorbBars[unit] and absorbBars[unit]:GetParent() ~= hb then
        absorbBars[unit]:SetParent(hb)
        absorbBars[unit]:SetFrameStrata(hb:GetFrameStrata())
        absorbBars[unit]:SetFrameLevel(hb:GetFrameLevel() + 10)
        absorbBars[unit]:ClearAllPoints()
        absorbBars[unit]:SetAllPoints(hb)
    end

        local sb = absorbBars[unit]
    if not sb then
        sb = CreateFrame("StatusBar", "AmelieAbsorb_" .. unit, hb)
        sb:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
        sb:SetStatusBarColor(0.28, 0.88, 0.94, 0.88)
        sb:SetReverseFill(true)
        sb:SetFrameStrata(hb:GetFrameStrata())
        sb:SetFrameLevel(hb:GetFrameLevel() + 10)
        sb:SetAllPoints(hb)
        sb:SetMinMaxValues(0, 1)
        sb:SetValue(0)

        local fillTex = sb:GetStatusBarTexture()

        -- Crackling lightning sheen across the absorb fill
        local sheen = sb:CreateTexture(nil, "OVERLAY")
        sheen:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
        sheen:SetBlendMode("ADD")
        sheen:SetVertexColor(0.68, 0.94, 1.0, 0.80)
        sheen:SetAllPoints(fillTex or sb)
        sb.Sheen = sheen

        -- Bright diamond-white sparkle shimmer
        local sparkle = sb:CreateTexture(nil, "OVERLAY")
        sparkle:SetTexture("Interface\\Cooldown\\star4")
        sparkle:SetBlendMode("ADD")
        sparkle:SetVertexColor(0.92, 0.99, 1.0, 0.96)
        sparkle:SetSize(20, 20)
        sparkle:SetPoint("CENTER", fillTex or sb, "LEFT", 0, 0)
        sb.Sparkle = sparkle

        -- Second smaller offset sparkle
        local sparkle2 = sb:CreateTexture(nil, "OVERLAY")
        sparkle2:SetTexture("Interface\\Cooldown\\star4")
        sparkle2:SetBlendMode("ADD")
        sparkle2:SetVertexColor(0.72, 0.95, 1.0, 0.88)

        -- Sharp white-cyan electric arc edge on the leading border
        local edge = sb:CreateTexture(nil, "OVERLAY")
        edge:SetColorTexture(0.80, 0.98, 1.0, 1.0)
        edge:SetWidth(2)
        edge:SetPoint("TOP", fillTex or sb, "TOPLEFT", 0, 0)
        edge:SetPoint("BOTTOM", fillTex or sb, "BOTTOMLEFT", 0, 0)
        sb.Edge = edge

        -- Leading "(" energy-deflector arc flush on the moving LEFT edge of the absorb bar
        local shieldCrest = sb:CreateTexture(nil, "OVERLAY", nil, 4)
        shieldCrest:SetBlendMode("ADD")
        shieldCrest:SetSize(10, (hb:GetHeight() or 18) + 6)
        shieldCrest:SetPoint("LEFT", fillTex or sb, "LEFT", -2, 0)
        shieldCrest:SetTexture("Interface\\CastingBar\\UI-CastingBar-Arena-Shield")
        shieldCrest:SetTexCoord(0.12, 0.48, 0.14, 0.86)
        shieldCrest:SetVertexColor(0.65, 0.97, 1.0, 1.0)
        sb.ShieldCrest = shieldCrest

        -- Trailing ")" energy-deflector arc flush inside the RIGHT edge of the absorb bar
        local shieldBackCap = sb:CreateTexture(nil, "OVERLAY", nil, 4)
        shieldBackCap:SetBlendMode("ADD")
        shieldBackCap:SetSize(10, (hb:GetHeight() or 18) + 6)
        shieldBackCap:SetPoint("RIGHT", sb, "RIGHT", 2, 0)
        shieldBackCap:SetTexture("Interface\\CastingBar\\UI-CastingBar-Arena-Shield")
        shieldBackCap:SetTexCoord(0.48, 0.12, 0.14, 0.86)
        shieldBackCap:SetVertexColor(0.55, 0.94, 1.0, 0.95)
        sb.ShieldBackCap = shieldBackCap

        -- Icy-cyan top rail + cyan-jade green bottom rail
        local topRail = sb:CreateTexture(nil, "OVERLAY", nil, 3)
        topRail:SetBlendMode("ADD")
        topRail:SetHeight(1.5)
        topRail:SetPoint("TOPLEFT", fillTex or sb, "TOPLEFT", 2, 0)
        topRail:SetPoint("TOPRIGHT", sb, "TOPRIGHT", -2, 0)
        topRail:SetColorTexture(0.65, 0.97, 1.0, 0.85)

        local botRail = sb:CreateTexture(nil, "OVERLAY", nil, 3)
        botRail:SetBlendMode("ADD")
        botRail:SetHeight(1.5)
        botRail:SetPoint("BOTTOMLEFT", fillTex or sb, "BOTTOMLEFT", 2, 0)
        botRail:SetPoint("BOTTOMRIGHT", sb, "BOTTOMRIGHT", -2, 0)
        botRail:SetColorTexture(0.18, 0.96, 0.72, 0.90)

        -- Native C++ AnimationGroup pulse (runs at full monitor FPS with 0 Lua CPU cost)
        local ag = sb:CreateAnimationGroup()
        ag:SetLooping("BOUNCE")

        local a1 = ag:CreateAnimation("Alpha")
        a1:SetTarget(sparkle)
        a1:SetFromAlpha(0.55)
        a1:SetToAlpha(1.0)
        a1:SetDuration(1.35)
        a1:SetSmoothing("IN_OUT")

        local a2 = ag:CreateAnimation("Alpha")
        a2:SetTarget(sparkle2)
        a2:SetFromAlpha(1.0)
        a2:SetToAlpha(0.50)
        a2:SetDuration(1.35)
        a2:SetSmoothing("IN_OUT")

        local a3 = ag:CreateAnimation("Alpha")
        a3:SetTarget(shieldCrest)
        a3:SetFromAlpha(0.75)
        a3:SetToAlpha(1.0)
        a3:SetDuration(1.35)
        a3:SetSmoothing("IN_OUT")

        ag:Play()

        absorbBars[unit] = sb
    end


    if not UnitExists(unit) then
        sb:SetValue(0)
        sb:Hide()
        return
    end

    local ok = pcall(function()
        local maxHP = UnitHealthMax(unit)
        local absorb = UnitGetTotalAbsorbs(unit)
        if maxHP and absorb then
            sb:SetMinMaxValues(0, maxHP)
            sb:SetValue(absorb)
            sb:Show()
        else
            sb:SetValue(0)
        end
    end)
    if not ok then
        sb:SetValue(0)
    end
end

local absorbEventFrame = CreateFrame("Frame")
absorbEventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
absorbEventFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
absorbEventFrame:RegisterUnitEvent("UNIT_ABSORB_AMOUNT_CHANGED", "player", "target")
absorbEventFrame:RegisterUnitEvent("UNIT_HEALTH", "player", "target")
absorbEventFrame:RegisterUnitEvent("UNIT_MAXHEALTH", "player", "target")
absorbEventFrame:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_ENTERING_WORLD" then
        UpdateUnitAbsorbBar("player")
        UpdateUnitAbsorbBar("target")
    elseif event == "PLAYER_TARGET_CHANGED" then
        UpdateUnitAbsorbBar("target")
    elseif unit == "player" or unit == "target" then
        UpdateUnitAbsorbBar(unit)
    end
end)
-- Midnight-Safe Nameplate Absorb Shield Overlay (Aqua-Jade Style)
local nameplateAbsorbBars = {}

local function UpdateCompactNameplateAbsorb(frame)
    if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
    if not frame or frame:IsForbidden() or not frame.healthBar or not frame.unit then return end
    if AmelieDB and AmelieDB.showCustomAbsorbs == false then
        if nameplateAbsorbBars[frame] then nameplateAbsorbBars[frame]:Hide() end
        return
    end
    local unit = frame.unit
    if (issecretvalue and issecretvalue(unit)) or type(unit) ~= "string" or not unit:match("^nameplate%d+$") then return end

    local hb = frame.healthBar
    local sb = nameplateAbsorbBars[frame]
    if not sb then
        sb = CreateFrame("StatusBar", nil, hb)
        sb:SetAllPoints(hb)
        sb:SetReverseFill(true)
        sb:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
        sb:SetStatusBarColor(0.28, 0.88, 0.94, 0.88)
        sb:SetFrameLevel(hb:GetFrameLevel() + 2)
        pcall(function()
            sb:SetFrameStrata(hb:GetFrameStrata())
        end)
        sb:Hide()

        local fillTex = sb:GetStatusBarTexture()
        local edge = sb:CreateTexture(nil, "OVERLAY")
        edge:SetColorTexture(0.88, 0.99, 1.0, 1.0)
        edge:SetWidth(2)
        edge:SetPoint("TOP", fillTex or sb, "TOPLEFT", 0, 0)
        edge:SetPoint("BOTTOM", fillTex or sb, "BOTTOMLEFT", 0, 0)

        nameplateAbsorbBars[frame] = sb
    end

    local ok = pcall(function()
        local maxHP = UnitHealthMax(unit)
        local absorb = UnitGetTotalAbsorbs(unit)
        if maxHP and absorb then
            sb:SetMinMaxValues(0, maxHP)
            sb:SetValue(absorb)
        end
    end)

    local hasOverAbsorb = frame.overAbsorbGlow and frame.overAbsorbGlow:IsShown()
    local hasNormalAbsorb = frame.totalAbsorb and frame.totalAbsorb:IsShown()

    if ok and (hasOverAbsorb or hasNormalAbsorb) then
        sb:Show()
    else
        sb:Hide()
    end
end

local npAbsorbWatcher = CreateFrame("Frame")
npAbsorbWatcher:RegisterEvent("NAME_PLATE_UNIT_ADDED")
npAbsorbWatcher:RegisterEvent("UNIT_ABSORB_AMOUNT_CHANGED")
npAbsorbWatcher:RegisterEvent("UNIT_HEALTH")
npAbsorbWatcher:SetScript("OnEvent", function(_, event, unit)
    if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
    if unit and type(unit) == "string" and (not issecretvalue or not issecretvalue(unit)) and unit:sub(1, 9) == "nameplate" then
        local plate = C_NamePlate and C_NamePlate.GetNamePlateForUnit and C_NamePlate.GetNamePlateForUnit(unit)
        if plate and plate.UnitFrame then
            if event ~= "NAME_PLATE_UNIT_ADDED" then
                local now = GetTime()
                if (now - (plate._lastAbsorbUpdate or 0)) < 0.10 then return end
                plate._lastAbsorbUpdate = now
            end
            UpdateCompactNameplateAbsorb(plate.UnitFrame)
        end
    end
end)
-- Larger Nameplate Buffs, Debuffs & CC Icons (Uncapped Midnight CVar)
-- 1.40 is Blizzard's UI slider max; 1.65 is ~18% larger than 1.40; 1.95 is ~39% larger
local NAMEPLATE_AURA_CVAR_SCALE = "1.65"

local npAuraScaleFrame = CreateFrame("Frame")
npAuraScaleFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
npAuraScaleFrame:SetScript("OnEvent", function()
    if C_CVar and C_CVar.SetCVar then
        pcall(C_CVar.SetCVar, "nameplateAuraScale", NAMEPLATE_AURA_CVAR_SCALE)
    elseif SetCVar then
        pcall(SetCVar, "nameplateAuraScale", NAMEPLATE_AURA_CVAR_SCALE)
    end
end)
-- Combat-Only Class-Colored Cursor Ring
local CURSOR_RING_SIZE = 44 -- Diameter in pixels (36 = subtle, 44 = standard, 54 = large)

local cursorRingFrame = CreateFrame("Frame", "AmelieCursorRing", UIParent)
cursorRingFrame:SetSize(CURSOR_RING_SIZE, CURSOR_RING_SIZE)
cursorRingFrame:SetFrameStrata("TOOLTIP")
cursorRingFrame:SetFrameLevel(999)
cursorRingFrame:EnableMouse(false)
cursorRingFrame:Hide()

local _, playerClass = UnitClass("player")
local classColor = (CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS)[playerClass]
local cr, cg, cb = 0.28, 0.88, 0.94
if classColor then
    cr, cg, cb = classColor.r, classColor.g, classColor.b
end

local ringTex = cursorRingFrame:CreateTexture(nil, "OVERLAY")
ringTex:SetAllPoints(cursorRingFrame)
ringTex:SetTexture("Interface\\Buttons\\UI-Quickslot-Depress")
-- Use Blizzard's crisp circular portrait/ring mask so it renders as a clean thin circle
local ringMask = cursorRingFrame:CreateMaskTexture()
ringMask:SetAllPoints(ringTex)
ringMask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
ringTex:AddMaskTexture(ringMask)

-- Crisp circular ring using Blizzard's built-in Ring texture
ringTex:SetTexture("Interface\\Cooldown\\ping4")
ringTex:SetVertexColor(cr, cg, cb, 0.85)
ringTex:SetBlendMode("ADD")

-- Tiny center precision dot
local centerDot = cursorRingFrame:CreateTexture(nil, "OVERLAY")
centerDot:SetSize(4, 4)
centerDot:SetPoint("CENTER", cursorRingFrame, "CENTER", 0, 0)
centerDot:SetColorTexture(1, 1, 1, 0.9)

local uiScale = 1
cursorRingFrame:SetScript("OnShow", function()
    uiScale = UIParent:GetEffectiveScale() or 1
end)

cursorRingFrame:SetScript("OnUpdate", function(self)
    local x, y = GetCursorPosition()
    self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / uiScale, y / uiScale)
end)

local cursorWatcher = CreateFrame("Frame")
cursorWatcher:RegisterEvent("PLAYER_REGEN_DISABLED")
cursorWatcher:RegisterEvent("PLAYER_REGEN_ENABLED")
cursorWatcher:RegisterEvent("PLAYER_ENTERING_WORLD")
cursorWatcher:SetScript("OnEvent", function(_, event)
    if AmelieDB and AmelieDB.hideCursorRing then
        cursorRingFrame:Hide()
        return
    end
    if event == "PLAYER_REGEN_DISABLED" or InCombatLockdown() then
        cursorRingFrame:Show()
    else
        cursorRingFrame:Hide()
    end
end)
-- Party & Raid Frame (CompactUnitFrame) Energy Shield Absorb Overlay
local compactAbsorbBars = setmetatable({}, { __mode = "k" })

local function EnsureCompactFrameAbsorb(frame)
    if not frame or not frame.healthBar then return nil end
    local sb = compactAbsorbBars[frame]
    if sb then return sb end

    local hb = frame.healthBar
    sb = CreateFrame("StatusBar", nil, hb)
    sb:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    sb:SetStatusBarColor(0.28, 0.88, 0.94, 0.85)
    sb:SetReverseFill(true)
    sb:SetFrameStrata(hb:GetFrameStrata())
    sb:SetFrameLevel(hb:GetFrameLevel() + 5)
    sb:SetAllPoints(hb)
    sb:SetMinMaxValues(0, 1)
    sb:SetValue(0)
    sb:EnableMouse(false)

    local fillTex = sb:GetStatusBarTexture()

    -- Leading "(" energy-deflector arc on the moving LEFT edge
    local shieldCrest = sb:CreateTexture(nil, "OVERLAY", nil, 4)
    shieldCrest:SetBlendMode("ADD")
    shieldCrest:SetSize(8, (hb:GetHeight() or 16) + 4)
    shieldCrest:SetPoint("LEFT", fillTex or sb, "LEFT", -1, 0)
    shieldCrest:SetTexture("Interface\\CastingBar\\UI-CastingBar-Arena-Shield")
    shieldCrest:SetTexCoord(0.12, 0.48, 0.14, 0.86)
    shieldCrest:SetVertexColor(0.65, 0.97, 1.0, 1.0)

    -- Trailing ")" energy-deflector arc at the RIGHT end
    local shieldBackCap = sb:CreateTexture(nil, "OVERLAY", nil, 4)
    shieldBackCap:SetBlendMode("ADD")
    shieldBackCap:SetSize(8, (hb:GetHeight() or 16) + 4)
    shieldBackCap:SetPoint("RIGHT", sb, "RIGHT", 1, 0)
    shieldBackCap:SetTexture("Interface\\CastingBar\\UI-CastingBar-Arena-Shield")
    shieldBackCap:SetTexCoord(0.48, 0.12, 0.14, 0.86)
    shieldBackCap:SetVertexColor(0.55, 0.94, 1.0, 0.95)

    -- Icy-cyan top rail + cyan-jade green bottom rail
    local topRail = sb:CreateTexture(nil, "OVERLAY", nil, 3)
    topRail:SetBlendMode("ADD")
    topRail:SetHeight(1.5)
    topRail:SetPoint("TOPLEFT", fillTex or sb, "TOPLEFT", 1, 0)
    topRail:SetPoint("TOPRIGHT", sb, "TOPRIGHT", -1, 0)
    topRail:SetColorTexture(0.65, 0.97, 1.0, 0.85)

    local botRail = sb:CreateTexture(nil, "OVERLAY", nil, 3)
    botRail:SetBlendMode("ADD")
    botRail:SetHeight(1.5)
    botRail:SetPoint("BOTTOMLEFT", fillTex or sb, "BOTTOMLEFT", 1, 0)
    botRail:SetPoint("BOTTOMRIGHT", sb, "BOTTOMRIGHT", -1, 0)
    botRail:SetColorTexture(0.18, 0.96, 0.72, 0.90)

    compactAbsorbBars[frame] = sb
    return sb
end

local function UpdateCompactPartyRaidAbsorb(frame, force)
    if not frame or frame:IsForbidden() then return end
    if AmelieDB and AmelieDB.showCustomAbsorbs == false then
        if compactAbsorbBars[frame] then compactAbsorbBars[frame]:Hide() end
        if frame.totalAbsorb then frame.totalAbsorb:SetAlpha(1) end
        if frame.totalAbsorbOverlay then frame.totalAbsorbOverlay:SetAlpha(1) end
        return
    end

    local unit = frame.displayedUnit or frame.unit
    if not unit or (issecretvalue and issecretvalue(unit)) or type(unit) ~= "string" then return end
    if unit:sub(1, 9) == "nameplate" then return end

    if not force then
        local now = GetTime()
        if (now - (frame._lastCompactAbsorb or 0)) < 0.08 then return end
        frame._lastCompactAbsorb = now
    end

    local sb = EnsureCompactFrameAbsorb(frame)
    if not sb then return end

    local absorb = UnitGetTotalAbsorbs and UnitGetTotalAbsorbs(unit) or 0
    local maxHP = UnitHealthMax and UnitHealthMax(unit) or 1

    if not issecretvalue or not issecretvalue(absorb) then
        if not absorb or absorb <= 0 then
            sb:SetValue(0)
            sb:Hide()
            return
        end
    end

    local okSet = pcall(function()
        sb:SetMinMaxValues(0, maxHP)
        sb:SetValue(absorb)
    end)
    if not okSet then
        sb:Hide()
        if frame.totalAbsorb then frame.totalAbsorb:SetAlpha(1) end
        if frame.totalAbsorbOverlay then frame.totalAbsorbOverlay:SetAlpha(1) end
        return
    end

    if frame.totalAbsorb then frame.totalAbsorb:SetAlpha(0) end
    if frame.totalAbsorbOverlay then frame.totalAbsorbOverlay:SetAlpha(0) end
    sb:Show()
end

if CompactUnitFrame_UpdateHealPrediction then
    hooksecurefunc("CompactUnitFrame_UpdateHealPrediction", UpdateCompactPartyRaidAbsorb)
end
if CompactUnitFrame_UpdateAll then
    hooksecurefunc("CompactUnitFrame_UpdateAll", UpdateCompactPartyRaidAbsorb)
end

function ns.RefreshAllAbsorbOverlays()
    for _, sb in pairs(absorbBars) do
        if AmelieDB and AmelieDB.showCustomAbsorbs == false then
            sb:Hide()
        end
    end
    UpdateUnitAbsorbBar("player")
    UpdateUnitAbsorbBar("target")
    if ns.RefreshCustomRaidAbsorbs then
        ns.RefreshCustomRaidAbsorbs()
    end
    if ns.RefreshAllCustomArenaCells then
        ns.RefreshAllCustomArenaCells()
    end
    if ns.RefreshAllArenaAbsorbs then
        ns.RefreshAllArenaAbsorbs()
    end
    for frame, sb in pairs(compactAbsorbBars) do
        if AmelieDB and AmelieDB.showCustomAbsorbs == false then
            sb:Hide()
            if frame.totalAbsorb then frame.totalAbsorb:SetAlpha(1) end
            if frame.totalAbsorbOverlay then frame.totalAbsorbOverlay:SetAlpha(1) end
        else
            UpdateCompactPartyRaidAbsorb(frame)
        end
    end
end
