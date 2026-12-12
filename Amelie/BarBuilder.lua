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
    local slot = SecureButton_GetModifiedAttribute(button, "action") or button.action or button:GetID()
    if not slot then return end

    if C_ActionBar and C_ActionBar.GetActionCooldownDuration and button.cooldown.SetCooldownFromDurationObject then
        local durationObj = C_ActionBar.GetActionCooldownDuration(slot)
        if durationObj then
            button.cooldown:SetCooldownFromDurationObject(durationObj)
        else
            button.cooldown:Clear()
        end
    elseif C_ActionBar and C_ActionBar.GetActionCooldown then
        local info = C_ActionBar.GetActionCooldown(slot)
        if info and info.startTime and info.duration and (not issecretvalue or (not issecretvalue(info.startTime) and not issecretvalue(info.duration))) then
            if info.isEnabled and info.duration > 0 then
                button.cooldown:SetCooldown(info.startTime, info.duration, info.modRate or 1)
            else
                button.cooldown:Clear()
            end
        end
    end
end

local function SafeUpdateButtonCooldown(button)
    if not button or not button.cooldown then return end
    local slot = SecureButton_GetModifiedAttribute(button, "action") or button.action or button:GetID()
    if not slot then return end

    if C_ActionBar and C_ActionBar.GetActionCooldownDuration and button.cooldown.SetCooldownFromDurationObject then
        local durationObj = C_ActionBar.GetActionCooldownDuration(slot)
        if durationObj then
            button.cooldown:SetCooldownFromDurationObject(durationObj)
        else
            button.cooldown:Clear()
        end
    elseif C_ActionBar and C_ActionBar.GetActionCooldown then
        local info = C_ActionBar.GetActionCooldown(slot)
        if info and info.startTime and info.duration and (not issecretvalue or (not issecretvalue(info.startTime) and not issecretvalue(info.duration))) then
            if info.isEnabled and info.duration > 0 then
                button.cooldown:SetCooldown(info.startTime, info.duration, info.modRate or 1)
            else
                button.cooldown:Clear()
            end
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
    holder:SetUserPlaced(true)
    holder:SetDontSavePosition(true)
    holder:EnableMouse(false)

    ApplySavedHolderPosition(holder, cfg)
    AttachDragOverlay(holder, cfg)

    for i = 1, cfg.numButtons do
        local slotID = cfg.startSlot + (i - 1)
        local btnName = "AmelieBar" .. cfg.id .. "Button" .. i
        local btn = CreateFrame("CheckButton", btnName, holder, "ActionBarButtonTemplate")
        if ActionBarButtonEventsFrame and ActionBarButtonEventsFrame.UnregisterFrame then
            ActionBarButtonEventsFrame:UnregisterFrame(btn)
        end
        if ActionBarActionEventsFrame and ActionBarActionEventsFrame.UnregisterFrame then
            ActionBarActionEventsFrame:UnregisterFrame(btn)
        end
        btn.OnActionBarSlotChanged = function() end
        btn.UpdateCooldown = SafeUpdateButtonCooldown
        btn:SetAttribute("pressAndHoldAction", GetCVarBool("ActionButtonUseKeyDown"))
        btn.UpdatePressAndHoldAction = function() end
        btn.UpdatePingAttributes = function() end
        btn:UnregisterEvent("PLAYER_ENTERING_WORLD")
        btn:UnregisterEvent("CVAR_UPDATE")
        btn:UnregisterEvent("ACTIONBAR_SLOT_CHANGED")
        btn:UnregisterEvent("ACTIONBAR_PAGE_CHANGED")
        btn:UnregisterEvent("ACTIONBAR_SLOT_CHANGED")
        btn:UnregisterEvent("ACTIONBAR_PAGE_CHANGED")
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

        btn:SetScript("PreClick", function(self)
            if InCombatLockdown() then return end
            if CursorHasItem() or GetCursorInfo() then
                local actionSlot = SecureButton_GetModifiedAttribute(self, "action") or self.action or self:GetID()
                if actionSlot then
                    PlaceAction(actionSlot)
                end
            end
        end)
        btn:SetScript("OnReceiveDrag", function(self)
            if InCombatLockdown() then return end
            local actionSlot = SecureButton_GetModifiedAttribute(self, "action") or self.action or self:GetID()
            if actionSlot and (CursorHasItem() or GetCursorInfo()) then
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
        btn.UpdateCooldown = SafeUpdateButtonCooldown
        SkinButtonCooldownViewerStyle(btn, BASE_ICON_SIZE)
        UpdateButtonHotkeyText(btn)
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
            if not InCombatLockdown() and button.Update then
                button:Update()
            end
            SafeUpdateButtonCooldown(button)
            if button.UpdateCount then
                button:UpdateCount()
            end
            button._lastUsableState = nil
            RefreshButtonUsableOnly(button)
        end

        btn:RegisterEvent("ACTIONBAR_UPDATE_USABLE")
        btn:RegisterEvent("SPELL_UPDATE_USABLE")
        btn:RegisterEvent("SPELL_UPDATE_COOLDOWN")
        btn:RegisterEvent("ACTIONBAR_UPDATE_COOLDOWN")
        btn:RegisterEvent("ACTIONBAR_UPDATE_STATE")
        btn:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
        btn:RegisterEvent("BAG_UPDATE_DELAYED")
        btn:RegisterEvent("PLAYER_MOUNT_DISPLAY_CHANGED")
        btn:RegisterEvent("PLAYER_REGEN_ENABLED")

        btn:HookScript("OnEvent", function(self, event)
            if not holder:IsShown() or holder:GetAlpha() <= 0.01 then return end
            if event == "ACTIONBAR_UPDATE_COOLDOWN" or event == "SPELL_UPDATE_COOLDOWN" then
                SafeUpdateButtonCooldown(self)
            elseif event == "ACTIONBAR_UPDATE_USABLE" or event == "SPELL_UPDATE_USABLE" then
                RefreshButtonUsableOnly(self)
            else
                ForceRefreshButtonState(self)
                if event == "PLAYER_MOUNT_DISPLAY_CHANGED" or event == "UPDATE_BONUS_ACTIONBAR" then
                    C_Timer.After(0.15, function()
                        ForceRefreshButtonState(self)
                    end)
                end
            end
        end)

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
        watcher:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
        watcher:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
        watcher:SetScript("OnEvent", function()
            for _, btn in ipairs(allAmelieButtons) do
                if not InCombatLockdown() and btn.Update then
                    btn:Update()
                end
                SafeUpdateButtonCooldown(btn)
                if btn.UpdateCount then btn:UpdateCount() end
            end
        end)
        ns._sharedSlotPageWatcher = watcher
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
