-- CooldownViewer.lua: Cooldown viewer scale/padding/rows, end-caps, buff test preview and viewer movers
local addonName, ns = ...

local BASE_ICON_SIZE = ns.BASE_ICON_SIZE
local Amelie = ns.Amelie
local ApplySavedHolderPosition = ns.ApplySavedHolderPosition
local AttachDragOverlay = ns.AttachDragOverlay

local DEFAULT_CD_SCALE = 95
ns.DEFAULT_CD_SCALE = DEFAULT_CD_SCALE
local DEFAULT_BUFF_SCALE = 93
ns.DEFAULT_BUFF_SCALE = DEFAULT_BUFF_SCALE
local DEFAULT_CD_PADDING = -2
ns.DEFAULT_CD_PADDING = DEFAULT_CD_PADDING
local DEFAULT_BUFF_PADDING = -4.5
ns.DEFAULT_BUFF_PADDING = DEFAULT_BUFF_PADDING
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
    if targetID == "buffs" then
        return DEFAULT_BUFF_SCALE
    end
    return DEFAULT_CD_SCALE
end
ns.GetCDViewerScalePercent = GetCDViewerScalePercent

local function GetCDViewerPadding(tabID)
    if tabID == "buffs" then
        return (AmelieDB and AmelieDB.buffViewerPadding ~= nil) and AmelieDB.buffViewerPadding or DEFAULT_BUFF_PADDING
    end
    return (AmelieDB and AmelieDB.cdViewerPadding ~= nil) and AmelieDB.cdViewerPadding or DEFAULT_CD_PADDING
end
ns.GetCDViewerPadding = GetCDViewerPadding

local function GetCDViewerIconZoomPercent(tabID)
    if AmelieDB then
        if tabID == "buffs" and AmelieDB.buffViewerIconZoom ~= nil then
            return AmelieDB.buffViewerIconZoom
        elseif tabID == "utility" and AmelieDB.utilViewerIconZoom ~= nil then
            return AmelieDB.utilViewerIconZoom
        elseif AmelieDB.essViewerIconZoom ~= nil then
            return AmelieDB.essViewerIconZoom
        end
    end
    return 100
end
ns.GetCDViewerIconZoomPercent = GetCDViewerIconZoomPercent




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
            leftCap:SetPoint("BOTTOMRIGHT", holder, "BOTTOMLEFT", 6, -6)
            leftCap:SetTexCoord(0, 1, 0, 1)

            rightCap:SetSize(64, 64)
            rightCap:SetPoint("BOTTOMLEFT", holder, "BOTTOMRIGHT", -6, -6)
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

-- Reusable scratch table to eliminate per-event garbage collection
local activeItemsScratch = {}

local function RunCooldownViewerSync(viewer, holder)
    if ns.uiUnlocked and IsMouseButtonDown and IsMouseButtonDown("LeftButton") then return end
    local tabID = (holder.config and holder.config.id) or "essential"
    local inCombat = InCombatLockdown()
    if tabID ~= "buffs" and inCombat then return end


    if SetCVar and GetCVar("cooldownViewerEnabled") ~= "1" then
        SetCVar("cooldownViewerEnabled", "1")
    end

    if tabID == "buffs" and AmelieDB and AmelieDB.buffDefaultPos then
        return
    end

        local scale = GetCDViewerScalePercent(tabID) / 100
    local iconZoom = GetCDViewerIconZoomPercent(tabID) / 100
    local cdPadding = GetCDViewerPadding(tabID)
    local rows = math.max(1, math.min(4, GetCDViewerRows()))
    local itemSize = BASE_ICON_SIZE
    local centerBuffs = (tabID == "buffs") and (AmelieDB and AmelieDB.centerBuffGrowth == true)

        holder:SetScale(scale)
    viewer:SetScale(scale)
        if tabID == "buffs" then
        if centerBuffs then
            local fixedBuffW = (12 * itemSize) + (11 * cdPadding)
            holder:SetSize(fixedBuffW, itemSize)
        else
            holder:SetSize(itemSize, itemSize)
        end
        if holder.dragOverlay then
            holder.dragOverlay:SetFrameStrata(ns.uiUnlocked and "DIALOG" or "LOW")
        end
        if holder.config and not holder._AmelieInitialPlaced then
            ApplySavedHolderPosition(holder, holder.config)
        end
        viewer:ClearAllPoints()
        viewer:SetPoint("CENTER", holder, "CENTER", 0, 0)

        viewer:ClearAllPoints()
        viewer:SetPoint("CENTER", holder, "CENTER", 0, 0)
        local bItems = (viewer.GetItemFrames and viewer:GetItemFrames()) or viewer.itemFrames
        if bItems then
            local visibleBuffs = {}
            for i = 1, #bItems do
                local bItem = bItems[i]
                if bItem then
                    if ns.buffPreviewMode then
                        bItem:Show()
                        bItem:SetAlpha(1)
                    end
                    if math.abs((bItem:GetScale() or 1) - iconZoom) > 0.001 then
                        bItem:SetScale(iconZoom)
                    end
                    local hasIcon = not bItem.Icon or (bItem.Icon:IsShown() and bItem.Icon:GetTexture() ~= nil)
                    if (ns.buffPreviewMode or (bItem:IsShown() and (bItem:GetAlpha() or 1) > 0.05)) and hasIcon then
                        table.insert(visibleBuffs, bItem)
                    end
                end
            end

            if #visibleBuffs > 0 then
                local step = (itemSize * iconZoom) + cdPadding
                if centerBuffs then
                    local totalW = (#visibleBuffs * (itemSize * iconZoom)) + ((#visibleBuffs - 1) * cdPadding)
                    local startX = -(totalW / 2) + ((itemSize * iconZoom) / 2)
                    for idx, bItem in ipairs(visibleBuffs) do
                        local xPos = startX + ((idx - 1) * step)
                        bItem:ClearAllPoints()
                        bItem:SetPoint("CENTER", holder, "CENTER", xPos, 0)
                    end
                else
                    for idx, bItem in ipairs(visibleBuffs) do
                        local xPos = (idx - 1) * step
                        bItem:ClearAllPoints()
                        bItem:SetPoint("CENTER", holder, "CENTER", xPos, 0)
                    end
                end
            end
        end
        return
    end


    viewer:ClearAllPoints()
    viewer:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, 0)


    local items = (viewer.GetItemFrames and viewer:GetItemFrames()) or viewer.itemFrames
    if not items then return end

    wipe(activeItemsScratch)
    local count = 0
    for i = 1, #items do
        local item = items[i]
        if item and item:IsShown() and (item:GetAlpha() or 1) > 0.05 then
            count = count + 1
            activeItemsScratch[count] = item
        end
    end

    if count == 0 then
        if IsFlying() or IsMounted() then return end
        local fallbackW = (12 * itemSize) + (11 * cdPadding)
        holder:SetSize(fallbackW, itemSize)
        if holder.config and not holder._AmelieInitialPlaced then
            ApplySavedHolderPosition(holder, holder.config)
        end
        if not ns.uiUnlocked and not (EditModeManagerFrame and EditModeManagerFrame:IsShown()) then
            viewer:SetAlpha(0)
            viewer:Hide()
            holder:Hide()
        end
        return
    end

    viewer:SetAlpha(1)
    if not viewer:IsShown() then
        viewer:Show()
    end
    if not holder:IsShown() then
        holder:Show()
    end

    local actualRows = math.min(rows, count)
    local cols = math.ceil(count / actualRows)
    local fixedWidth = (12 * itemSize) + (11 * cdPadding)
    local totalWidth = (cols * itemSize) + ((cols - 1) * cdPadding)
    local totalHeight = (actualRows * itemSize) + ((actualRows - 1) * cdPadding)

    holder:SetSize(fixedWidth, totalHeight)
    if holder.config and not holder._AmelieInitialPlaced then
        ApplySavedHolderPosition(holder, holder.config)
    end

    local startX = (fixedWidth - totalWidth) / 2

    for idx = 1, count do
        local item = activeItemsScratch[idx]
        local zeroIdx = idx - 1
        local row = math.floor(zeroIdx / cols)
        local col = zeroIdx % cols
        local xOffset = startX + (col * (itemSize + cdPadding))
        local yOffset = -row * (itemSize + cdPadding)

                        local finalItemScale = iconZoom
        if math.abs((item:GetScale() or 1) - finalItemScale) > 0.001 then
            item:SetScale(finalItemScale)
        end

        if math.abs((item:GetWidth() or 0) - itemSize) > 0.5 or math.abs((item:GetHeight() or 0) - itemSize) > 0.5 then
            item:SetSize(itemSize, itemSize)
        end
        local cd = item.Cooldown or item.cooldown
        if cd and cd.SetDrawSwipe then
            cd:SetDrawSwipe(true)
        end
        item:ClearAllPoints()
        item:SetPoint("TOPLEFT", holder, "TOPLEFT", xOffset, yOffset)

    end
end

local function SyncCooldownViewerToActionBars(viewer, holder)
    if not viewer or not holder or holder._AmelieSyncing then return end
    if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
    holder._AmelieSyncing = true
    local ok, err = pcall(RunCooldownViewerSync, viewer, holder)
    holder._AmelieSyncing = false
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
            defaultPoint = { "CENTER", "UIParent", "CENTER", 0, 0 },
            isBlizzMover = true,
        },
        {
            id = "utility",
            viewerName = "UtilityCooldownViewer",
            shortLabel = "Util CD",
            label = "Utility Cooldowns",
            defaultPoint = { "CENTER", "UIParent", "CENTER", 0, 0 },
            isBlizzMover = true,
        },
        {
            id = "buffs",
            viewerName = "BuffIconCooldownViewer",
            shortLabel = "Buff CD",
            label = "Tracked Buffs",
            defaultPoint = { "CENTER", "UIParent", "CENTER", 0, 0 },
            isBlizzMover = true,
        },
    }
    local queueFuncs = {}
    for _, cfg in ipairs(cdConfigs) do
        if not Amelie[cfg.id] then
            local scale = GetCDViewerScalePercent(cfg.id) / 100
            local padding = GetCDViewerPadding(cfg.id)
            local defaultW = (12 * BASE_ICON_SIZE) + (11 * padding)

            local holder = CreateFrame("Frame", "Amelie_" .. cfg.viewerName .. "_Holder", UIParent)
            holder.config = cfg
            holder:SetScale(scale)
            holder:SetSize(defaultW, BASE_ICON_SIZE)
            holder:SetFrameStrata("LOW")
            holder:SetFrameLevel(10)
            holder:SetClampedToScreen(false)
            holder:SetMovable(true)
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
            local delay = (cfg.id == "buffs") and 0.01 or 0.05
            local function RunQueued()
                timerPending = false
                SyncCooldownViewerToActionBars(viewer, holder)
            end
            local function QueueViewerSync()
                SyncCooldownViewerToActionBars(viewer, holder)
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
        cdEventSync:RegisterEvent("PLAYER_REGEN_DISABLED")
        cdEventSync:RegisterEvent("PLAYER_REGEN_ENABLED")
        cdEventSync:RegisterUnitEvent("UNIT_AURA", "player")
        cdEventSync:SetScript("OnEvent", function(_, event)
            if event == "UNIT_AURA" then
                if queueFuncs.buffs then queueFuncs.buffs() end
            elseif event == "PLAYER_REGEN_DISABLED" then
                if ns.uiUnlocked and ns.SetUIUnlocked then
                    ns.SetUIUnlocked(false)
                end
            elseif event == "PLAYER_REGEN_ENABLED" then
                if Amelie_SyncAllCooldownViewers then
                    C_Timer.After(0.15, function()
                        if not InCombatLockdown() then
                            Amelie_SyncAllCooldownViewers()
                        end
                    end)
                end
            else
                if cdEventSync._syncPending then return end
                cdEventSync._syncPending = true
                C_Timer.After(0.65, function()
                    cdEventSync._syncPending = false
                    if Amelie_SyncAllCooldownViewers then
                        Amelie_SyncAllCooldownViewers()
                    end
                    for _, fn in pairs(queueFuncs) do
                        fn()
                    end
                end)
            end
        end)
        ns._cdSharedEventFrame = cdEventSync
    end

    if BuffBarCooldownViewer and not BuffBarCooldownViewer._amelieSuppressed then
        BuffBarCooldownViewer._amelieSuppressed = true
        local function HideBlizzBuffBar()
            if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
            if ns.uiUnlocked then return end
            BuffBarCooldownViewer:SetAlpha(0)
            if not InCombatLockdown() then
                BuffBarCooldownViewer:Hide()
            end
        end
        HideBlizzBuffBar()
        BuffBarCooldownViewer:HookScript("OnShow", HideBlizzBuffBar)
        if BuffBarCooldownViewer.Layout then
            hooksecurefunc(BuffBarCooldownViewer, "Layout", HideBlizzBuffBar)
        end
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
                holder._lastScale = nil
                holder._viewerAnchored = nil
                SyncCooldownViewerToActionBars(viewer, holder)
end
end
end
end