-- Frames.lua: Player, Target & Enemy Unit Frame / Nameplate health numbers & Friendly NPC/Vendor name toggle
local addonName, ns = ...

local framesPanel

-- Zero-allocation secret-safe health number formatter for Midnight 12.0+
local function SetAbbreviatedHealthInternal(fs, unit)
    local hp = UnitHealth(unit)
    if AbbreviateNumbers then
        fs:SetText(AbbreviateNumbers(hp))
    else
        fs:SetText(hp)
    end
end

local function ApplyHealthNumberToFontString(fs, unit)
    if not fs then return false end
    if not UnitExists(unit) or UnitIsDeadOrGhost(unit) then
        fs:SetText("")
        fs:Hide()
        return false
    end
    local ok = pcall(SetAbbreviatedHealthInternal, fs, unit)
    if ok then
        fs:Show()
        return true
    else
        fs:SetText("")
        fs:Hide()
        return false
    end
end
ns.ApplyHealthNumberToFontString = ApplyHealthNumberToFontString

-- Target Frame clean health number overlay (and suppresses Blizzard's overlapping native TargetFrame health text)
local targetHealthOverlay
local function EnsureTargetHealthOverlay()
    if targetHealthOverlay or not TargetFrame then return end
    local parent = (TargetFrame.TargetFrameContent
        and TargetFrame.TargetFrameContent.TargetFrameContentMain
        and TargetFrame.TargetFrameContent.TargetFrameContentMain.HealthBarsContainer
        and TargetFrame.TargetFrameContent.TargetFrameContentMain.HealthBarsContainer.HealthBar)
        or TargetFrameHealthBar
        or TargetFrame

    local holder = CreateFrame("Frame", nil, parent)
    holder:SetAllPoints(parent)
    holder:SetFrameLevel(parent:GetFrameLevel() + 5)

    local fs = holder:CreateFontString(nil, "OVERLAY")
    fs:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")
    fs:SetPoint("CENTER", holder, "CENTER", 0, 0)
    fs:SetTextColor(1, 1, 1, 1)
    holder.Text = fs
    targetHealthOverlay = holder

    local hb = TargetFrame.TargetFrameContent
        and TargetFrame.TargetFrameContent.TargetFrameContentMain
        and TargetFrame.TargetFrameContent.TargetFrameContentMain.HealthBarsContainer
        and TargetFrame.TargetFrameContent.TargetFrameContentMain.HealthBarsContainer.HealthBar
    if hb then
        for _, key in ipairs({ "TextString", "LeftText", "RightText" }) do
            local nativeFS = hb[key]
            if nativeFS and nativeFS.Hide then
                nativeFS:Hide()
                hooksecurefunc(nativeFS, "Show", function(self)
                    if AmelieDB and AmelieDB.showUnitFrameHealth then
                        self:Hide()
                    end
                end)
            end
        end
    end
end

local function UpdateTargetHealthOverlay()
    local enabled = AmelieDB and AmelieDB.showUnitFrameHealth
    EnsureTargetHealthOverlay()
    if not targetHealthOverlay then return end
    if not enabled then
        targetHealthOverlay:Hide()
        return
    end
    if ApplyHealthNumberToFontString(targetHealthOverlay.Text, "target") then
        targetHealthOverlay:Show()
    else
        targetHealthOverlay:Hide()
    end
end

local function ApplyUnitFrameHealthSettings()
    local enabled = AmelieDB and AmelieDB.showUnitFrameHealth
    local hideFriendlyNPCs = AmelieDB and AmelieDB.hideFriendlyNPCNames
    if SetCVar then
        if enabled then
            SetCVar("statusText", "1")
            SetCVar("statusTextDisplay", "NUMERIC")
        else
            SetCVar("statusText", "0")
        end
        SetCVar("nameplateShowOnlyNameForFriendlyPlayerUnits", "0")
        SetCVar("nameplateUseClassColorForFriendlyPlayerUnitNames", "0")

                if hideFriendlyNPCs then
            SetCVar("nameplateShowFriendlyNpcs", "0")
            SetCVar("SoftTargetNameplateInteract", "0")
            SetCVar("UnitNameFriendlySpecialNPCName", "0")
            SetCVar("UnitNameNPC", "0")
            SetCVar("UnitNameFriendlyPetName", "0")
            SetCVar("UnitNameFriendlyGuardianName", "0")
            SetCVar("UnitNameFriendlyTotemName", "0")
        else
            SetCVar("UnitNameFriendlySpecialNPCName", "1")
            SetCVar("UnitNameNPC", "1")
            SetCVar("UnitNameFriendlyPetName", "1")
            SetCVar("UnitNameFriendlyGuardianName", "1")
            SetCVar("UnitNameFriendlyTotemName", "1")
        end

        if AmelieDB and AmelieDB.disableGhostScreenEffect then
            SetCVar("ffxDeath", "0")
        else
            SetCVar("ffxDeath", "1")
        end
    end

        local function ApplyGuardianFramesVisibility()
        local h = (AmelieDB and AmelieDB.hideFriendlyNPCNames) and true or false
        if TotemFrame then
            TotemFrame:SetAlpha(h and 0 or 1)
            if not InCombatLockdown() then
                TotemFrame:EnableMouse(not h)
            end
        end
        if PetFrame then
            PetFrame:SetAlpha(h and 0 or 1)
            if not InCombatLockdown() then
                PetFrame:EnableMouse(not h)
            end
        end
    end
    ApplyGuardianFramesVisibility()

    if TotemFrame and TotemFrame.Update and not TotemFrame.AmelieHooked then
        TotemFrame.AmelieHooked = true
        hooksecurefunc(TotemFrame, "Update", ApplyGuardianFramesVisibility)
    end
    if PetFrame and not PetFrame.AmelieHooked then
        PetFrame.AmelieHooked = true
        hooksecurefunc(PetFrame, "Show", ApplyGuardianFramesVisibility)
        if PetFrame.Update then
            hooksecurefunc(PetFrame, "Update", ApplyGuardianFramesVisibility)
        end
    end


    UpdateTargetHealthOverlay()
    if ns.RefreshAllNameplate3Features then
        ns.RefreshAllNameplate3Features()
    end
end

local framesInit = CreateFrame("Frame")
framesInit:RegisterEvent("PLAYER_LOGIN")
framesInit:RegisterEvent("PLAYER_ENTERING_WORLD")
framesInit:SetScript("OnEvent", function()
    ApplyUnitFrameHealthSettings()
end)


ns.ApplyUnitFrameHealthSettings = ApplyUnitFrameHealthSettings

-- Frames Options Window (/frames or Options -> Frames button)
local function OpenFramesPanel()
    if not framesPanel then
        framesPanel = CreateFrame("Frame", "AmelieFramesPanel", UIParent, "BackdropTemplate")
        tinsert(UISpecialFrames, "AmelieFramesPanel")
        framesPanel:SetSize(435, 440)
        framesPanel:SetPoint("CENTER")
        framesPanel:SetFrameStrata("DIALOG")
        framesPanel:SetMovable(true)
        framesPanel:EnableMouse(true)
        framesPanel:RegisterForDrag("LeftButton")
        framesPanel:SetScript("OnDragStart", framesPanel.StartMoving)
        framesPanel:SetScript("OnDragStop", framesPanel.StopMovingOrSizing)
        framesPanel:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        framesPanel:SetBackdropColor(0.05, 0.08, 0.12, 0.62)
        framesPanel:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.85)

        local topAccent = framesPanel:CreateTexture(nil, "ARTWORK")
        topAccent:SetHeight(2)
        topAccent:SetPoint("TOPLEFT", framesPanel, "TOPLEFT", 1, -1)
        topAccent:SetPoint("TOPRIGHT", framesPanel, "TOPRIGHT", -1, -1)
        topAccent:SetColorTexture(0.28, 0.88, 0.94, 0.95)

        local title = framesPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 16, -12)
        title:SetText("|cff00ccffAmelie 1.0|r |cffffffffFrames|r")

        local closeBtn
        if ns.CreateBluePanelButton then
            closeBtn = ns.CreateBluePanelButton(framesPanel, 22, 20, "X", false)
            closeBtn:SetPoint("TOPRIGHT", -10, -10)
        else
            closeBtn = CreateFrame("Button", nil, framesPanel, "UIPanelCloseButton")
            closeBtn:SetPoint("TOPRIGHT", -4, -4)
        end
        closeBtn:SetScript("OnClick", function() framesPanel:Hide() end)

        local function AddFramesCheckbox(yOffset, label, onClick)
            local cb = CreateFrame("CheckButton", nil, framesPanel, "UICheckButtonTemplate")
            cb:SetPoint("TOPLEFT", 16, yOffset)
            cb:SetSize(22, 22)
            local lbl = framesPanel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            lbl:SetPoint("LEFT", cb, "RIGHT", 6, 0)
            lbl:SetTextColor(0.92, 0.96, 1.0, 1)
            lbl:SetText(label)
            cb.Label = lbl
            cb.UpdateLabelColor = function(self)
                if self:GetChecked() then
                    self.Label:SetTextColor(0.92, 0.96, 1.0, 1)
                else
                    self.Label:SetTextColor(0.53, 0.53, 0.53, 1)
                end
            end
            cb:SetScript("OnClick", function(self)
                self:UpdateLabelColor()
                if onClick then onClick(self) end
            end)
            return cb
        end

        framesPanel.healthCB = AddFramesCheckbox(-46, "Show Health Numbers on Player, Target & Enemy Frames", function(self)
            AmelieDB = AmelieDB or {}
            AmelieDB.showUnitFrameHealth = self:GetChecked() and true or false
            ApplyUnitFrameHealthSettings()
        end)

                framesPanel.npcCB = AddFramesCheckbox(-74, "Hide Friendly NPC, Mount Vendor & Pet Names", function(self)
            AmelieDB = AmelieDB or {}
            AmelieDB.hideFriendlyNPCNames = self:GetChecked() and true or false
            ApplyUnitFrameHealthSettings()
        end)

        framesPanel.enemyPetCB = AddFramesCheckbox(-102, "Hide Enemy Pet & Minion Nameplates (BG / AoE)", function(self)
            AmelieDB = AmelieDB or {}
            AmelieDB.hideEnemyPetNames = self:GetChecked() and true or false
            if ns.RefreshAllNameplate3Features then ns.RefreshAllNameplate3Features() end
        end)

        framesPanel.absorbCB = AddFramesCheckbox(-130, "Show Glowing Absorb Shields (Unit, Party & Raid Frames)", function(self)
            AmelieDB = AmelieDB or {}
            AmelieDB.showCustomAbsorbs = self:GetChecked() and true or false
            if ns.RefreshAllAbsorbOverlays then
                ns.RefreshAllAbsorbOverlays()
            end
        end)

        framesPanel.targetGlowCB = AddFramesCheckbox(-158, "Target Cyan-Blue Glow & Chevrons (> <)", function(self)
            AmelieDB = AmelieDB or {}
            AmelieDB.hideTargetGlow = not self:GetChecked()
            if ns.RefreshAllNameplate3Features then ns.RefreshAllNameplate3Features() end
        end)

        framesPanel.mouseoverGlowCB = AddFramesCheckbox(-186, "Mouseover Nameplate Glow (for @mouseover spells)", function(self)
            AmelieDB = AmelieDB or {}
            AmelieDB.hideMouseoverGlow = not self:GetChecked()
            if ns.RefreshAllNameplate3Features then ns.RefreshAllNameplate3Features() end
        end)

                framesPanel.executeGlowCB = AddFramesCheckbox(-214, "Execute / Low-HP Nameplate Highlight (SW:D)", function(self)
            AmelieDB = AmelieDB or {}
            AmelieDB.hideExecuteGlow = not self:GetChecked()
            if ns.RefreshAllNameplate3Features then ns.RefreshAllNameplate3Features() end
        end)

        framesPanel.customUnitFramesCB = AddFramesCheckbox(-242, "Use Custom Faded-Glass Unit Frames (Player & Target)", function(self)
            if InCombatLockdown() then
                self:SetChecked(AmelieDB == nil or AmelieDB.useCustomUnitFrames ~= false)
                print("|cffff0000Cannot toggle custom unit frames while in combat!|r")
                return
            end
            AmelieDB = AmelieDB or {}
            AmelieDB.useCustomUnitFrames = self:GetChecked() and true or false
            if ns.RefreshCustomUnitFramesVisibility then
                ns.RefreshCustomUnitFramesVisibility()
            end
        end)

        framesPanel.customRaidFramesCB = AddFramesCheckbox(-270, "Use Custom Faded-Glass Party & Raid Frames", function(self)
            if InCombatLockdown() then
                self:SetChecked(AmelieDB == nil or AmelieDB.useCustomRaidFrames ~= false)
                print("|cffff0000Cannot toggle custom raid frames while in combat!|r")
                return
            end
            AmelieDB = AmelieDB or {}
            AmelieDB.useCustomRaidFrames = self:GetChecked() and true or false
            if ns.RefreshCustomRaidFramesVisibility then
                ns.RefreshCustomRaidFramesVisibility()
            end
        end)

        framesPanel.raidDispelOnlyCB = AddFramesCheckbox(-298, "Party & Raid Frames: Show Dispellable Debuffs Only", function(self)
            AmelieDB = AmelieDB or {}
            AmelieDB.raidDispellableOnly = self:GetChecked() and true or false
            if ns.RefreshAllCustomRaidCells then
                ns.RefreshAllCustomRaidCells()
            end
        end)

        framesPanel.raidClassColorCB = AddFramesCheckbox(-326, "Party & Raid Frames: Class-Colored Health Bars", function(self)
            AmelieDB = AmelieDB or {}
            AmelieDB.raidClassColor = self:GetChecked() and true or false
            if ns.RefreshAllCustomRaidCells then
                ns.RefreshAllCustomRaidCells()
            end
        end)

        local note = framesPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        note:SetPoint("TOPLEFT", 18, -360)


        note:SetWidth(395)
        note:SetJustifyH("LEFT")
        note:SetTextColor(0.68, 0.82, 0.90, 1)
        note:SetText("Configures unit/nameplate health readouts, absorb shields, and target/mouseover/execute highlights.")

        local backBtn
        if ns.CreateBluePanelButton then
            backBtn = ns.CreateBluePanelButton(framesPanel, 130, 22, "< Back to Options", false)
        else
            backBtn = CreateFrame("Button", nil, framesPanel, "UIPanelButtonTemplate")
            backBtn:SetSize(130, 22)
            backBtn:SetText("< Back to Options")
        end
        backBtn:SetPoint("BOTTOMLEFT", 16, 14)
        backBtn:SetScript("OnClick", function()
            framesPanel:Hide()
            if SlashCmdList["AMELIEOPTIONS"] then
                SlashCmdList["AMELIEOPTIONS"]("")
            elseif SlashCmdList["AMELIE"] then
                SlashCmdList["AMELIE"]("options")
            elseif AmelieOptionsFrame then
                AmelieOptionsFrame:Show()
            end
        end)
    end


    framesPanel.healthCB:SetChecked(AmelieDB and AmelieDB.showUnitFrameHealth and true or false)
    framesPanel.npcCB:SetChecked(AmelieDB and AmelieDB.hideFriendlyNPCNames and true or false)
    framesPanel.enemyPetCB:SetChecked(AmelieDB and AmelieDB.hideEnemyPetNames and true or false)
    framesPanel.absorbCB:SetChecked(AmelieDB == nil or AmelieDB.showCustomAbsorbs ~= false)
    framesPanel.targetGlowCB:SetChecked(not (AmelieDB and AmelieDB.hideTargetGlow))
    framesPanel.mouseoverGlowCB:SetChecked(not (AmelieDB and AmelieDB.hideMouseoverGlow))
        framesPanel.executeGlowCB:SetChecked(not (AmelieDB and AmelieDB.hideExecuteGlow))
    framesPanel.customUnitFramesCB:SetChecked(AmelieDB == nil or AmelieDB.useCustomUnitFrames ~= false)
    framesPanel.customRaidFramesCB:SetChecked(AmelieDB == nil or AmelieDB.useCustomRaidFrames ~= false)
    framesPanel.raidDispelOnlyCB:SetChecked(AmelieDB == nil or AmelieDB.raidDispellableOnly ~= false)
    framesPanel.raidClassColorCB:SetChecked(AmelieDB and AmelieDB.raidClassColor == true)

    for _, cb in ipairs({
        framesPanel.healthCB,
        framesPanel.npcCB,
        framesPanel.enemyPetCB,
        framesPanel.absorbCB,
        framesPanel.targetGlowCB,
        framesPanel.mouseoverGlowCB,
        framesPanel.executeGlowCB,
        framesPanel.customUnitFramesCB,
        framesPanel.customRaidFramesCB,
        framesPanel.raidDispelOnlyCB,
        framesPanel.raidClassColorCB,
    }) do

        cb:UpdateLabelColor()
    end

    framesPanel:Show()
end

ns.OpenFramesPanel = OpenFramesPanel

SLASH_AmelieFRAMES1 = "/frames"
SlashCmdList["AmelieFRAMES"] = OpenFramesPanel

local frameWatcher = CreateFrame("Frame")
frameWatcher:RegisterEvent("PLAYER_LOGIN")
frameWatcher:RegisterEvent("PLAYER_TARGET_CHANGED")
frameWatcher:RegisterUnitEvent("UNIT_HEALTH", "target")
frameWatcher:RegisterUnitEvent("UNIT_MAXHEALTH", "target")
frameWatcher:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LOGIN" then
        ApplyUnitFrameHealthSettings()
    elseif event == "PLAYER_TARGET_CHANGED" or ((event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH") and unit == "target") then
        UpdateTargetHealthOverlay()
    end
end)