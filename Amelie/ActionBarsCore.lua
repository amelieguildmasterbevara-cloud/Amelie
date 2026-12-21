-- ActionBarsCore.lua: Action bar config, shared helpers, button skinning, resize, hotkey text, drag/fade handlers
-- (split from Amelie.lua, original lines 870-1353)
local addonName, ns = ...
-- Shared mutable state accessed as ns.<name> in this file: ToggleAmelieUI, hoveredBindButton, keybindMode, posPanel, selectedBarID, uiUnlocked

-- 9. Amelie — Borderless Action Bars (1–6), Pet/Bags/Menu, /ui & /kb
local BASE_ICON_SIZE = 50          -- Blizzard Essential Cooldown Viewer base size (80% = 40px)
ns.BASE_ICON_SIZE = BASE_ICON_SIZE
local DEFAULT_ICON_SCALE = 95      -- Default 95% Icon Size
ns.DEFAULT_ICON_SCALE = DEFAULT_ICON_SCALE
local DEFAULT_ICON_PADDING = -2    -- Default -2 Icon Padding
ns.DEFAULT_ICON_PADDING = DEFAULT_ICON_PADDING
local PET_BUTTON_SIZE = 30
ns.PET_BUTTON_SIZE = PET_BUTTON_SIZE

local BAR_CONFIGS = {
    {
        id = 1,
        shortLabel = "Bar 1",
        label = "Bar 1 (Main)",
        numButtons = 12,
        startSlot = 1,
        defaultPoint = { "CENTER", "UIParent", "CENTER", 0, 0 },
        stateDriver = "[overridebar][possessbar][shapeshift] possess; 1",
    },
    {
        id = 2,
        shortLabel = "Bar 2",
        label = "Bar 2 (Top-Left 1)",
        numButtons = 12,
        startSlot = 61,
        defaultPoint = { "CENTER", "UIParent", "CENTER", 0, 0 },
        toggleGroup = true,
    },
    {
        id = 3,
        shortLabel = "Bar 3",
        label = "Bar 3 (Bottom Toggle)",
        numButtons = 12,
        startSlot = 49,
        defaultPoint = { "CENTER", "UIParent", "CENTER", 0, 0 },
        toggleGroup = true,
    },
    {
        id = 4,
        shortLabel = "Bar 4",
        label = "Bar 4 (Top-Left 2)",
        numButtons = 12,
        startSlot = 25,
        defaultPoint = { "CENTER", "UIParent", "CENTER", 0, 0 },
        stateDriver = "[overridebar][possessbar][shapeshift] possess; 3",
        toggleGroup = true,
    },
    {
        id = 5,
        shortLabel = "Bar 5",
        label = "Bar 5 (8-Btn Vertical)",
        numButtons = 8,
        startSlot = 37,
        vertical = true,
        defaultPoint = { "CENTER", "UIParent", "CENTER", 0, 0 },
    },
    {
        id = 6,
        shortLabel = "Bar 6",
        label = "Bar 6 (3x3 Grid)",
        numButtons = 9,
        cols = 3,
        startSlot = 13,
        defaultPoint = { "CENTER", "UIParent", "CENTER", 0, 0 },
        canHoverFade = true,
    },
}

ns.BAR_CONFIGS = BAR_CONFIGS
local Amelie = {}
ns.Amelie = Amelie
local selectorOrder = { 1, 2, 3, 4, 5, 6, "pet", "stance", "bags", "menu", "lfg", "essential", "utility", "buffs", "castbar", "targetcastbar", "playerframe", "targetframe", "partyframes", "raidframes", "arenaframes", "friendlyarenaframes", "minimap", "damagemeter" }
ns.selectorOrder = selectorOrder
local allAmelieButtons = {}
ns.allAmelieButtons = allAmelieButtons
ns.uiUnlocked = false
ns.selectedBarID = 1
ns.keybindMode = false
ns.hoveredBindButton = nil
ns.posPanel = nil
ns.ToggleAmelieUI = nil

local function RoundDecimal(num, decimals)
    local mult = 10 ^ (decimals or 2)
    return math.floor((num * mult) + 0.5) / mult
end
ns.RoundDecimal = RoundDecimal

local function FormatCleanNumber(num)
    local r = RoundDecimal(num, 2)
    if r == math.floor(r) then
        return tostring(math.floor(r))
    end
    return string.format("%.2f", r):gsub("0+$", ""):gsub("%.$", "")
end
ns.FormatCleanNumber = FormatCleanNumber

local function GetIconScalePercent()
    if AmelieDB and AmelieDB.iconScalePercent ~= nil then
        return AmelieDB.iconScalePercent
    end
    return DEFAULT_ICON_SCALE
end
ns.GetIconScalePercent = GetIconScalePercent

local function GetIconPadding()
    if AmelieDB and AmelieDB.iconPadding ~= nil then
        return AmelieDB.iconPadding
    end
    return DEFAULT_ICON_PADDING
end
ns.GetIconPadding = GetIconPadding

local function IsHoverFadeEnabled(bar)
    if not bar or not bar.config or not bar.config.canHoverFade then return false end
    local id = bar.config.id
    if AmelieDB and AmelieDB.barHoverOnly and AmelieDB.barHoverOnly[id] ~= nil then
        return AmelieDB.barHoverOnly[id]
    end
    return false
end
ns.IsHoverFadeEnabled = IsHoverFadeEnabled

local function IsBagBarHidden()
    return AmelieDB and AmelieDB.hideBagBar or false
end
ns.IsBagBarHidden = IsBagBarHidden

local function IsPetBarHidden()
    return AmelieDB and AmelieDB.hidePetBar or false
end
ns.IsPetBarHidden = IsPetBarHidden

local function IsStanceBarHidden()
    return AmelieDB and AmelieDB.hideStanceBar or false
end
ns.IsStanceBarHidden = IsStanceBarHidden

local function SafeIsMouseOver(obj)
    if not obj then return false end
    local ok, over = pcall(function()
        local shown = obj:IsShown()
        if issecretvalue and issecretvalue(shown) then return false end
        if not shown then return false end
        local mo = obj:IsMouseOver()
        if issecretvalue and issecretvalue(mo) then return false end
        return mo and true or false
    end)
    return ok and over or false
end

local function IsFrameOrChildHovered(frame)
    if not frame then return false end
    if SafeIsMouseOver(frame) then return true end
    for _, child in ipairs({ frame:GetChildren() }) do
        if SafeIsMouseOver(child) then
            return true
        end
        for _, grandChild in ipairs({ child:GetChildren() }) do
            if SafeIsMouseOver(grandChild) then
                return true
            end
        end
    end
    return false
end
ns.IsFrameOrChildHovered = IsFrameOrChildHovered

local blizzardHideRetryFrame

local function ApplyBlizzardActionBarSuppression()
    local blizzardBars = {
        MainActionBar,
        MultiBarBottomLeft,
        MultiBarBottomRight,
        MultiBarRight,
        MultiBarLeft,
        MultiBar5,
        MultiBar6,
        MultiBar7,
    }

    for _, bar in ipairs(blizzardBars) do
        if bar then
            bar:SetAlpha(0)
            if not bar._AmelieHiddenHooked then
                bar._AmelieHiddenHooked = true
                hooksecurefunc(bar, "Show", function(self)
                    self:SetAlpha(0)
                    if not InCombatLockdown() then
                        self:EnableMouse(false)
                        self:Hide()
                    end
                end)
            end
            if not InCombatLockdown() then
                bar:EnableMouse(false)
                bar:Hide()
            end
        end
    end

    for i = 1, 12 do
        local blizzBtn = _G["ActionButton" .. i]
        if blizzBtn then
            blizzBtn:SetAlpha(0)
            if not InCombatLockdown() then
                blizzBtn:EnableMouse(false)
            end
        end
    end
end

local function HideBlizzardActionBarsAndArt()
    ApplyBlizzardActionBarSuppression()

    if not blizzardHideRetryFrame then
        blizzardHideRetryFrame = CreateFrame("Frame")
        blizzardHideRetryFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
        blizzardHideRetryFrame:SetScript("OnEvent", function()
            ApplyBlizzardActionBarSuppression()
        end)
    end
end

ns.HideBlizzardActionBarsAndArt = HideBlizzardActionBarsAndArt

local function GetBarCenterCoords(bar)
    local cx, cy = bar:GetCenter()
    local ux, uy = UIParent:GetCenter()
    if cx and cy and ux and uy then
        local scale = bar:GetScale() or 1
        return math.floor(((cx * scale) - ux) + 0.5), math.floor(((cy * scale) - uy) + 0.5)
    end
    return 0, 0
end
ns.GetBarCenterCoords = GetBarCenterCoords

local function SetBarCenterCoords(bar, x, y)
    if InCombatLockdown() then return end
    local scale = bar:GetScale() or 1
    x = math.floor((tonumber(x) or 0) + 0.5)
    y = math.floor((tonumber(y) or 0) + 0.5)
    bar:ClearAllPoints()
    bar:SetPoint("CENTER", UIParent, "CENTER", x / scale, y / scale)
    if bar.config and bar.config.id and bar._AmelieInitialPlaced then
        AmelieDB = AmelieDB or {}
        AmelieDB.barPositions = AmelieDB.barPositions or {}
        AmelieDB.barPositions[bar.config.id] = { x, y }
    end
    bar._AmelieInitialPlaced = true
end
ns.SetBarCenterCoords = SetBarCenterCoords

local function ApplySavedHolderPosition(holder, cfg)
    local saved = AmelieDB and AmelieDB.barPositions and AmelieDB.barPositions[cfg.id]
    if type(saved) == "table" then
        if type(saved[1]) == "number" and type(saved[2]) == "number" then
            SetBarCenterCoords(holder, saved[1], saved[2])
            return
        elseif #saved >= 5 and type(saved[4]) == "number" and type(saved[5]) == "number" then
            SetBarCenterCoords(holder, saved[4], saved[5])
            return
        end
    end
    SetBarCenterCoords(holder, cfg.defaultPoint[4], cfg.defaultPoint[5])
end
ns.ApplySavedHolderPosition = ApplySavedHolderPosition

local function RefreshButtonBackgrounds()
    local hideBG = AmelieDB and AmelieDB.hideButtonBG
    for _, btn in ipairs(allAmelieButtons) do
        if btn.AmelieBG then
            if hideBG then
                btn.AmelieBG:Hide()
            else
                btn.AmelieBG:Show()
            end
        end
    end
end
ns.RefreshButtonBackgrounds = RefreshButtonBackgrounds

local function SkinButtonCooldownViewerStyle(btn, size)
    btn:SetSize(size, size)
    local texturesToHide = {
        "NormalTexture",
        "Border",
        "FloatingBG",
        "SlotBackground",
        "SlotArt",
        "IconBorder",
        "NewActionTexture",
        "SpellHighlightTexture",
        "AutoCastable",
    }
    for _, key in ipairs(texturesToHide) do
        local tex = btn[key]
        if tex then
            tex:SetAlpha(0)
            if tex.Hide then tex:Hide() end
        end
    end

    local overlaysToHide = {
        "ProfessionQualityOverlayFrame",
        "ItemContextOverlay",
        "QualityOverlay",
        "IconOverlay",
        "IconOverlay2",
    }
    for _, key in ipairs(overlaysToHide) do
        local ov = btn[key]
        if ov then
            if ov.SetAlpha then ov:SetAlpha(0) end
            if ov.Hide then ov:Hide() end
            if not ov._amelieHiddenHooked and hooksecurefunc then
                ov._amelieHiddenHooked = true
                hooksecurefunc(ov, "Show", function(self)
                    if self.SetAlpha then self:SetAlpha(0) end
                    if self.Hide then self:Hide() end
                end)
            end
        end
    end

    local norm = btn:GetNormalTexture()
    if norm then
        norm:SetAlpha(0)
        norm:SetTexture(nil)
    end
    if btn.SetNormalTexture then
        btn:SetNormalTexture("")
    end

    if not btn.AmelieOutlineHooked then
        if btn.SetNormalTexture then
            hooksecurefunc(btn, "SetNormalTexture", function(self)
local nt = self:GetNormalTexture()
if nt then
nt:SetAlpha(0)
nt:Hide()
end
end)
end
if btn.IconBorder then
hooksecurefunc(btn.IconBorder, "Show", function(self)
self:Hide()
end)
end
btn.AmelieOutlineHooked = true
end
local hl = btn:GetHighlightTexture()
if hl then
hl:SetColorTexture(1, 1, 1, 0.16)
hl:SetAllPoints(btn)
end
local pushed = btn:GetPushedTexture()
if pushed then
pushed:SetColorTexture(0, 0, 0, 0.25)
pushed:SetAllPoints(btn)
end
local checked = btn:GetCheckedTexture()
if checked then
checked:SetColorTexture(0.25, 0.80, 1.0, 0.28)
checked:SetAllPoints(btn)
end
if btn.icon then
btn.icon:ClearAllPoints()
btn.icon:SetAllPoints(btn)
btn.icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
btn.icon:SetVertexColor(1, 1, 1, 1)
if btn.IconMask and btn.icon.RemoveMaskTexture then
btn.icon:RemoveMaskTexture(btn.IconMask)
btn.IconMask:Hide()
end
if not btn.AmelieCDMAsk and btn.CreateMaskTexture and btn.icon.AddMaskTexture then
local mask = btn:CreateMaskTexture()
mask:SetAllPoints(btn.icon)
if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("UI-HUD-CoolDownManager-Mask") then
mask:SetAtlas("UI-HUD-CoolDownManager-Mask")
else
mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMaskSmall", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
end
btn.icon:AddMaskTexture(mask)
btn.AmelieCDMAsk = mask
end
end
if not btn.AmelieBG then
local bg = btn:CreateTexture(nil, "BACKGROUND")
bg:SetAllPoints(btn)
bg:SetColorTexture(0.06, 0.07, 0.09, 0.42)
if btn.AmelieCDMAsk and bg.AddMaskTexture then
bg:AddMaskTexture(btn.AmelieCDMAsk)
end
btn.AmelieBG = bg
end
if AmelieDB and AmelieDB.hideButtonBG then
btn.AmelieBG:Hide()
else
btn.AmelieBG:Show()
end
if btn.cooldown then
btn.cooldown:ClearAllPoints()
btn.cooldown:SetAllPoints(btn)
if btn.cooldown.SetSwipeTexture and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("UI-HUD-CoolDownManager-Mask") then
btn.cooldown:SetSwipeTexture("Interface\\HUD\\UI-HUD-CoolDownManager-Mask")
end
end
if btn.HotKey then
btn.HotKey:ClearAllPoints()
btn.HotKey:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -2, -2)
btn.HotKey:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
end
if btn.Count then
btn.Count:ClearAllPoints()
btn.Count:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
btn.Count:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
end
end
ns.SkinButtonCooldownViewerStyle = SkinButtonCooldownViewerStyle
local function ApplyBar5Orientation()
    local bar5 = Amelie[5]
    if not bar5 or InCombatLockdown() then return end

    local isHoriz = AmelieDB and AmelieDB.bar5Horizontal and true or false
    local padding = GetIconPadding()
    local num = #bar5.buttons
    if num == 0 then return end

    for i, btn in ipairs(bar5.buttons) do
        btn:SetSize(BASE_ICON_SIZE, BASE_ICON_SIZE)
        btn:ClearAllPoints()
        if isHoriz then
            btn:SetPoint("LEFT", bar5, "LEFT", (i - 1) * (BASE_ICON_SIZE + padding), 0)
        else
            btn:SetPoint("TOP", bar5, "TOP", 0, -(i - 1) * (BASE_ICON_SIZE + padding))
        end
    end

    if isHoriz then
        local w = (num * BASE_ICON_SIZE) + ((num - 1) * padding)
        bar5:SetSize(w, BASE_ICON_SIZE)
    else
        local h = (num * BASE_ICON_SIZE) + ((num - 1) * padding)
        bar5:SetSize(BASE_ICON_SIZE, h)
    end

    if bar5.config then
        ApplySavedHolderPosition(bar5, bar5.config)
    end
end
ns.ApplyBar5Orientation = ApplyBar5Orientation

local function ResizeAllAmelie()
    if InCombatLockdown() then return end
    local scale = GetIconScalePercent() / 100
    local padding = GetIconPadding()
    for _, bar in pairs(Amelie) do
        local cfg = bar.config
        if cfg and not cfg.isBlizzMover and cfg.id ~= "pet" and bar.buttons then
            local saved = AmelieDB and AmelieDB.barPositions and AmelieDB.barPositions[cfg.id]
            local x, y
            if type(saved) == "table" and type(saved[1]) == "number" and type(saved[2]) == "number" then
                x, y = saved[1], saved[2]
            elseif saved and saved.x ~= nil and saved.y ~= nil then
                x, y = saved.x, saved.y
            else
                x, y = GetBarCenterCoords(bar)
            end
local cols = cfg.cols or (cfg.vertical and 1 or cfg.numButtons)
    if cfg.id == 5 and AmelieDB and AmelieDB.bar5Horizontal then
        cols = cfg.numButtons
    end
    local rows = math.ceil(cfg.numButtons / cols)
local totalWidth = (cols * BASE_ICON_SIZE) + ((cols - 1) * padding)
local totalHeight = (rows * BASE_ICON_SIZE) + ((rows - 1) * padding)
bar:SetScale(scale)
bar:SetSize(totalWidth, totalHeight)
for i = 1, cfg.numButtons do
local btn = bar.buttons[i]
if btn then
btn:SetSize(BASE_ICON_SIZE, BASE_ICON_SIZE)
btn:ClearAllPoints()
local row = math.floor((i - 1) / cols)
            local col = (i - 1) % cols
            btn:SetPoint("TOPLEFT", bar, "TOPLEFT", col * (BASE_ICON_SIZE + padding), -(row * (BASE_ICON_SIZE + padding)))
        end
        SetBarCenterCoords(bar, x, y)
        end
    end
	end
    if Amelie_SyncAllCooldownViewers then
        Amelie_SyncAllCooldownViewers()
    end
end
ns.ResizeAllAmelie = ResizeAllAmelie

local function UpdateButtonHotkeyText(btn)
if not btn or not btn.HotKey or not btn.bindCommand then return end
local key1 = GetBindingKey(btn.bindCommand)
if key1 then
local short = GetBindingText(key1, true)
short = short:gsub("SHIFT%-", "S-"):gsub("CTRL%-", "C-"):gsub("ALT%-", "A-"):gsub("BUTTON", "M"):gsub("MOUSEWHEELUP", "MWU"):gsub("MOUSEWHEELDOWN", "MWD")
btn.HotKey:SetText(short)
btn.HotKey:Show()
else
btn.HotKey:SetText("")
end
end
ns.UpdateButtonHotkeyText = UpdateButtonHotkeyText
local function RefreshAllHotkeyTexts()
for _, btn in ipairs(allAmelieButtons) do
UpdateButtonHotkeyText(btn)
end
end
ns.RefreshAllHotkeyTexts = RefreshAllHotkeyTexts
local function AttachDragOverlay(holder, cfg)
local dragOverlay = CreateFrame("Frame", nil, holder, "BackdropTemplate")
dragOverlay:SetAllPoints(holder)
dragOverlay:SetFrameStrata("HIGH")
dragOverlay:SetFrameLevel(115)
dragOverlay:SetBackdrop({
bgFile = "Interface\\Buttons\\WHITE8X8",
edgeFile = "Interface\\Buttons\\WHITE8X8",
edgeSize = 1,
})
dragOverlay:SetBackdropColor(0.0, 0.65, 1.0, 0.35)
dragOverlay:SetBackdropBorderColor(0.2, 0.85, 1.0, 1.0)
dragOverlay:EnableMouse(false)
dragOverlay:RegisterForDrag("LeftButton")
dragOverlay:SetScript("OnMouseDown", function()
ns.selectedBarID = cfg.id
if ns.posPanel and ns.posPanel:IsShown() then
ns.posPanel.Refresh()
end
end)
dragOverlay:SetScript("OnDragStart", function()
if not InCombatLockdown() then
ns.selectedBarID = cfg.id
if ns.posPanel and ns.posPanel:IsShown() then
ns.posPanel.Refresh()
end
holder:StartMoving()
end
end)
dragOverlay:SetScript("OnDragStop", function()
holder:StopMovingOrSizing()
local x, y = GetBarCenterCoords(holder)
SetBarCenterCoords(holder, x, y)
if ns.posPanel and ns.posPanel:IsShown() then
ns.posPanel.Refresh()
end
end)
local dragText = dragOverlay:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
dragText:SetPoint("CENTER", dragOverlay, "CENTER", 0, 0)
dragText:SetText("|cffffffff" .. cfg.label .. "|r")
dragOverlay:Hide()
holder.DragOverlay = dragOverlay
end
ns.AttachDragOverlay = AttachDragOverlay
local function AttachHoverFadeHandlers(holder)
    holder:EnableMouse(false)
    if not holder.config or not holder.config.canHoverFade then return end
    local fadeElapsed = 0
    holder:SetScript("OnUpdate", function(self, elapsed)
        fadeElapsed = fadeElapsed + elapsed
        if fadeElapsed < 0.05 then return end
        fadeElapsed = 0

        if ns.uiUnlocked or ns.keybindMode or not IsHoverFadeEnabled(self) then
            if self:GetAlpha() ~= 1 then
                self:SetAlpha(1)
            end
            return
        end

        local targetAlpha = IsFrameOrChildHovered(self) and 1 or 0
        if self:GetAlpha() ~= targetAlpha then
            self:SetAlpha(targetAlpha)
        end
    end)

    if IsHoverFadeEnabled(holder) then
        holder:SetAlpha(0)
    end
end
ns.AttachHoverFadeHandlers = AttachHoverFadeHandlers
