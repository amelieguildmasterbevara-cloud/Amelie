-- UIWidgets.lua: Shared blue panel button widgets used by /ui, /kb, options and War Crate window
-- (split from Amelie.lua, original lines 2146-2216)
local addonName, ns = ...

local function StyleBluePanelButton(btn, isPrimary)
    btn:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    local bgR, bgG, bgB, bgA = 0.08, 0.14, 0.20, 0.72
    local brR, brG, brB, brA = 0.28, 0.88, 0.94, 0.55
    if isPrimary then
        bgR, bgG, bgB, bgA = 0.14, 0.55, 0.68, 0.82
        brR, brG, brB, brA = 0.35, 0.92, 1.00, 0.95
    end
    btn.baseBG = { bgR, bgG, bgB, bgA }
    btn.baseBR = { brR, brG, brB, brA }
    btn:SetBackdropColor(bgR, bgG, bgB, bgA)
    btn:SetBackdropBorderColor(brR, brG, brB, brA)

    btn:SetScript("OnEnter", function(self)
        if self.isSelectedTab then return end
        self:SetBackdropColor(0.20, 0.68, 0.84, 0.90)
        self:SetBackdropBorderColor(0.45, 0.96, 1.00, 1.00)
    end)
    btn:SetScript("OnLeave", function(self)
        if self.isSelectedTab then return end
        self:SetBackdropColor(unpack(self.baseBG))
        self:SetBackdropBorderColor(unpack(self.baseBR))
    end)
end

local function CreateBluePanelButton(parent, width, height, text, isPrimary)
    local btn = CreateFrame("Button", nil, parent, "BackdropTemplate")
    btn:SetSize(width, height)
    local fs = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fs:SetPoint("CENTER")
    fs:SetText("|cffffffff" .. text .. "|r")
    btn.Label = fs
    StyleBluePanelButton(btn, isPrimary)
    return btn
end
ns.CreateBluePanelButton = CreateBluePanelButton

local function EnsureExtraBlueOutliner(overlay)
    if overlay.ExtraBlueInitialized then return end
    overlay.ExtraBlueInitialized = true

    local inner = CreateFrame("Frame", nil, overlay, "BackdropTemplate")
    inner:SetPoint("TOPLEFT", overlay, "TOPLEFT", 2, -2)
    inner:SetPoint("BOTTOMRIGHT", overlay, "BOTTOMRIGHT", -2, 2)
    inner:SetBackdrop({
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    inner:SetBackdropBorderColor(0.45, 0.95, 1.0, 0.85)
    overlay.InnerOutline = inner

    local corners = {}
    local positions = {
        { "TOPLEFT", 0, 0 },
        { "TOPRIGHT", 0, 0 },
        { "BOTTOMLEFT", 0, 0 },
        { "BOTTOMRIGHT", 0, 0 },
    }
    for _, pos in ipairs(positions) do
        local dot = overlay:CreateTexture(nil, "OVERLAY")
        dot:SetSize(5, 5)
        dot:SetPoint(pos[1], overlay, pos[1], pos[2], pos[3])
        dot:SetColorTexture(0.55, 0.98, 1.0, 1.0)
        table.insert(corners, dot)
    end
    overlay.CornerDots = corners
end
ns.EnsureExtraBlueOutliner = EnsureExtraBlueOutliner
