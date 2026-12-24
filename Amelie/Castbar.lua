-- Castbar.lua: Player castbar channel ticks and latency safe zone
-- (split from Amelie.lua, original lines 4698-4897)
local addonName, ns = ...

-- 16. Player Castbar Channel Ticks & World Latency (ms) Safe Zone
local CHANNEL_TICKS = {
    -- Monk
    [115175] = 8,  -- Soothing Mist
    [117952] = 4,  -- Crackling Jade Lightning
    [101546] = 4,  -- Spinning Crane Kick
    [113656] = 4,  -- Fists of Fury
    -- Priest
    [15407]  = 6,  -- Mind Flay
    [48045]  = 6,  -- Mind Sear
    [47540]  = 3,  -- Penance
    [64843]  = 4,  -- Divine Hymn
    [64901]  = 5,  -- Symbol of Hope
    [263165] = 4,  -- Void Torrent
    -- Mage / Warlock / Evoker / Druid
    [5143]   = 5,  -- Arcane Missiles
    [12051]  = 6,  -- Evocation
    [198590] = 5,  -- Drain Soul
    [234153] = 5,  -- Drain Life
    [356995] = 3,  -- Disintegrate
    [740]    = 4,  -- Tranquility
    [391528] = 12, -- Convoke the Spirits
}

local castOverlay
local latencyTex
local latencyLightningTex
local queueLine
local tickTextures = {}

local function EnsureCastOverlay()
    local bar = PlayerCastingBarFrame or CastingBarFrame
    if not bar then return nil end

    if not castOverlay then
        castOverlay = CreateFrame("Frame", "AmelieCastbarOverlay", bar)
        castOverlay:SetAllPoints(bar)
        castOverlay:SetFrameStrata(bar:GetFrameStrata())
        castOverlay:SetFrameLevel(bar:GetFrameLevel() + 8)

        -- Electric Cyan-Ice Safe-to-Move Latency (ms) Zone
        latencyTex = castOverlay:CreateTexture(nil, "OVERLAY")
        latencyTex:SetColorTexture(0.20, 0.85, 1.0, 0.55)
        latencyTex:Hide()

        -- Lightning shimmer across the latency zone
        latencyLightningTex = castOverlay:CreateTexture(nil, "OVERLAY")
        latencyLightningTex:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
        latencyLightningTex:SetBlendMode("ADD")
        latencyLightningTex:SetVertexColor(0.65, 0.96, 1.0, 0.85)
        latencyLightningTex:Hide()

        -- Crisp White-Cyan Edge Line at the exact safe-move threshold
        queueLine = castOverlay:CreateTexture(nil, "OVERLAY")
        queueLine:SetColorTexture(0.85, 0.98, 1.0, 1.0)
        queueLine:SetWidth(2)
        queueLine:Hide()
    end

    return bar
end

local function HideAllTicks()
    for _, tex in ipairs(tickTextures) do
        tex:Hide()
    end
end

local function GetTickTexture(index)
    if not tickTextures[index] then
        local t = castOverlay:CreateTexture(nil, "OVERLAY")
        t:SetColorTexture(1, 1, 1, 0.90)
        t:SetWidth(1.5)
        tickTextures[index] = t
    end
    return tickTextures[index]
end

local function UpdateCastbarExtras(forcedIsChannel)
    local bar = EnsureCastOverlay()
    if not bar then return end

    local width = bar:GetWidth()
    local height = bar:GetHeight()
    if not width or width <= 0 or not height or height <= 0 then return end

    castOverlay:ClearAllPoints()
    castOverlay:SetAllPoints(bar)
    castOverlay:Show()

    local isChannel = forcedIsChannel
    if isChannel == nil then
        isChannel = (bar.channeling == true) or (UnitChannelInfo("player") ~= nil)
    end

    local minVal, maxVal = bar:GetMinMaxValues()
    local durationSec = 0
    if minVal and maxVal and (not issecretvalue or (not issecretvalue(minVal) and not issecretvalue(maxVal))) then
        durationSec = maxVal - minVal
    end
    local durationMS = durationSec * 1000

    if durationMS <= 0 then
        HideAllTicks()
        latencyTex:Hide()
        latencyLightningTex:Hide()
        queueLine:Hide()
        return
    end

    -- True Safe-to-Move / Clip Window = World Latency (ms) only
    local _, _, _, latencyWorld = GetNetStats()
    local safePct = math.min(0.45, math.max(0, (latencyWorld or 0) / durationMS))

    if safePct > 0.005 then
        local safeWidth = width * safePct
        latencyTex:ClearAllPoints()
        latencyTex:SetSize(safeWidth, height)

        latencyLightningTex:ClearAllPoints()
        latencyLightningTex:SetSize(safeWidth, height * 1.35)

        queueLine:ClearAllPoints()
        queueLine:SetHeight(height)

        if isChannel then
            latencyTex:SetPoint("LEFT", castOverlay, "LEFT", 0, 0)
            latencyLightningTex:SetPoint("LEFT", castOverlay, "LEFT", 0, 0)
            queueLine:SetPoint("LEFT", castOverlay, "LEFT", safeWidth, 0)
        else
            latencyTex:SetPoint("RIGHT", castOverlay, "RIGHT", 0, 0)
            latencyLightningTex:SetPoint("RIGHT", castOverlay, "RIGHT", 0, 0)
            queueLine:SetPoint("RIGHT", castOverlay, "RIGHT", -safeWidth, 0)
        end

        latencyTex:Show()
        latencyLightningTex:Show()
        queueLine:Show()
    else
        latencyTex:Hide()
        latencyLightningTex:Hide()
        queueLine:Hide()
    end

    -- Channel Tick Markers
    HideAllTicks()
    if isChannel then
        local spellID
        local _, _, _, _, _, _, _, sID = UnitChannelInfo("player")
        if sID and (not issecretvalue or not issecretvalue(sID)) then
            spellID = sID
        end

        local numTicks = (spellID and CHANNEL_TICKS[spellID]) or math.max(2, math.floor(durationSec + 0.5))
        if numTicks and numTicks > 1 then
            local step = width / numTicks
            for i = 1, numTicks - 1 do
                local tick = GetTickTexture(i)
                tick:ClearAllPoints()
                tick:SetHeight(height)
                tick:SetPoint("LEFT", castOverlay, "LEFT", i * step, 0)
                tick:Show()
            end
        end
    end
end

local DEFAULT_CB_WIDTH = 250
local DEFAULT_CB_HEIGHT = 22
local DEFAULT_CB_SCALE = 100
ns.DEFAULT_CB_WIDTH = DEFAULT_CB_WIDTH
ns.DEFAULT_CB_HEIGHT = DEFAULT_CB_HEIGHT
ns.DEFAULT_CB_SCALE = DEFAULT_CB_SCALE

local function GetCastbarSettings()
    AmelieDB = AmelieDB or {}
    local w = AmelieDB.castbarWidth or DEFAULT_CB_WIDTH
    local h = AmelieDB.castbarHeight or DEFAULT_CB_HEIGHT
    local s = AmelieDB.castbarScale or DEFAULT_CB_SCALE
    return w, h, s
end
ns.GetCastbarSettings = GetCastbarSettings

local castbarHolder = nil
ns.castbarTestMode = false

local function ApplyCastbarSkinAndSize()
    local cb = PlayerCastingBarFrame or CastingBarFrame
    if not cb then return end

    local w, h, s = GetCastbarSettings()

    if castbarHolder then
        castbarHolder:SetSize(w + h + 4, h)
        castbarHolder:SetScale(s / 100)
    end

    cb:SetSize(w, h)
    cb:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")

    -- Hide Blizzard default decorative border/background/flash/interrupt textures
    for _, regionName in ipairs({
        "Border", "BorderShield", "Background", "Flash", "Spark", "TextBorder",
        "InterruptGlow", "StandardGlow", "CraftingGlow", "ChargeFlash", "EnergyGlow"
    }) do
        local reg = cb[regionName]
        if reg then
            reg:SetAlpha(0)
            if reg.Hide then reg:Hide() end
        end
    end
    for _, animName in ipairs({ "InterruptShakeAnim", "FlashLoopingAnim" }) do
        if cb[animName] and cb[animName].Stop then
            cb[animName]:Stop()
        end
    end

    if not cb.AmelieGlassBG then
        local bg = CreateFrame("Frame", nil, cb, "BackdropTemplate")
        bg:SetPoint("TOPLEFT", cb, "TOPLEFT", -1, 1)
        bg:SetPoint("BOTTOMRIGHT", cb, "BOTTOMRIGHT", 1, -1)
        bg:SetFrameLevel(math.max(1, cb:GetFrameLevel() - 1))
        bg:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        bg:SetBackdropColor(0.05, 0.08, 0.12, 0.78)
        bg:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.85)
        cb.AmelieGlassBG = bg
    end

    -- Hide Blizzard's built-in Icon (which CastingBarMixin resets on stop) and use our own dedicated icon frame
    if cb.Icon then
        cb.Icon:SetAlpha(0)
        cb.Icon:Hide()
    end
    if cb.CastingBarFrame and cb.CastingBarFrame.SetAlpha then
        cb.CastingBarFrame:SetAlpha(0)
    end
    if not cb.AmelieIconFrame then
        local ib = CreateFrame("Frame", nil, cb, "BackdropTemplate")
        ib:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        ib:SetBackdropColor(0.05, 0.08, 0.12, 0.85)
        ib:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.85)

        local tex = ib:CreateTexture(nil, "ARTWORK")
        tex:SetPoint("TOPLEFT", ib, "TOPLEFT", 1, -1)
        tex:SetPoint("BOTTOMRIGHT", ib, "BOTTOMRIGHT", -1, 1)
        tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        ib.Tex = tex
        cb.AmelieIconFrame = ib
    end
    cb.AmelieIconFrame:ClearAllPoints()
    cb.AmelieIconFrame:SetSize(h + 2, h + 2)
    cb.AmelieIconFrame:SetPoint("RIGHT", cb, "LEFT", -3, 0)

    local _, _, spellTex = UnitCastingInfo("player")
    if not spellTex then
        _, _, spellTex = UnitChannelInfo("player")
    end
    if spellTex then
        cb.AmelieIconFrame.Tex:SetTexture(spellTex)
    end
    cb.AmelieIconFrame:Show()

    -- Style Spell Name on the left inside the bar
    if cb.Text then
        cb.Text:ClearAllPoints()
        cb.Text:SetPoint("LEFT", cb, "LEFT", 6, 0)
        cb.Text:SetPoint("RIGHT", cb, "RIGHT", -44, 0)
        cb.Text:SetJustifyH("LEFT")
        cb.Text:SetFont(STANDARD_TEXT_FONT, math.max(10, math.floor(h * 0.52)), "OUTLINE")
        cb.Text:SetTextColor(1, 1, 1, 1)
    end

    -- Add live remaining cast timer on the right inside the bar
    if not cb.AmelieTimeText then
        local tText = cb:CreateFontString(nil, "OVERLAY")
        cb.AmelieTimeText = tText
    end
    cb.AmelieTimeText:ClearAllPoints()
    cb.AmelieTimeText:SetPoint("RIGHT", cb, "RIGHT", -6, 0)
    cb.AmelieTimeText:SetFont(STANDARD_TEXT_FONT, math.max(10, math.floor(h * 0.50)), "OUTLINE")
    cb.AmelieTimeText:SetTextColor(0.75, 0.96, 1.0, 1)

    if castbarHolder and not InCombatLockdown() then
        cb:ClearAllPoints()
        cb:SetPoint("RIGHT", castbarHolder, "RIGHT", 0, 0)
    end
end
ns.ApplyCastbarSkinAndSize = ApplyCastbarSkinAndSize

local function UpdateCastbarTestPreview()
    local cb = PlayerCastingBarFrame or CastingBarFrame
    if not cb then return end
    ApplyCastbarSkinAndSize()
    if ns.castbarTestMode and ns.uiUnlocked then
        cb:SetStatusBarColor(0.22, 0.78, 0.96, 1)
        cb:SetMinMaxValues(0, 2.5)
        cb:SetValue(1.65)
        if cb.AmelieIconFrame and cb.AmelieIconFrame.Tex then
            cb.AmelieIconFrame.Tex:SetTexture(135724)
            cb.AmelieIconFrame:Show()
        end
        if cb.Text then cb.Text:SetText("Amelie Castbar Preview") end
        if cb.AmelieTimeText then cb.AmelieTimeText:SetText("1.6s") end
        cb:SetAlpha(1)
        cb:Show()
    elseif not cb.casting and not cb.channeling then
        cb:Hide()
    end
end
ns.UpdateCastbarTestPreview = UpdateCastbarTestPreview

local function SetupCastbarHolder()
    if castbarHolder or not ns.Amelie or not ns.AttachDragOverlay then return end
    local w, h, s = GetCastbarSettings()
    local cfg = {
        id = "castbar",
        shortLabel = "Castbar",
        label = "Player Castbar",
        isBlizzMover = true,
        defaultPoint = { "CENTER", "UIParent", "CENTER", 0, -290 },
    }
    local holder = CreateFrame("Frame", "AmelieCastbarHolder", UIParent)
    holder:SetSize(w + h + 4, h)
    holder:SetScale(s / 100)
    holder:SetMovable(true)
    holder:SetClampedToScreen(true)
    holder.config = cfg
    ns.Amelie["castbar"] = holder
    castbarHolder = holder

    if ns.ApplySavedHolderPosition then
        ns.ApplySavedHolderPosition(holder, cfg)
    else
        holder:SetPoint("CENTER", UIParent, "CENTER", 0, -290)
end
    ns.AttachDragOverlay(holder, cfg)
end

local SuppressBlizzardTargetSpellBar
local castWatcher = CreateFrame("Frame")
castWatcher:RegisterEvent("PLAYER_LOGIN")
castWatcher:RegisterEvent("PLAYER_ENTERING_WORLD")
castWatcher:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
castWatcher:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
castWatcher:RegisterUnitEvent("UNIT_SPELLCAST_DELAYED", "player")
castWatcher:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player")
castWatcher:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
castWatcher:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
castWatcher:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
castWatcher:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_UPDATE", "player")
castWatcher:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
castWatcher:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_SPECIALIZATION_CHANGED" then
        local function ReapplyCastbarAfterSwap()
            local bar = EnsureCastOverlay()
            SetupCastbarHolder()
            ApplyCastbarSkinAndSize()
            if bar and not bar.casting and not bar.channeling and not (ns.castbarTestMode and ns.uiUnlocked) then
                bar:SetAlpha(0)
                bar:Hide()
            end
        end

        ReapplyCastbarAfterSwap()
        if event == "PLAYER_SPECIALIZATION_CHANGED" and not castWatcher._specPending then
            castWatcher._specPending = true
            C_Timer.After(0.85, function()
                castWatcher._specPending = false
                ReapplyCastbarAfterSwap()
            end)
        end

        local bar = EnsureCastOverlay()
        if bar and not bar.AmelieCastHooked then
            bar.AmelieCastHooked = true
            hooksecurefunc(bar, "SetPoint", function(self, _, relativeTo)
                if castbarHolder and relativeTo ~= castbarHolder and not InCombatLockdown() then
                    self:ClearAllPoints()
                    self:SetPoint("RIGHT", castbarHolder, "RIGHT", 0, 0)
                end
            end)
            hooksecurefunc(bar, "SetStatusBarTexture", function(self, tex)
                if tex ~= "Interface\\Buttons\\WHITE8X8" then
                    self:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
                end
            end)
            hooksecurefunc(bar, "SetStatusBarColor", function(self, r, g, b, a)
                if self._amelieSettingColor then return end
                self._amelieSettingColor = true
                if self.channeling then
                    self:SetStatusBarColor(0.22, 0.90, 0.75, a or 1)
                else
                    self:SetStatusBarColor(0.22, 0.78, 0.96, a or 1)
                end
                self._amelieSettingColor = false
            end)
            bar:HookScript("OnUpdate", function(self)
                if ns.castbarTestMode and ns.uiUnlocked then return end
                if self.AmelieTimeText then
                    if self.casting and self.maxValue and self.value then
                        local rem = math.max(0, self.maxValue - self.value)
                        self.AmelieTimeText:SetText(string.format("%.1fs", rem))
                    elseif self.channeling and self.value then
                        local rem = math.max(0, self.value)
                        self.AmelieTimeText:SetText(string.format("%.1fs", rem))
                    else
                        self.AmelieTimeText:SetText("")
                    end
                end
            end)
            bar:HookScript("OnShow", function(self)
                ApplyCastbarSkinAndSize()
                if self.channeling then
                    self:SetStatusBarColor(0.22, 0.90, 0.75, 1)
                else
                    self:SetStatusBarColor(0.22, 0.78, 0.96, 1)
                end
                UpdateCastbarExtras()
            end)
        end
    elseif event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
        local bar = PlayerCastingBarFrame or CastingBarFrame
        ApplyCastbarSkinAndSize()
        if bar then bar:SetStatusBarColor(0.22, 0.90, 0.75, 1) end
        UpdateCastbarExtras(true)
        C_Timer.After(0.02, function()
            ApplyCastbarSkinAndSize()
            if bar then bar:SetStatusBarColor(0.22, 0.90, 0.75, 1) end
            UpdateCastbarExtras(true)
        end)
    elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_DELAYED" then
        local bar = PlayerCastingBarFrame or CastingBarFrame
        ApplyCastbarSkinAndSize()
        if bar then bar:SetStatusBarColor(0.22, 0.78, 0.96, 1) end
        UpdateCastbarExtras(false)
        C_Timer.After(0.02, function()
            ApplyCastbarSkinAndSize()
            if bar then bar:SetStatusBarColor(0.22, 0.78, 0.96, 1) end
            UpdateCastbarExtras(false)
        end)
    else
        HideAllTicks()
        if latencyTex then latencyTex:Hide() end
        if latencyLightningTex then latencyLightningTex:Hide() end
        if queueLine then queueLine:Hide() end
        SuppressBlizzardTargetSpellBar()
        local bar = PlayerCastingBarFrame or CastingBarFrame
        if bar then
            if bar.AmelieTimeText then
                bar.AmelieTimeText:SetText("")
            end
            if bar.channeling then
                bar:SetStatusBarColor(0.22, 0.90, 0.75, 1)
            else
                bar:SetStatusBarColor(0.22, 0.78, 0.96, 1)
            end
            if ns.castbarTestMode and ns.uiUnlocked then
                UpdateCastbarTestPreview()
            end
        end
    end
end)

-- ============================================================================
-- 16b. Matching Target Castbar (Midnight 12.0+ Secret-Value Safe)
-- ============================================================================
local DEFAULT_TCB_WIDTH = 250
local DEFAULT_TCB_HEIGHT = 22
local DEFAULT_TCB_SCALE = 100
ns.DEFAULT_TCB_WIDTH = DEFAULT_TCB_WIDTH
ns.DEFAULT_TCB_HEIGHT = DEFAULT_TCB_HEIGHT
ns.DEFAULT_TCB_SCALE = DEFAULT_TCB_SCALE

local function GetTargetCastbarSettings()
    AmelieDB = AmelieDB or {}
    local w = AmelieDB.targetCastbarWidth or DEFAULT_TCB_WIDTH
    local h = AmelieDB.targetCastbarHeight or DEFAULT_TCB_HEIGHT
    local s = AmelieDB.targetCastbarScale or DEFAULT_TCB_SCALE
    return w, h, s
end
ns.GetTargetCastbarSettings = GetTargetCastbarSettings

local targetCastbarHolder = nil
local targetCastBar = nil
ns.targetCastbarTestMode = false

local function SuppressBlizzardCastBarFrame(bar)
    if not bar then return end
    if bar.UnregisterAllEvents then
        pcall(bar.UnregisterAllEvents, bar)
    end
    bar:SetAlpha(0)
    if bar.Hide then
        pcall(bar.Hide, bar)
    end
    if not bar.AmelieSuppressed then
        bar.AmelieSuppressed = true
        if bar.Show then
            hooksecurefunc(bar, "Show", function(self)
                self:SetAlpha(0)
                self:Hide()
            end)
        end
        if bar.SetAlpha then
            hooksecurefunc(bar, "SetAlpha", function(self, alpha)
                if self._amelieForcingAlpha then return end
                if alpha and alpha > 0 then
                    self._amelieForcingAlpha = true
                    self:SetAlpha(0)
                    self._amelieForcingAlpha = false
                end
            end)
        end
    end
end

SuppressBlizzardTargetSpellBar = function()
    SuppressBlizzardCastBarFrame(TargetFrameSpellBar)
    if FocusFrameSpellBar then
        SuppressBlizzardCastBarFrame(FocusFrameSpellBar)
    end
end

local function EnsureTargetCastBar()
    if targetCastBar then return targetCastBar end

    local cb = CreateFrame("StatusBar", "AmelieTargetCastbar", UIParent)
    cb:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    cb:SetStatusBarColor(0.22, 0.78, 0.96, 1)
    cb:SetFrameStrata("MEDIUM")
    cb:SetFrameLevel(15)
    cb:Hide()

    local bg = CreateFrame("Frame", nil, cb, "BackdropTemplate")
    bg:SetPoint("TOPLEFT", cb, "TOPLEFT", -1, 1)
    bg:SetPoint("BOTTOMRIGHT", cb, "BOTTOMRIGHT", 1, -1)
    bg:SetFrameLevel(math.max(1, cb:GetFrameLevel() - 1))
    bg:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    bg:SetBackdropColor(0.05, 0.08, 0.12, 0.78)
    bg:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.85)
    cb.AmelieGlassBG = bg

    local unintOverlay = cb:CreateTexture(nil, "OVERLAY")
    unintOverlay:SetAllPoints(cb:GetStatusBarTexture())
    unintOverlay:SetColorTexture(0.85, 0.22, 0.25, 0.95)
    unintOverlay:SetAlpha(0)
    cb.UnintOverlay = unintOverlay

    local ib = CreateFrame("Frame", nil, cb, "BackdropTemplate")
    ib:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    ib:SetBackdropColor(0.05, 0.08, 0.12, 0.85)
    ib:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.85)

    local tex = ib:CreateTexture(nil, "ARTWORK")
    tex:SetPoint("TOPLEFT", ib, "TOPLEFT", 1, -1)
    tex:SetPoint("BOTTOMRIGHT", ib, "BOTTOMRIGHT", -1, 1)
    tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    ib.Tex = tex
    cb.AmelieIconFrame = ib

    local nameText = cb:CreateFontString(nil, "OVERLAY")
    nameText:SetJustifyH("LEFT")
    nameText:SetWordWrap(false)
    nameText:SetTextColor(1, 1, 1, 1)
    cb.Text = nameText

    local timeText = cb:CreateFontString(nil, "OVERLAY")
    timeText:SetJustifyH("RIGHT")
    timeText:SetTextColor(0.75, 0.96, 1.0, 1)
    cb.AmelieTimeText = timeText

    targetCastBar = cb
    return cb
end

local function ApplyTargetCastbarSkinAndSize()
    local cb = EnsureTargetCastBar()
    if not cb then return end

    local w, h, s = GetTargetCastbarSettings()

    if targetCastbarHolder then
        targetCastbarHolder:SetSize(w + h + 4, h)
        targetCastbarHolder:SetScale(s / 100)
    end

    cb:SetSize(w, h)
    cb:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")

    cb.AmelieIconFrame:ClearAllPoints()
    cb.AmelieIconFrame:SetSize(h + 2, h + 2)
    cb.AmelieIconFrame:SetPoint("RIGHT", cb, "LEFT", -3, 0)

    cb.Text:ClearAllPoints()
    cb.Text:SetPoint("LEFT", cb, "LEFT", 6, 0)
    cb.Text:SetPoint("RIGHT", cb, "RIGHT", -44, 0)
    cb.Text:SetFont(STANDARD_TEXT_FONT, math.max(10, math.floor(h * 0.52)), "OUTLINE")

    cb.AmelieTimeText:ClearAllPoints()
    cb.AmelieTimeText:SetPoint("RIGHT", cb, "RIGHT", -6, 0)
    cb.AmelieTimeText:SetFont(STANDARD_TEXT_FONT, math.max(10, math.floor(h * 0.50)), "OUTLINE")

    if targetCastbarHolder then
        cb:ClearAllPoints()
        cb:SetPoint("RIGHT", targetCastbarHolder, "RIGHT", 0, 0)
    end
end
ns.ApplyTargetCastbarSkinAndSize = ApplyTargetCastbarSkinAndSize

local function RefreshTargetCastbarState()
    local cb = EnsureTargetCastBar()
    if not cb then return end

    if not UnitExists("target") then
        cb.casting = false
        cb.channeling = false
        cb.durationObj = nil
        if ns.targetCastbarTestMode and ns.uiUnlocked then
            ns.UpdateTargetCastbarTestPreview()
        else
            cb:Hide()
        end
        return
    end

    local name, _, texture, startTimeMS, endTimeMS, _, _, notInterruptible = UnitCastingInfo("target")
    local isChannel = false
    if not name then
        name, _, texture, startTimeMS, endTimeMS, _, notInterruptible = UnitChannelInfo("target")
        isChannel = (name ~= nil)
    end

    if not name then
        cb.casting = false
        cb.channeling = false
        cb.durationObj = nil
        if ns.targetCastbarTestMode and ns.uiUnlocked then
            ns.UpdateTargetCastbarTestPreview()
        else
            cb:Hide()
        end
        return
    end

    ApplyTargetCastbarSkinAndSize()
    cb.casting = not isChannel
    cb.channeling = isChannel

    if isChannel then
        cb:SetStatusBarColor(0.22, 0.90, 0.75, 1)
    else
        cb:SetStatusBarColor(0.22, 0.78, 0.96, 1)
    end

    if cb.UnintOverlay then
        if cb.UnintOverlay.SetAlphaFromBoolean and notInterruptible ~= nil then
            cb.UnintOverlay:SetAlphaFromBoolean(notInterruptible, 0.95, 0)
        elseif not issecretvalue or not issecretvalue(notInterruptible) then
            cb.UnintOverlay:SetAlpha(notInterruptible and 0.95 or 0)
        else
            cb.UnintOverlay:SetAlpha(0)
        end
    end

    if texture and (not issecretvalue or not issecretvalue(texture)) then
        cb.AmelieIconFrame.Tex:SetTexture(texture)
        cb.AmelieIconFrame:Show()
    end

    pcall(function() cb.Text:SetText(name) end)

    cb.durationObj = nil
    if isChannel and UnitChannelDuration then
        local ok, dur = pcall(UnitChannelDuration, "target")
        if ok and dur then cb.durationObj = dur end
    elseif not isChannel and UnitCastingDuration then
        local ok, dur = pcall(UnitCastingDuration, "target")
        if ok and dur then cb.durationObj = dur end
    end

    if cb.durationObj and cb.SetTimerDuration then
        local dir = isChannel and (Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime or 1)
            or (Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.ElapsedTime or 0)
        pcall(cb.SetTimerDuration, cb, cb.durationObj, nil, dir)
    elseif startTimeMS and endTimeMS and (not issecretvalue or (not issecretvalue(startTimeMS) and not issecretvalue(endTimeMS))) then
        local durSec = math.max(0.01, (endTimeMS - startTimeMS) / 1000)
        cb:SetMinMaxValues(0, durSec)
        cb.startTimeSec = startTimeMS / 1000
        cb.endTimeSec = endTimeMS / 1000
    end

    cb:SetAlpha(1)
    cb:Show()
end

local function UpdateTargetCastbarTestPreview()
    local cb = EnsureTargetCastBar()
    if not cb then return end
    ApplyTargetCastbarSkinAndSize()
    if ns.targetCastbarTestMode and ns.uiUnlocked then
        local dur = 2.5
        local elapsed = GetTime() % dur
        cb.casting = true
        cb.channeling = false
        cb.durationObj = nil
        cb.simStartSec = GetTime() - elapsed
        cb.simEndSec = cb.simStartSec + dur
        cb:SetStatusBarColor(0.22, 0.78, 0.96, 1)
        if cb.UnintOverlay then cb.UnintOverlay:SetAlpha(0) end
        cb:SetMinMaxValues(0, dur)
        cb:SetValue(elapsed)
        if cb.AmelieIconFrame and cb.AmelieIconFrame.Tex then
            cb.AmelieIconFrame.Tex:SetTexture(135812)
            cb.AmelieIconFrame:Show()
        end
        if cb.Text then cb.Text:SetText("Target Castbar Preview") end
        if cb.AmelieTimeText then cb.AmelieTimeText:SetText(string.format("%.1fs", math.max(0, dur - elapsed))) end
        cb:SetAlpha(1)
        cb:Show()
    else
        cb.simStartSec, cb.simEndSec = nil, nil
        RefreshTargetCastbarState()
    end
end
ns.UpdateTargetCastbarTestPreview = UpdateTargetCastbarTestPreview

local function SetupTargetCastbarHolder()
    if targetCastbarHolder or not ns.Amelie or not ns.AttachDragOverlay then return end
    local w, h, s = GetTargetCastbarSettings()
    local cfg = {
        id = "targetcastbar",
        shortLabel = "Tgt Cast",
        label = "Target Castbar",
        isBlizzMover = true,
        defaultPoint = { "CENTER", "UIParent", "CENTER", 250, -145 },
    }
    local holder = CreateFrame("Frame", "AmelieTargetCastbarHolder", UIParent)
    holder:SetSize(w + h + 4, h)
    holder:SetScale(s / 100)
    holder:SetMovable(true)
    holder:SetClampedToScreen(true)
    holder.config = cfg
    ns.Amelie["targetcastbar"] = holder
    targetCastbarHolder = holder

    if ns.ApplySavedHolderPosition then
        ns.ApplySavedHolderPosition(holder, cfg)
    else
        holder:SetPoint("CENTER", UIParent, "CENTER", 250, -145)
    end
    ns.AttachDragOverlay(holder, cfg)
    ApplyTargetCastbarSkinAndSize()
end

local targetCastTicker = CreateFrame("Frame")
targetCastTicker:SetScript("OnUpdate", function()
    local cb = targetCastBar
    if not cb or not cb:IsShown() then return end

    if ns.targetCastbarTestMode and ns.uiUnlocked and cb.simStartSec and cb.simEndSec then
        local now = GetTime()
        local dur = cb.simEndSec - cb.simStartSec
        local rem = cb.simEndSec - now
        if rem <= 0 then
            UpdateTargetCastbarTestPreview()
            return
        end
        cb:SetValue(math.max(0, dur - rem))
        if cb.AmelieTimeText then
            cb.AmelieTimeText:SetText(string.format("%.1fs", rem))
        end
        return
    end

    if cb.durationObj and cb.durationObj.GetRemainingDuration then
        local ok, rem = pcall(cb.durationObj.GetRemainingDuration, cb.durationObj)
        if ok and rem then
            pcall(function() cb.AmelieTimeText:SetText(string.format("%.1fs", rem)) end)
        end
    elseif cb.endTimeSec and cb.startTimeSec then
        local now = GetTime()
        local rem = math.max(0, cb.endTimeSec - now)
        if cb.channeling then
            cb:SetValue(rem)
        else
            cb:SetValue(math.max(0, now - cb.startTimeSec))
        end
        cb.AmelieTimeText:SetText(string.format("%.1fs", rem))
        if now >= cb.endTimeSec then
            cb:Hide()
        end
    end
end)
local targetCastWatcher = CreateFrame("Frame")
targetCastWatcher:RegisterEvent("PLAYER_LOGIN")
targetCastWatcher:RegisterEvent("PLAYER_ENTERING_WORLD")
targetCastWatcher:RegisterEvent("PLAYER_TARGET_CHANGED")
targetCastWatcher:RegisterEvent("GROUP_ROSTER_UPDATE")
targetCastWatcher:RegisterUnitEvent("UNIT_SPELLCAST_START", "target")
targetCastWatcher:RegisterUnitEvent("UNIT_SPELLCAST_DELAYED", "target")
targetCastWatcher:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "target")
targetCastWatcher:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "target")
targetCastWatcher:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "target")
targetCastWatcher:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTIBLE", "target")
targetCastWatcher:RegisterUnitEvent("UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "target")
targetCastWatcher:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "target")
targetCastWatcher:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_UPDATE", "target")
targetCastWatcher:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "target")
targetCastWatcher:SetScript("OnEvent", function(_, event)
if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_SPECIALIZATION_CHANGED" then
    SuppressBlizzardTargetSpellBar()
    SetupTargetCastbarHolder()
    RefreshTargetCastbarState()
elseif event == "UNIT_SPELLCAST_INTERRUPTED" then
    SuppressBlizzardTargetSpellBar()
    local cb = EnsureTargetCastBar()
    if cb and cb:IsShown() then
        cb.casting = false
        cb.channeling = false
        cb.durationObj = nil
        cb.startTimeSec, cb.endTimeSec = nil, nil
        cb:SetStatusBarColor(0.95, 0.25, 0.25, 0.95)
        if cb.UnintOverlay then cb.UnintOverlay:SetAlpha(0) end
        pcall(function() cb.Text:SetText("Interrupted") end)
        if cb.AmelieTimeText then cb.AmelieTimeText:SetText("") end
        cb._intToken = (cb._intToken or 0) + 1
        local token = cb._intToken
        C_Timer.After(0.35, function()
            if cb and cb._intToken == token and not cb.casting and not cb.channeling then
                cb:Hide()
            end
        end)
    else
        RefreshTargetCastbarState()
    end
else
    SuppressBlizzardTargetSpellBar()
    RefreshTargetCastbarState()
end
end)

SLASH_AMELIETCASTSIM1 = "/tcastsim"
SlashCmdList["AMELIETCASTSIM"] = function()
    ns.uiUnlocked = true
    ns.targetCastbarTestMode = not ns.targetCastbarTestMode
    UpdateTargetCastbarTestPreview()
end

