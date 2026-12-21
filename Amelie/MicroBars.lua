-- MicroBars.lua: Bag/Menu/Pet bar visibility and movers, Extra Action Button and LFG anchors
-- (split from Amelie.lua, original lines 1354-1689)
local addonName, ns = ...

-- Shared from earlier files (see ns exports)
local PET_BUTTON_SIZE = ns.PET_BUTTON_SIZE
local Amelie = ns.Amelie
local allAmelieButtons = ns.allAmelieButtons
local GetIconPadding = ns.GetIconPadding
local IsHoverFadeEnabled = ns.IsHoverFadeEnabled
local IsBagBarHidden = ns.IsBagBarHidden
local IsPetBarHidden = ns.IsPetBarHidden
local IsFrameOrChildHovered = ns.IsFrameOrChildHovered
local ApplySavedHolderPosition = ns.ApplySavedHolderPosition
local UpdateButtonHotkeyText = ns.UpdateButtonHotkeyText
local AttachDragOverlay = ns.AttachDragOverlay
local AttachHoverFadeHandlers = ns.AttachHoverFadeHandlers
-- Shared mutable state accessed as ns.<name> in this file: AttachKeybindOverlayToButton, keybindMode, uiUnlocked

local function IsMenuBarHidden()
    return AmelieDB and AmelieDB.hideMenuBar and true or false
end

local function ApplyStanceBarVisibility()
    local sb = StanceBar
    local holder = Amelie["stance"]
    if not sb or not holder then return end

    local hidden = ns.IsStanceBarHidden and ns.IsStanceBarHidden() and not ns.uiUnlocked and not ns.keybindMode
    if hidden then
        sb:SetAlpha(0)
        if not InCombatLockdown() then
            holder:Hide()
            sb:Hide()
        end
    else
        sb:SetAlpha(1)
        if not InCombatLockdown() then
            holder:Show()
            if (GetNumShapeshiftForms and GetNumShapeshiftForms() > 0) or ns.uiUnlocked or ns.keybindMode then
                sb:Show()
            end
        end
    end
end
ns.ApplyStanceBarVisibility = ApplyStanceBarVisibility

local function SetFrameTreeHidden(frame, hidden)
    if not frame then return end
    frame:SetAlpha(hidden and 0 or 1)
    if not InCombatLockdown() then
        frame:EnableMouse(not hidden)
        if frame.EnableMouseMotion then
            frame:EnableMouseMotion(not hidden)
        end
    end
    for _, child in ipairs({ frame:GetChildren() }) do
        SetFrameTreeHidden(child, hidden)
    end
end

local function ApplyBagBarVisibility()
    local blizzBags = BagsBar or MicroButtonAndBagsBar
    local holder = Amelie["bags"]
    if not blizzBags or not holder then return end

    local hidden = IsBagBarHidden() and not ns.uiUnlocked and not ns.keybindMode
    SetFrameTreeHidden(blizzBags, hidden)

    if hidden then
        holder:Hide()
        if not InCombatLockdown() then
            blizzBags:Hide()
        end
    else
        holder:Show()
        if not InCombatLockdown() then
            blizzBags:Show()
        end
        for _, child in ipairs({ blizzBags:GetChildren() }) do
            child:Show()
        end
    end
end

local function ApplyMenuBarVisibility()
    local menuContainer = MicroMenuContainer or MicroMenu
    local holder = Amelie["menu"]
    if not menuContainer or not holder then return end

    if IsMenuBarHidden() and not ns.uiUnlocked and not ns.keybindMode then
        SetFrameTreeHidden(menuContainer, true)
        if MicroMenu and MicroMenu ~= menuContainer then
            SetFrameTreeHidden(MicroMenu, true)
        end
        holder:Hide()
        return
    end

    holder:Show()
    menuContainer:Show()
    if MicroMenu and MicroMenu ~= menuContainer then
        MicroMenu:Show()
    end

        local isHovered = IsFrameOrChildHovered(holder) or IsFrameOrChildHovered(menuContainer) or (MicroMenu and IsFrameOrChildHovered(MicroMenu))
    local fadeHidden = IsHoverFadeEnabled(holder) and not ns.uiUnlocked and not ns.keybindMode and not isHovered
    local targetAlpha = fadeHidden and 0 or 1
    menuContainer:SetAlpha(targetAlpha)
    if not InCombatLockdown() then
        menuContainer:EnableMouse(true)
        for _, child in ipairs({ menuContainer:GetChildren() }) do
            child:SetAlpha(targetAlpha)
            child:EnableMouse(true)
        end
    end
    if MicroMenu and MicroMenu ~= menuContainer then
        MicroMenu:SetAlpha(targetAlpha)
        if not InCombatLockdown() then
            MicroMenu:EnableMouse(true)
            for _, child in ipairs({ MicroMenu:GetChildren() }) do
                child:SetAlpha(targetAlpha)
                child:EnableMouse(true)
            end
        end
    end

end

local function ApplyPetBarStateDriver(holder)
    if InCombatLockdown() or not holder then return end
    UnregisterStateDriver(holder, "visibility")
    local hidePet = IsPetBarHidden() and not (ns.uiUnlocked or ns.keybindMode)
    if PetActionBar then
        PetActionBar:SetAlpha(hidePet and 0 or 1)
        PetActionBar:EnableMouse(not hidePet)
    end
    for i = 1, 10 do
        local pBtn = _G["PetActionButton" .. i]
        if pBtn then
            pBtn:SetAlpha(hidePet and 0 or 1)
            pBtn:EnableMouse(not hidePet)
        end
    end
    if ns.uiUnlocked or ns.keybindMode then
        holder:Show()
    elseif IsPetBarHidden() then
        holder:Hide()
    else
        RegisterStateDriver(holder, "visibility", "[pet] show; hide")
    end
    ApplyBagBarVisibility()
    ApplyMenuBarVisibility()
    ApplyStanceBarVisibility()
end
ns.ApplyPetBarStateDriver = ApplyPetBarStateDriver
ns.AttachKeybindOverlayToButton = nil
local function SetupAmeliePetBar()
    local cfg = {
        id = "pet",
        shortLabel = "Pet",
        label = "Pet Bar",
        numButtons = NUM_PET_ACTION_SLOTS or 10,
        defaultPoint = { "CENTER", "UIParent", "CENTER", -45, -365 },
        canHoverFade = true,
        canHideCompletely = true,
    }
    local numBtns = cfg.numButtons
    local padding = math.max(0, GetIconPadding())
    local totalWidth = (numBtns * PET_BUTTON_SIZE) + ((numBtns - 1) * padding)
    local holder = CreateFrame("Frame", "AmeliePetBar", UIParent, "SecureHandlerStateTemplate")
    holder.config = cfg
    holder.buttons = {}
    holder:SetSize(totalWidth, PET_BUTTON_SIZE)
    holder:SetFrameStrata("LOW")
    holder:SetFrameLevel(10)
    holder:SetClampedToScreen(true)
    holder:SetMovable(true)
    holder:EnableMouse(false)
    ApplySavedHolderPosition(holder, cfg)
    AttachDragOverlay(holder, cfg)

    -- Leave Blizzard's EditMode PetActionBar untouched (never ClearAllPoints/SetPoint on it)
    if PetActionBar then
        PetActionBar:SetAlpha(0)
        PetActionBar:EnableMouse(false)
    end

    for i = 1, numBtns do
        local blizzBtn = _G["PetActionButton" .. i]
        if blizzBtn then
            blizzBtn:SetAlpha(0)
            blizzBtn:EnableMouse(false)
        end

        local btn = CreateFrame("CheckButton", "AmeliePetButton" .. i, holder, "SecureActionButtonTemplate")
        btn:SetSize(PET_BUTTON_SIZE, PET_BUTTON_SIZE)
        btn:SetPoint("LEFT", holder, "LEFT", (i - 1) * (PET_BUTTON_SIZE + padding), 0)
        btn:RegisterForClicks("AnyUp", "AnyDown")
        btn:SetAttribute("type", "click")
        if blizzBtn then
            btn:SetAttribute("clickbutton", blizzBtn)
        end

        local icon = btn:CreateTexture(nil, "ARTWORK")
        icon:SetAllPoints(btn)
        icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
        btn.icon = icon

        local cd = CreateFrame("Cooldown", "AmeliePetButton" .. i .. "Cooldown", btn, "CooldownFrameTemplate")
        cd:SetAllPoints(btn)
        btn.cooldown = cd

        local hk = btn:CreateFontString(nil, "OVERLAY")
        hk:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -2, -2)
        hk:SetFont(STANDARD_TEXT_FONT, 10, "OUTLINE")
        btn.HotKey = hk

        btn.bindCommand = "BONUSACTIONBUTTON" .. i
        btn.barID = "Pet"
        btn.buttonIndex = i
        UpdateButtonHotkeyText(btn)
        ns.AttachKeybindOverlayToButton(btn)
        holder.buttons[i] = btn
        table.insert(allAmelieButtons, btn)
    end

    local function SyncPetButtons()
        for i = 1, numBtns do
            local btn = holder.buttons[i]
            if btn then
                local name, texture, isToken, isActive = GetPetActionInfo(i)
                if texture then
                    btn.icon:SetTexture(isToken and _G[texture] or texture)
                    btn.icon:Show()
                else
                    btn.icon:Hide()
                end
                btn:SetChecked(isActive and true or false)
                local start, duration, enable = GetPetActionCooldown(i)
                if start and duration and enable == 1 and duration > 0 then
                    btn.cooldown:SetCooldown(start, duration)
                else
                    btn.cooldown:Clear()
                end
            end
        end
    end

    local petSync = CreateFrame("Frame")
    petSync:RegisterEvent("PET_BAR_UPDATE")
    petSync:RegisterEvent("PET_BAR_UPDATE_COOLDOWN")
    petSync:RegisterEvent("UNIT_PET")
    petSync:RegisterEvent("PLAYER_ENTERING_WORLD")
    petSync:SetScript("OnEvent", SyncPetButtons)
    SyncPetButtons()

    AttachHoverFadeHandlers(holder)
    ApplyPetBarStateDriver(holder)
    Amelie["pet"] = holder
    return holder
end

ns.SetupAmeliePetBar = SetupAmeliePetBar

local function SetupBlizzardBagAndMenuMovers()
    local blizzBags = BagsBar or MicroButtonAndBagsBar
    if blizzBags then
        local cfg = {
            id = "bags",
            shortLabel = "Bags",
            label = "Bag Bar",
            defaultPoint = { "CENTER", "UIParent", "CENTER", 611, 513 },
            isBlizzMover = true,
            canHideCompletely = true,
        }
        local holder = CreateFrame("Frame", "AmelieBagsHolder", UIParent)

        holder.config = cfg
        holder:SetSize(math.max(blizzBags:GetWidth(), 160), math.max(blizzBags:GetHeight(), 40))
        holder:SetFrameStrata("LOW")
        holder:SetFrameLevel(10)
        holder:SetClampedToScreen(true)
        holder:SetMovable(true)
        holder:EnableMouse(false)

        ApplySavedHolderPosition(holder, cfg)
        blizzBags:ClearAllPoints()
        blizzBags:SetPoint("CENTER", holder, "CENTER", 0, 0)

        AttachDragOverlay(holder, cfg)
        Amelie["bags"] = holder
        ApplyBagBarVisibility()
    end

        local menuContainer = MicroMenuContainer or MicroMenu
    if menuContainer then
        local cfg = {
            id = "menu",
            shortLabel = "Menu",
            label = "Micro Menu",
            defaultPoint = { "CENTER", "UIParent", "CENTER", 506, 518 },
            isBlizzMover = true,
            canHoverFade = true,
            canHideCompletely = true,
        }
        local holder = CreateFrame("Frame", "AmelieMenuHolder", UIParent)
        holder.config = cfg
        holder:SetSize(math.max(menuContainer:GetWidth(), 420), 42)
        holder:SetFrameStrata("LOW")
        holder:SetFrameLevel(10)
        holder:SetClampedToScreen(true)
        holder:SetMovable(true)
        holder:EnableMouse(false)

        ApplySavedHolderPosition(holder, cfg)

        local lockingMenu = false
        local function AnchorMenuToHolder()
            if lockingMenu or InCombatLockdown() then return end
            lockingMenu = true
            menuContainer:ClearAllPoints()
            menuContainer:SetPoint("CENTER", holder, "CENTER", 0, 0)
            if MicroMenu and MicroMenu ~= menuContainer then
                MicroMenu:ClearAllPoints()
                MicroMenu:SetPoint("CENTER", holder, "CENTER", 0, 0)
            end
            lockingMenu = false
        end

        AnchorMenuToHolder()

        -- Blizzard (Edit Mode / layout updates) can re-anchor the micro menu after login.
        -- Pull it back to our holder whenever that happens, and once more shortly after login.
        local menuAnchorPending = false
        local function QueueMenuAnchor()
            if lockingMenu or menuAnchorPending then return end
            menuAnchorPending = true
            C_Timer.After(0.05, function()
                menuAnchorPending = false
                AnchorMenuToHolder()
            end)
        end
        hooksecurefunc(menuContainer, "SetPoint", QueueMenuAnchor)
        C_Timer.After(1, AnchorMenuToHolder)
        C_Timer.After(3, AnchorMenuToHolder)

        menuContainer:Show()
        if MicroMenu then MicroMenu:Show() end

                if EventRegistry then
            EventRegistry:RegisterCallback("EditMode.Exit", function()
                local function ReapplyAfterEditMode()
                    if InCombatLockdown() then return end
                    for _, bar in pairs(Amelie) do
                        if type(bar) == "table" and bar.config and bar.GetObjectType then
                            ApplySavedHolderPosition(bar, bar.config)
                        end
                    end
                    if blizzBags and type(Amelie["bags"]) == "table" then
                        blizzBags:ClearAllPoints()
                        blizzBags:SetPoint("CENTER", Amelie["bags"], "CENTER", 0, 0)
                    end
                    AnchorMenuToHolder()
                    ApplyMenuBarVisibility()
                    ApplyBagBarVisibility()
                    if Amelie_SyncAllCooldownViewers then
                        Amelie_SyncAllCooldownViewers()
                    end
                end
                C_Timer.After(0.20, ReapplyAfterEditMode)
                C_Timer.After(0.60, ReapplyAfterEditMode)
            end, "Amelie_MenuBagExit")
        end



        AttachDragOverlay(holder, cfg)
        Amelie["menu"] = holder

        local menuFadeElapsed = 0
        holder:SetScript("OnUpdate", function(_, elapsed)
            menuFadeElapsed = menuFadeElapsed + elapsed
            if menuFadeElapsed < 0.05 then return end
            menuFadeElapsed = 0
            ApplyMenuBarVisibility()
        end)
        ApplyMenuBarVisibility()
    end
end
ns.SetupBlizzardBagAndMenuMovers = SetupBlizzardBagAndMenuMovers


local function SetupExtraBossAndLFGMovers()
    -- 2. LFG Queue Eye (QueueStatusButton) + Ready Popup Anchor
    if QueueStatusButton then
        local cfg = {
            id = "lfg",
            shortLabel = "LFG",
            label = "LFG Queue Eye",
            defaultPoint = { "CENTER", "UIParent", "CENTER", 290, 515 },
            isBlizzMover = true,
        }
        local holder = CreateFrame("Frame", "AmelieLFGHolder", UIParent)
        holder.config = cfg
        holder:SetSize(36, 36)
        holder:SetFrameStrata("LOW")
        holder:SetFrameLevel(10)
            holder:SetClampedToScreen(false)
            holder:SetMovable(true)
            holder:EnableMouse(false)

        ApplySavedHolderPosition(holder, cfg)

        local lockingLFG = false
        local function AnchorQueueEye()
            if lockingLFG then return end
            lockingLFG = true
            QueueStatusButton:ClearAllPoints()
            QueueStatusButton:SetPoint("CENTER", holder, "CENTER", 0, 0)
            lockingLFG = false
        end

                AnchorQueueEye()
        local lfgTimerPending = false
        local function QueueLFGAnchor()
            if lockingLFG or lfgTimerPending then return end
            lfgTimerPending = true
            C_Timer.After(0.05, function()
                lfgTimerPending = false
                AnchorQueueEye()
            end)
        end
        hooksecurefunc(QueueStatusButton, "SetPoint", QueueLFGAnchor)
        if QueueStatusButton.UpdatePosition then
            hooksecurefunc(QueueStatusButton, "UpdatePosition", QueueLFGAnchor)
        end


        AttachDragOverlay(holder, cfg)
        Amelie["lfg"] = holder
    end

    -- 3. Stance / Form Bar (StanceBar)
    if StanceBar then
        local cfg = {
            id = "stance",
            shortLabel = "Stance",
            label = "Stance / Form Bar",
            defaultPoint = { "CENTER", "UIParent", "CENTER", -180, -365 },
            isBlizzMover = true,
            canHideCompletely = true,
        }
        local holder = CreateFrame("Frame", "AmelieStanceHolder", UIParent)
        holder.config = cfg
        holder:SetSize(math.max(StanceBar:GetWidth(), 140), math.max(StanceBar:GetHeight(), 32))
        holder:SetFrameStrata("LOW")
        holder:SetFrameLevel(10)
        holder:SetClampedToScreen(true)
        holder:SetMovable(true)
        holder:EnableMouse(false)

        ApplySavedHolderPosition(holder, cfg)

        local lockingStance = false
        local function AnchorStanceBar()
            if lockingStance or InCombatLockdown() then return end
            lockingStance = true
            StanceBar:ClearAllPoints()
            StanceBar:SetPoint("CENTER", holder, "CENTER", 0, 0)
            lockingStance = false
        end

        AnchorStanceBar()
        hooksecurefunc(StanceBar, "SetPoint", AnchorStanceBar)
        if StanceBar.Update then
            hooksecurefunc(StanceBar, "Update", function()
                AnchorStanceBar()
                ApplyStanceBarVisibility()
            end)
        end

        AttachDragOverlay(holder, cfg)
        Amelie["stance"] = holder
        ApplyStanceBarVisibility()
    end
end
ns.SetupExtraBossAndLFGMovers = SetupExtraBossAndLFGMovers