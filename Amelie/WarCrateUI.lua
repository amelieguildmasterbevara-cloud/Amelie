-- WarCrateUI.lua: War Supply Crate tracker: countdown state, tracker window, refresh, slash commands
-- (split from Amelie.lua, original lines 6491-7117)
local addonName, ns = ...

-- Shared from earlier files (see ns exports)
local CreateBluePanelButton = ns.CreateBluePanelButton
local PROMOTE_BUFFER = ns.PROMOTE_BUFFER
local ADDON_PREFIX = ns.ADDON_PREFIX
local CRATE_ZONES = ns.CRATE_ZONES
local ZONE_BY_KEY = ns.ZONE_BY_KEY
local ResolveMidnightMapIDs = ns.ResolveMidnightMapIDs
local PlaceCrateMapPin = ns.PlaceCrateMapPin
local EnsureWarCrateDB = ns.EnsureWarCrateDB
local GetBestDropCoord = ns.GetBestDropCoord
local BroadcastAllTimers = ns.BroadcastAllTimers
local ScanMinimapVignettes = ns.ScanMinimapVignettes
local GetZoneCountdownState = ns.GetZoneCountdownState
-- Shared mutable state accessed as ns.<name> in this file: CRATE_INTERVAL, GetPlayerCrateZone, RefreshWarCrateUI, activeCratePinZone

local wcFrame
local wcRows = {}
local draggedZoneKey = nil
local dragGhost
local function FormatMMSS(sec)
if sec <= 0 then return "DROP NOW" end
local m = math.floor(sec / 60)
local s = math.floor(sec % 60)
return string.format("%d:%02d", m, s)
end
local function EnsureDragGhost()
    if dragGhost then return dragGhost end
    local g = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    g:SetSize(228, 22)
    g:SetFrameStrata("TOOLTIP")
    g:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
    })
    g:SetBackdropColor(0.08, 0.24, 0.30, 0.92)
    local edge = g:CreateTexture(nil, "ARTWORK")
    edge:SetWidth(2)
    edge:SetPoint("TOPLEFT", 0, 0)
    edge:SetPoint("BOTTOMLEFT", 0, 0)
    edge:SetColorTexture(0.20, 0.95, 0.75, 1.0)
    local txt = g:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    txt:SetPoint("LEFT", 8, 0)
    g.Text = txt
    g:Hide()
    g:SetScript("OnUpdate", function(self)
        if not IsMouseButtonDown("LeftButton") then
            self:Hide()
            return
        end
        local x, y = GetCursorPosition()
        local scale = UIParent:GetEffectiveScale() or 1
        self:ClearAllPoints()
        self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
    end)
    dragGhost = g
    return g
end

local EnsureRow

    local function CreateWarCrateWindow()
        if wcFrame then return wcFrame end
    EnsureWarCrateDB()
    local f = CreateFrame("Frame", "AmelieWarCrateFrame", UIParent, "BackdropTemplate")
    f:SetSize(248, 286)
    f:SetFrameStrata("LOW")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local left = self:GetLeft()
        local top = self:GetTop()
        if left and top then
            AmelieDB = AmelieDB or {}
            AmelieDB.warCratePos = { left = left, top = top }
            self:ClearAllPoints()
            self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
        end
    end)
    if AmelieDB and AmelieDB.warCratePos and AmelieDB.warCratePos.left and AmelieDB.warCratePos.top then
        f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", AmelieDB.warCratePos.left, AmelieDB.warCratePos.top)
    else
        f:SetPoint("CENTER", UIParent, "CENTER", 380, 120)
    end
    f:SetClampedToScreen(true)
    f:HookScript("OnHide", function() if dragGhost then dragGhost:Hide() end end)
    f:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    f:SetBackdropColor(0.03, 0.06, 0.10, 0.38)
    f:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.32)

    local bgGrad = f:CreateTexture(nil, "BACKGROUND", nil, 1)
    bgGrad:SetAllPoints(f)
    bgGrad:SetColorTexture(1, 1, 1, 1)
    bgGrad:SetGradient("VERTICAL", CreateColor(0.02, 0.04, 0.07, 0.10), CreateColor(0.05, 0.10, 0.16, 0.42))

    local topAccent = f:CreateTexture(nil, "ARTWORK")
    topAccent:SetHeight(3)
    topAccent:SetPoint("TOPLEFT", 1, -1)
    topAccent:SetPoint("TOPRIGHT", -1, -1)
    topAccent:SetColorTexture(1, 1, 1, 1)
    topAccent:SetGradient("HORIZONTAL", CreateColor(0.24, 0.90, 1.0, 0.95), CreateColor(0.14, 0.65, 0.88, 0.15))

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetPoint("TOPLEFT", 10, -9)
        title:SetText("|cff20e0b0War Crates|r")
        f.TitleText = title

        local headerMenu = CreateFrame("Frame", "AmelieWarCrateHeaderMenu", UIParent, "BackdropTemplate")
        headerMenu:SetSize(134, 30)
        headerMenu:SetFrameStrata("TOOLTIP")
        headerMenu:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        headerMenu:SetBackdropColor(0.03, 0.06, 0.10, 0.94)
        headerMenu:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.65)
        headerMenu:Hide()

        local menuAccent = headerMenu:CreateTexture(nil, "ARTWORK")
        menuAccent:SetWidth(2)
        menuAccent:SetPoint("TOPLEFT", 1, -1)
        menuAccent:SetPoint("BOTTOMLEFT", 1, 1)
        menuAccent:SetColorTexture(0.20, 0.95, 0.72, 1.0)

        local muteOptionBtn = CreateFrame("Button", nil, headerMenu)
        muteOptionBtn:SetPoint("TOPLEFT", 3, -2)
        muteOptionBtn:SetPoint("BOTTOMRIGHT", -2, 2)
        local optHL = muteOptionBtn:CreateTexture(nil, "HIGHLIGHT")
        optHL:SetAllPoints(muteOptionBtn)
        optHL:SetColorTexture(0.28, 0.88, 0.94, 0.16)
        local optTxt = muteOptionBtn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        optTxt:SetPoint("LEFT", 8, 0)
        muteOptionBtn.Text = optTxt

        muteOptionBtn:SetScript("OnClick", function()
            AmelieDB.warCrateSoundEnabled = not AmelieDB.warCrateSoundEnabled
            headerMenu:Hide()
            ns.RefreshWarCrateUI()
        end)

        headerMenu:SetScript("OnUpdate", function(self)
            if IsMouseButtonDown("LeftButton") and not self:IsMouseOver() then
                self:Hide()
            end
        end)

        local headerHit = CreateFrame("Button", nil, f)
        headerHit:SetPoint("TOPLEFT", 4, -2)
        headerHit:SetPoint("TOPRIGHT", -98, -2)
        headerHit:SetHeight(24)
        headerHit:RegisterForClicks("RightButtonUp")
        headerHit:RegisterForDrag("LeftButton")
        headerHit:SetScript("OnDragStart", function() headerMenu:Hide(); f:StartMoving() end)
        headerHit:SetScript("OnDragStop", function() local h = f:GetScript("OnDragStop"); if h then h(f) end end)
        headerHit:SetScript("OnClick", function(_, button)
            if button == "RightButton" then
                if headerMenu:IsShown() then
                    headerMenu:Hide()
                else
                    muteOptionBtn.Text:SetText(AmelieDB.warCrateSoundEnabled and "|cffffffffMute Sound|r" or "|cff20e0b0Unmute Sound|r")
                    local cx, cy = GetCursorPosition()
                    local scale = UIParent:GetEffectiveScale() or 1
                    headerMenu:ClearAllPoints()
                    headerMenu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", (cx / scale) + 4, (cy / scale) - 4)
                    headerMenu:Show()
                end
            end
        end)

    local syncBtn = CreateBluePanelButton(f, 44, 18, "Sync", false)
    syncBtn:SetPoint("TOPRIGHT", -51, -7)
    syncBtn:SetScript("OnClick", function()
        if IsInGroup() then
            local ch = IsInRaid() and "RAID" or "PARTY"
            C_ChatInfo.SendAddonMessage(ADDON_PREFIX, "REQ", ch)
            BroadcastAllTimers(ch)
        end
        if IsInGuild() then
            C_ChatInfo.SendAddonMessage(ADDON_PREFIX, "REQ", "GUILD")
            BroadcastAllTimers("GUILD")
        end
        ScanMinimapVignettes()
    end)

    local annBtn = CreateBluePanelButton(f, 22, 18, "A", true)
    annBtn:SetPoint("TOPRIGHT", -27, -7)
    annBtn:SetScript("OnClick", function()
        AmelieDB.warCrateAutoAnnounce = not AmelieDB.warCrateAutoAnnounce
        ns.RefreshWarCrateUI()
    end)
    annBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Auto-Announce Expected Drop & Pin: " .. (AmelieDB.warCrateAutoAnnounce and "|cff00ff66ON|r" or "|cffff5555OFF|r"))
        GameTooltip:Show()
    end)
    annBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f.AnnBtn = annBtn

    local closeBtn = CreateBluePanelButton(f, 18, 18, "X", false)
    closeBtn:SetPoint("TOPRIGHT", -6, -7)
    closeBtn:SetScript("OnClick", function()
        if Amelie_SetWarCrateEnabled then
            Amelie_SetWarCrateEnabled(false)
        else
            f:Hide()
        end
    end)

    local activeHeader = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    activeHeader:SetPoint("TOPLEFT", 10, -30)
    activeHeader:SetText("|cff7fc8deACTIVE PRIORITY LIST|r")
    f.ActiveHeader = activeHeader

    local mutedBox = CreateFrame("Frame", nil, f, "BackdropTemplate")
    mutedBox:SetSize(232, 74)
    mutedBox:SetPoint("BOTTOM", f, "BOTTOM", 0, 8)
    mutedBox:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
    })
    mutedBox:SetBackdropColor(0.02, 0.04, 0.07, 0.45)
    f.MutedBox = mutedBox

    local mutedHeader = mutedBox:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    mutedHeader:SetPoint("TOPLEFT", 8, -5)
    mutedHeader:SetText("|cff708a99TRACK ONLY (AUTO-PROMOTES)|r")
    f.MutedHeader = mutedHeader

    local draggedAltKey = nil

    EnsureRow = function(idx)
        if wcRows[idx] then return wcRows[idx] end
        local row = CreateFrame("Button", nil, f, "BackdropTemplate")
        row:SetSize(228, 22)
        row:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
        })
        row:SetBackdropColor(0.08, 0.14, 0.21, 0.58)
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:RegisterForDrag("LeftButton")

        local leftEdge = row:CreateTexture(nil, "OVERLAY")
        leftEdge:SetWidth(2)
        leftEdge:SetPoint("TOPLEFT", 0, 0)
        leftEdge:SetPoint("BOTTOMLEFT", 0, 0)
        leftEdge:SetColorTexture(0.28, 0.88, 0.94, 0.45)
        row.LeftEdge = leftEdge

        local barFill = row:CreateTexture(nil, "ARTWORK")
        barFill:SetPoint("TOPLEFT", 2, 0)
        barFill:SetPoint("BOTTOMLEFT", 2, 0)
        barFill:SetWidth(1)
        barFill:SetColorTexture(0.16, 0.82, 0.65, 0.22)
        row.Fill = barFill

        local hl = row:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints(row)
        hl:SetColorTexture(0.35, 0.92, 1.0, 0.10)

        local leftTxt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        leftTxt:SetPoint("LEFT", 8, 0)
        row.LeftText = leftTxt

        local rightTxt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        rightTxt:SetPoint("RIGHT", -8, 0)
        row.RightText = rightTxt

        row:SetScript("OnDragStart", function(self)
            if not self.zoneKey then return end
            draggedZoneKey = self.zoneKey
            draggedAltKey = self.altKey
            local ghost = EnsureDragGhost()
            local label = ZONE_BY_KEY[self.zoneKey].name .. (self.altKey and " [Alt Shard]" or "")
            ghost.Text:SetText("|cffffffff" .. label .. "|r")
            ghost:Show()
        end)

                local function SwapAltShardToActive(zKey, aKey)
            local alt = AmelieDB.warCrateAltShards and AmelieDB.warCrateAltShards[aKey]
            if not alt then return false end

            local prevActive = AmelieDB.warCrateTimers[zKey]
            AmelieDB.warCrateTimers[zKey] = {
                nextDrop      = alt.nextDrop,
                shardID       = alt.shardID,
                confirmed     = alt.confirmed,
                missedCycles  = 0,
                lastSeen      = alt.lastSeen or GetServerTime(),
                x             = alt.x,
                y             = alt.y,
                mapID         = alt.mapID,
                announcedDrop = 0,
                liveUntil     = alt.liveUntil or 0,
            }
            AmelieDB.warCrateAltShards[aKey] = nil
            if prevActive and prevActive.shardID and tostring(prevActive.shardID) ~= tostring(alt.shardID) then
                AmelieDB.warCrateAltShards[zKey .. "::" .. prevActive.shardID] = {
                    zoneKey   = zKey,
                    nextDrop  = prevActive.nextDrop,
                    shardID   = prevActive.shardID,
                    confirmed = prevActive.confirmed,
                    lastSeen  = prevActive.lastSeen,
                    x         = prevActive.x,
                    y         = prevActive.y,
                    mapID     = prevActive.mapID,
                    liveUntil = prevActive.liveUntil or 0,
                }
            end
            AmelieDB.warCrateMuted[zKey] = false
            return true
        end

row:SetScript("OnDragStop", function()
            if dragGhost then dragGhost:Hide() end
            if not draggedZoneKey then return end
            local zKey = draggedZoneKey
            local aKey = draggedAltKey
            draggedZoneKey = nil
            draggedAltKey = nil

            local _, cursorY = GetCursorPosition()
            local scale = f:GetEffectiveScale() or 1
            local scaledY = cursorY / scale
            local mutedTop = mutedBox and mutedBox:GetTop()

            if aKey then
                SwapAltShardToActive(zKey, aKey)
            else
                if mutedTop and scaledY <= mutedTop then
                    AmelieDB.warCrateMuted[zKey] = true
                else
                    AmelieDB.warCrateMuted[zKey] = false
                end
            end
            ns.RefreshWarCrateUI()
        end)

        row:SetScript("OnClick", function(self, button)
            if not self.zoneKey then return end
            if self.altKey and IsShiftKeyDown() and button == "LeftButton" then
                if SwapAltShardToActive(self.zoneKey, self.altKey) then
                    ns.RefreshWarCrateUI()
                end
                return
            end
            local z = ZONE_BY_KEY[self.zoneKey]
            if not z then return end

            local raw = self.altKey and (AmelieDB.warCrateAltShards and AmelieDB.warCrateAltShards[self.altKey]) or AmelieDB.warCrateTimers[self.zoneKey]
            local st = self.rowState
            local x, y = (raw and raw.x) or nil, (raw and raw.y) or nil
            if not x or not y then x, y = GetBestDropCoord(self.zoneKey) end
            local mapID = (raw and raw.mapID) or z.resolvedMapID or z.defaultMapID

            if button == "LeftButton" then
                local _, resolvedID = PlaceCrateMapPin(self.zoneKey, x, y, mapID)
                mapID = resolvedID or mapID
                ns.activeCratePinZone = self.zoneKey
                local coordX = math.floor((x * 10000) + 0.5)
                local coordY = math.floor((y * 10000) + 0.5)
                local pinLink = string.format("|cffffff00|Hworldmap:%d:%d:%d|h[%s (%.1f, %.1f)]|h|r", mapID, coordX, coordY, z.name, x * 100, y * 100)
                local timeStr = st and (st.isLive and "DROP NOW!" or FormatMMSS(st.remaining)) or "Soon"
                local msg = string.format("[War Crate] Next Drop in %s (%s)! %s", z.name, timeStr, pinLink)
                local channel = IsInRaid() and (IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and "INSTANCE_CHAT" or "RAID")
                    or IsInGroup() and (IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and "INSTANCE_CHAT" or "PARTY")
                if channel then
                    SendChatMessage(msg, channel)
                else
                    print("|cff20e0b0" .. msg .. "|r")
                end
            elseif button == "RightButton" then
                local timeStr = st and (st.isLive and "DROP NOW!" or FormatMMSS(st.remaining)) or "Unknown"
                local statusTag = (st and not st.confirmed) and " (Est.)" or ""
                local msg = string.format("[War Crate] %s: %s%s", z.name, timeStr, statusTag)
                local channel = IsInRaid() and (IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and "INSTANCE_CHAT" or "RAID")
                    or IsInGroup() and (IsInGroup(LE_PARTY_CATEGORY_INSTANCE) and "INSTANCE_CHAT" or "PARTY")
                if channel then
                    SendChatMessage(msg, channel)
                else
                    print("|cff20e0b0" .. msg .. "|r")
                end
            end
        end)

        row:SetScript("OnEnter", function(self)
            if not self.zoneKey then return end
            local z = ZONE_BY_KEY[self.zoneKey]
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            GameTooltip:AddLine("|cff20e0b0" .. z.name .. (self.altKey and " (Scouted Shard)" or "") .. "|r")
            GameTooltip:AddLine("|cffffffffLeft-Click:|r Announce Next Drop + Pin on Map", 0.8, 0.9, 1)
            GameTooltip:AddLine("|cffffffffRight-Click:|r Announce timer in chat", 0.8, 0.9, 1)
            if self.altKey then
                GameTooltip:AddLine("|cffffffffShift + Left-Click (or Drag):|r Swap into Active Priority List", 0.8, 0.9, 1)
            else
                GameTooltip:AddLine("|cffffffffDrag:|r Move between Active & Track Only", 0.8, 0.9, 1)
            end
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end)
        wcRows[idx] = row
        return row
    end

    for i = 1, 6 do
        EnsureRow(i)
    end
    wcFrame = f
    return f
end

ns.RefreshWarCrateUI = function()
    EnsureWarCrateDB()
    AmelieDB.warCrateAltShards = AmelieDB.warCrateAltShards or {}
    local now = GetServerTime()
    local playerZoneKey = ns.GetPlayerCrateZone()
    local states = {}
    local activeDropTimestamps = {}

    for _, z in ipairs(CRATE_ZONES) do
        local st = GetZoneCountdownState(z.key, now)
        states[z.key] = st
        if st and not AmelieDB.warCrateMuted[z.key] then
            table.insert(activeDropTimestamps, st.target)
        end
    end

    local function FitsInActiveRotation(candidateTarget)
        if #activeDropTimestamps == 0 then return true end
        for _, activeTS in ipairs(activeDropTimestamps) do
            if math.abs(candidateTarget - activeTS) < PROMOTE_BUFFER then
                return false
            end
        end
        return true
    end

    local activeList = {}
    local mutedList = {}

    for _, key in ipairs(AmelieDB.warCrateOrder) do
        local z = ZONE_BY_KEY[key]
        if z then
            local st = states[z.key]
            if st and not st.confirmed then
                st = nil
            end
            local isMuted = (AmelieDB.warCrateMuted[z.key] == true) or (not st and AmelieDB.warCrateMuted[z.key] ~= false)
            local autoPromoted = false
            local fitPromoted = false

            if isMuted and st and st.confirmed then
                if (st.isLive or (st.remaining <= 45 and st.remaining >= -15)) and FitsInActiveRotation(st.target) then
                    autoPromoted = true
                elseif st.remaining > 45 and st.remaining <= 360 and FitsInActiveRotation(st.target) then
                    fitPromoted = true
                end
            end

            local entry = {
                zone = z,
                state = st,
                autoPromoted = autoPromoted,
                fitPromoted = fitPromoted,
                isPlayerZone = (playerZoneKey == z.key),
            }
            if isMuted and not autoPromoted and not fitPromoted then
                table.insert(mutedList, entry)
            else
                table.insert(activeList, entry)
            end
        end
    end
for altKey, alt in pairs(AmelieDB.warCrateAltShards) do
    local z = ZONE_BY_KEY[alt.zoneKey]
    if not z or not alt.nextDrop or (alt.nextDrop + 60) < now or (now - (alt.lastSeen or 0)) > 1500 then
        AmelieDB.warCrateAltShards[altKey] = nil
    elseif alt.confirmed then
        local target = alt.nextDrop
        local rem = target - now
        local altState = {
            remaining = rem,
            target = target,
            confirmed = true,
            shardID = alt.shardID,
            isLive = (alt.liveUntil and now <= alt.liveUntil) or (rem <= 0 and rem >= -15),
            missedCycles = 0,
        }
        local fits = rem <= 300 and rem >= -15 and FitsInActiveRotation(target)
        local entry = {
            zone = z,
            state = altState,
            altKey = altKey,
            shardTag = string.sub(tostring(alt.shardID), -2),
            fitPromoted = fits,
            isPlayerZone = false,
        }
        if fits then
            table.insert(activeList, entry)
        else
            table.insert(mutedList, entry)
        end
    end
end
table.sort(activeList, function(a, b)
local ra = a.state and a.state.remaining or 999999
local rb = b.state and b.state.remaining or 999999
if math.abs(ra - rb) < 5 then
local ca = (a.state and a.state.confirmed) and 1 or 0
local cb = (b.state and b.state.confirmed) and 1 or 0
if ca ~= cb then return ca > cb end
end
return ra < rb
end)
if not wcFrame or not wcFrame:IsShown() then return end
    if wcFrame.TitleText then
        wcFrame.TitleText:SetText(AmelieDB.warCrateSoundEnabled ~= false and "|cff20e0b0War Crates|r" or "|cff20e0b0War Crates|r |cffff5555[MUTED]|r")
    end
    wcFrame.AnnBtn:SetBackdropColor(
AmelieDB.warCrateAutoAnnounce and 0.12 or 0.18,
AmelieDB.warCrateAutoAnnounce and 0.62 or 0.14,
AmelieDB.warCrateAutoAnnounce and 0.52 or 0.18,
0.85
)
local activeCount = #activeList
local mutedCount = #mutedList
local activeBlockH = (activeCount == 0) and 18 or (activeCount * 24)
local mutedBlockH = (mutedCount == 0) and 22 or (22 + mutedCount * 24)
wcFrame:SetHeight(50 + activeBlockH + mutedBlockH)
wcFrame.MutedBox:SetHeight(mutedBlockH)
wcFrame.MutedHeader:SetText(mutedCount == 0 and "|cff556c7aTRACK ONLY (All zones active)|r" or "|cff708a99TRACK ONLY (AUTO-PROMOTES)|r")
for _, r in ipairs(wcRows) do r:Hide() end
local rowIdx = 0
local function RenderRow(entry, parentAnchor, yOffset, isMutedBin)
rowIdx = rowIdx + 1
local row = EnsureRow(rowIdx)
local z = entry.zone
local st = entry.state
row.zoneKey = z.key
row.altKey = entry.altKey
row.rowState = st
row:ClearAllPoints()
row:SetPoint("TOPLEFT", parentAnchor, "TOPLEFT", isMutedBin and 4 or 10, yOffset)
row:SetWidth(isMutedBin and 224 or 228)
row:SetAlpha(isMutedBin and 0.68 or 1.0)
row:SetBackdropColor(0.06, 0.12, 0.19, isMutedBin and 0.42 or 0.48)
local pinPrefix = entry.isPlayerZone and "|cff20e0b0>|r " or ""
local shardSuffix = entry.shardTag and (" |cff88ccee[S" .. entry.shardTag .. "]|r") or ""
local autoTag = entry.fitPromoted and " |cff00ff88[FIT]|r" or (entry.autoPromoted and " |cff00ff88[AUTO]|r" or "")
row.LeftText:SetText(pinPrefix .. "|cffffffff" .. z.short .. "|r" .. shardSuffix .. autoTag)
if not st then
row.Fill:SetWidth(row:GetWidth() - 2)
row.Fill:SetColorTexture(1, 1, 1, 1)
row.Fill:SetGradient("HORIZONTAL", CreateColor(0.22, 0.78, 0.92, 0.16), CreateColor(0.10, 0.35, 0.48, 0.02))
row.LeftEdge:SetColorTexture(0.28, 0.88, 0.94, 0.55)
row.RightText:SetText("|cff7d98a8Unidentified|r")
else
local pct = math.max(0.02, math.min(1, 1 - (st.remaining / ns.CRATE_INTERVAL)))
row.Fill:SetWidth(math.max(1, (row:GetWidth() - 2) * pct))
row.Fill:SetColorTexture(1, 1, 1, 1)
if st.isLive or st.remaining <= 120 then
row.Fill:SetGradient("HORIZONTAL", CreateColor(0.14, 0.86, 0.64, 0.38), CreateColor(0.14, 0.86, 0.64, 0.06))
row.LeftEdge:SetColorTexture(0.20, 0.95, 0.72, 1.0)
elseif st.confirmed then
row.Fill:SetGradient("HORIZONTAL", CreateColor(0.20, 0.75, 0.92, 0.30), CreateColor(0.20, 0.75, 0.92, 0.05))
row.LeftEdge:SetColorTexture(0.28, 0.88, 0.94, 0.85)
else
row.Fill:SetGradient("HORIZONTAL", CreateColor(0.95, 0.68, 0.20, 0.26), CreateColor(0.95, 0.68, 0.20, 0.04))
row.LeftEdge:SetColorTexture(0.95, 0.68, 0.20, 0.85)
end
local isMissed = (st.outcome == "MISSED") or (st.missedCycles and st.missedCycles > 0)
local isCaptured = (st.outcome == "CAPTURED")
local estTilde = (not st.confirmed) and "~" or ""
local timeColor = (st.isLive or st.remaining <= 120 or isCaptured) and "|cff00ff88"
    or (isMissed and "|cff4da6ff" or (st.confirmed and "|cffb8ecff" or "|cffffcc55"))
local outcomeTag = isCaptured and "CAPTURED " or (isMissed and "MISSED " or "")
row.RightText:SetText(timeColor .. outcomeTag .. estTilde .. FormatMMSS(st.remaining) .. "|r")
end
row:Show()
end
for i, entry in ipairs(activeList) do
RenderRow(entry, wcFrame, -42 - ((i - 1) * 25), false)
end
for i, entry in ipairs(mutedList) do
RenderRow(entry, wcFrame.MutedBox, -20 - ((i - 1) * 24), true)
end
end
local tickerFrame = CreateFrame("Frame")
    local tickElapsed = 0
    tickerFrame:SetScript("OnUpdate", function(_, elapsed)
        if not AmelieDB or not AmelieDB.warCrateEnabled then return end
        tickElapsed = tickElapsed + elapsed
        if tickElapsed < 1.0 then return end
        tickElapsed = 0
        ns.RefreshWarCrateUI()
    end)

    Amelie_SetWarCrateEnabled = function(enabled)
        EnsureWarCrateDB()
        AmelieDB.warCrateEnabled = enabled and true or false
        local f = CreateWarCrateWindow()
        if AmelieDB.warCrateEnabled then
            f:Show()
            ResolveMidnightMapIDs()
            ScanMinimapVignettes()
            ns.RefreshWarCrateUI()
        else
            f:Hide()
        end
        if Amelie_RefreshWarCrateOptionCheckbox then
            Amelie_RefreshWarCrateOptionCheckbox()
        end
    end

    Amelie_ToggleWarCrateTracker = function()
        EnsureWarCrateDB()
        Amelie_SetWarCrateEnabled(not AmelieDB.warCrateEnabled)
    end

    -- Restore enabled/disabled state on login / reload
    local initFrame = CreateFrame("Frame")
    initFrame:RegisterEvent("PLAYER_LOGIN")
    initFrame:SetScript("OnEvent", function(self)
        self:UnregisterEvent("PLAYER_LOGIN")
        EnsureWarCrateDB()
        if AmelieDB.warCrateEnabled then
            Amelie_SetWarCrateEnabled(true)
        end
    end)

    SLASH_AmelieWARCRATE1 = "/wc"
    SLASH_AmelieWARCRATE2 = "/warcrate"
    SlashCmdList["AmelieWARCRATE"] = function(msg)
        msg = strtrim(msg or ""):lower()
        if msg == "clear" or msg == "reset" then
            EnsureWarCrateDB()
            wipe(AmelieDB.warCrateTimers)
            wipe(AmelieDB.warCrateAltShards)
            ns.RefreshWarCrateUI()
            print("|cff20e0b0[War Crates]|r Cleared all saved timers and alt shards.")
        else
            Amelie_ToggleWarCrateTracker()
        end
    end
-- (end of former IIFE wrapper)
