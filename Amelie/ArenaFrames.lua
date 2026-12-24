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
local arenaCastHolder = nil

ns.arenaFrameTestMode = false
ns.arenaCastbarTestMode = false

local DEFAULT_ARENA_CAST_W = 140
local DEFAULT_ARENA_CAST_H = 14
ns.DEFAULT_ARENA_CAST_W = DEFAULT_ARENA_CAST_W
ns.DEFAULT_ARENA_CAST_H = DEFAULT_ARENA_CAST_H

local function IsArenaCastBarsEnabled()
    return AmelieDB == nil or AmelieDB.showArenaCastBars ~= false
end
ns.IsArenaCastBarsEnabled = IsArenaCastBarsEnabled

local TEST_ARENA_DATA = {
    { name = "Subtlety",   class = "ROGUE",  hp = 100, absorb = 0  },
    { name = "Discipline", class = "PRIEST", hp = 78,  absorb = 30 },
    { name = "Fire",       class = "MAGE",   hp = 62,  absorb = 20 },
}

local function IsArenaClassColorEnabled()
    if AmelieDB == nil then return true end
    if AmelieDB.arenaClassColor ~= nil then
        return AmelieDB.arenaClassColor ~= false
    end
    if AmelieDB.raidClassColor ~= nil then
        return AmelieDB.raidClassColor ~= false
    end
    return true
end

local function IsCustomArenaFramesEnabled()
    return not (AmelieDB and AmelieDB.hideArenaFrames)
end
ns.IsCustomArenaFramesEnabled = IsCustomArenaFramesEnabled

local function IsSecret(val)
    if val == nil then return false end
    if issecretvalue and issecretvalue(val) then return true end
    if canaccessvalue and not canaccessvalue(val) then return true end
    return false
end

local function GetClassColorTable(classFile)
    local classColorEnabled = true
    if AmelieDB ~= nil then
        if AmelieDB.arenaClassColor ~= nil then
            classColorEnabled = AmelieDB.arenaClassColor ~= false
        elseif AmelieDB.raidClassColor ~= nil then
            classColorEnabled = AmelieDB.raidClassColor ~= false
        end
    end
    if not classColorEnabled or not classFile or IsSecret(classFile) then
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

local hiddenBlizzArenaParent
local lastBlizzArenaHiddenState
local suppressedBlizzFrames = {}
local blizzShowHooks = {}

local BLIZZ_ARENA_FRAME_NAMES = {
    "CompactArenaFrame",
    "ArenaEnemyFramesContainer",
    "ArenaEnemyMatchFramesContainer",
    "ArenaEnemyFrame1",
    "ArenaEnemyFrame2",
    "ArenaEnemyFrame3",
}

local function ResolveBlizzardFrame(frameOrName)
    if type(frameOrName) == "string" then
        return _G[frameOrName]
    end
    return frameOrName
end

local function EnforceHiddenBlizzardFrame(frame)
    if not frame or InCombatLockdown() then return end
    if not hiddenBlizzArenaParent then
        hiddenBlizzArenaParent = CreateFrame("Frame")
        hiddenBlizzArenaParent:Hide()
    end
    frame:SetAlpha(0)
    if frame.EnableMouse then pcall(frame.EnableMouse, frame, false) end
    if frame.SetParent and frame:GetParent() ~= hiddenBlizzArenaParent then
        pcall(frame.SetParent, frame, hiddenBlizzArenaParent)
    end
    if frame.ClearAllPoints then pcall(frame.ClearAllPoints, frame) end
    if frame.Hide and frame:IsShown() then pcall(frame.Hide, frame) end
end

local function SuppressBlizzardFrame(frameOrName)
    local frame = ResolveBlizzardFrame(frameOrName)
    if not frame then return end

    suppressedBlizzFrames[frame] = true
    if frame.UnregisterAllEvents then
        pcall(frame.UnregisterAllEvents, frame)
    end

    if not blizzShowHooks[frame] and frame.HookScript then
        blizzShowHooks[frame] = true
        frame:HookScript("OnShow", function(self)
            if suppressedBlizzFrames[self] and IsCustomArenaFramesEnabled() then
                EnforceHiddenBlizzardFrame(self)
            end
        end)
    end

    EnforceHiddenBlizzardFrame(frame)
end

local function HideBlizzardArenaTrinkets()
    if InCombatLockdown() then return end
    for i = 1, MAX_ARENA_CELLS do
        local frame = _G["ArenaEnemyFrame" .. i]
        local trinket = frame and (frame.Trinket or frame.trinketFrame or frame.TrinketFrame or _G["ArenaEnemyFrame" .. i .. "Trinket"])
        if trinket then
            SuppressBlizzardFrame(trinket)
        end
    end
end

local function SetBlizzardArenaFramesHidden(hide)
    if InCombatLockdown() then return end
    lastBlizzArenaHiddenState = hide

    if hide then
        for _, name in ipairs(BLIZZ_ARENA_FRAME_NAMES) do
            SuppressBlizzardFrame(name)
        end
        HideBlizzardArenaTrinkets()
    else
        for frame in pairs(suppressedBlizzFrames) do
            suppressedBlizzFrames[frame] = nil
            if frame.SetParent and frame:GetParent() == hiddenBlizzArenaParent then
                pcall(frame.SetParent, frame, UIParent)
            end
            if frame.SetAlpha then pcall(frame.SetAlpha, frame, 1) end
            if frame.EnableMouse then pcall(frame.EnableMouse, frame, true) end
            if frame.Show then pcall(frame.Show, frame) end
        end
    end
end

local function AttachEnergyDeflectorAbsorb(hb)
    if not hb then return nil end
    local sb = CreateFrame("StatusBar", nil, hb)
    if not sb then return nil end
    sb:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    sb:SetStatusBarColor(0.28, 0.88, 0.94, 0.85)
    sb:SetReverseFill(true)
    sb:SetFrameStrata(hb:GetFrameStrata())
    sb:SetFrameLevel(hb:GetFrameLevel() + 5)
    sb:SetAllPoints(hb)
    sb:SetMinMaxValues(0, 1)
    sb:SetValue(0)
    sb:EnableMouse(false)
    sb:Hide()

    local fillTex = sb:GetStatusBarTexture()
    local h = (hb:GetHeight() or 28) + 4

    local sheen = sb:CreateTexture(nil, "OVERLAY")
    sheen:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
    sheen:SetBlendMode("ADD")
    sheen:SetVertexColor(0.68, 0.94, 1.0, 0.75)
    sheen:SetAllPoints(fillTex or sb)

    local shieldCrest = sb:CreateTexture(nil, "OVERLAY", nil, 4)
    shieldCrest:SetBlendMode("ADD")
    shieldCrest:SetSize(8, h)
    shieldCrest:SetPoint("LEFT", fillTex or sb, "LEFT", -1, 0)
    shieldCrest:SetTexture("Interface\\CastingBar\\UI-CastingBar-Arena-Shield")
    shieldCrest:SetTexCoord(0.12, 0.48, 0.14, 0.86)
    shieldCrest:SetVertexColor(0.65, 0.97, 1.0, 1.0)
    sb.ShieldCrest = shieldCrest

    local shieldBackCap = sb:CreateTexture(nil, "OVERLAY", nil, 4)
    shieldBackCap:SetBlendMode("ADD")
    shieldBackCap:SetSize(8, h)
    shieldBackCap:SetPoint("RIGHT", sb, "RIGHT", 1, 0)
    shieldBackCap:SetTexture("Interface\\CastingBar\\UI-CastingBar-Arena-Shield")
    shieldBackCap:SetTexCoord(0.48, 0.12, 0.14, 0.86)
    shieldBackCap:SetVertexColor(0.55, 0.94, 1.0, 0.95)
    sb.ShieldBackCap = shieldBackCap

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

    return sb
end

local UpdateArenaCellCast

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

    cell.TrinketFrame = nil

    cell.CCFrame = nil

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

    local castBar = CreateFrame("StatusBar", "AmelieArenaCastBar" .. index, UIParent)
    castBar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    castBar:SetStatusBarColor(0.22, 0.78, 0.96, 0.92)
    castBar:SetFrameStrata("MEDIUM")
    castBar:SetFrameLevel(visual:GetFrameLevel() + 6)
    castBar:SetSize(DEFAULT_ARENA_CAST_W, DEFAULT_ARENA_CAST_H)
    castBar:SetPoint("TOPLEFT", visual, "BOTTOMLEFT", 0, -2)
    castBar:Hide()

    local castBG = CreateFrame("Frame", nil, castBar, "BackdropTemplate")
    castBG:SetPoint("TOPLEFT", castBar, "TOPLEFT", -1, 1)
    castBG:SetPoint("BOTTOMRIGHT", castBar, "BOTTOMRIGHT", 1, -1)
    castBG:SetFrameLevel(math.max(1, castBar:GetFrameLevel() - 1))
    castBG:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    castBG:SetBackdropColor(0.05, 0.08, 0.12, 0.80)
    castBG:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.80)

    local castIcon = castBar:CreateTexture(nil, "OVERLAY")
    castIcon:SetSize(DEFAULT_ARENA_CAST_H, DEFAULT_ARENA_CAST_H)
    castIcon:SetPoint("RIGHT", castBar, "LEFT", -2, 0)
    castIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    castBar.Icon = castIcon

    local castText = castBar:CreateFontString(nil, "OVERLAY")
    castText:SetPoint("LEFT", castBar, "LEFT", 4, 0)
    castText:SetPoint("RIGHT", castBar, "RIGHT", -32, 0)
    castText:SetJustifyH("LEFT")
    castText:SetWordWrap(false)
    castText:SetFont("Fonts/ARIALN.TTF", 10, "OUTLINE")
    castText:SetTextColor(1, 1, 1, 1)
    castBar.Text = castText

    local castTime = castBar:CreateFontString(nil, "OVERLAY")
    castTime:SetPoint("RIGHT", castBar, "RIGHT", -4, 0)
    castTime:SetJustifyH("RIGHT")
    castTime:SetFont("Fonts/ARIALN.TTF", 10, "OUTLINE")
    castTime:SetTextColor(0.80, 0.97, 1.0, 1)
    castBar.TimeText = castTime

    castBar:SetScript("OnUpdate", function(self)
        if self.endTimeSec and self.startTimeSec then
            local now = GetTime()
            local rem = math.max(0, self.endTimeSec - now)
            if self.channeling then
                self:SetValue(rem)
            else
                self:SetValue(math.max(0, now - self.startTimeSec))
            end
            if self.TimeText and self.TimeText.SetText then
    self.TimeText:SetText(string.format("%.1fs", rem))
end
            if now >= self.endTimeSec then
                if ns.arenaCastbarTestMode and UpdateArenaCellCast then
                    UpdateArenaCellCast(cell, cell.activeUnit, true)
                else
                    self.startTimeSec, self.endTimeSec = nil, nil
                    self:Hide()
                end
            end
        end
    end)

    cell.CastBar = castBar

    return cell
end

local function UpdateArenaCellAbsorb(cell, unit, isTest)
    local sb = cell.AbsorbBar
    if not sb then return end
    if AmelieDB and AmelieDB.showCustomAbsorbs == false then
        sb:SetValue(0)
        sb:Hide()
        return
    end
    if isTest then
        local sample = TEST_ARENA_DATA[cell.index]
        if sample and sample.absorb and sample.absorb > 0 then
            sb:SetMinMaxValues(0, 100)
            sb:SetValue(sample.absorb)
            sb:Show()
        else
            sb:SetValue(0)
            sb:Hide()
        end
        return
    end
    if not unit or not UnitExists(unit) or UnitIsDeadOrGhost(unit) then
        sb:SetValue(0)
        sb:Hide()
        return
    end
    local ok = pcall(function()
        local maxHP = UnitHealthMax(unit)
        local absorb = UnitGetTotalAbsorbs and UnitGetTotalAbsorbs(unit)
        if maxHP and absorb then
            if not IsSecret(absorb) and absorb <= 0 then
                sb:SetValue(0)
                sb:Hide()
                return
            end
            sb:SetMinMaxValues(0, maxHP)
            sb:SetValue(absorb)
            sb:Show()
        else
            sb:SetValue(0)
            sb:Hide()
        end
    end)
    if not ok then
        sb:SetValue(0)
        sb:Hide()
    end
end

local function HideArenaCellCast(cell)
    if cell and cell.CastBar then
        local cb = cell.CastBar
        cb.startTimeSec = nil
        cb.endTimeSec = nil
        cb.channeling = nil
        if cb.SetTimerDuration then
            pcall(cb.SetTimerDuration, cb, nil)
        end
        if cb.TimeText then
            cb.TimeText:SetText("")
        end
        if cb.Text then
            cb.Text:SetText("")
        end
        cb:SetAlpha(0)
        cb:Hide()
    end
end

local function HideArenaCellTrinket(cell)
    if cell and cell.TrinketFrame then
        if cell.TrinketFrame.Cooldown and cell.TrinketFrame.Cooldown.Clear then
            pcall(cell.TrinketFrame.Cooldown.Clear, cell.TrinketFrame.Cooldown)
        end
        cell.TrinketFrame:Hide()
    end
end

local arenaTrinketCDs = {} -- [unit] = { start = GetTime(), duration = 120 }
local TRINKET_SPELL_IDS = {
    [336126] = 120, -- Gladiator's Medallion (verify 12.1.7 IDs)
    [208683] = 60,  -- Gladiator's Medallion (PvP trinket variant)
    [195710] = 60,  -- Honorable Medallion / Adaptation fallback
    [59752]  = 180, -- Will to Survive (Human)
    [7744]   = 120, -- Will of the Forsaken (Undead)
}
local function UpdateArenaCellTrinket(cell, isTest)
    if not cell or not cell.TrinketFrame then return end
    if not IsCustomArenaFramesEnabled() and not (isTest and ns.arenaFrameTestMode) then
        HideArenaCellTrinket(cell)
        return
    end
    local tf = cell.TrinketFrame
    tf:ClearAllPoints()
    if cell.Visual then
        tf:SetPoint("LEFT", cell.Visual, "RIGHT", 4, 0)
    end
    tf.Icon:SetTexture(1322720)
    tf:Show()
    if isTest and ns.arenaFrameTestMode then
        local now = GetTime()
        local duration = 60 + (cell.index * 15)
        local start = now - ((cell.index * 18) % duration)
        if tf.Cooldown and tf.Cooldown.SetCooldown then
            pcall(tf.Cooldown.SetCooldown, tf.Cooldown, start, duration)
        end
    else
        local unit = cell.activeUnit
        local used, startSec, durationSec
        if C_PvP and C_PvP.GetArenaTrinketCooldown and unit then
            local ok, infoOrStart, dur = pcall(C_PvP.GetArenaTrinketCooldown, unit)
            if ok and type(infoOrStart) == "table" then
                local s = infoOrStart.startTime or infoOrStart.start
                local d = infoOrStart.duration
                if s and d and not IsSecret(s) and not IsSecret(d) and d > 0 then
                    used = true
                    startSec = (s > 100000) and (s / 1000) or s
                    durationSec = (d > 1000) and (d / 1000) or d
                end
            elseif ok and infoOrStart and dur and not IsSecret(infoOrStart) and not IsSecret(dur) and dur > 0 then
                used, startSec, durationSec = true, infoOrStart / 1000, dur / 1000
            end
        end
        if used and tf.Cooldown and tf.Cooldown.SetCooldown then
            pcall(tf.Cooldown.SetCooldown, tf.Cooldown, startSec, durationSec)
        else
            local cd = unit and arenaTrinketCDs[unit]
            if cd and (GetTime() - cd.start) < cd.duration then
                if tf.Cooldown and tf.Cooldown.SetCooldown then
                    pcall(tf.Cooldown.SetCooldown, tf.Cooldown, cd.start, cd.duration)
                end
            elseif tf.Cooldown and tf.Cooldown.Clear then
                pcall(tf.Cooldown.Clear, tf.Cooldown)
            end
        end
    end
end

local function DisableFrameTreeMouse(frame, isRoot)
    if not frame or InCombatLockdown() then return end
    if not isRoot and frame.EnableMouse then
        if not (frame.GetAttribute and frame:GetAttribute("unit")) then
            pcall(frame.EnableMouse, frame, false)
        end
    end
    if frame.GetChildren then
        for _, child in ipairs({ frame:GetChildren() }) do
            DisableFrameTreeMouse(child, false)
        end
    end
end

local function Amelie_DisableOverlayMouse(frame)
    if not frame or InCombatLockdown() then return end
    for _, key in ipairs({ "Visual", "Overlay", "HealthOverlay", "Backdrop", "Border", "AbsorbBar", "CastBar", "TrinketFrame", "CCFrame" }) do
        local child = frame[key]
        if child then
            DisableFrameTreeMouse(child, false)
        end
    end
    DisableFrameTreeMouse(frame, true)
end
ns.Amelie_DisableOverlayMouse = Amelie_DisableOverlayMouse
local function HideArenaCellCC(cell) end
local function UpdateArenaCellCC(cell, unit, isTest) end

local function HideArenaCell(cell)
    if not cell then return end
    HideArenaCellCast(cell)
    HideArenaCellTrinket(cell)
    HideArenaCellCC(cell)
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

UpdateArenaCellCast = function(cell, unit, isTest, interrupted)
    if not cell or not cell.CastBar then return end
    local cb = cell.CastBar
    if not IsArenaCastBarsEnabled() then
        HideArenaCellCast(cell)
        return
    end
    if not IsCustomArenaFramesEnabled() and not (isTest and ns.arenaFrameTestMode) then
        HideArenaCellCast(cell)
        return
    end
    if isTest and ns.arenaCastbarTestMode then
        local sample = TEST_ARENA_DATA[cell.index]
        local now = GetTime()
        local dur = 2.4 + (cell.index * 0.45)
        local offset = (cell.index - 1) * 0.65
        local elapsed = (now + offset) % dur
        cb.channeling = (cell.index == 2)
        cb.startTimeSec = now - elapsed
        cb.endTimeSec = cb.startTimeSec + dur
        cb:SetStatusBarColor(cb.channeling and 0.22 or 0.22, cb.channeling and 0.90 or 0.78, cb.channeling and 0.75 or 0.96, 0.92)
        cb:SetMinMaxValues(0, dur)
        cb:SetValue(cb.channeling and (dur - elapsed) or elapsed)
        cb.Icon:SetTexture(cb.channeling and 135940 or 135724)
        cb.Text:SetText((sample and sample.name or "Arena") .. (cb.channeling and " Channel" or " Cast"))
        cb.TimeText:SetText(string.format("%.1fs", math.max(0, dur - elapsed)))
        cb:SetAlpha(1)
        cb:Show()
        return
    end
    if interrupted then
        cb.startTimeSec, cb.endTimeSec, cb.channeling = nil, nil, false
        cb:SetStatusBarColor(0.95, 0.25, 0.25, 0.92)
        cb.Text:SetText("Interrupted")
        cb.TimeText:SetText("")
        cb:Show()
        C_Timer.After(0.35, function()
            if cb and not cb.startTimeSec then cb:Hide() end
        end)
        return
    end
    if not unit or not UnitExists(unit) then
        HideArenaCellCast(cell)
        return
    end
    if cell.Visual and not cell.Visual:IsShown() then
        cell.Visual:Show()
        cell.Visual:SetAlpha(1)
    end
    local name, _, tex, startMS, endMS, _, _, notInterruptible = UnitCastingInfo(unit)
    local isChannel = false
    if not name then
        name, _, tex, startMS, endMS, _, notInterruptible = UnitChannelInfo(unit)
        isChannel = (name ~= nil)
    end
    local durObj = nil
    if not name then
        if UnitCastingDuration then
            local ok, d = pcall(UnitCastingDuration, unit)
            if ok and d then durObj = d; isChannel = false end
        end
        if not durObj and UnitChannelDuration then
            local ok, d = pcall(UnitChannelDuration, unit)
            if ok and d then durObj = d; isChannel = true end
        end
        if not durObj then
            HideArenaCellCast(cell)
            return
        end
        name = isChannel and "Channeling" or "Casting"
    end

    cb.channeling = isChannel
    local isUninterruptible = false
    if notInterruptible ~= nil and not IsSecret(notInterruptible) then
        local ok, val = pcall(function() return notInterruptible and true or false end)
        if ok then isUninterruptible = val end
    end
    if isUninterruptible then
        cb:SetStatusBarColor(0.72, 0.76, 0.82, 0.90)
    elseif isChannel then
        cb:SetStatusBarColor(0.22, 0.90, 0.75, 0.92)
    else
        cb:SetStatusBarColor(0.22, 0.78, 0.96, 0.92)
    end

    if tex and not IsSecret(tex) then
        cb.Icon:SetTexture(tex)
    else
        cb.Icon:SetTexture(136243)
    end
    if name ~= nil then
        local okText = pcall(cb.Text.SetText, cb.Text, name)
        if not okText then
            cb.Text:SetText("Casting")
        end
    else
        cb.Text:SetText("Casting")
    end

    if startMS and endMS and not IsSecret(startMS) and not IsSecret(endMS) then
        local dur = math.max(0.01, (endMS - startMS) / 1000)
        cb.startTimeSec = startMS / 1000
        cb.endTimeSec = endMS / 1000
        cb:SetMinMaxValues(0, dur)
        cb:SetValue(isChannel and math.max(0, cb.endTimeSec - GetTime()) or math.max(0, GetTime() - cb.startTimeSec))
        cb.TimeText:SetText("")
    elseif durObj and cb.SetTimerDuration then
        cb.startTimeSec = nil
        cb.endTimeSec = nil
        cb.channeling = isChannel
        local dir = isChannel and (Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime or 1)
            or (Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.ElapsedTime or 0)
        local okTimer = pcall(cb.SetTimerDuration, cb, durObj, nil, dir)
        if not okTimer then
            cb.startTimeSec = GetTime()
            cb.endTimeSec = cb.startTimeSec + 1.5
            cb:SetMinMaxValues(0, 1.5)
            cb:SetValue(0)
        end
        cb.TimeText:SetText("")
    else
        cb.startTimeSec = GetTime()
        cb.endTimeSec = cb.startTimeSec + 1.5
        cb.channeling = isChannel
        cb:SetMinMaxValues(0, 1.5)
        cb:SetValue(0)
        cb.TimeText:SetText("")
    end
    if cb:GetParent() ~= UIParent then
        cb:SetParent(UIParent)
    end
    cb:SetFrameStrata("HIGH")
    local targetLevel = (cell.Visual and cell.Visual:GetFrameLevel() or 10) + 10
    if cb:GetFrameLevel() ~= targetLevel then
        cb:SetFrameLevel(targetLevel)
    end
    cb:SetAlpha(1)
    cb:Show()
end

local cachedArenaClassFiles = {}

local cachedArenaClassGuids = {}
local cachedArenaSpecIDs = {}

local function ResolveArenaClassFile(index, unit)
    local guid = (unit and UnitExists and UnitExists(unit) and UnitGUID) and UnitGUID(unit) or nil
    if guid and IsSecret(guid) then guid = nil end

    if guid and cachedArenaClassGuids[index] and cachedArenaClassGuids[index] ~= guid then
        cachedArenaClassFiles[index] = nil
    end
    if guid then
        cachedArenaClassGuids[index] = guid
    end

    if unit and UnitExists and UnitExists(unit) and UnitClass then
        local ok, _, cf = pcall(UnitClass, unit)
        if ok and cf and not IsSecret(cf) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cf] then
            cachedArenaClassFiles[index] = cf
            return cf
        end
    end
    if GetArenaOpponentSpec and GetSpecializationInfoByID then
        local okSpec, specID = pcall(GetArenaOpponentSpec, index)
        if okSpec and specID and not IsSecret(specID) and type(specID) == "number" and specID > 0 then
            local okInfo, _, _, _, _, cf = pcall(GetSpecializationInfoByID, specID)
            if okInfo and cf and not IsSecret(cf) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[cf] then
                cachedArenaClassFiles[index] = cf
                return cf
            end
        end
    end
    return cachedArenaClassFiles[index]
end

local function ApplyArenaCellColor(cell, classFile, alpha)
    local resolved = classFile or (cell and ResolveArenaClassFile(cell.index, cell.activeUnit))
    local cc = GetClassColorTable(resolved)
    if cc then
        cell.lastClassColor = cc
        cell.HealthBar:SetStatusBarColor(cc.r, cc.g, cc.b, alpha or 0.78)
    elseif cell and cell.lastClassColor then
        local last = cell.lastClassColor
        cell.HealthBar:SetStatusBarColor(last.r, last.g, last.b, alpha or 0.72)
    else
        cell.HealthBar:SetStatusBarColor(0.16, 0.20, 0.26, alpha or 0.78)
    end
end

local cachedArenaSpecLabels = {}

local function GetArenaSpecLabel(index)
    local unit = "arena" .. index
    local classFallback
    if UnitExists and UnitExists(unit) and UnitClass then
        local locClass = select(1, UnitClass(unit))
        if locClass and not IsSecret(locClass) and locClass ~= "" then
            classFallback = locClass
        end
    end

    local specID
    if GetArenaOpponentSpec then
        local okSpec, rawSpec = pcall(GetArenaOpponentSpec, index)
        if okSpec and rawSpec and not IsSecret(rawSpec) and type(rawSpec) == "number" and rawSpec > 0 then
            specID = rawSpec
        end
    end

    if not specID or not GetSpecializationInfoByID then
        return cachedArenaSpecLabels[index] or classFallback or ("Arena " .. index)
    end

    if cachedArenaSpecIDs[index] and cachedArenaSpecIDs[index] ~= specID then
        cachedArenaClassFiles[index] = nil
        cachedArenaSpecLabels[index] = nil
        if arenaCells[index] then
            arenaCells[index].lastClassColor = nil
        end
    end
    cachedArenaSpecIDs[index] = specID

    local okInfo, _, specName = pcall(GetSpecializationInfoByID, specID)
    if not okInfo or not specName or IsSecret(specName) or specName == "" then
        return cachedArenaSpecLabels[index] or classFallback or ("Arena " .. index)
    end

    local total, pos = 0, 0
    for i = 1, MAX_ARENA_CELLS do
        local okS, sID = pcall(GetArenaOpponentSpec, i)
        if okS and sID and not IsSecret(sID) and sID == specID then
            total = total + 1
            if i <= index then
                pos = pos + 1
            end
        end
    end

    local label = (total > 1) and string.format("%s %d", specName, pos) or specName
    cachedArenaSpecLabels[index] = label
    return label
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
            ApplyArenaCellColor(cell, sample.class, 0.72)
            cell.NameText:SetText(sample.name)
            UpdateArenaCellAbsorb(cell, nil, true)
            UpdateArenaCellTrinket(cell, true)
        end
        return
    end

local _, instType = IsInInstance()
    local inArena = (instType == "arena") or (IsActiveBattlefieldArena and IsActiveBattlefieldArena())
    local unit = cell.activeUnit
    local numPrep = (inArena and GetNumArenaOpponentSpecs) and GetNumArenaOpponentSpecs() or 0
    local waitingRoomFallback = inArena and numPrep == 0 and (cell.index == 1 or cell.index == 2)
    if (not unit or not UnitExists(unit)) and (numPrep >= cell.index or waitingRoomFallback) then
        cell.Visual:Show()
        cell.Visual:SetAlpha(1)
        if not InCombatLockdown() then
            cell:EnableMouse(true)
            if ns.Amelie_DisableOverlayMouse then ns.Amelie_DisableOverlayMouse(cell) end
        end
        cell.HealthBar:SetMinMaxValues(0, 1)
        cell.HealthBar:SetValue(1)
        ApplyArenaCellColor(cell, ResolveArenaClassFile(cell.index, unit), 0.72)
        if cell.AbsorbBar and cell.AbsorbBar.Hide then
            pcall(cell.AbsorbBar.Hide, cell.AbsorbBar)
        end
        pcall(function() cell.NameText:SetText(GetArenaSpecLabel(cell.index)) end)
        UpdateArenaCellTrinket(cell, false)
        return
    end
    if not unit or not UnitExists(unit) then
        HideArenaCell(cell)
        return
    end

    cell.Visual:Show()
    cell.Visual:SetAlpha(1)
    if not InCombatLockdown() then
        cell:EnableMouse(true)
        if ns.Amelie_DisableOverlayMouse then ns.Amelie_DisableOverlayMouse(cell) end
    end

    pcall(function() cell.NameText:SetText(GetArenaSpecLabel(cell.index)) end)

    if UnitIsDeadOrGhost(unit) then
        cell.HealthBar:SetMinMaxValues(0, 1)
        cell.HealthBar:SetValue(0)
        cell.HealthBar:SetStatusBarColor(0.45, 0.45, 0.45, 0.65)
    else
        ApplyArenaCellColor(cell, ResolveArenaClassFile(cell.index, unit), 0.78)
        local curHP = UnitHealth(unit)
        local maxHP = UnitHealthMax(unit)
        pcall(function()
            cell.HealthBar:SetMinMaxValues(0, maxHP)
            cell.HealthBar:SetValue(curHP)
        end)
    end
    UpdateArenaCellAbsorb(cell, unit, false)
    UpdateArenaCellTrinket(cell, false)
end

local ApplyCustomArenaFrameLayout
local function RefreshAllArenaCastbars()
    for i = 1, MAX_ARENA_CELLS do
        local cell = arenaCells[i]
        if cell then
            UpdateArenaCellCast(cell, cell.activeUnit, ns.arenaCastbarTestMode)
        end
    end
end
ns.RefreshAllArenaCastbars = RefreshAllArenaCastbars

local function ApplyArenaCastbarLayout()
    AmelieDB = AmelieDB or {}
    local w = AmelieDB.arenaCastbarWidth or DEFAULT_ARENA_CAST_W
    local h = AmelieDB.arenaCastbarHeight or DEFAULT_ARENA_CAST_H
    if arenaCastHolder then
        arenaCastHolder:SetSize(w, h)
    end
    for i = 1, MAX_ARENA_CELLS do
        local cell = arenaCells[i]
        if cell and cell.CastBar then
            local cb = cell.CastBar
            cb:SetSize(w, h)
            cb.Icon:SetSize(h, h)
            cb.Text:SetFont("Fonts/ARIALN.TTF", math.max(8, math.floor(h * 0.65)), "OUTLINE")
            cb.TimeText:SetFont("Fonts/ARIALN.TTF", math.max(8, math.floor(h * 0.65)), "OUTLINE")
            local ox = tonumber(AmelieDB.arenaCastbarOffsetX) or 0
            local oy = tonumber(AmelieDB.arenaCastbarOffsetY) or -2
            local ox = tonumber(AmelieDB.arenaCastbarOffsetX) or 0
                local oy = tonumber(AmelieDB.arenaCastbarOffsetY) or -2
                cb:ClearAllPoints()
                if cell.Visual then
                    cb:SetPoint("TOPLEFT", cell.Visual, "BOTTOMLEFT", ox, oy)
                elseif arenaCastHolder then
                    cb:SetPoint("TOPLEFT", arenaCastHolder, "TOPLEFT", ox, oy - ((i - 1) * (castHVal + 6)))
                end
        end
    end
    if not applyingArenaCastLayout then
        applyingArenaCastLayout = true
        ApplyCustomArenaFrameLayout()
        applyingArenaCastLayout = false
    end
end
ns.ApplyArenaCastbarLayout = ApplyArenaCastbarLayout

local function RefreshAllCustomArenaCells()
    for i = 1, MAX_ARENA_CELLS do
        local cell = arenaCells[i]
        UpdateSingleArenaCell(cell, ns.arenaFrameTestMode)
        UpdateArenaCellCast(cell, cell and cell.activeUnit, ns.arenaCastbarTestMode)
        UpdateArenaCellCC(cell, cell and cell.activeUnit, ns.arenaFrameTestMode)
    end
end
ns.RefreshAllCustomArenaCells = RefreshAllCustomArenaCells

local applyingArenaCastLayout = false

ApplyCustomArenaFrameLayout = function()
    if InCombatLockdown() or not arenaHolder then return end
    AmelieDB = AmelieDB or {}
    local cw = AmelieDB.arenaCellWidth or DEFAULT_ARENA_CELL_W
    local ch = AmelieDB.arenaCellHeight or DEFAULT_ARENA_CELL_H
    local castW = AmelieDB.arenaCastbarWidth or DEFAULT_ARENA_CAST_W
    local castHVal = AmelieDB.arenaCastbarHeight or DEFAULT_ARENA_CAST_H
    local castH = IsArenaCastBarsEnabled() and (castHVal + 6) or 0
    local stride = ch + DEFAULT_ARENA_GAP + castH
    local totalH = (MAX_ARENA_CELLS * ch) + ((MAX_ARENA_CELLS - 1) * (DEFAULT_ARENA_GAP + castH))
    arenaHolder:SetSize(cw, totalH)

    local nameFont = math.max(9, math.floor(ch * 0.34))
    local castFont = math.max(8, math.floor(castHVal * 0.65))
    for i = 1, MAX_ARENA_CELLS do
        local cell = arenaCells[i]
        if cell then
            cell:ClearAllPoints()
            cell:SetSize(cw, ch)
            cell:SetPoint("TOPLEFT", arenaHolder, "TOPLEFT", 0, -((i - 1) * stride))
            cell.NameText:ClearAllPoints()
            cell.NameText:SetPoint("TOPLEFT", cell.HealthBar, "TOPLEFT", 6, -4)
            cell.NameText:SetPoint("RIGHT", cell.HealthBar, "RIGHT", -6, 0)
            cell.NameText:SetFont("Fonts/ARIALN.TTF", nameFont, "OUTLINE")
            if cell.TrinketFrame then
                local tSize = math.max(20, math.min(ch, 38))
                cell.TrinketFrame:SetSize(tSize, tSize)
                cell.TrinketFrame:ClearAllPoints()
                if cell.Visual then
                    cell.TrinketFrame:SetPoint("LEFT", cell.Visual, "RIGHT", 4, 0)
                end
            end
            if cell.CCFrame then
                local cSize = math.max(20, math.min(ch, 38))
                cell.CCFrame:SetSize(cSize, cSize)
                cell.CCFrame:ClearAllPoints()
                if cell.Visual then
                    cell.CCFrame:SetPoint("RIGHT", cell.Visual, "LEFT", -4, 0)
                end
            end
            if cell.CastBar then
                local cb = cell.CastBar
                cb:SetSize(castW, castHVal)
                if cb.Icon then cb.Icon:SetSize(castHVal, castHVal) end
                if cb.Text then cb.Text:SetFont("Fonts/ARIALN.TTF", castFont, "OUTLINE") end
                if cb.TimeText then cb.TimeText:SetFont("Fonts/ARIALN.TTF", castFont, "OUTLINE") end
                local ox = tonumber(AmelieDB.arenaCastbarOffsetX) or 0
                local oy = tonumber(AmelieDB.arenaCastbarOffsetY) or -2
                local ox = tonumber(AmelieDB.arenaCastbarOffsetX) or 0
            local oy = tonumber(AmelieDB.arenaCastbarOffsetY) or -2
            cb:ClearAllPoints()
            if cell.Visual then
                cb:SetPoint("TOPLEFT", cell.Visual, "BOTTOMLEFT", ox, oy)
            elseif arenaCastHolder then
                cb:SetPoint("TOPLEFT", arenaCastHolder, "TOPLEFT", ox, oy - ((i - 1) * (h + 6)))
            end
            end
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
    if arenaCastHolder then
        arenaCastHolder:SetSize(castW, (MAX_ARENA_CELLS * castHVal) + ((MAX_ARENA_CELLS - 1) * 6))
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
        local active = enabled and true or false
        ns.arenaFrameTestMode = active
        ns.arenaCastbarTestMode = active
        RefreshAllCustomArenaCells()
    end
    ns.Amelie.SetArenaCastTestMode = function(enabled)
        ns.arenaCastbarTestMode = enabled and true or false
        RefreshAllArenaCastbars()
    end

    if not arenaCastHolder then
        local castCfg = {
            id = "arenacastbars",
            shortLabel = "Arena Cast",
            label = "Arena Castbars",
            isBlizzMover = true,
            defaultPoint = { "CENTER", "UIParent", "CENTER", 560, -35 },
        }
        arenaCastHolder = CreateFrame("Frame", "AmelieArenaCastbarsHolder", UIParent)
        arenaCastHolder:SetSize(DEFAULT_ARENA_CAST_W, DEFAULT_ARENA_CAST_H)
        arenaCastHolder:SetMovable(true)
        arenaCastHolder:SetClampedToScreen(true)
        arenaCastHolder.config = castCfg
        ns.Amelie["arenacastbars"] = arenaCastHolder
        if ns.ApplySavedHolderPosition then
            ns.ApplySavedHolderPosition(arenaCastHolder, castCfg)
        else
            arenaCastHolder:SetPoint("CENTER", UIParent, "CENTER", 560, -15)
        end
        ns.AttachDragOverlay(arenaCastHolder, castCfg)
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
local arenaSyncTicker = nil

local function StartArenaSyncTicker()
    if arenaSyncTicker or not C_Timer or not C_Timer.NewTicker then return end
    arenaSyncTicker = C_Timer.NewTicker(0.5, function()
        local _, instType = IsInInstance()
        if instType ~= "arena" and not (IsActiveBattlefieldArena and IsActiveBattlefieldArena()) then
            return
        end
        for i = 1, MAX_ARENA_CELLS do
            local cell = arenaCells[i]
            if cell and cell.activeUnit and UnitExists(cell.activeUnit) then
                UpdateArenaCellTrinket(cell, false)
            end
        end
    end)
end
arenaEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
arenaEvents:RegisterEvent("ARENA_OPPONENT_UPDATE")
arenaEvents:RegisterEvent("ARENA_PREP_OPPONENT_SPECIALIZATIONS")
arenaEvents:RegisterEvent("PVP_MATCH_COMPLETE")
arenaEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
arenaEvents:RegisterEvent("UNIT_HEALTH")
arenaEvents:RegisterEvent("UNIT_MAXHEALTH")
arenaEvents:RegisterEvent("UNIT_ABSORB_AMOUNT_CHANGED")
arenaEvents:RegisterEvent("UNIT_NAME_UPDATE")
arenaEvents:RegisterEvent("ZONE_CHANGED_NEW_AREA")
arenaEvents:RegisterEvent("UNIT_SPELLCAST_START")
arenaEvents:RegisterEvent("UNIT_SPELLCAST_DELAYED")
arenaEvents:RegisterEvent("UNIT_SPELLCAST_STOP")
arenaEvents:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
arenaEvents:RegisterEvent("UNIT_SPELLCAST_FAILED")
arenaEvents:RegisterEvent("UNIT_SPELLCAST_INTERRUPTED")
arenaEvents:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
arenaEvents:RegisterEvent("UNIT_SPELLCAST_CHANNEL_UPDATE")
arenaEvents:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
arenaEvents:SetScript("OnEvent", function(_, event, unit, _, spellID)
    if event == "PLAYER_ENTERING_WORLD" then
        if not arenaHolder then
            SetupCustomArenaFrames()
        end
        StartArenaSyncTicker()
        local function CheckArenaWaitingRoom()
            if InCombatLockdown() then return end
            local _, instType = IsInInstance()
            if instType == "arena" or (IsActiveBattlefieldArena and IsActiveBattlefieldArena()) then
                SetBlizzardArenaFramesHidden(IsCustomArenaFramesEnabled())
                RefreshAllCustomArenaCells()
            end
        end
        CheckArenaWaitingRoom()
        if C_Timer and C_Timer.After then
            C_Timer.After(1.0, CheckArenaWaitingRoom)
            C_Timer.After(3.0, CheckArenaWaitingRoom)
        end
    elseif event == "PVP_MATCH_COMPLETE" then
        if cachedArenaSpecLabels then wipe(cachedArenaSpecLabels) end
        if cachedArenaClassFiles then wipe(cachedArenaClassFiles) end
        if cachedArenaClassGuids then wipe(cachedArenaClassGuids) end
        if cachedArenaSpecIDs then wipe(cachedArenaSpecIDs) end
        for i = 1, MAX_ARENA_CELLS do
            if arenaCells[i] then arenaCells[i].lastClassColor = nil end
        end
        local function HideAllArena()
            for i = 1, MAX_ARENA_CELLS do
                if arenaCells[i] then HideArenaCell(arenaCells[i]) end
            end
        end
        HideAllArena()
        C_Timer.After(0.25, HideAllArena)
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        if cachedArenaSpecLabels then wipe(cachedArenaSpecLabels) end
        if cachedArenaClassFiles then wipe(cachedArenaClassFiles) end
        if cachedArenaClassGuids then wipe(cachedArenaClassGuids) end
        if cachedArenaSpecIDs then wipe(cachedArenaSpecIDs) end
        if not (IsActiveBattlefieldArena and IsActiveBattlefieldArena()) then
            for i = 1, MAX_ARENA_CELLS do
                if arenaCells[i] then HideArenaCell(arenaCells[i]) end
            end
        end
    elseif event == "ARENA_OPPONENT_UPDATE" or event == "ARENA_PREP_OPPONENT_SPECIALIZATIONS" or event == "ARENA_ROSTER_UPDATE" or event == "PLAYER_REGEN_ENABLED" then
        if not arenaHolder then
            SetupCustomArenaFrames()
        end
        if not InCombatLockdown() then
            SetBlizzardArenaFramesHidden(IsCustomArenaFramesEnabled())
        end
        local function RefreshArenaNow()
            for i = 1, MAX_ARENA_CELLS do
                local cell = arenaCells[i]
                if cell then
                    cell.activeUnit = "arena" .. i
                    UpdateSingleArenaCell(cell, ns.arenaFrameTestMode)
                    UpdateArenaCellCC(cell, cell.activeUnit, ns.arenaFrameTestMode)
                    UpdateArenaCellCast(cell, cell.activeUnit, ns.arenaCastbarTestMode)
                end
            end
        end
        RefreshArenaNow()
        if event == "ARENA_PREP_OPPONENT_SPECIALIZATIONS" and C_Timer and C_Timer.After then
            C_Timer.After(0.5, RefreshArenaNow)
        end
    elseif unit and unit:match("^arena%d+$") then
        local idx = tonumber(unit:match("%d+"))
        if idx and arenaCells[idx] then
            if event == "UNIT_SPELLCAST_INTERRUPTED" then
                UpdateArenaCellCast(arenaCells[idx], unit, false, true)
            elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_DELAYED" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
                UpdateArenaCellCast(arenaCells[idx], unit, false)
            elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
                if not ns.arenaCastbarTestMode then
                    HideArenaCellCast(arenaCells[idx])
                else
                    UpdateArenaCellCast(arenaCells[idx], unit, true)
                end
            elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_CHANNEL_STOP" then
                if not ns.arenaCastbarTestMode then
                    HideArenaCellCast(arenaCells[idx])
                else
                    UpdateArenaCellCast(arenaCells[idx], unit, true)
                end
            elseif event:find("UNIT_SPELLCAST_") then
                UpdateArenaCellCast(arenaCells[idx], unit, ns.arenaCastbarTestMode)
            elseif event == "UNIT_ABSORB_AMOUNT_CHANGED" or event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
                UpdateArenaCellAbsorb(arenaCells[idx], unit, false)
                if event ~= "UNIT_ABSORB_AMOUNT_CHANGED" then
                    UpdateSingleArenaCell(arenaCells[idx], ns.arenaFrameTestMode)
                end
            else
                UpdateSingleArenaCell(arenaCells[idx], ns.arenaFrameTestMode)
            end
        end
    end
end)