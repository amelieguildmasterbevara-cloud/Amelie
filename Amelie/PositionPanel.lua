-- PositionPanel.lua: /ui position panel (CreatePositionPanel)
-- (split from Amelie.lua, original lines 2217-2969)
local addonName, ns = ...

-- Shared from earlier files (see ns exports)
local DEFAULT_ICON_SCALE = ns.DEFAULT_ICON_SCALE
local DEFAULT_ICON_PADDING = ns.DEFAULT_ICON_PADDING
local Amelie = ns.Amelie
local selectorOrder = ns.selectorOrder
local RoundDecimal = ns.RoundDecimal
local FormatCleanNumber = ns.FormatCleanNumber
local GetIconScalePercent = ns.GetIconScalePercent
local GetIconPadding = ns.GetIconPadding
local IsHoverFadeEnabled = ns.IsHoverFadeEnabled
local IsBagBarHidden = ns.IsBagBarHidden
local IsPetBarHidden = ns.IsPetBarHidden
local GetBarCenterCoords = ns.GetBarCenterCoords
local SetBarCenterCoords = ns.SetBarCenterCoords
local RefreshButtonBackgrounds = ns.RefreshButtonBackgrounds
local ApplyBar5Orientation = ns.ApplyBar5Orientation
local ResizeAllAmelie = ns.ResizeAllAmelie
local DEFAULT_CD_SCALE = ns.DEFAULT_CD_SCALE
local DEFAULT_CD_PADDING = ns.DEFAULT_CD_PADDING
local DEFAULT_CD_ROWS = ns.DEFAULT_CD_ROWS
local GetCDViewerScalePercent = ns.GetCDViewerScalePercent
local GetCDViewerIconZoomPercent = ns.GetCDViewerIconZoomPercent
local GetCDViewerPadding = ns.GetCDViewerPadding
local GetCDViewerRows = ns.GetCDViewerRows
local CreateBluePanelButton = ns.CreateBluePanelButton

local EnsureExtraBlueOutliner = ns.EnsureExtraBlueOutliner
-- Shared mutable state accessed as ns.<name> in this file: Amelie_ApplyBar4PageDriver, Amelie_UpdateBar4BinderDriver, ToggleAmelieUI, buffTestCount, posPanel, selectedBarID

local function CreatePositionPanel()
    if ns.posPanel then return ns.posPanel end
    local panelW = 780
    local f = CreateFrame("Frame", "AmelieBarPosPanel", UIParent, "BackdropTemplate")
    f:SetSize(panelW, 356)

    f:SetPoint("CENTER", UIParent, "CENTER", 0, 140)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    f:SetBackdropColor(0.05, 0.08, 0.12, 0.58)
    f:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.85)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetClampedToScreen(true)
    f:Hide()

    local topAccent = f:CreateTexture(nil, "ARTWORK")
    topAccent:SetHeight(2)
    topAccent:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    topAccent:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    topAccent:SetColorTexture(0.28, 0.88, 0.94, 0.95)

    local divider = f:CreateTexture(nil, "ARTWORK")
    divider:SetHeight(1)
    divider:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -27)
    divider:SetPoint("TOPRIGHT", f, "TOPRIGHT", -16, -27)
    divider:SetColorTexture(0.28, 0.88, 0.94, 0.30)

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", f, "TOP", 0, -9)
    title:SetText("|cff00ccffPositioning:|r |cffffffffBar 1|r")
    f.TitleText = title

        f.TabButtons = {}
    if type(selectorOrder) == "table" then
        local hasArenaCast = false
        for _, id in ipairs(selectorOrder) do
            if id == "arenacastbars" then
                hasArenaCast = true
                break
            end
        end
        if not hasArenaCast then
            table.insert(selectorOrder, "arenacastbars")
        end
        local hasNPCast = false
        for _, id in ipairs(selectorOrder) do
            if id == "nameplatecastbars" then
                hasNPCast = true
                break
            end
        end
        if not hasNPCast then
            table.insert(selectorOrder, "nameplatecastbars")
        end
        local hasNPCast = false
        for _, id in ipairs(selectorOrder) do
            if id == "nameplatecastbars" then
                hasNPCast = true
                break
            end
        end
        if not hasNPCast then
            table.insert(selectorOrder, "nameplatecastbars")
        end
    end

    local row1Count = 11 -- Bar 1-6, Pet, Stance, Bags, Menu, LFG
    local row2Count = #selectorOrder - row1Count
    local row1Spacing = (panelW - 24) / row1Count
    local row2Spacing = (panelW - 24) / row2Count

    for idx, id in ipairs(selectorOrder) do
        local label = (id == "pet" and "Pet") or (id == "stance" and "Stance") or (id == "bags" and "Bags") or (id == "menu" and "Menu")
            or (id == "lfg" and "LFG")
            or (id == "essential" and "Ess CD")
            or (id == "utility" and "Util CD")
            or (id == "buffs" and "Buff CD")
            or (id == "castbar" and "Castbar")
            or (id == "targetcastbar" and "Tgt Cast")
            or (id == "playerframe" and "Player")
            or (id == "targetframe" and "Target")
            or (id == "partyframes" and "Party")
            or (id == "raidframes" and "Raid")
            or (id == "arenaframes" and "Arena")
            or (id == "arenacastbars" and "Arena Cast")
            or (id == "friendlyarenaframes" and "F.Arena")
            or (id == "minimap" and "Map")
            or (id == "damagemeter" and "DPS")
            or ("Bar " .. id)

        local isRow2 = idx > row1Count
        local colIdx = isRow2 and (idx - row1Count) or idx
        local spacing = isRow2 and row2Spacing or row1Spacing
        local tabW = spacing - 3
        local tabY = isRow2 and -57 or -34

        local tabLabels = {
            arenacastbars = "Arena Cast",
            nameplatecastbars = "NP Cast",
        }
        local finalLabel = tabLabels[id] or label
        local b = CreateBluePanelButton(f, tabW, 20, finalLabel, false)
        b:SetPoint("TOPLEFT", f, "TOPLEFT", 12 + (colIdx - 1) * spacing, tabY)
        b:SetScript("OnClick", function()
            if Amelie[id] or id == "nameplatecastbars" then
                ns.selectedBarID = id
                f.Refresh()
                PlaySound(850)
            end
        end)
        f.TabButtons[id] = b
    end

    AmelieDB = AmelieDB or {}

    local function CreateCoordRow(axisLabel, yOffset, isX)
        local lbl = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        lbl:SetPoint("TOPLEFT", f, "TOPLEFT", 24, yOffset - 4)
        lbl:SetText("|cffb8ecff" .. axisLabel .. "|r")

        local minusBtn = CreateBluePanelButton(f, 24, 22, "-", false)
        minusBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 110, yOffset)

        local edit = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
        edit:SetSize(64, 22)
        edit:SetPoint("LEFT", minusBtn, "RIGHT", 8, 0)
        edit:SetAutoFocus(false)
        edit:SetJustifyH("CENTER")

        local plusBtn = CreateBluePanelButton(f, 24, 22, "+", false)
        plusBtn:SetPoint("LEFT", edit, "RIGHT", 6, 0)

        local function ApplyDelta(delta)
            if ns.selectedBarID == "arenacastbars" then
                AmelieDB = AmelieDB or {}
                local ox = tonumber(AmelieDB.arenaCastbarOffsetX) or 0
                local oy = tonumber(AmelieDB.arenaCastbarOffsetY) or -2
                if isX then
                    AmelieDB.arenaCastbarOffsetX = ox + delta
                else
                    AmelieDB.arenaCastbarOffsetY = oy + delta
                end
                if ns.ApplyArenaCastbarLayout then ns.ApplyArenaCastbarLayout() end
                if ns.RefreshAllArenaCastbars then ns.RefreshAllArenaCastbars() end
                f.Refresh()
                return
            elseif ns.selectedBarID == "nameplatecastbars" then
                AmelieDB = AmelieDB or {}
                local ox = tonumber(AmelieDB.nameplateCastbarOffsetX) or 0
                local oy = tonumber(AmelieDB.nameplateCastbarOffsetY) or -4
                if isX then
                    AmelieDB.nameplateCastbarOffsetX = ox + delta
                else
                    AmelieDB.nameplateCastbarOffsetY = oy + delta
                end
                if ns.ApplyNameplateCastbarLayout then ns.ApplyNameplateCastbarLayout() end
                f.Refresh()
                return
            end
            local bar = Amelie[ns.selectedBarID]
            if not bar then return end
            local cx, cy = GetBarCenterCoords(bar)
            if isX then
                SetBarCenterCoords(bar, cx + delta, cy)
            else
                SetBarCenterCoords(bar, cx, cy + delta)
            end
            f.Refresh()
        end

        minusBtn:SetScript("OnClick", function()
            ApplyDelta(IsShiftKeyDown() and -10 or -1)
        end)
        plusBtn:SetScript("OnClick", function()
            ApplyDelta(IsShiftKeyDown() and 10 or 1)
        end)
        edit:SetScript("OnEnterPressed", function(self)
            self:ClearFocus()
            local val = tonumber(self:GetText())
            if val and ns.selectedBarID == "arenacastbars" then
                AmelieDB = AmelieDB or {}
                if isX then
                    AmelieDB.arenaCastbarOffsetX = val
                else
                    AmelieDB.arenaCastbarOffsetY = val
                end
                if ns.ApplyArenaCastbarLayout then ns.ApplyArenaCastbarLayout() end
                if ns.RefreshAllArenaCastbars then ns.RefreshAllArenaCastbars() end
                f.Refresh()
                return
            elseif val and ns.selectedBarID == "nameplatecastbars" then
                AmelieDB = AmelieDB or {}
                if isX then
                    AmelieDB.nameplateCastbarOffsetX = val
                else
                    AmelieDB.nameplateCastbarOffsetY = val
                end
                if ns.ApplyNameplateCastbarLayout then ns.ApplyNameplateCastbarLayout() end
                f.Refresh()
                return
            end
            local bar = Amelie[ns.selectedBarID]
            if val and bar then
                local cx, cy = GetBarCenterCoords(bar)
                if isX then
                    SetBarCenterCoords(bar, val, cy)
                else
                    SetBarCenterCoords(bar, cx, val)
                end
            end
            f.Refresh()
        end)
        edit:SetScript("OnEscapePressed", function(self)
            self:ClearFocus()
            f.Refresh()
        end)
        return edit
    end

    f.EditX = CreateCoordRow("X (Left/Right):", -88, true)
    f.EditY = CreateCoordRow("Y (Down/Up):", -118, false)

    local sizeLbl = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    sizeLbl:SetPoint("TOPRIGHT", f, "TOPRIGHT", -138, -92)
    sizeLbl:SetText("|cffb8ecffIcon Size %:|r")

    local sizeMinus = CreateBluePanelButton(f, 22, 22, "-", false)
    sizeMinus:SetPoint("LEFT", sizeLbl, "RIGHT", 6, 0)

    local sizeEdit = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    sizeEdit:SetSize(52, 22)
    sizeEdit:SetPoint("LEFT", sizeMinus, "RIGHT", 6, 0)
    sizeEdit:SetAutoFocus(false)
    sizeEdit:SetJustifyH("CENTER")
    f.SizeEdit = sizeEdit

    local sizePlus = CreateBluePanelButton(f, 22, 22, "+", false)
    sizePlus:SetPoint("LEFT", sizeEdit, "RIGHT", 6, 0)

    local function IsBoxSizedTab()
        return ns.selectedBarID == "castbar"
            or ns.selectedBarID == "targetcastbar"
            or ns.selectedBarID == "playerframe"
            or ns.selectedBarID == "targetframe"
            or ns.selectedBarID == "partyframes"
            or ns.selectedBarID == "raidframes"
            or ns.selectedBarID == "arenaframes"
            or ns.selectedBarID == "arenacastbars"
            or ns.selectedBarID == "nameplatecastbars"
            or ns.selectedBarID == "friendlyarenaframes"
            or ns.selectedBarID == "damagemeter"
    end

    local function IsCDViewerTabSelected()
        return ns.selectedBarID == "essential" or ns.selectedBarID == "utility" or ns.selectedBarID == "buffs"
    end

    local function ApplyBoxWidth(newWidth)
        AmelieDB = AmelieDB or {}
        if ns.selectedBarID == "castbar" then
            AmelieDB.castbarWidth = math.max(120, math.min(600, math.floor(newWidth)))
            if ns.ApplyCastbarSkinAndSize then ns.ApplyCastbarSkinAndSize() end
        elseif ns.selectedBarID == "targetcastbar" then
            AmelieDB.targetCastbarWidth = math.max(120, math.min(600, math.floor(newWidth)))
            if ns.ApplyTargetCastbarSkinAndSize then ns.ApplyTargetCastbarSkinAndSize() end
        elseif ns.selectedBarID == "playerframe" then
            AmelieDB.playerFrameWidth = math.max(120, math.min(500, math.floor(newWidth)))
            if ns.ApplyUnitFrameSizes then ns.ApplyUnitFrameSizes() end
        elseif ns.selectedBarID == "targetframe" then
            AmelieDB.targetFrameWidth = math.max(120, math.min(500, math.floor(newWidth)))
            if ns.ApplyUnitFrameSizes then ns.ApplyUnitFrameSizes() end
                elseif ns.selectedBarID == "partyframes" then
            AmelieDB.partyCellWidth = math.max(60, math.min(250, math.floor(newWidth)))
            if ns.ApplyCustomPartyFrameLayout then ns.ApplyCustomPartyFrameLayout() end
        elseif ns.selectedBarID == "raidframes" then
            AmelieDB.raidCellWidth = math.max(60, math.min(200, math.floor(newWidth)))
            if ns.ApplyCustomRaidFrameLayout then ns.ApplyCustomRaidFrameLayout() end
        elseif ns.selectedBarID == "arenaframes" then
            AmelieDB.arenaCellWidth = math.max(80, math.min(300, math.floor(newWidth)))
            if ns.ApplyCustomArenaFrameLayout then ns.ApplyCustomArenaFrameLayout() end
        elseif ns.selectedBarID == "arenacastbars" then
            AmelieDB.arenaCastbarWidth = math.max(80, math.min(300, math.floor(newWidth)))
            if ns.ApplyArenaCastbarLayout then ns.ApplyArenaCastbarLayout() end
        elseif ns.selectedBarID == "nameplatecastbars" then
            AmelieDB.nameplateCastbarWidth = math.max(80, math.min(320, math.floor(newWidth)))
            if ns.ApplyNameplateCastbarLayout then ns.ApplyNameplateCastbarLayout() end
        elseif ns.selectedBarID == "friendlyarenaframes" then
            AmelieDB.friendlyArenaCellWidth = math.max(80, math.min(300, math.floor(newWidth)))
            if ns.ApplyCustomFriendlyArenaFrameLayout then ns.ApplyCustomFriendlyArenaFrameLayout() end
        elseif ns.selectedBarID == "damagemeter" then
            AmelieDB.dmWidth = math.max(150, math.min(450, math.floor(newWidth)))
            if ns.ApplyDamageMeterSize then ns.ApplyDamageMeterSize() end
        end
    end

    local function ApplyBoxHeight(newHeight)
        AmelieDB = AmelieDB or {}
        if ns.selectedBarID == "castbar" then
            AmelieDB.castbarHeight = math.max(12, math.min(60, math.floor(newHeight)))
            if ns.ApplyCastbarSkinAndSize then ns.ApplyCastbarSkinAndSize() end
        elseif ns.selectedBarID == "targetcastbar" then
            AmelieDB.targetCastbarHeight = math.max(12, math.min(60, math.floor(newHeight)))
            if ns.ApplyTargetCastbarSkinAndSize then ns.ApplyTargetCastbarSkinAndSize() end
        elseif ns.selectedBarID == "playerframe" then
            AmelieDB.playerFrameHeight = math.max(20, math.min(100, math.floor(newHeight)))
            if ns.ApplyUnitFrameSizes then ns.ApplyUnitFrameSizes() end
        elseif ns.selectedBarID == "targetframe" then
            AmelieDB.targetFrameHeight = math.max(20, math.min(100, math.floor(newHeight)))
            if ns.ApplyUnitFrameSizes then ns.ApplyUnitFrameSizes() end
        elseif ns.selectedBarID == "partyframes" then
            AmelieDB.partyCellHeight = math.max(18, math.min(80, math.floor(newHeight)))
            if ns.ApplyCustomPartyFrameLayout then ns.ApplyCustomPartyFrameLayout() end
        elseif ns.selectedBarID == "raidframes" then
            AmelieDB.raidCellHeight = math.max(18, math.min(80, math.floor(newHeight)))
            if ns.ApplyCustomRaidFrameLayout then ns.ApplyCustomRaidFrameLayout() end
        elseif ns.selectedBarID == "arenaframes" then
            AmelieDB.arenaCellHeight = math.max(20, math.min(80, math.floor(newHeight)))
            if ns.ApplyCustomArenaFrameLayout then ns.ApplyCustomArenaFrameLayout() end
        elseif ns.selectedBarID == "arenacastbars" then
            AmelieDB.arenaCastbarHeight = math.max(8, math.min(36, math.floor(newHeight)))
            if ns.ApplyArenaCastbarLayout then ns.ApplyArenaCastbarLayout() end
        elseif ns.selectedBarID == "nameplatecastbars" then
            AmelieDB.nameplateCastbarHeight = math.max(8, math.min(36, math.floor(newHeight)))
            if ns.ApplyNameplateCastbarLayout then ns.ApplyNameplateCastbarLayout() end
        elseif ns.selectedBarID == "friendlyarenaframes" then
            AmelieDB.friendlyArenaCellHeight = math.max(20, math.min(80, math.floor(newHeight)))
            if ns.ApplyCustomFriendlyArenaFrameLayout then ns.ApplyCustomFriendlyArenaFrameLayout() end

        elseif ns.selectedBarID == "damagemeter" then
            AmelieDB.dmHeight = math.max(70, math.min(400, math.floor(newHeight)))
            if ns.ApplyDamageMeterSize then ns.ApplyDamageMeterSize() end
        end

    end

    local function GetCurrentBoxWidth()
        AmelieDB = AmelieDB or {}
        if ns.selectedBarID == "castbar" then
            return AmelieDB.castbarWidth or (ns.DEFAULT_CB_WIDTH or 250)
        elseif ns.selectedBarID == "targetcastbar" then
            return AmelieDB.targetCastbarWidth or (ns.DEFAULT_TCB_WIDTH or 250)
        elseif ns.selectedBarID == "playerframe" then
            return AmelieDB.playerFrameWidth or (ns.DEFAULT_UF_WIDTH or 220)
        elseif ns.selectedBarID == "targetframe" then
            return AmelieDB.targetFrameWidth or (ns.DEFAULT_UF_WIDTH or 220)
                        elseif ns.selectedBarID == "partyframes" then
            return AmelieDB.partyCellWidth or (ns.DEFAULT_PARTY_CELL_W or 120)
        elseif ns.selectedBarID == "raidframes" then
            return AmelieDB.raidCellWidth or (ns.DEFAULT_RAID_CELL_W or 92)
        elseif ns.selectedBarID == "arenaframes" then
            return AmelieDB.arenaCellWidth or (ns.DEFAULT_ARENA_CELL_W or 140)
        elseif ns.selectedBarID == "arenacastbars" then
            return AmelieDB.arenaCastbarWidth or (ns.DEFAULT_ARENA_CAST_W or 140)
        elseif ns.selectedBarID == "nameplatecastbars" then
            return AmelieDB.nameplateCastbarWidth or (ns.DEFAULT_NP_CAST_W or 156)
        elseif ns.selectedBarID == "friendlyarenaframes" then
            return AmelieDB.friendlyArenaCellWidth or (ns.DEFAULT_FRIENDLY_ARENA_CELL_W or 140)
        elseif ns.selectedBarID == "damagemeter" then
            return AmelieDB.dmWidth or (ns.DEFAULT_DM_WIDTH or 220)
        end
        return 220
    end

    local function GetCurrentBoxHeight()
        AmelieDB = AmelieDB or {}
        if ns.selectedBarID == "castbar" then
            return AmelieDB.castbarHeight or (ns.DEFAULT_CB_HEIGHT or 22)
        elseif ns.selectedBarID == "targetcastbar" then
            return AmelieDB.targetCastbarHeight or (ns.DEFAULT_TCB_HEIGHT or 22)
        elseif ns.selectedBarID == "playerframe" then
            return AmelieDB.playerFrameHeight or (ns.DEFAULT_UF_HEIGHT or 38)
        elseif ns.selectedBarID == "targetframe" then
            return AmelieDB.targetFrameHeight or (ns.DEFAULT_UF_HEIGHT or 38)
        elseif ns.selectedBarID == "partyframes" then
            return AmelieDB.partyCellHeight or (ns.DEFAULT_PARTY_CELL_H or 38)
        elseif ns.selectedBarID == "raidframes" then
            return AmelieDB.raidCellHeight or (ns.DEFAULT_RAID_CELL_H or 32)
        elseif ns.selectedBarID == "arenaframes" then
            return AmelieDB.arenaCellHeight or (ns.DEFAULT_ARENA_CELL_H or 38)
        elseif ns.selectedBarID == "arenacastbars" then
            return AmelieDB.arenaCastbarHeight or (ns.DEFAULT_ARENA_CAST_H or 14)
        elseif ns.selectedBarID == "nameplatecastbars" then
            return AmelieDB.nameplateCastbarHeight or (ns.DEFAULT_NP_CAST_H or 14)
        elseif ns.selectedBarID == "friendlyarenaframes" then
            return AmelieDB.friendlyArenaCellHeight or (ns.DEFAULT_FRIENDLY_ARENA_CELL_H or 38)

        elseif ns.selectedBarID == "damagemeter" then
            return AmelieDB.dmHeight or (ns.DEFAULT_DM_HEIGHT or 136)
        end
        return 22
    end



    f.SizeLbl = sizeLbl

    local function AdjustIconScale(dir)
        local step = IsControlKeyDown() and 0.1 or (IsShiftKeyDown() and 5 or 1)
        AmelieDB = AmelieDB or {}
        if IsBoxSizedTab() then
            local wStep = IsShiftKeyDown() and 20 or 5
            ApplyBoxWidth(GetCurrentBoxWidth() + (dir * wStep))
        elseif IsCDViewerTabSelected() then
            local nextVal = RoundDecimal(GetCDViewerScalePercent(ns.selectedBarID) + (dir * step), 2)
            local clamped = math.max(30, math.min(250, nextVal))
            if ns.selectedBarID == "utility" then
                AmelieDB.utilViewerScale = clamped
            elseif ns.selectedBarID == "buffs" then
                AmelieDB.buffViewerScale = clamped
            else
                AmelieDB.essViewerScale = clamped
            end
            if Amelie_SyncAllCooldownViewers then Amelie_SyncAllCooldownViewers() end
        else
            local nextVal = RoundDecimal(GetIconScalePercent() + (dir * step), 2)
            AmelieDB.iconScalePercent = math.max(30, math.min(250, nextVal))
            ResizeAllAmelie()
        end
        f.Refresh()
        PlaySound(850)
    end

    sizeMinus:SetScript("OnClick", function() AdjustIconScale(-1) end)
    sizePlus:SetScript("OnClick", function() AdjustIconScale(1) end)
    sizeEdit:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        local raw = self:GetText():gsub("%%", "")
        local val = tonumber(raw)
        if val then
            AmelieDB = AmelieDB or {}
            if IsBoxSizedTab() then
                ApplyBoxWidth(val)
            elseif IsCDViewerTabSelected() then
                local clamped = math.max(30, math.min(250, RoundDecimal(val, 2)))
                if ns.selectedBarID == "utility" then
                    AmelieDB.utilViewerScale = clamped
                elseif ns.selectedBarID == "buffs" then
                    AmelieDB.buffViewerScale = clamped
                else
                    AmelieDB.essViewerScale = clamped
                end
                if Amelie_SyncAllCooldownViewers then Amelie_SyncAllCooldownViewers() end
            else
                local clamped = math.max(30, math.min(250, RoundDecimal(val, 2)))
                AmelieDB.iconScalePercent = clamped
                ResizeAllAmelie()
            end
        end
        f.Refresh()
        PlaySound(850)
    end)
    sizeEdit:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        f.Refresh()
    end)

    local padLbl = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    padLbl:SetPoint("TOPRIGHT", f, "TOPRIGHT", -138, -122)
    padLbl:SetText("|cffb8ecffIcon Padding:|r")
    f.PadLbl = padLbl

    local padMinus = CreateBluePanelButton(f, 22, 22, "-", false)
    padMinus:SetPoint("LEFT", padLbl, "RIGHT", 6, 0)

    local padEdit = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    padEdit:SetSize(52, 22)
    padEdit:SetPoint("LEFT", padMinus, "RIGHT", 6, 0)
    padEdit:SetAutoFocus(false)
    padEdit:SetJustifyH("CENTER")
    f.PadEdit = padEdit

    local padPlus = CreateBluePanelButton(f, 22, 22, "+", false)
    padPlus:SetPoint("LEFT", padEdit, "RIGHT", 6, 0)

        local function AdjustIconPadding(dir)
        local step = IsControlKeyDown() and 0.1 or (IsShiftKeyDown() and 2 or 0.5)
        AmelieDB = AmelieDB or {}
        if IsBoxSizedTab() then
            local hStep = IsShiftKeyDown() and 4 or 1
            ApplyBoxHeight(GetCurrentBoxHeight() + (dir * hStep))
        elseif IsCDViewerTabSelected() then
            local nextVal = RoundDecimal(GetCDViewerPadding(ns.selectedBarID) + (dir * step), 2)
            local clamped = math.max(-6, math.min(24, nextVal))
            if ns.selectedBarID == "buffs" then
                AmelieDB.buffViewerPadding = clamped
            else
                AmelieDB.cdViewerPadding = clamped
            end
            if Amelie_SyncAllCooldownViewers then Amelie_SyncAllCooldownViewers() end
        else
            local nextVal = RoundDecimal(GetIconPadding() + (dir * step), 2)
            AmelieDB.iconPadding = math.max(-6, math.min(24, nextVal))
            ResizeAllAmelie()
        end
        f.Refresh()
        PlaySound(850)
    end

    padMinus:SetScript("OnClick", function() AdjustIconPadding(-1) end)
    padPlus:SetScript("OnClick", function() AdjustIconPadding(1) end)
    padEdit:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        local val = tonumber(self:GetText())
        if val then
            AmelieDB = AmelieDB or {}
            if IsBoxSizedTab() then
                ApplyBoxHeight(val)
            elseif IsCDViewerTabSelected() then
                local clamped = math.max(-6, math.min(24, RoundDecimal(val, 2)))
                if ns.selectedBarID == "buffs" then
                    AmelieDB.buffViewerPadding = clamped
                else
                    AmelieDB.cdViewerPadding = clamped
                end
                if Amelie_SyncAllCooldownViewers then Amelie_SyncAllCooldownViewers() end
            else
                local clamped = math.max(-6, math.min(24, RoundDecimal(val, 2)))
                AmelieDB.iconPadding = clamped
                ResizeAllAmelie()
            end
        end
        f.Refresh()
        PlaySound(850)
    end)



padEdit:SetScript("OnEscapePressed", function(self)

self:ClearFocus()
f.Refresh()
end)
local precisionHint = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    precisionHint:SetPoint("TOPRIGHT", f, "TOPRIGHT", -22, -146)
precisionHint:SetText("|cff7fc8deClick: 1% / 0.5   |   Ctrl: 0.1   |   Shift: 5% / 2|r")
local hoverCheck = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    hoverCheck:SetSize(24, 24)
    hoverCheck:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -160)
local hoverLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
hoverLabel:SetPoint("LEFT", hoverCheck, "RIGHT", 4, 0)
hoverLabel:SetText("|cffffffffMouseover-Only (Invisible until hovered)|r")
hoverCheck:SetScript("OnClick", function(self)
local bar = Amelie[ns.selectedBarID]
if not bar or not bar.config.canHoverFade then return end
AmelieDB = AmelieDB or {}
AmelieDB.barHoverOnly = AmelieDB.barHoverOnly or {}
AmelieDB.barHoverOnly[ns.selectedBarID] = self:GetChecked() and true or false
PlaySound(850)
end)
f.HoverCheck = hoverCheck
f.HoverLabel = hoverLabel
local hideCompleteCheck = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    hideCompleteCheck:SetSize(24, 24)
    hideCompleteCheck:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -186)
local hideCompleteLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
hideCompleteLabel:SetPoint("LEFT", hideCompleteCheck, "RIGHT", 4, 0)
hideCompleteLabel:SetText("|cffffffffRemove Completely (Hidden even on hover)|r")
hideCompleteCheck:SetScript("OnClick", function(self)
local checked = self:GetChecked() and true or false
AmelieDB = AmelieDB or {}
if ns.selectedBarID == "bags" then
AmelieDB.hideBagBar = checked
elseif ns.selectedBarID == "pet" then
AmelieDB.hidePetBar = checked
elseif ns.selectedBarID == "stance" then
AmelieDB.hideStanceBar = checked
if ns.ApplyStanceBarVisibility then ns.ApplyStanceBarVisibility() end
end
PlaySound(850)
end)
f.HideCompleteCheck = hideCompleteCheck
    f.HideCompleteLabel = hideCompleteLabel

    local bar4StanceCheck = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    bar4StanceCheck:SetSize(24, 24)
    bar4StanceCheck:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -160)
    local bar4StanceLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    bar4StanceLabel:SetPoint("LEFT", bar4StanceCheck, "RIGHT", 4, 0)
    bar4StanceLabel:SetText("|cffffffffStance / Form / Stealth Paging|r")
    bar4StanceCheck:SetScript("OnClick", function(self)
        if InCombatLockdown() then
            self:SetChecked(AmelieDB and AmelieDB.bar4StancePaging or false)
            print("|cffff0000Cannot change paging settings while in combat!|r")
            return
        end
        local checked = self:GetChecked() and true or false
        AmelieDB = AmelieDB or {}
        AmelieDB.bar4StancePaging = checked
        local bar4 = Amelie[4]
      if bar4 and ns.Amelie_ApplyBar4PageDriver then
          ns.Amelie_ApplyBar4PageDriver(bar4)
      end
        if ns.Amelie_UpdateBar4BinderDriver then
            ns.Amelie_UpdateBar4BinderDriver()
        end
        PlaySound(850)
    end)
    f.Bar4StanceCheck = bar4StanceCheck
    f.Bar4StanceLabel = bar4StanceLabel

    local bar4SkyCheck = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    bar4SkyCheck:SetSize(24, 24)
    bar4SkyCheck:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -186)
    local bar4SkyLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    bar4SkyLabel:SetPoint("LEFT", bar4SkyCheck, "RIGHT", 4, 0)
    bar4SkyLabel:SetText("|cffffffffSkyriding Bar Paging (Mirrors 1-6)|r")
    bar4SkyCheck:SetScript("OnClick", function(self)
        if InCombatLockdown() then
            self:SetChecked(AmelieDB and AmelieDB.bar4SkyridingPaging or false)
            print("|cffff0000Cannot change paging settings while in combat!|r")
            return
        end
        local checked = self:GetChecked() and true or false
        AmelieDB = AmelieDB or {}
        AmelieDB.bar4SkyridingPaging = checked
        local bar4 = Amelie[4]
      if bar4 and ns.Amelie_ApplyBar4PageDriver then
          ns.Amelie_ApplyBar4PageDriver(bar4)
      end
        if ns.Amelie_UpdateBar4BinderDriver then
            ns.Amelie_UpdateBar4BinderDriver()
        end
        PlaySound(850)
    end)
    f.Bar4SkyCheck = bar4SkyCheck
    f.Bar4SkyLabel = bar4SkyLabel

    local bar5FlipCheck = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    bar5FlipCheck:SetSize(24, 24)
    bar5FlipCheck:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -160)
    local bar5FlipLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    bar5FlipLabel:SetPoint("LEFT", bar5FlipCheck, "RIGHT", 4, 0)
    bar5FlipLabel:SetText("|cffffffffHorizontal Orientation (Flip 90°)|r")
    bar5FlipCheck:SetScript("OnClick", function(self)
        if InCombatLockdown() then
            self:SetChecked(AmelieDB and AmelieDB.bar5Horizontal or false)
            print("|cffff0000Cannot flip bar orientation while in combat!|r")
            return
        end
        local checked = self:GetChecked() and true or false
        AmelieDB = AmelieDB or {}
        AmelieDB.bar5Horizontal = checked
        ApplyBar5Orientation()
        PlaySound(850)
    end)
    f.Bar5FlipCheck = bar5FlipCheck
    f.Bar5FlipLabel = bar5FlipLabel

    local buffCenterCheck = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    buffCenterCheck:SetSize(24, 24)
    buffCenterCheck:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -160)
    local buffCenterLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    buffCenterLabel:SetPoint("LEFT", buffCenterCheck, "RIGHT", 4, 0)
    buffCenterLabel:SetText("|cffffffffExpand Buffs Outward (Centered)|r")
    buffCenterCheck:SetScript("OnClick", function(self)
        AmelieDB = AmelieDB or {}
        AmelieDB.centerBuffGrowth = self:GetChecked() and true or false
        if Amelie_SyncAllCooldownViewers then
            Amelie_SyncAllCooldownViewers()
        end
        PlaySound(850)
    end)
    f.BuffCenterCheck = buffCenterCheck
    f.BuffCenterLabel = buffCenterLabel

    local buffInvertCheck = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    buffInvertCheck:SetSize(24, 24)
    buffInvertCheck:SetPoint("TOPLEFT", f, "TOPLEFT", 265, -160)
    local buffInvertLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    buffInvertLabel:SetPoint("LEFT", buffInvertCheck, "RIGHT", 4, 0)
    buffInvertLabel:SetText("|cffffffffGrow Rows Upward|r")
    buffInvertCheck:SetScript("OnClick", function(self)
        AmelieDB = AmelieDB or {}
        AmelieDB.invertBuffGrowth = self:GetChecked() and true or false
        if Amelie_SyncAllCooldownViewers then
            Amelie_SyncAllCooldownViewers()
        end
        PlaySound(850)
    end)
    f.BuffInvertCheck = buffInvertCheck
    f.BuffInvertLabel = buffInvertLabel

    local buffDefaultCheck = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    buffDefaultCheck:SetSize(24, 24)
    buffDefaultCheck:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -186)
    local buffDefaultLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    buffDefaultLabel:SetPoint("LEFT", buffDefaultCheck, "RIGHT", 4, 0)
    buffDefaultLabel:SetText("|cffffffffUse Default WoW Buff Location|r")
    buffDefaultCheck:SetScript("OnClick", function(self)
        if InCombatLockdown() then
            self:SetChecked(AmelieDB and AmelieDB.buffDefaultPos or false)
            print("|cffff0000Cannot change buff anchor while in combat!|r")
            return
        end
        AmelieDB = AmelieDB or {}
        AmelieDB.buffDefaultPos = self:GetChecked() and true or false
        if AmelieDB.buffDefaultPos and BuffIconCooldownViewer and BuffIconCooldownViewer.Layout then
            BuffIconCooldownViewer:Layout()
        elseif Amelie_SyncAllCooldownViewers then
            Amelie_SyncAllCooldownViewers()
        end
        f.Refresh()
        PlaySound(850)
    end)
    f.BuffDefaultCheck = buffDefaultCheck
    f.BuffDefaultLabel = buffDefaultLabel

    local buffPreviewBtn = CreateBluePanelButton(f, 130, 22, "Preview Buffs", false)
    buffPreviewBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 265, -186)
    buffPreviewBtn:SetScript("OnClick", function()
        if InCombatLockdown() then
            print("|cffff0000Cannot toggle buff preview while in combat!|r")
            return
        end
        ns.buffPreviewMode = not ns.buffPreviewMode
        if BuffIconCooldownViewer and BuffIconCooldownViewer.SetIsEditing then
            pcall(BuffIconCooldownViewer.SetIsEditing, BuffIconCooldownViewer, ns.buffPreviewMode)
        end
        if Amelie_SyncAllCooldownViewers then
            Amelie_SyncAllCooldownViewers()
        end
        f.Refresh()
        PlaySound(850)
    end)
    f.BuffPreviewBtn = buffPreviewBtn



    local centerBtn = CreateBluePanelButton(f, 96, 22, "Center X (0)", false)
    centerBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 24, -218)
centerBtn:SetScript("OnClick", function()
if ns.selectedBarID == "arenacastbars" then
AmelieDB = AmelieDB or {}
AmelieDB.arenaCastbarOffsetX = 0
if ns.RefreshAllArenaCastbars then ns.RefreshAllArenaCastbars() end
f.Refresh()
PlaySound(850)
return
end
local bar = Amelie[ns.selectedBarID]
if bar then
local _, cy = GetBarCenterCoords(bar)
SetBarCenterCoords(bar, 0, cy)
f.Refresh()
PlaySound(850)
end
end)
        local zoomLbl = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    zoomLbl:SetPoint("TOPRIGHT", f, "TOPRIGHT", -138, -162)
    zoomLbl:SetText("|cffb8ecffSize 2 %:|r")

    local zoomMinus = CreateBluePanelButton(f, 22, 22, "-", false)
    zoomMinus:SetPoint("LEFT", zoomLbl, "RIGHT", 6, 0)

    local zoomEdit = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    zoomEdit:SetSize(52, 22)
    zoomEdit:SetPoint("LEFT", zoomMinus, "RIGHT", 6, 0)
    zoomEdit:SetAutoFocus(false)
    zoomEdit:SetJustifyH("CENTER")

    local zoomPlus = CreateBluePanelButton(f, 22, 22, "+", false)
    zoomPlus:SetPoint("LEFT", zoomEdit, "RIGHT", 6, 0)

    local function SetCDIconZoom(val)
        AmelieDB = AmelieDB or {}
        local clamped = math.max(50, math.min(180, RoundDecimal(val, 2)))
        if ns.selectedBarID == "buffs" then
            AmelieDB.buffViewerIconZoom = clamped
        elseif ns.selectedBarID == "utility" then
            AmelieDB.utilViewerIconZoom = clamped
        else
            AmelieDB.essViewerIconZoom = clamped
        end
        if Amelie_SyncAllCooldownViewers then Amelie_SyncAllCooldownViewers() end
        f.Refresh()
        PlaySound(850)
    end

    zoomMinus:SetScript("OnClick", function()
        local step = IsControlKeyDown() and 0.5 or (IsShiftKeyDown() and 5 or 1)
        SetCDIconZoom(GetCDViewerIconZoomPercent(ns.selectedBarID) - step)
    end)
    zoomPlus:SetScript("OnClick", function()
        local step = IsControlKeyDown() and 0.5 or (IsShiftKeyDown() and 5 or 1)
        SetCDIconZoom(GetCDViewerIconZoomPercent(ns.selectedBarID) + step)
    end)
    zoomEdit:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        local val = tonumber(self:GetText():gsub("%%", ""))
        if val then SetCDIconZoom(val) else f.Refresh() end
    end)
    zoomEdit:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        f.Refresh()
    end)

    f.ZoomLbl = zoomLbl
    f.ZoomMinus = zoomMinus
    f.ZoomEdit = zoomEdit
    f.ZoomPlus = zoomPlus

    local cdRowLbl = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    cdRowLbl:SetPoint("TOPRIGHT", f, "TOPRIGHT", -138, -190)
    cdRowLbl:SetText("|cffb8ecffCD Rows:|r")

    local cdRowMinus = CreateBluePanelButton(f, 22, 22, "-", false)
    cdRowMinus:SetPoint("LEFT", cdRowLbl, "RIGHT", 6, 0)

    local cdRowEdit = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
    cdRowEdit:SetSize(52, 22)
    cdRowEdit:SetPoint("LEFT", cdRowMinus, "RIGHT", 6, 0)
    cdRowEdit:SetAutoFocus(false)
    cdRowEdit:SetJustifyH("CENTER")

    local cdRowPlus = CreateBluePanelButton(f, 22, 22, "+", false)
    cdRowPlus:SetPoint("LEFT", cdRowEdit, "RIGHT", 6, 0)

    local function AdjustCDRows(dir)
        AmelieDB = AmelieDB or {}
        local nextVal = math.max(1, math.min(4, math.floor(GetCDViewerRows() + dir)))
        AmelieDB.cdViewerRows = nextVal
        if Amelie_SyncAllCooldownViewers then Amelie_SyncAllCooldownViewers() end
        f.Refresh()
        PlaySound(850)
    end

    cdRowMinus:SetScript("OnClick", function() AdjustCDRows(-1) end)
    cdRowPlus:SetScript("OnClick", function() AdjustCDRows(1) end)
    cdRowEdit:SetScript("OnEnterPressed", function(self)
        self:ClearFocus()
        local val = tonumber(self:GetText())
        if val then
            AmelieDB = AmelieDB or {}
            AmelieDB.cdViewerRows = math.max(1, math.min(4, math.floor(val)))
            if Amelie_SyncAllCooldownViewers then Amelie_SyncAllCooldownViewers() end
        end
        f.Refresh()
        PlaySound(850)
    end)
    cdRowEdit:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        f.Refresh()
    end)

    f.CDRowLbl = cdRowLbl
    f.CDRowMinus = cdRowMinus
    f.CDRowEdit = cdRowEdit
    f.CDRowPlus = cdRowPlus

local raidDispelCheck = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    raidDispelCheck:SetSize(24, 24)
    raidDispelCheck:SetPoint("TOPLEFT", f, "TOPLEFT", 265, -160)
local raidDispelLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
raidDispelLabel:SetPoint("LEFT", raidDispelCheck, "RIGHT", 4, 0)
raidDispelLabel:SetText("|cffffffffDispellable Debuffs Only|r")
raidDispelCheck:SetScript("OnClick", function(self)
    AmelieDB = AmelieDB or {}
    AmelieDB.raidDispellableOnly = self:GetChecked() and true or false
    if ns.RefreshAllCustomRaidCells then
        ns.RefreshAllCustomRaidCells()
    end
    PlaySound(850)
end)
raidDispelCheck:Hide()
raidDispelLabel:Hide()
f.RaidDispelCheck = raidDispelCheck
f.RaidDispelLabel = raidDispelLabel

local castbarTestBtn = CreateBluePanelButton(f, 150, 22, "Test Castbar", false)
    castbarTestBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 24, -160)
castbarTestBtn:SetScript("OnClick", function()
    if ns.selectedBarID == "targetcastbar" then
        ns.targetCastbarTestMode = not ns.targetCastbarTestMode
        if ns.UpdateTargetCastbarTestPreview then
            ns.UpdateTargetCastbarTestPreview()
        end
    elseif ns.selectedBarID == "playerframe" or ns.selectedBarID == "targetframe" then
        ns.unitFrameTestMode = not ns.unitFrameTestMode
        if ns.UpdateUnitFrameTestPreview then
            ns.UpdateUnitFrameTestPreview()
        end
    elseif ns.selectedBarID == "partyframes" then
        ns.partyFrameTestMode = not ns.partyFrameTestMode
        if ns.UpdateCustomPartyTestPreview then
            ns.UpdateCustomPartyTestPreview()
        end
    elseif ns.selectedBarID == "raidframes" then
        ns.raidFrameTestMode = not ns.raidFrameTestMode
        if ns.UpdateCustomRaidTestPreview then
            ns.UpdateCustomRaidTestPreview()
        end
    elseif ns.selectedBarID == "arenaframes" then
        local nextState = not ns.arenaFrameTestMode
        ns.arenaFrameTestMode = nextState
        ns.arenaCastbarTestMode = nextState
        if ns.ApplyCustomArenaFrameLayout then
            ns.ApplyCustomArenaFrameLayout()
        end
        if ns.UpdateCustomArenaTestPreview then
            ns.UpdateCustomArenaTestPreview()
        end
        if ns.RefreshAllArenaCastbars then
            ns.RefreshAllArenaCastbars()
        end
    elseif ns.selectedBarID == "arenacastbars" then
        ns.arenaCastbarTestMode = not ns.arenaCastbarTestMode
        if ns.RefreshAllArenaCastbars then
            ns.RefreshAllArenaCastbars()
        end
    elseif ns.selectedBarID == "nameplatecastbars" then
        if ns.ToggleNameplateCastSim then
            ns.ToggleNameplateCastSim()
        end
    elseif ns.selectedBarID == "friendlyarenaframes" then
        ns.friendlyArenaFrameTestMode = not ns.friendlyArenaFrameTestMode
        if ns.UpdateCustomFriendlyArenaTestPreview then
            ns.UpdateCustomFriendlyArenaTestPreview()
        end
    elseif ns.selectedBarID == "damagemeter" then
        ns.dmTestMode = not ns.dmTestMode
        if ns.RefreshAmelieDamageMeter then
            ns.RefreshAmelieDamageMeter()
        end
    else
        ns.castbarTestMode = not ns.castbarTestMode
        if ns.UpdateCastbarTestPreview then
            ns.UpdateCastbarTestPreview()
        end
    end
    f.Refresh()
    PlaySound(850)
end)
f.CastbarTestBtn = castbarTestBtn

local resetPosBtn = CreateBluePanelButton(f, 82, 22, "Reset Pos", false)
resetPosBtn:SetPoint("LEFT", centerBtn, "RIGHT", 6, 0)
resetPosBtn:SetScript("OnClick", function()
    if ns.selectedBarID == "arenacastbars" then
        AmelieDB = AmelieDB or {}
        AmelieDB.arenaCastbarOffsetX = 0
        AmelieDB.arenaCastbarOffsetY = -2
        if ns.ApplyArenaCastbarLayout then ns.ApplyArenaCastbarLayout() end
        f.Refresh()
        PlaySound(850)
        return
    end
    local bar = Amelie[ns.selectedBarID]
    if bar and bar.config then
        local key = type(ns.selectedBarID) == "number" and ("#" .. tostring(ns.selectedBarID)) or tostring(ns.selectedBarID)
        local escapedKey = key:gsub("#", "%%#")
        local defStr = ns.DEFAULT_AMELIE_PROFILE or ""
        local rx = tonumber(defStr:match("barPositions%." .. escapedKey .. "%.#1=n:([%-%d%.]+)"))
        local ry = tonumber(defStr:match("barPositions%." .. escapedKey .. "%.#2=n:([%-%d%.]+)"))
        AmelieDB = AmelieDB or {}
        AmelieDB.barPositions = AmelieDB.barPositions or {}
        if rx and ry then
            AmelieDB.barPositions[ns.selectedBarID] = { rx, ry }
        else
            AmelieDB.barPositions[ns.selectedBarID] = nil
        end
        if ns.ApplySavedHolderPosition then
            ns.ApplySavedHolderPosition(bar, bar.config)
        end
        if Amelie_SyncAllCooldownViewers and IsCDViewerTabSelected() then
            Amelie_SyncAllCooldownViewers()
        end
        f.Refresh()
        PlaySound(850)
    end
end)

f.ResetPosBtn = resetPosBtn

local resetSizeBtn = CreateBluePanelButton(f, 108, 22, "Reset 95% / -2", false)
resetSizeBtn:SetPoint("LEFT", resetPosBtn, "RIGHT", 6, 0)
resetSizeBtn:SetScript("OnClick", function()
    AmelieDB = AmelieDB or {}
    if ns.selectedBarID == "castbar" then
        AmelieDB.castbarWidth = ns.DEFAULT_CB_WIDTH or 250
        AmelieDB.castbarHeight = ns.DEFAULT_CB_HEIGHT or 22
        AmelieDB.castbarScale = ns.DEFAULT_CB_SCALE or 100
        if ns.ApplyCastbarSkinAndSize then ns.ApplyCastbarSkinAndSize() end
    elseif ns.selectedBarID == "targetcastbar" then
        AmelieDB.targetCastbarWidth = ns.DEFAULT_TCB_WIDTH or 250
        AmelieDB.targetCastbarHeight = ns.DEFAULT_TCB_HEIGHT or 22
        AmelieDB.targetCastbarScale = ns.DEFAULT_TCB_SCALE or 100
        if ns.ApplyTargetCastbarSkinAndSize then ns.ApplyTargetCastbarSkinAndSize() end
    elseif ns.selectedBarID == "playerframe" then
        AmelieDB.playerFrameWidth = ns.DEFAULT_UF_WIDTH or 220
        AmelieDB.playerFrameHeight = ns.DEFAULT_UF_HEIGHT or 38
        if ns.ApplyUnitFrameSizes then ns.ApplyUnitFrameSizes() end
    elseif ns.selectedBarID == "targetframe" then
        AmelieDB.targetFrameWidth = ns.DEFAULT_UF_WIDTH or 220
        AmelieDB.targetFrameHeight = ns.DEFAULT_UF_HEIGHT or 38
        if ns.ApplyUnitFrameSizes then ns.ApplyUnitFrameSizes() end
    elseif ns.selectedBarID == "partyframes" then
        AmelieDB.partyCellWidth = ns.DEFAULT_PARTY_CELL_W or 120
        AmelieDB.partyCellHeight = ns.DEFAULT_PARTY_CELL_H or 38
        if ns.ApplyCustomPartyFrameLayout then ns.ApplyCustomPartyFrameLayout() end
    elseif ns.selectedBarID == "raidframes" then
        AmelieDB.raidCellWidth = ns.DEFAULT_RAID_CELL_W or 92
        AmelieDB.raidCellHeight = ns.DEFAULT_RAID_CELL_H or 32
        if ns.ApplyCustomRaidFrameLayout then ns.ApplyCustomRaidFrameLayout() end
    elseif ns.selectedBarID == "arenaframes" then
        AmelieDB.arenaCellWidth = ns.DEFAULT_ARENA_CELL_W or 140
        AmelieDB.arenaCellHeight = ns.DEFAULT_ARENA_CELL_H or 38
        AmelieDB.arenaCellGap = ns.DEFAULT_ARENA_GAP or 10
        if ns.ApplyCustomArenaFrameLayout then ns.ApplyCustomArenaFrameLayout() end
    elseif ns.selectedBarID == "arenacastbars" then
        AmelieDB.arenaCastbarWidth = ns.DEFAULT_ARENA_CAST_W or 140
        AmelieDB.arenaCastbarHeight = ns.DEFAULT_ARENA_CAST_H or 14
        if ns.ApplyArenaCastbarLayout then ns.ApplyArenaCastbarLayout() end
    elseif ns.selectedBarID == "nameplatecastbars" then
        AmelieDB.nameplateCastbarWidth = ns.DEFAULT_NP_CAST_W or 156
        AmelieDB.nameplateCastbarHeight = ns.DEFAULT_NP_CAST_H or 14
        if ns.ApplyNameplateCastbarLayout then ns.ApplyNameplateCastbarLayout() end
    elseif ns.selectedBarID == "friendlyarenaframes" then
        AmelieDB.friendlyArenaCellWidth = ns.DEFAULT_FRIENDLY_ARENA_CELL_W or 140
        AmelieDB.friendlyArenaCellHeight = ns.DEFAULT_FRIENDLY_ARENA_CELL_H or 38
        if ns.ApplyCustomFriendlyArenaFrameLayout then ns.ApplyCustomFriendlyArenaFrameLayout() end
    elseif ns.selectedBarID == "damagemeter" then
        AmelieDB.dmWidth = ns.DEFAULT_DM_WIDTH or 220
        AmelieDB.dmHeight = ns.DEFAULT_DM_HEIGHT or 136
        if ns.ApplyDamageMeterSize then ns.ApplyDamageMeterSize() end

            elseif IsCDViewerTabSelected() then
        if ns.selectedBarID == "utility" then
            AmelieDB.utilViewerScale = DEFAULT_CD_SCALE
            AmelieDB.utilViewerIconZoom = 100
            AmelieDB.cdViewerPadding = DEFAULT_CD_PADDING
        elseif ns.selectedBarID == "buffs" then
            AmelieDB.buffViewerScale = ns.DEFAULT_BUFF_SCALE or 93
            AmelieDB.buffViewerIconZoom = 100
            AmelieDB.buffViewerPadding = ns.DEFAULT_BUFF_PADDING or -4.5
        else
            AmelieDB.essViewerScale = DEFAULT_CD_SCALE
            AmelieDB.essViewerIconZoom = 100
            AmelieDB.cdViewerPadding = DEFAULT_CD_PADDING
        end

        AmelieDB.cdViewerRows = DEFAULT_CD_ROWS
        if Amelie_SyncAllCooldownViewers then Amelie_SyncAllCooldownViewers() end

    else
        AmelieDB.iconScalePercent = DEFAULT_ICON_SCALE
        AmelieDB.iconPadding = DEFAULT_ICON_PADDING
        ResizeAllAmelie()
    end
    f.Refresh()
    PlaySound(850)
end)
f.ResetSizeBtn = resetSizeBtn



local bgCheck = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    bgCheck:SetSize(24, 24)
    bgCheck:SetPoint("TOPLEFT", f, "TOPLEFT", 476, -217)
local bgLabel = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
bgLabel:SetPoint("LEFT", bgCheck, "RIGHT", 4, 0)
bgLabel:SetText("|cffffffffButton Backgrounds|r")
bgCheck:SetScript("OnClick", function(self)
AmelieDB = AmelieDB or {}
AmelieDB.hideButtonBG = not self:GetChecked()
RefreshButtonBackgrounds()
PlaySound(850)
end)
f.BGCheck = bgCheck

    local tbaBtn = CreateBluePanelButton(f, 110, 22, "Export / Import", false)
    tbaBtn:SetPoint("TOPLEFT", f, "TOPLEFT", 480, -244)
    tbaBtn:SetScript("OnClick", function()
        if ns.ToggleProfileShareWindow then
            ns.ToggleProfileShareWindow()
        end
        PlaySound(850)
    end)
    f.TBABtn = tbaBtn

local lockBtn = CreateBluePanelButton(f, 134, 24, "Lock Bars (/ui)", true)
    lockBtn:SetPoint("BOTTOM", f, "BOTTOM", 0, 12)
    lockBtn:SetScript("OnClick", function()
        if ns.nameplateCastSimMode and ns.ToggleNameplateCastSim then
            ns.ToggleNameplateCastSim()
        end
        if ns.ToggleAmelieUI then
            ns.ToggleAmelieUI()
        end
    end)

f.Refresh = function()
if not f:IsShown() then return end
local bar = Amelie[ns.selectedBarID]
if not bar and ns.selectedBarID ~= "nameplatecastbars" then return end
for id, btn in pairs(f.TabButtons) do
if id == ns.selectedBarID then
btn.isSelectedTab = true
btn:SetBackdropColor(0.20, 0.72, 0.88, 0.92)
btn:SetBackdropBorderColor(0.55, 0.98, 1.00, 1.00)
else
btn.isSelectedTab = false
btn:SetBackdropColor(unpack(btn.baseBG))
btn:SetBackdropBorderColor(unpack(btn.baseBR))
end
end
for id, b in pairs(Amelie) do
if type(b) == "table" and b.GetObjectType and b.DragOverlay then
EnsureExtraBlueOutliner(b.DragOverlay)
if id == ns.selectedBarID then
b.DragOverlay:SetBackdropColor(0.15, 0.72, 0.96, 0.34)
b.DragOverlay:SetBackdropBorderColor(0.45, 0.96, 1.00, 1.00)
b.DragOverlay.InnerOutline:SetBackdropBorderColor(0.75, 0.99, 1.00, 0.95)
b.DragOverlay.InnerOutline:Show()
for _, dot in ipairs(b.DragOverlay.CornerDots) do
dot:Show()
end
else
b.DragOverlay:SetBackdropColor(0.08, 0.45, 0.72, 0.22)
b.DragOverlay:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.70)
b.DragOverlay.InnerOutline:Hide()
for _, dot in ipairs(b.DragOverlay.CornerDots) do
dot:Hide()
end
end
end
end
local titleLabel = (bar and bar.config and bar.config.label) or (ns.selectedBarID == "nameplatecastbars" and "Nameplate Castbars" or tostring(ns.selectedBarID))
f.TitleText:SetText("|cff00ccffPositioning:|r |cffffffff" .. titleLabel .. "|r")
if IsBoxSizedTab() then
    f.SizeLbl:SetText(ns.selectedBarID:find("frame") and "|cffb8ecffFrame Width:|r" or "|cffb8ecffBar Width:|r")
    f.PadLbl:SetText(ns.selectedBarID:find("frame") and "|cffb8ecffFrame Height:|r" or "|cffb8ecffBar Height:|r")
    f.ResetSizeBtn.Label:SetText("Reset Default")
    f.CastbarTestBtn:Show()
    if ns.selectedBarID == "targetcastbar" then
        f.CastbarTestBtn.Label:SetText(ns.targetCastbarTestMode and "|cff00ff66Test Target Cast: ON|r" or "|cffffffffTest Target Cast|r")
        f.RaidDispelCheck:Hide()
        f.RaidDispelLabel:Hide()
    elseif ns.selectedBarID == "playerframe" or ns.selectedBarID == "targetframe" then
        f.CastbarTestBtn.Label:SetText(ns.unitFrameTestMode and "|cff00ff66Test Frames: ON|r" or "|cffffffffTest Unit Frames|r")
        f.RaidDispelCheck:Hide()
        f.RaidDispelLabel:Hide()
    elseif ns.selectedBarID == "partyframes" then
        f.CastbarTestBtn.Label:SetText(ns.partyFrameTestMode and "|cff00ff66Test Party: ON|r" or "|cffffffffTest Party|r")
        f.RaidDispelCheck:Hide()
        f.RaidDispelLabel:Hide()
    elseif ns.selectedBarID == "raidframes" then
        f.CastbarTestBtn.Label:SetText(ns.raidFrameTestMode and "|cff00ff66Test Raid: ON|r" or "|cffffffffTest Raid|r")
        f.RaidDispelCheck:Hide()
        f.RaidDispelLabel:Hide()
    elseif ns.selectedBarID == "arenaframes" then
        local castEnabled = (AmelieDB == nil or AmelieDB.showArenaCastBars ~= false)
        local simOn = ns.arenaFrameTestMode and (not castEnabled or ns.arenaCastbarTestMode)
        f.CastbarTestBtn.Label:SetText(simOn and "|cff00ff66Simulate Arena: ON|r" or "|cffffffffSimulate Arena|r")
        f.RaidDispelCheck:Hide()
        f.RaidDispelLabel:Hide()
        if (ns.arenaFrameTestMode or ns.arenaCastbarTestMode) and ns.ApplyCustomArenaFrameLayout then
            ns.ApplyCustomArenaFrameLayout()
        end

    elseif ns.selectedBarID == "friendlyarenaframes" then
        f.CastbarTestBtn.Label:SetText(ns.friendlyArenaFrameTestMode and "|cff00ff66Test F.Arena: ON|r" or "|cffffffffTest F.Arena|r")
        f.RaidDispelCheck:Hide()
        f.RaidDispelLabel:Hide()
    elseif ns.selectedBarID == "nameplatecastbars" then
        f.CastbarTestBtn.Label:SetText(ns.nameplateCastSimMode and "|cff00ff66Test NP Cast: ON|r" or "|cffffffffTest NP Cast|r")
        f.RaidDispelCheck:Hide()
        f.RaidDispelLabel:Hide()
    elseif ns.selectedBarID == "damagemeter" then
        f.CastbarTestBtn.Label:SetText(ns.dmTestMode and "|cff00ff66Test DPS: ON|r" or "|cffffffffTest DPS Meter|r")
        f.RaidDispelCheck:Hide()
        f.RaidDispelLabel:Hide()
    else
        f.CastbarTestBtn.Label:SetText(ns.castbarTestMode and "|cff00ff66Test Castbar: ON|r" or "|cffffffffTest Castbar|r")
        f.RaidDispelCheck:Hide()
        f.RaidDispelLabel:Hide()
    end
else
    f.SizeLbl:SetText("|cffb8ecffIcon Size %:|r")
    f.PadLbl:SetText("|cffb8ecffIcon Padding:|r")
    f.ResetSizeBtn.Label:SetText("Reset 95% / -2")
    f.CastbarTestBtn:Hide()
    f.RaidDispelCheck:Hide()
    f.RaidDispelLabel:Hide()
end

if not f.SizeEdit:HasFocus() then
    local val
    if IsBoxSizedTab() then
        val = GetCurrentBoxWidth()
    elseif IsCDViewerTabSelected() then
        val = GetCDViewerScalePercent(ns.selectedBarID)
    else
        val = GetIconScalePercent()
    end
    f.SizeEdit:SetText(FormatCleanNumber(val))
end
if not f.PadEdit:HasFocus() then
    local val
    if IsBoxSizedTab() then
        val = GetCurrentBoxHeight()
    elseif IsCDViewerTabSelected() then
        val = GetCDViewerPadding(ns.selectedBarID)
    else
        val = GetIconPadding()
    end
    f.PadEdit:SetText(FormatCleanNumber(val))
end




if ns.selectedBarID == "arenacastbars" then
    local x = (AmelieDB and tonumber(AmelieDB.arenaCastbarOffsetX)) or 0
    local y = (AmelieDB and tonumber(AmelieDB.arenaCastbarOffsetY)) or -2
    if not f.EditX:HasFocus() then f.EditX:SetText(tostring(x)) end
    if not f.EditY:HasFocus() then f.EditY:SetText(tostring(y)) end
elseif ns.selectedBarID == "nameplatecastbars" then
    local x = (AmelieDB and tonumber(AmelieDB.nameplateCastbarOffsetX)) or 0
    local y = (AmelieDB and tonumber(AmelieDB.nameplateCastbarOffsetY)) or -4
    if not f.EditX:HasFocus() then f.EditX:SetText(tostring(x)) end
    if not f.EditY:HasFocus() then f.EditY:SetText(tostring(y)) end
elseif bar then
    local x, y = GetBarCenterCoords(bar)
    if not f.EditX:HasFocus() then
        f.EditX:SetText(tostring(x))
    end
    if not f.EditY:HasFocus() then
        f.EditY:SetText(tostring(y))
    end
    if bar.config and bar.config.canHoverFade then
        f.HoverCheck:Show()
        f.HoverLabel:Show()
        f.HoverCheck:SetChecked(IsHoverFadeEnabled(bar))
    else
        f.HoverCheck:Hide()
        f.HoverLabel:Hide()
    end
    if bar.config and bar.config.canHideCompletely then
            f.HideCompleteCheck:ClearAllPoints()
            if bar.config.canHoverFade then
                f.HideCompleteCheck:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -186)
            else
                f.HideCompleteCheck:SetPoint("TOPLEFT", f, "TOPLEFT", 20, -160)
            end
f.HideCompleteCheck:Show()
f.HideCompleteLabel:Show()
if ns.selectedBarID == "bags" then
f.HideCompleteCheck:SetChecked(IsBagBarHidden())
elseif ns.selectedBarID == "pet" then
f.HideCompleteCheck:SetChecked(IsPetBarHidden())
elseif ns.selectedBarID == "stance" then
f.HideCompleteCheck:SetChecked(ns.IsStanceBarHidden and ns.IsStanceBarHidden() or false)
end
        else
            f.HideCompleteCheck:Hide()
            f.HideCompleteLabel:Hide()
        end
        if ns.selectedBarID == 4 then
            f.Bar4StanceCheck:Show()
            f.Bar4StanceLabel:Show()
            f.Bar4StanceCheck:SetChecked(AmelieDB and AmelieDB.bar4StancePaging or false)
            f.Bar4SkyCheck:Show()
            f.Bar4SkyLabel:Show()
            f.Bar4SkyCheck:SetChecked(AmelieDB and AmelieDB.bar4SkyridingPaging or false)
        else
            f.Bar4StanceCheck:Hide()
            f.Bar4StanceLabel:Hide()
            f.Bar4SkyCheck:Hide()
            f.Bar4SkyLabel:Hide()
        end
        if ns.selectedBarID == 5 then
            f.Bar5FlipCheck:Show()
            f.Bar5FlipLabel:Show()
            f.Bar5FlipCheck:SetChecked(AmelieDB and AmelieDB.bar5Horizontal or false)
        else
            f.Bar5FlipCheck:Hide()
            f.Bar5FlipLabel:Hide()
        end

                                if ns.selectedBarID == "buffs" then
            f.BuffCenterCheck:Show()
            f.BuffCenterLabel:Show()
            f.BuffCenterCheck:SetChecked(AmelieDB and AmelieDB.centerBuffGrowth == true)
            f.BuffInvertCheck:Show()
            f.BuffInvertLabel:Show()
            f.BuffInvertCheck:SetChecked(AmelieDB and AmelieDB.invertBuffGrowth or false)
            f.BuffDefaultCheck:Show()
            f.BuffDefaultLabel:Show()
            f.BuffDefaultCheck:SetChecked(AmelieDB and AmelieDB.buffDefaultPos or false)
            f.BuffPreviewBtn:Show()
            f.BuffPreviewBtn.Label:SetText(ns.buffPreviewMode and "|cff00ff66Preview Buffs: ON|r" or "|cffffffffPreview Buffs|r")
        else
            f.BuffCenterCheck:Hide()
            f.BuffCenterLabel:Hide()
            f.BuffInvertCheck:Hide()
            f.BuffInvertLabel:Hide()
            f.BuffDefaultCheck:Hide()
            f.BuffDefaultLabel:Hide()
            f.BuffPreviewBtn:Hide()
        end




                if IsCDViewerTabSelected() then
            f.SizeLbl:SetText("|cffb8ecffSize 1 (Grid) %:|r")
            f.ZoomLbl:Show()
            f.ZoomMinus:Show()
            f.ZoomEdit:Show()
            f.ZoomPlus:Show()
            if not f.ZoomEdit:HasFocus() then
                f.ZoomEdit:SetText(FormatCleanNumber(GetCDViewerIconZoomPercent(ns.selectedBarID)))
            end
            f.CDRowLbl:Show()
            f.CDRowMinus:Show()
            f.CDRowEdit:Show()
            f.CDRowPlus:Show()
            if not f.CDRowEdit:HasFocus() then
                f.CDRowEdit:SetText(tostring(GetCDViewerRows()))
            end
        else
            f.ZoomLbl:Hide()
            f.ZoomMinus:Hide()
            f.ZoomEdit:Hide()
            f.ZoomPlus:Hide()
            f.CDRowLbl:Hide()
            f.CDRowMinus:Hide()
            f.CDRowEdit:Hide()
            f.CDRowPlus:Hide()
        end


        end

    local showSimSec = (ns.selectedBarID == "nameplatecastbars")
    if f.SimCastSection then
        f.SimCastSection:SetShown(showSimSec)
    end
    f.BGCheck:SetChecked(not (AmelieDB and AmelieDB.hideButtonBG))
end

ns.posPanel = f
return f
end
ns.CreatePositionPanel = CreatePositionPanel
