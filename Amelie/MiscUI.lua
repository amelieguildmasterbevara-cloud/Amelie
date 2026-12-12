-- MiscUI.lua: Boss/loot toast suppression and draggable FPS & latency display
-- (split from Amelie.lua, original lines 209-253)
local addonName, ns = ...

-- 3. Draggable FPS & World Latency Display (Shift + Drag)
local perfFrame = CreateFrame("Frame", "AmeliePerfFrame", UIParent)
perfFrame:SetSize(130, 20)
perfFrame:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -16, 12)
if AmelieDB and AmelieDB.hideFPSDisplay then
    perfFrame:Hide()
end
perfFrame:SetMovable(true)
perfFrame:EnableMouse(true)
perfFrame:RegisterForDrag("LeftButton")
perfFrame:SetScript("OnDragStart", function(self)
    if IsShiftKeyDown() then
        self:StartMoving()
    end
end)
perfFrame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
end)

local perfText = perfFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
perfText:SetPoint("RIGHT", perfFrame, "RIGHT", 0, 0)
perfText:SetFont(STANDARD_TEXT_FONT, 11, "OUTLINE")

local perfElapsed = 0
perfFrame:SetScript("OnUpdate", function(self, elapsed)
    perfElapsed = perfElapsed + elapsed
    if perfElapsed >= 1.0 then
        perfElapsed = 0
        local fps = math.floor(GetFramerate() + 0.5)
        local _, _, _, latencyWorld = GetNetStats()
        local fpsColor = fps >= 60 and "|cff00ff00" or (fps >= 30 and "|cffffd100" or "|cffff3333")
        local msColor = latencyWorld <= 60 and "|cff00ccff" or (latencyWorld <= 120 and "|cffffd100" or "|cffff3333")
        perfText:SetText(string.format("%s%d|r fps  %s%d|r ms", fpsColor, fps, msColor, latencyWorld))
    end
end)
