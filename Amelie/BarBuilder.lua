-- BarBuilder.lua: Bar 4 page driver, button cooldown safety and CreateAmelieBar
-- (split from Amelie.lua, original lines 2970-3307)
local addonName, ns = ...

-- Shared from earlier files (see ns exports)
local BASE_ICON_SIZE = ns.BASE_ICON_SIZE
local Amelie = ns.Amelie
local allAmelieButtons = ns.allAmelieButtons
local GetIconScalePercent = ns.GetIconScalePercent
local GetIconPadding = ns.GetIconPadding
local IsHoverFadeEnabled = ns.IsHoverFadeEnabled
local IsFrameOrChildHovered = ns.IsFrameOrChildHovered
local ApplySavedHolderPosition = ns.ApplySavedHolderPosition
local SkinButtonCooldownViewerStyle = ns.SkinButtonCooldownViewerStyle
local UpdateButtonHotkeyText = ns.UpdateButtonHotkeyText
local AttachDragOverlay = ns.AttachDragOverlay
local AttachHoverFadeHandlers = ns.AttachHoverFadeHandlers
-- Shared mutable state accessed as ns.<name> in this file: AttachKeybindOverlayToButton, Amelie_ApplyBar4PageDriver, keybindMode, uiUnlocked

local function ApplyBar4PageDriver(bar4)
    if not bar4 or InCombatLockdown() then return end
    local sky = AmelieDB and AmelieDB.bar4SkyridingPaging and true or false
    local stance = AmelieDB and AmelieDB.bar4StancePaging and true or false

    bar4:SetAttribute("enableSkyriding", sky)
    bar4:SetAttribute("enableStance", stance)

    local conds = {}
    if sky then
        table.insert(conds, "[bonusbar:5] skyriding")
    end
    if stance then
        table.insert(conds, "[shapeshift][bonusbar:1][bonusbar:2][bonusbar:3][bonusbar:4] possess")
    end
    table.insert(conds, "[overridebar][possessbar] possess")
    table.insert(conds, "3")

    RegisterStateDriver(bar4, "page", table.concat(conds, "; "))
end
ns.Amelie_ApplyBar4PageDriver = ApplyBar4PageDriver


local function SafeUpdateButtonCooldown(button)
    if not button or not button.cooldown then return end

    local slot = SecureButton_GetModifiedAttribute(button, "action")
        or button.action
        or button:GetID()

    if not slot then return end

    if C_ActionBar
        and C_ActionBar.GetActionCooldownDuration
        and button.cooldown.SetCooldownFromDurationObject then

        local durationObj = C_ActionBar.GetActionCooldownDuration(slot)

        if durationObj then
            pcall(
                button.cooldown.SetCooldownFromDurationObject,
                button.cooldown,
                durationObj
            )
        end
    end
end

local function CreateAmelieBar(cfg)
    local scale = GetIconScalePercent() / 100
    local padding = GetIconPadding()
    local cols = cfg.cols or (cfg.vertical and 1 or cfg.numButtons)
if cfg.id == 5 and AmelieDB and AmelieDB.bar5Horizontal then
    cols = cfg.numButtons
end
    local rows = math.ceil(cfg.numButtons / cols)
    local totalWidth = (cols * BASE_ICON_SIZE) + ((cols - 1) * padding)
    local totalHeight = (rows * BASE_ICON_SIZE) + ((rows - 1) * padding)

    local holder = CreateFrame("Frame", "AmelieBar" .. cfg.id, UIParent, "SecureHandlerStateTemplate")
    holder.config = cfg
    holder.buttons = {}
    holder:SetScale(scale)
    holder:SetSize(totalWidth, totalHeight)
    holder:SetFrameStrata("LOW")
    holder:SetFrameLevel(10)
    holder:SetClampedToScreen(false)
        holder:SetMovable(true)
    holder:SetDontSavePosition(true)

    holder:EnableMouse(false)

    ApplySavedHolderPosition(holder, cfg)
    AttachDragOverlay(holder, cfg)

    for i = 1, cfg.numButtons do
        local slotID = cfg.startSlot + (i - 1)
        local btnName = "AmelieBar" .. cfg.id .. "Button" .. i
        local btn = CreateFrame("CheckButton", btnName, holder, "ActionBarButtonTemplate")
        btn:SetAttribute("pressAndHoldAction", GetCVarBool("ActionButtonUseKeyDown"))
        btn:SetID(cfg.stateDriver and i or slotID)
        btn:SetAttribute("type", "action")
        btn:SetAttribute("action", slotID)
        if not cfg.stateDriver then
            btn:SetAttribute("actionpage", 1)
        end
        btn:SetAttribute("useparent-actionpage", cfg.stateDriver and true or false)

        if btn.Border then
            btn.Border:SetAlpha(0)
            btn.Border:Hide()
            hooksecurefunc(btn.Border, "Show", function(self)
                self:SetAlpha(0)
                self:Hide()
            end)
        end

        for _, flyoutPart in ipairs({ btn.FlyoutArrowContainer, btn.FlyoutBorderShadow }) do
            if flyoutPart then
                flyoutPart:SetAlpha(0)
                flyoutPart:Hide()
                hooksecurefunc(flyoutPart, "Show", function(self)
                    self:SetAlpha(0)
                    self:Hide()
                end)
            end
        end
        btn:SetFrameStrata("LOW")
        btn:SetFrameLevel(15)
        btn:EnableMouse(true)
        btn:RegisterForClicks("AnyUp", "AnyDown")
        local row = math.floor((i - 1) / cols)
        local col = (i - 1) % cols
        btn:SetPoint("TOPLEFT", holder, "TOPLEFT", col * (BASE_ICON_SIZE + padding), -(row * (BASE_ICON_SIZE + padding)))
        btn:RegisterForDrag("LeftButton")

btn:SetScript("PreClick", function(self, button, down)
            if InCombatLockdown() then return end
            if button == "LeftButton" and down ~= false and (CursorHasItem() or GetCursorInfo()) then
                local actionSlot = SecureButton_GetModifiedAttribute(self, "action") or self.action or self:GetID()
                if actionSlot and GetActionInfo and GetActionInfo(actionSlot) then
                    self:SetAttribute("type", nil)
                    self._amelieBlockedOccupiedDrop = true
                end
            end
        end)

        btn:SetScript("PostClick", function(self)
            if self._amelieBlockedOccupiedDrop and not InCombatLockdown() then
                self._amelieBlockedOccupiedDrop = nil
                self:SetAttribute("type", "action")
            end
        end)
        btn:SetScript("OnReceiveDrag", function(self)
            if InCombatLockdown() then return end
            local actionSlot = SecureButton_GetModifiedAttribute(self, "action") or self.action or self:GetID()
            if not actionSlot or not (CursorHasItem() or GetCursorInfo()) then return end
            local actionType = GetActionInfo and GetActionInfo(actionSlot)
            if not actionType then
                PlaceAction(actionSlot)
            end
        end)
        btn:SetScript("OnDragStart", function(self)
            if InCombatLockdown() then return end
            local lockBars = GetCVarBool("lockActionBars")
            if not lockBars or IsModifiedClick("PICKUPACTION") then
                local actionSlot = SecureButton_GetModifiedAttribute(self, "action") or self.action or self:GetID()
                if actionSlot then
                    PickupAction(actionSlot)
                end
            end
        end)
        btn.bindCommand = "CLICK " .. btnName .. ":LeftButton"
        btn.barID = cfg.id
        btn.buttonIndex = i
        SkinButtonCooldownViewerStyle(btn, BASE_ICON_SIZE)

        local function ApplyButtonHoverLabels(button)
            if button.HotKey then
                if ns.keybindMode and button.HotKey:GetText() and button.HotKey:GetText() ~= "" then
                    button.HotKey:SetAlpha(1)
                    button.HotKey:Show()
                else
                    button.HotKey:SetAlpha(0)
                    button.HotKey:Hide()
                end
            end
            if button.Name then
                button.Name:SetText("")
                button.Name:SetAlpha(0)
                button.Name:Hide()
            end
        end
        ns.SetButtonTextHoverState = ApplyButtonHoverLabels

        if btn.UpdateAction then
            hooksecurefunc(btn, "UpdateAction", function(self)
                ApplyButtonHoverLabels(self)
            end)
        end

        UpdateButtonHotkeyText(btn)
        ApplyButtonHoverLabels(btn)
        ns.AttachKeybindOverlayToButton(btn)

                local function RefreshButtonUsableOnly(button)
            local slot = SecureButton_GetModifiedAttribute(button, "action") or button.action or button:GetID()
            if slot and button.icon and C_ActionBar and C_ActionBar.IsUsableAction then
                local isUsable, notEnoughMana = C_ActionBar.IsUsableAction(slot)
                local state = isUsable and 1 or (notEnoughMana and 2 or 3)
                if button._lastUsableState ~= state then
                    button._lastUsableState = state
                    if state == 1 then
                        button.icon:SetVertexColor(1.0, 1.0, 1.0)
                    elseif state == 2 then
                        button.icon:SetVertexColor(0.5, 0.5, 1.0)
                    else
                        button.icon:SetVertexColor(0.4, 0.4, 0.4)
                    end
                end
            end
        end

        
local function ForceRefreshButtonState(button)
    SafeUpdateButtonCooldown(button)

    if button.Count then
        local hideCounts = (AmelieDB == nil or AmelieDB.hideStackCounts ~= false)
        button._amelieAllowCount = not hideCounts
        if hideCounts then
            button.Count:SetText("")
            button.Count:SetAlpha(0)
            button.Count:Hide()
        else
            button.Count:SetAlpha(1)
            button.Count:Show()
            if button.UpdateCount then
                pcall(button.UpdateCount, button)
            end
        end
    end

    button._lastUsableState = nil
    RefreshButtonUsableOnly(button)
end


        ForceRefreshButtonState(btn)


        holder:SetFrameRef("btn" .. i, btn)
        holder.buttons[i] = btn
        table.insert(allAmelieButtons, btn)
    end

    if cfg.canHoverFade then
        AttachHoverFadeHandlers(holder)
    end

     if cfg.stateDriver then
        local fallbackPage = (cfg.id == 4) and "3" or "1"
        holder:SetAttribute("barId", cfg.id)
        holder:SetAttribute("defaultPage", tonumber(fallbackPage))
        holder:SetAttribute("enableStance", (cfg.id == 4) and (AmelieDB and AmelieDB.bar4StancePaging and true or false) or false)
        holder:SetAttribute("enableSkyriding", (cfg.id == 4) and (AmelieDB and AmelieDB.bar4SkyridingPaging and true or false) or false)

        holder:SetAttribute("_onstate-page", [[
            local defaultPage = self:GetAttribute("defaultPage") or 1
            if newstate == "skyriding" then
                if self:GetAttribute("enableSkyriding") then
                    newstate = 11
                else
                    newstate = defaultPage
                end
            elseif newstate == "possess" then
                if HasVehicleActionBar() then
                    newstate = GetVehicleBarIndex()
                elseif HasOverrideActionBar() then
                    newstate = GetOverrideBarIndex()
                elseif HasTempShapeshiftActionBar() then
                    newstate = GetTempShapeshiftBarIndex()
                elseif GetBonusBarOffset() > 0 then
                    local offset = GetBonusBarOffset()
                    if offset == 5 then
                        newstate = self:GetAttribute("enableSkyriding") and 11 or defaultPage
                    elseif self:GetAttribute("enableStance") then
                        newstate = 6 + offset
                    else
                        newstate = defaultPage
                    end
                else
                    newstate = defaultPage
                end
            end
            self:SetAttribute("actionpage", newstate)
            for i = 1, 12 do
                local btn = self:GetFrameRef("btn" .. i)
                if btn then
                    btn:SetAttribute("actionpage", newstate)
                    btn:SetAttribute("action", ((newstate - 1) * 12) + i)
                end
            end
        ]])

        if cfg.id == 4 then
            ApplyBar4PageDriver(holder)
        else
            RegisterStateDriver(holder, "page", "[overridebar][possessbar][vehicleui] possess; 1")
        end
    end


    if cfg.toggleGroup and AmelieDB and AmelieDB.hideToggleBars then
        holder:Hide()
    end

    Amelie[cfg.id] = holder

    if not ns._sharedSlotPageWatcher then
        local watcher = CreateFrame("Frame")
        watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
        watcher:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
        watcher:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
        watcher:RegisterEvent("ACTIONBAR_UPDATE_COOLDOWN")
        watcher:RegisterEvent("SPELL_UPDATE_COOLDOWN")
        watcher:RegisterEvent("ACTIONBAR_UPDATE_USABLE")
        watcher:RegisterEvent("SPELL_UPDATE_USABLE")
        watcher:RegisterEvent("BAG_UPDATE_DELAYED")
        watcher:RegisterEvent("PLAYER_REGEN_ENABLED")

        local function RefreshButtonCountSafe(btn)
            if not btn or not btn.Count then return end
            local hideCounts = (AmelieDB == nil or AmelieDB.hideStackCounts ~= false)
            local slot = SecureButton_GetModifiedAttribute(btn, "action") or btn.action or btn:GetID()
            local actionType = slot and GetActionInfo and GetActionInfo(slot)

            if hideCounts or not actionType then
                btn._amelieAllowCount = false
                btn.Count:SetText("")
                btn.Count:SetAlpha(0)
                btn.Count:Hide()
            else
                btn._amelieAllowCount = true
                if btn.UpdateCount then
                    pcall(btn.UpdateCount, btn)
                end
                local txt = btn.Count:GetText()
                local isSecret = issecretvalue and issecretvalue(txt)
                if isSecret then
                    btn.Count:SetAlpha(1)
                    btn.Count:Show()
                elseif txt and txt ~= "" then
                    btn.Count:SetAlpha(1)
                    btn.Count:Show()
                else
                    btn.Count:SetAlpha(0)
                    btn.Count:Hide()
                end
            end

            if not btn._amelieCountHooked then
                btn._amelieCountHooked = true
                hooksecurefunc(btn.Count, "Show", function(self)
                    if btn._amelieAllowCount then
                        self:SetAlpha(1)
                        return
                    end
                    self:SetText("")
                    self:SetAlpha(0)
                    self:Hide()
                end)
            end
        end

        local function HideButtonQualityOverlays(btn)
            if not btn then return end
            for _, key in ipairs({ "ProfessionQualityOverlayFrame", "ItemContextOverlay", "QualityOverlay", "IconOverlay", "IconOverlay2" }) do
                local ov = btn[key]
                if ov then
                    if ov.SetAlpha then ov:SetAlpha(0) end
                    if ov.Hide then ov:Hide() end
                end
            end
            for _, child in ipairs({ btn:GetChildren() }) do
                local name = child.GetName and child:GetName()
                if name and (name:find("Quality") or name:find("ProfessionQuality")) then
                    child:SetAlpha(0)
                    child:Hide()
                end
            end
        end

        watcher:SetScript("OnEvent", function(_, event)
            for _, btn in ipairs(allAmelieButtons) do
                if event == "ACTIONBAR_UPDATE_COOLDOWN" or event == "SPELL_UPDATE_COOLDOWN" then
                    SafeUpdateButtonCooldown(btn)
                elseif event == "BAG_UPDATE_DELAYED" or event == "ACTIONBAR_UPDATE_USABLE" then
                    RefreshButtonCountSafe(btn)
                elseif event == "PLAYER_ENTERING_WORLD"
                    or event == "ACTIONBAR_SLOT_CHANGED"
                    or event == "ACTIONBAR_PAGE_CHANGED"
                    or event == "PLAYER_REGEN_ENABLED" then
                    if btn.UpdateAction then
                        btn:UpdateAction()
                    end
                    SafeUpdateButtonCooldown(btn)
                    RefreshButtonCountSafe(btn)
                    HideButtonQualityOverlays(btn)
                end
            end
        end)

        ns.RefreshAllActionButtonCounts = function()
            for _, btn in ipairs(allAmelieButtons) do
                if btn and btn.Count then
                    RefreshButtonCountSafe(btn)
                    if not (AmelieDB == nil or AmelieDB.hideStackCounts ~= false) and btn.UpdateCount then
                        pcall(btn.UpdateCount, btn)
                    end
                end
            end
        end

        ns._sharedSlotPageWatcher = watcher
    end

    ns.RefreshAllActionButtonCounts = function()
        local hideCounts = (AmelieDB == nil or AmelieDB.hideStackCounts ~= false)
        for _, btn in ipairs(allAmelieButtons) do
            if btn and btn.Count then
                local slot = SecureButton_GetModifiedAttribute(btn, "action") or btn.action or btn:GetID()
                local actionType = slot and GetActionInfo and GetActionInfo(slot)

                if hideCounts or not actionType then
                    btn._amelieAllowCount = false
                    btn.Count:SetText("")
                    btn.Count:SetAlpha(0)
                    btn.Count:Hide()
                else
                    btn._amelieAllowCount = true
                    if btn.UpdateAction then
                        pcall(btn.UpdateAction, btn)
                    end
                    if btn.UpdateCount then
                        pcall(btn.UpdateCount, btn)
                    end
                    local txt = btn.Count:GetText()
                    local isSecret = issecretvalue and issecretvalue(txt)
                    if isSecret then
                        btn.Count:SetAlpha(1)
                        btn.Count:Show()
                    elseif txt and txt ~= "" then
                        btn.Count:SetAlpha(1)
                        btn.Count:Show()
                    else
                        btn.Count:SetAlpha(0)
                        btn.Count:Hide()
                    end
                end
            end
        end
    end

    return holder
end
ns.CreateAmelieBar = CreateAmelieBar

-- Shift-Click /dmtoggle toggles Bars 2, 3, 4, and 6 (Bar 5 stays visible)
Amelie_ToggleActionBars = function()
    if InCombatLockdown() then
        print("|cffff0000Cannot toggle action bars while in combat!|r")
        return
    end
    AmelieDB = AmelieDB or {}
    AmelieDB.hideToggleBars = not AmelieDB.hideToggleBars
    local isVisible = not AmelieDB.hideToggleBars
    for _, id in ipairs({ 2, 3, 4 }) do
        local bar = Amelie[id]
        if bar then
            if isVisible then
                bar:Show()
                if IsHoverFadeEnabled(bar) and not ns.uiUnlocked and not ns.keybindMode then
                    bar:SetAlpha(IsFrameOrChildHovered(bar) and 1 or 0)
                else
                    bar:SetAlpha(1)
                end
            else
                bar:Hide()
            end
        end
    end   
end
