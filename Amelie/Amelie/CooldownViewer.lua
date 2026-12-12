-- CooldownViewer.lua: Cooldown viewer scale/padding/rows, end-caps, buff test preview and viewer movers
local addonName, ns = ...

local BASE_ICON_SIZE = ns.BASE_ICON_SIZE
local Amelie = ns.Amelie
local ApplySavedHolderPosition = ns.ApplySavedHolderPosition
local AttachDragOverlay = ns.AttachDragOverlay

local DEFAULT_CD_SCALE = 91
ns.DEFAULT_CD_SCALE = DEFAULT_CD_SCALE
local DEFAULT_CD_PADDING = -3.5
ns.DEFAULT_CD_PADDING = DEFAULT_CD_PADDING
local DEFAULT_CD_ROWS = 1
ns.DEFAULT_CD_ROWS = DEFAULT_CD_ROWS

local function GetCDViewerScalePercent(tabID)
    local targetID = tabID or "essential"
    if AmelieDB then
        if targetID == "utility" and AmelieDB.utilViewerScale ~= nil then
            return AmelieDB.utilViewerScale
        elseif targetID == "buffs" and AmelieDB.buffViewerScale ~= nil then
            return AmelieDB.buffViewerScale
        elseif targetID == "essential" and AmelieDB.essViewerScale ~= nil then
            return AmelieDB.essViewerScale
        elseif AmelieDB.cdViewerScale ~= nil then
            return AmelieDB.cdViewerScale
        end
    end
    return DEFAULT_CD_SCALE
end
ns.GetCDViewerScalePercent = GetCDViewerScalePercent

local function GetCDViewerPadding()
    return (AmelieDB and AmelieDB.cdViewerPadding ~= nil) and AmelieDB.cdViewerPadding or DEFAULT_CD_PADDING
end
ns.GetCDViewerPadding = GetCDViewerPadding

local function GetCDViewerRows()
    return (AmelieDB and AmelieDB.cdViewerRows ~= nil) and AmelieDB.cdViewerRows or DEFAULT_CD_ROWS
end
ns.GetCDViewerRows = GetCDViewerRows

local AMELIE_FOLDER = "Amelie"
local CUSTOM_ENDCAP_PATH = "Interface\\AddOns\\" .. AMELIE_FOLDER .. "\\Media\\EndCap.tga"
local CUSTOM_GRYPHON_PATH = "Interface\\AddOns\\" .. AMELIE_FOLDER .. "\\Media\\EndCapGryphon.tga"

local CAP_STYLES = {
    { id = "CUSTOM", label = "Style: Golden Eagle" },
    { id = "CUSTOM_GRYPHON", label = "Style: Stone Gryphon" },
    { id = "AUTO", label = "Style: Blizzard HUD" },
}
ns.CAP_STYLES = CAP_STYLES

local function GetCDCapStyleIndex()
    local cur = (AmelieDB and AmelieDB.cdViewerCapStyle) or "CUSTOM"
    for i, entry in ipairs(CAP_STYLES) do
        if entry.id == cur then return i end
    end
    return 1
end
ns.GetCDCapStyleIndex = GetCDCapStyleIndex

local function UpdateCooldownViewerEndCaps(holder, showCaps)
    if not holder then return end
    local style = (AmelieDB and AmelieDB.cdViewerCapStyle) or "CUSTOM"

    if not showCaps then
        if holder._AmelieCapFrame and holder._AmelieCapFrame:IsShown() then
            holder._AmelieCapFrame:Hide()
        end
        return
    end

    if not holder._AmelieCapFrame then
        local capFrame = CreateFrame("Frame", nil, holder)
        capFrame:SetAllPoints(holder)
        capFrame:SetFrameLevel(math.max(1, holder:GetFrameLevel() - 1))
        holder._AmelieCapFrame = capFrame

        holder._AmelieLeftCap = capFrame:CreateTexture(nil, "BORDER")
        holder._AmelieRightCap = capFrame:CreateTexture(nil, "BORDER")
    end

    local capFrame = holder._AmelieCapFrame
    if holder._lastCapStyle ~= style then
        holder._lastCapStyle = style
        local leftCap, rightCap = holder._AmelieLeftCap, holder._AmelieRightCap

        capFrame:SetScale(1)
        leftCap:ClearAllPoints()
        rightCap:ClearAllPoints()
        leftCap:SetVertexColor(1, 1, 1, 1)
        rightCap:SetVertexColor(1, 1, 1, 1)

        if style == "CUSTOM_GRYPHON" then
            leftCap:SetSize(91, 91)
            leftCap:SetPoint("BOTTOMRIGHT", holder, "BOTTOMLEFT", 33, -22)
            leftCap:SetTexture(CUSTOM_GRYPHON_PATH)
            leftCap:SetTexCoord(1, 0, 0, 1)

            rightCap:SetSize(91, 91)
            rightCap:SetPoint("BOTTOMLEFT", holder, "BOTTOMRIGHT", -33, -22)
            rightCap:SetTexture(CUSTOM_GRYPHON_PATH)
            rightCap:SetTexCoord(0, 1, 0, 1)
        elseif style == "AUTO" then
            local useWyvern = (UnitFactionGroup("player") == "Horde")
            local leftAtlas = useWyvern and "UI-HUD-ActionBar-Wyvern-Left" or "UI-HUD-ActionBar-Gryphon-Left"
            local rightAtlas = useWyvern and "UI-HUD-ActionBar-Wyvern-Right" or "UI-HUD-ActionBar-Gryphon-Right"

            leftCap:SetSize(64, 64)
            leftCap:SetPoint("BOTTOMRIGHT", holder, "BOTTOMLEFT", 14, -6)
            leftCap:SetTexCoord(0, 1, 0, 1)

            rightCap:SetSize(64, 64)
            rightCap:SetPoint("BOTTOMLEFT", holder, "BOTTOMRIGHT", -14, -6)
            rightCap:SetTexCoord(0, 1, 0, 1)

            if leftCap.SetAtlas then
                leftCap:SetAtlas(leftAtlas, false)
                rightCap:SetAtlas(rightAtlas, false)
            end
        else
            leftCap:SetSize(91, 91)
            leftCap:SetPoint("BOTTOMRIGHT", holder, "BOTTOMLEFT", 30, -22)
            leftCap:SetTexture(CUSTOM_ENDCAP_PATH)
            leftCap:SetTexCoord(1, 0, 0, 1)

            rightCap:SetSize(91, 91)
            rightCap:SetPoint("BOTTOMLEFT", holder, "BOTTOMRIGHT", -30, -22)
            rightCap:SetTexture(CUSTOM_ENDCAP_PATH)
            rightCap:SetTexCoord(0, 1, 0, 1)
        end

        leftCap:Show()
        rightCap:Show()
    end

    if not capFrame:IsShown() then
        capFrame:Show()
    end
end

ns.buffTestCount = 0
local buffTestFrames = {}
local TEST_BUFF_ICONS = {
    135932,  -- Arcane Intellect
    136085,  -- Mark of the Wild
    135987,  -- Power Word: Fortitude
    132333,  -- Battle Shout
    4622448, -- Blessing of the Bronze
}

local function UpdateBuffTestPreview()
    local holder = Amelie["buffs"]
    if not holder then return end

    if ns.buffTestCount <= 0 or not ns.uiUnlocked then
        for _, f in ipairs(buffTestFrames) do
            f:Hide()
        end
        return
    end

    local scale = GetCDViewerScalePercent("buffs") / 100
    local cdPadding = GetCDViewerPadding()
    local rows = math.max(1, math.min(4, GetCDViewerRows()))
    local itemSize = BASE_ICON_SIZE

    local actualRows = math.min(rows, ns.buffTestCount)
    local cols = math.ceil(ns.buffTestCount / actualRows)
    local totalHeight = (actualRows * itemSize) + ((actualRows - 1) * cdPadding)
    local fixedBuffW = (12 * itemSize) + (11 * cdPadding)

    if not InCombatLockdown() then
        holder:SetScale(scale)
        holder:SetSize(fixedBuffW, totalHeight)
        if holder.config then
            ApplySavedHolderPosition(holder, holder.config)
        end
    end

    local centerBuffs = (AmelieDB == nil or AmelieDB.centerBuffGrowth ~= false)
    local invertBuffs = (AmelieDB and AmelieDB.invertBuffGrowth)
    local anchorPoint = invertBuffs and "BOTTOMLEFT" or "TOPLEFT"
    local yDir = invertBuffs and 1 or -1
    local holderW = holder:GetWidth() or fixedBuffW

    for idx = 1, math.max(ns.buffTestCount, #buffTestFrames) do
        local f = buffTestFrames[idx]
        if idx <= ns.buffTestCount then
            if not f then
                f = CreateFrame("Frame", nil, holder)
                f:SetSize(itemSize, itemSize)
                f:SetFrameStrata("HIGH")
                f:SetFrameLevel(60)

                local tex = f:CreateTexture(nil, "ARTWORK")
                tex:SetAllPoints(f)
                tex:SetTexCoord(0.06, 0.94, 0.06, 0.94)
                f.Icon = tex

                local dur = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
                dur:SetPoint("BOTTOM", f, "BOTTOM", 0, 2)
                dur:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
                f.Duration = dur

                buffTestFrames[idx] = f
            end

            local zeroIdx = idx - 1
            local row = math.floor(zeroIdx / cols)
            local col = zeroIdx % cols

            local xOffset = col * (itemSize + cdPadding)
            if centerBuffs then
                local itemsInThisRow = (row == actualRows - 1) and (ns.buffTestCount - (row * cols)) or cols
                local rowWidth = (itemsInThisRow * itemSize) + ((itemsInThisRow - 1) * cdPadding)
                xOffset = ((holderW - rowWidth) / 2) + xOffset
            end

            f.Icon:SetTexture(TEST_BUFF_ICONS[idx])
            f.Duration:SetText("|cff00ff00" .. (10 + idx * 5) .. "s|r")
            f:SetScale(1)
            f:SetSize(itemSize, itemSize)
            f:ClearAllPoints()
            f:SetPoint(anchorPoint, holder, anchorPoint, xOffset, yDir * row * (itemSize + cdPadding))
            f:Show()
        elseif f then
            f:Hide()
        end
    end
end
ns.UpdateBuffTestPreview = UpdateBuffTestPreview

-- Reusable scratch table to eliminate per-event garbage collection
local activeItemsScratch = {}

local function RunCooldownViewerSync(viewer, holder)
    local tabID = (holder.config and holder.config.id) or "essential"
    local inCombat = InCombatLockdown()
    if tabID ~= "buffs" and inCombat then return end

    if not inCombat then
        if SetCVar and GetCVar("cooldownViewerEnabled") ~= "1" then
            SetCVar("cooldownViewerEnabled", "1")
        end
        if not viewer:IsShown() then
            viewer:Show()
        end
    end

    if tabID == "buffs" then
        if AmelieDB and AmelieDB.buffDefaultPos then
            if viewer.Layout then
                viewer:Layout()
            end
            return
        end
        if not inCombat then
            viewer:ClearAllPoints()
            viewer:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)
        end
    end

    local scale = GetCDViewerScalePercent(tabID) / 100
    local cdPadding = GetCDViewerPadding()
    local rows = math.max(1, math.min(4, GetCDViewerRows()))
    local itemSize = BASE_ICON_SIZE

    if not inCombat and math.abs((viewer:GetScale() or 1) - 1) > 0.001 then
        viewer:SetScale(1)
    end

    local items = (viewer.GetItemFrames and viewer:GetItemFrames()) or viewer.itemFrames
    if not items then return end

    wipe(activeItemsScratch)
    local count = 0
    local totalItems = #items
        for i = 1, totalItems do
        local item = items[i]
        if item and item:IsShown() and (item:GetAlpha() or 1) > 0.05 then
            count = count + 1
            activeItemsScratch[count] = item
        end
    end


    if count == 0 then
        if IsFlying() or IsMounted() then
            return
        end
        UpdateCooldownViewerEndCaps(holder, false)
        if not inCombat then
            local fallbackW = (12 * itemSize) + (11 * cdPadding)
            holder._lastScale = scale
            holder._lastW = fallbackW
            holder._lastH = itemSize
            holder:SetScale(scale)
            holder:SetSize(fallbackW, itemSize)
            if holder.config then
                ApplySavedHolderPosition(holder, holder.config)
            end
        end
        return
    end

    local actualRows = math.min(rows, count)
    local cols = math.ceil(count / actualRows)
    local totalWidth = (cols * itemSize) + ((cols - 1) * cdPadding)
    local totalHeight = (actualRows * itemSize) + ((actualRows - 1) * cdPadding)

    if not inCombat then
        local targetW = (tabID == "buffs") and ((12 * itemSize) + (11 * cdPadding)) or totalWidth
        if holder._lastScale ~= scale or holder._lastW ~= targetW or holder._lastH ~= totalHeight then
            holder._lastScale = scale
            holder._lastW = targetW
            holder._lastH = totalHeight
            holder:SetScale(scale)
            holder:SetSize(targetW, totalHeight)
            if holder.config then
                ApplySavedHolderPosition(holder, holder.config)
            end
        end
    end

    local centerBuffs = (tabID == "buffs") and (AmelieDB == nil or AmelieDB.centerBuffGrowth ~= false)
    local invertBuffs = (tabID == "buffs") and (AmelieDB and AmelieDB.invertBuffGrowth)
    local anchorPoint = invertBuffs and "BOTTOMLEFT" or "TOPLEFT"
    local yDir = invertBuffs and 1 or -1
    local holderW = holder:GetWidth() or totalWidth
    local targetItemScale = (tabID == "buffs") and 1 or scale

    for idx = 1, count do
        local item = activeItemsScratch[idx]
        local zeroIdx = idx - 1
        local row = math.floor(zeroIdx / cols)
        local col = zeroIdx % cols

        local xOffset = col * (itemSize + cdPadding)
        if centerBuffs then
            local itemsInThisRow = (row == actualRows - 1) and (count - (row * cols)) or cols
            local rowWidth = (itemsInThisRow * itemSize) + ((itemsInThisRow - 1) * cdPadding)
            xOffset = ((holderW - rowWidth) / 2) + xOffset
        end
        local yOffset = yDir * row * (itemSize + cdPadding)

        if math.abs((item:GetScale() or 1) - targetItemScale) > 0.001 then
            item:SetScale(targetItemScale)
            item:SetSize(itemSize, itemSize)
        end

        local curPt, curRel, curRelPt, curX, curY = item:GetPoint(1)
        if curPt ~= anchorPoint or curRel ~= holder or curRelPt ~= anchorPoint
            or math.abs((curX or 0) - xOffset) > 0.5 or math.abs((curY or 0) - yOffset) > 0.5 then
            item:ClearAllPoints()
            item:SetPoint(anchorPoint, holder, anchorPoint, xOffset, yOffset)
        end
    end

    local capsEnabled = (AmelieDB == nil or AmelieDB.cdViewerEndCaps ~= false)
    local showCaps = capsEnabled and (actualRows == 1) and (viewer:GetName() == "EssentialCooldownViewer")
    UpdateCooldownViewerEndCaps(holder, showCaps)
end


local function SyncCooldownViewerToActionBars(viewer, holder)
if not viewer or not holder or viewer._AmelieSyncing then return end
if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
local tabID = (holder.config and holder.config.id) or "essential"
if tabID == "buffs" and ns.buffTestCount > 0 and ns.uiUnlocked then
UpdateBuffTestPreview()
return
end
viewer._AmelieSyncing = true
local ok, err = pcall(RunCooldownViewerSync, viewer, holder)
viewer._AmelieSyncing = false
if not ok and err then
geterrorhandler()(err)
end
end
local function SetupCooldownViewerMovers()
local cdConfigs = {
{
id = "essential",
viewerName = "EssentialCooldownViewer",
shortLabel = "Ess CD",
label = "Essential Cooldowns",
defaultPoint = { "CENTER", "UIParent", "CENTER", -33, -517 },
isBlizzMover = true,
},
{
id = "utility",
viewerName = "UtilityCooldownViewer",
shortLabel = "Util CD",
label = "Utility Cooldowns",
defaultPoint = { "CENTER", "UIParent", "CENTER", -45, -422 },
isBlizzMover = true,
},
{
id = "buffs",
viewerName = "BuffIconCooldownViewer",
shortLabel = "Buff CD",
label = "Tracked Buffs",
defaultPoint = { "CENTER", "UIParent", "CENTER", -45, -378 },
isBlizzMover = true,
},
}
local queueFuncs = {}
for _, cfg in ipairs(cdConfigs) do
if not Amelie[cfg.id] then
local scale = GetCDViewerScalePercent(cfg.id) / 100
local padding = GetCDViewerPadding()
local defaultW = (12 * BASE_ICON_SIZE) + (11 * padding)
local holder = CreateFrame("Frame", "Amelie_" .. cfg.viewerName .. "_Holder", UIParent)
holder.config = cfg
holder:SetScale(scale)
holder:SetSize(defaultW, BASE_ICON_SIZE)
holder:SetFrameStrata("LOW")
holder:SetFrameLevel(10)
holder:SetClampedToScreen(false)
holder:SetMovable(true)
holder:SetUserPlaced(true)
holder:SetDontSavePosition(true)
holder:EnableMouse(false)
ApplySavedHolderPosition(holder, cfg)
AttachDragOverlay(holder, cfg)
Amelie[cfg.id] = holder
end
local holder = Amelie[cfg.id]
local viewer = _G[cfg.viewerName]
if holder and viewer and not holder._viewerHooked then
holder._viewerHooked = true
local timerPending = false
local delay = (cfg.id == "buffs") and 0.01 or 0.12
local function RunQueued()
timerPending = false
SyncCooldownViewerToActionBars(viewer, holder)
end
local function QueueViewerSync()
if timerPending then return end
timerPending = true
C_Timer.After(delay, RunQueued)
end
queueFuncs[cfg.id] = QueueViewerSync
QueueViewerSync()
if viewer.Layout then
hooksecurefunc(viewer, "Layout", QueueViewerSync)
end
if viewer.RefreshLayout then
hooksecurefunc(viewer, "RefreshLayout", QueueViewerSync)
end
viewer:HookScript("OnShow", QueueViewerSync)
end
end
if next(queueFuncs) and not ns._cdSharedEventFrame then
        local cdEventSync = CreateFrame("Frame")
        cdEventSync:RegisterEvent("PLAYER_ENTERING_WORLD")
        cdEventSync:RegisterEvent("SPELLS_CHANGED")
        cdEventSync:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
        cdEventSync:RegisterEvent("TRAIT_CONFIG_UPDATED")
        cdEventSync:RegisterUnitEvent("UNIT_AURA", "player")
        cdEventSync:SetScript("OnEvent", function(_, event)
            if event == "UNIT_AURA" then
                if queueFuncs.buffs then queueFuncs.buffs() end
            else
                for _, fn in pairs(queueFuncs) do
                    fn()
                end
                C_Timer.After(0.25, function()
                    if Amelie_SyncAllCooldownViewers then
                        Amelie_SyncAllCooldownViewers()
                    end
                end)
            end
        end)
        ns._cdSharedEventFrame = cdEventSync
    end
if EventRegistry and not Amelie_EditModeExitRegistered then
Amelie_EditModeExitRegistered = true
EventRegistry:RegisterCallback("EditMode.Exit", function()
if DamageMeter and DamageMeter:IsShown() then
DamageMeter:Hide()
C_Timer.After(0.15, function()
if DamageMeter and not InCombatLockdown() then
DamageMeter:Show()
end
end)
end
end, "Amelie_DamageMeterExit")
end
end
ns.SetupCooldownViewerMovers = SetupCooldownViewerMovers
Amelie_SyncAllCooldownViewers = function()
    if not InCombatLockdown() and SetCVar then
        SetCVar("cooldownViewerEnabled", "1")
    end
    for _, id in ipairs({ "essential", "utility", "buffs" }) do
        local holder = Amelie[id]
        if holder and holder.config then
            local viewer = _G[holder.config.viewerName]
            if viewer then
                if not InCombatLockdown() and not viewer:IsShown() then
                    viewer:Show()
                end
                holder._lastScale = nil
holder._viewerAnchored = nil
local items = (viewer.GetItemFrames and viewer:GetItemFrames()) or viewer.itemFrames
if items then
for i = 1, #items do
items[i]._amelieScale = nil
items[i]._amelieAnchor = nil
end
end
SyncCooldownViewerToActionBars(viewer, holder)
end
end
end
UpdateBuffTestPreview()
end