-- Keybinds.lua: Hover keybind system (/kb) for keyboard, mouse buttons and mouse wheel
-- (split from Amelie.lua, original lines 3308-3546)
local addonName, ns = ...

-- Shared from earlier files (see ns exports)
local Amelie = ns.Amelie
local allAmelieButtons = ns.allAmelieButtons
local IsHoverFadeEnabled = ns.IsHoverFadeEnabled
local IsBagBarHidden = ns.IsBagBarHidden
local IsFrameOrChildHovered = ns.IsFrameOrChildHovered
local UpdateButtonHotkeyText = ns.UpdateButtonHotkeyText
local RefreshAllHotkeyTexts = ns.RefreshAllHotkeyTexts
local ApplyPetBarStateDriver = ns.ApplyPetBarStateDriver
local CreateBluePanelButton = ns.CreateBluePanelButton
local CreatePositionPanel = ns.CreatePositionPanel
-- Shared mutable state accessed as ns.<name> in this file: AttachKeybindOverlayToButton, ToggleAmelieUI, buffTestCount, hoveredBindButton, keybindMode, uiUnlocked

-- ============================================================================
-- Hover Keybind System (/kb) — Supports Keyboard, Mouse Buttons & Mouse Wheel
-- ============================================================================
local kbFrame = CreateFrame("Frame", "AmelieKeybindCatcher", UIParent, "BackdropTemplate")
kbFrame:SetSize(510, 82)
kbFrame:SetPoint("TOP", UIParent, "TOP", 0, -110)
kbFrame:SetFrameStrata("DIALOG")
kbFrame:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    edgeSize = 1,
})
kbFrame:SetBackdropColor(0.05, 0.08, 0.12, 0.58)
kbFrame:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.85)
kbFrame:EnableKeyboard(true)
kbFrame:EnableMouseWheel(true)
kbFrame:SetPropagateKeyboardInput(false)
kbFrame:Hide()

local kbTopAccent = kbFrame:CreateTexture(nil, "ARTWORK")
kbTopAccent:SetHeight(2)
kbTopAccent:SetPoint("TOPLEFT", kbFrame, "TOPLEFT", 1, -1)
kbTopAccent:SetPoint("TOPRIGHT", kbFrame, "TOPRIGHT", -1, -1)
kbTopAccent:SetColorTexture(0.28, 0.88, 0.94, 0.95)

local kbText = kbFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
kbText:SetPoint("TOP", kbFrame, "TOP", 0, -12)
kbText:SetText("|cff00ccff[Hover Keybind Mode]|r |cffffffffHover a button & press any key or mouse button\n(|r|cff47e0f0ESC|r |cffffffffto unbind)|r")

local kbDoneBtn = CreateBluePanelButton(kbFrame, 130, 22, "Save & Exit (/kb)", true)
kbDoneBtn:SetPoint("BOTTOM", kbFrame, "BOTTOM", 0, 10)

local function ProcessHoverBindInput(key)
    if not ns.keybindMode or not ns.hoveredBindButton then return end
    if key == "LSHIFT" or key == "RSHIFT" or key == "LCTRL" or key == "RCTRL" or key == "LALT" or key == "RALT" then
        return
    end
    if (key == "LeftButton" or key == "RightButton") and not IsShiftKeyDown() and not IsControlKeyDown() and not IsAltKeyDown() then
        return
    end
    if key == "ESCAPE" then
        local existing1, existing2 = GetBindingKey(ns.hoveredBindButton.bindCommand)
        if existing1 then SetBinding(existing1) end
        if existing2 then SetBinding(existing2) end
        UpdateButtonHotkeyText(ns.hoveredBindButton)
        print("|cff00ccff[Keybinds]|r Cleared keybind for |cffffffffBar " .. ns.hoveredBindButton.barID .. " Button " .. ns.hoveredBindButton.buttonIndex .. "|r.")
        return
    end

    local bindKey = key
    if key == "MiddleButton" then
        bindKey = "BUTTON3"
    elseif key == "Button4" then
        bindKey = "BUTTON4"
    elseif key == "Button5" then
        bindKey = "BUTTON5"
    elseif key == "LeftButton" then
        bindKey = "BUTTON1"
    elseif key == "RightButton" then
        bindKey = "BUTTON2"
    end

    local combo = ""
    if IsShiftKeyDown() then combo = combo .. "SHIFT-" end
    if IsControlKeyDown() then combo = combo .. "CTRL-" end
    if IsAltKeyDown() then combo = combo .. "ALT-" end
    combo = combo .. bindKey

    SetBinding(combo, ns.hoveredBindButton.bindCommand)
    UpdateButtonHotkeyText(ns.hoveredBindButton)
    print("|cff00ccff[Keybinds]|r Bound |cffffffff" .. combo .. "|r to |cffffffffBar " .. ns.hoveredBindButton.barID .. " Button " .. ns.hoveredBindButton.buttonIndex .. "|r.")
    PlaySound(850)
end

ns.AttachKeybindOverlayToButton = function(btn)
    local overlay = CreateFrame("Frame", nil, btn, "BackdropTemplate")
    overlay:SetAllPoints(btn)
    overlay:SetFrameStrata("HIGH")
    overlay:SetFrameLevel(120)
    overlay:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    overlay:SetBackdropColor(0.28, 0.88, 0.94, 0.0)
    overlay:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.45)
    overlay:EnableMouse(false)
    overlay:EnableMouseWheel(false)
    overlay:Hide()

    overlay:SetScript("OnEnter", function(self)
        if not ns.keybindMode then return end
        ns.hoveredBindButton = btn
        self:SetBackdropColor(0.28, 0.88, 0.94, 0.35)
        self:SetBackdropBorderColor(0.45, 0.95, 1.0, 1.0)
    end)
    overlay:SetScript("OnLeave", function(self)
        if ns.hoveredBindButton == btn then
            ns.hoveredBindButton = nil
        end
        self:SetBackdropColor(0.28, 0.88, 0.94, 0.0)
        self:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.45)
    end)
    overlay:SetScript("OnMouseDown", function(self, button)
        if not ns.keybindMode then return end
        ns.hoveredBindButton = btn
        ProcessHoverBindInput(button)
    end)
    overlay:SetScript("OnMouseWheel", function(self, delta)
        if not ns.keybindMode then return end
        ns.hoveredBindButton = btn
        ProcessHoverBindInput(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN")
    end)

    btn.KeybindOverlay = overlay
end
kbFrame:SetScript("OnKeyDown", function(self, key)
    self:SetPropagateKeyboardInput(false)
    ProcessHoverBindInput(key)
end)

kbFrame:SetScript("OnMouseWheel", function(self, delta)
    if ns.hoveredBindButton then
        ProcessHoverBindInput(delta > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN")
    end
end)

local function SetKeybindMode(enable)
    if InCombatLockdown() then
        print("|cffff0000Cannot change keybinds while in combat!|r")
        return
    end
    ns.keybindMode = enable
    if enable then
        LoadBindings(1)
        isKeybindMode = true
        for id, bar in pairs(Amelie) do
            if type(bar) == "table" and bar.GetObjectType and bar.config and not bar.config.isBlizzMover then
                if id == "pet" then
                    UnregisterStateDriver(bar, "visibility")
                end
                bar:Show()
                bar:SetAlpha(1)
            end
        end
        for _, btn in ipairs(allAmelieButtons) do
            if ns.SetButtonTextHoverState then
                ns.SetButtonTextHoverState(btn)
            end
            if btn.KeybindOverlay then
                btn.KeybindOverlay:EnableMouse(true)
                btn.KeybindOverlay:EnableMouseWheel(true)
                btn.KeybindOverlay:Show()
            end
        end
        kbFrame:Show()
        print("|cff00ff00[Keybinds]|r Hover over any button and press a key, mouse button, or scroll wheel.")
    else
        kbFrame:Hide()
        for _, btn in ipairs(allAmelieButtons) do
            if btn.KeybindOverlay then
                btn.KeybindOverlay:EnableMouse(false)
                btn.KeybindOverlay:EnableMouseWheel(false)
                btn.KeybindOverlay:Hide()
            end
        end
        SaveBindings(1)
        RefreshAllHotkeyTexts()
        for _, btn in ipairs(allAmelieButtons) do
            if ns.SetButtonTextHoverState then
                ns.SetButtonTextHoverState(btn)
            end
        end
        for id, bar in pairs(Amelie) do
            if type(bar) == "table" and bar.GetObjectType and bar.config and not ns.uiUnlocked and not bar.config.isBlizzMover then
                if id == "pet" then
                    ApplyPetBarStateDriver(bar)
                    if IsHoverFadeEnabled(bar) then
                        bar:SetAlpha(IsFrameOrChildHovered(bar) and 1 or 0)
                    else
                        bar:SetAlpha(1)
                    end
                elseif bar.config.toggleGroup and AmelieDB and AmelieDB.hideToggleBars then
                    bar:Hide()
                elseif IsHoverFadeEnabled(bar) then
                    bar:SetAlpha(IsFrameOrChildHovered(bar) and 1 or 0)
                else
                    bar:SetAlpha(1)
                end
            end
        end
        print("|cff00ccff[Keybinds]|r Account-wide keybinds saved!")
    end
    PlaySound(850)
end
ns.SetKeybindMode = SetKeybindMode
kbDoneBtn:SetScript("OnClick", function()
    SetKeybindMode(false)
end)

ns.SetUIUnlocked = function(unlock)
    if unlock and InCombatLockdown() then
        print("|cffff0000Cannot unlock bars while in combat!|r")
        return
    end
    if ns.uiUnlocked == unlock then return end
    ns.uiUnlocked = unlock
    local panel = CreatePositionPanel()
    for id, bar in pairs(Amelie) do
        if type(bar) == "table" and bar.GetObjectType and bar.DragOverlay then
            if ns.uiUnlocked then
                if id == "pet" then
                    UnregisterStateDriver(bar, "visibility")
                end
                bar:Show()
                bar:SetAlpha(1)
                bar.DragOverlay:EnableMouse(true)
                bar.DragOverlay:Show()
            else
                bar.DragOverlay:EnableMouse(false)
                bar.DragOverlay:Hide()
                if id == "bags" and IsBagBarHidden() then
                    bar:Hide()
                elseif id == "pet" then
                    ApplyPetBarStateDriver(bar)
                    if IsHoverFadeEnabled(bar) and not ns.keybindMode then
                        bar:SetAlpha(IsFrameOrChildHovered(bar) and 1 or 0)
                    else
                        bar:SetAlpha(1)
                    end
                elseif bar.config and bar.config.toggleGroup and AmelieDB and AmelieDB.hideToggleBars then
                    bar:Hide()
                elseif IsHoverFadeEnabled(bar) and not ns.keybindMode then
                    bar:SetAlpha(IsFrameOrChildHovered(bar) and 1 or 0)
                else
                    bar:SetAlpha(1)
                end
            end
        end
    end
    if ns.uiUnlocked then
        panel:Show()
        panel.Refresh()
        C_Timer.After(0.05, function()
            if not ns.uiUnlocked then return end
            if (ns.arenaFrameTestMode or ns.arenaCastbarTestMode) and ns.ApplyCustomArenaFrameLayout then
                ns.ApplyCustomArenaFrameLayout()
            end
            if ns.arenaCastbarTestMode and ns.RefreshAllArenaCastbars then
                ns.RefreshAllArenaCastbars()
            end
        end)
        print("|cff00ccff[Amelie]|r UI |cff47e0f0[UNLOCKED]|r — Select any bar, Pet, Bags, or Menu to move or toggle options.")
    else
        ns.castbarTestMode = false
        if ns.UpdateCastbarTestPreview then
            ns.UpdateCastbarTestPreview()
        end
        if ns.buffPreviewMode then
            ns.buffPreviewMode = false
            if BuffIconCooldownViewer and BuffIconCooldownViewer.SetIsEditing then
                pcall(BuffIconCooldownViewer.SetIsEditing, BuffIconCooldownViewer, false)
            end
            if Amelie_SyncAllCooldownViewers then
                Amelie_SyncAllCooldownViewers()
            end
        end
        panel:Hide()
        print("|cff00ccff[Amelie]|r UI |cff88ccee[LOCKED]|r and layout saved.")
    end

    PlaySound(850)
end

ns.ToggleAmelieUI = function()
    ns.SetUIUnlocked(not ns.uiUnlocked)
end

-- Enforce Account-Wide keybind set (1) across all characters & spec swaps
local bindSyncFrame = CreateFrame("Frame")
bindSyncFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
bindSyncFrame:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
bindSyncFrame:SetScript("OnEvent", function()
    if InCombatLockdown() then return end
    if GetCurrentBindingSet and GetCurrentBindingSet() == 2 then
        LoadBindings(1)
        SaveBindings(1)
    end
    RefreshAllHotkeyTexts()
end)
