-- LoginCVars.lua: Login CVars, saved UI visibility restore, DynamicCam tweaks and /rl
-- (split from Amelie.lua, original lines 820-869)
local addonName, ns = ...

-- Shared from earlier files (see ns exports)
local ApplyQuestTrackerVisibility = ns.ApplyQuestTrackerVisibility
local ApplyCooldownManagerVisibility = ns.ApplyCooldownManagerVisibility

-- 7. Login CVars & Saved UI Visibility Restore
local function ApplyGeneralGameplayCVars()
    if GetCVar("SpellQueueWindow") ~= nil and GetCVar("SpellQueueWindow") ~= "200" then
        SetCVar("SpellQueueWindow", 200)
    end
end

local cvarFrame = CreateFrame("Frame")
cvarFrame:RegisterEvent("PLAYER_LOGIN")
cvarFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
cvarFrame:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_ENTERING_WORLD" then
        ApplyGeneralGameplayCVars()
        ApplyQuestTrackerVisibility()
        ApplyCooldownManagerVisibility()
        self:UnregisterEvent("PLAYER_ENTERING_WORLD")
    end
end)
-- DynamicCam Vertical Pitch (0.4 Grounded & 0.4 Flying) + Silent Popup Suppression
if hooksecurefunc and StaticPopup_Show then
    hooksecurefunc("StaticPopup_Show", function(which)
        if which == "EXPERIMENTAL_CVAR_WARNING" and StaticPopup_Hide then
            StaticPopup_Hide("EXPERIMENTAL_CVAR_WARNING")
        end
    end)
end

local camPitchFrame = CreateFrame("Frame")
camPitchFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
camPitchFrame:SetScript("OnEvent", function(self)
    self:UnregisterAllEvents()
    local needsUpdate = (GetCVar("test_cameraDynamicPitch") ~= "1")
        or (math.abs((tonumber(GetCVar("test_cameraDynamicPitchBaseFovPad")) or 0) - 0.4) > 0.01)
        or (math.abs((tonumber(GetCVar("test_cameraDynamicPitchBaseFovPadFlying")) or 0) - 0.4) > 0.01)

    if needsUpdate then
        local prevSound = GetCVar("Sound_EnableSFX")
        SetCVar("Sound_EnableSFX", 0)
        SetCVar("test_cameraDynamicPitch", 1)
        SetCVar("test_cameraDynamicPitchBaseFovPad", 0.4)
        SetCVar("test_cameraDynamicPitchBaseFovPadFlying", 0.4)
        C_Timer.After(0.05, function()
            SetCVar("Sound_EnableSFX", prevSound or 1)
        end)
    end
end)

-- 8. /rl — Quick UI Reload
SLASH_AmelieRL1 = "/rl"
SlashCmdList["AmelieRL"] = ReloadUI
