-- CombatBanner.lua: Combat leave banner ("You can drink now!")
-- (split from Amelie.lua, original lines 4126-4176)
local addonName, ns = ...

-- ============================================================================
-- 11. Combat Leave Banner ("You can drink now!")
-- ============================================================================
local combatAlertFrame = CreateFrame("Frame", "AmelieCombatAlert", UIParent)
combatAlertFrame:SetSize(750, 70)
combatAlertFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 210)
combatAlertFrame:SetFrameStrata("DIALOG")
combatAlertFrame:SetFrameLevel(100)
combatAlertFrame:Hide()

local combatAlertText = combatAlertFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge3Outline")
combatAlertText:SetPoint("CENTER", combatAlertFrame, "CENTER", 0, 0)
local appliedCartoon = pcall(combatAlertText.SetFont, combatAlertText, "Fonts\\SKURRI.TTF", 33, "THICKOUTLINE")
if not appliedCartoon then
    appliedCartoon = pcall(combatAlertText.SetFont, combatAlertText, "Fonts\\MORPHEUS.TTF", 33, "THICKOUTLINE")
end
if not appliedCartoon then
    combatAlertText:SetFont(STANDARD_TEXT_FONT, 31, "THICKOUTLINE")
end
combatAlertText:SetShadowOffset(2, -2)
combatAlertText:SetShadowColor(0, 0, 0, 0.95)

local alertFadeTimer = 0
combatAlertFrame:SetScript("OnUpdate", function(self, elapsed)
    alertFadeTimer = alertFadeTimer - elapsed
    if alertFadeTimer <= 0 then
        self:Hide()
    elseif alertFadeTimer < 0.6 then
        self:SetAlpha(alertFadeTimer / 0.6)
    else
        self:SetAlpha(1)
    end
end)

local function ShowCombatLeaveBanner(msg, r, g, b)
    combatAlertText:SetText(msg)
    combatAlertText:SetTextColor(r, g, b, 1)
    combatAlertFrame:SetAlpha(1)
    alertFadeTimer = 2.6
    combatAlertFrame:Show()
end

local arenaMatchEnded = false

local function TriggerCombatLeaveAlert()
    if AmelieDB and AmelieDB.hideCombatAlert then return end
    if arenaMatchEnded then return end
    local _, instanceType = IsInInstance()
    if instanceType == "arena" and C_PvP and C_PvP.GetActiveMatchState then
        local state = C_PvP.GetActiveMatchState()
        if state and Enum and Enum.PvPMatchState and state >= Enum.PvPMatchState.PostRound then
            return
        end
    end
    ShowCombatLeaveBanner("You can drink now!", 0.25, 0.78, 1.0)
end

local combatLeaveWatcher = CreateFrame("Frame")
combatLeaveWatcher:RegisterEvent("PLAYER_REGEN_ENABLED")
combatLeaveWatcher:RegisterEvent("PVP_MATCH_COMPLETE")
combatLeaveWatcher:RegisterEvent("PLAYER_ENTERING_WORLD")
combatLeaveWatcher:SetScript("OnEvent", function(_, event)
    if event == "PVP_MATCH_COMPLETE" then
        arenaMatchEnded = true
    elseif event == "PLAYER_ENTERING_WORLD" then
        arenaMatchEnded = false
    elseif event == "PLAYER_REGEN_ENABLED" then
        TriggerCombatLeaveAlert()
    end
end)
