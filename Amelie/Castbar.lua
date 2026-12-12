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

local castWatcher = CreateFrame("Frame")
castWatcher:RegisterEvent("PLAYER_ENTERING_WORLD")
castWatcher:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
castWatcher:RegisterUnitEvent("UNIT_SPELLCAST_DELAYED", "player")
castWatcher:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player")
castWatcher:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
castWatcher:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
castWatcher:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
castWatcher:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_UPDATE", "player")
castWatcher:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
castWatcher:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" then
        local bar = EnsureCastOverlay()
        if bar and not bar.AmelieCastHooked then
            bar:HookScript("OnShow", function()
                UpdateCastbarExtras()
            end)
            bar.AmelieCastHooked = true
        end
    elseif event == "UNIT_SPELLCAST_CHANNEL_START" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
        UpdateCastbarExtras(true)
        C_Timer.After(0.02, function() UpdateCastbarExtras(true) end)
    elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_DELAYED" then
        UpdateCastbarExtras(false)
        C_Timer.After(0.02, function() UpdateCastbarExtras(false) end)
    else
        HideAllTicks()
        if latencyTex then latencyTex:Hide() end
        if latencyLightningTex then latencyLightningTex:Hide() end
        if queueLine then queueLine:Hide() end
    end
end)
-- (IIFE wrapper removed during file split)
