-- Maps.lua: Clean Rimless Minimap, Unified N/E/S/W & Clock Style, Zone Header & No Coordinates
local addonName, ns = ...

local minimapSkinFrame = nil

local function UpdateCompassPositions(frame)
    if not frame or not frame.CompassLabels then return end
    local radius = (Minimap:GetWidth() * 0.5) + 6
    local rotate = GetCVarBool("rotateMinimap")
    local facing = rotate and (GetPlayerFacing() or 0) or 0

    local baseAngles = {
        N = math.pi * 0.5,
        E = 0,
        S = -math.pi * 0.5,
        W = math.pi,
    }

    for dir, fs in pairs(frame.CompassLabels) do
        local ang = baseAngles[dir] - facing
        local x = math.cos(ang) * radius
        local y = math.sin(ang) * radius
        fs:ClearAllPoints()
        fs:SetPoint("CENTER", Minimap, "CENTER", x, y)
    end
end

local function HideElementSafe(obj)
    if not obj then return end
    obj:SetAlpha(0)
    obj:Hide()
    if not obj.AmelieHiddenHook then
        obj.AmelieHiddenHook = true
        hooksecurefunc(obj, "Show", function(self)
            self:SetAlpha(0)
            self:Hide()
        end)
    end
end

local function ScanAndHideCoordsInFrame(root, depth)
    depth = depth or 0
    if depth > 2 or not root or (root.IsForbidden and root:IsForbidden()) then return end

    local okR, regions = pcall(function() return { root:GetRegions() } end)
    if okR and regions then
        for _, region in ipairs(regions) do
            if region and not (region.IsForbidden and region:IsForbidden()) and region:IsObjectType("FontString") then
                local okT, txt = pcall(region.GetText, region)
                if okT and type(txt) == "string" and (not issecretvalue or not issecretvalue(txt)) then
                    local clean = txt:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
                    if clean:match("^%s*%d+%.%d+%s*,%s*%d+%.%d+%s*$") then
                        region:SetAlpha(0)
                        region:Hide()
                    end
                end
            end
        end
    end

    local okC, children = pcall(function() return { root:GetChildren() } end)
    if okC and children then
        for _, child in ipairs(children) do
            if child and child ~= minimapSkinFrame and child ~= TimeManagerClockButton and not (child.IsForbidden and child:IsForbidden()) then
                ScanAndHideCoordsInFrame(child, depth + 1)
            end
        end
    end
end

local function HideBottomCoordinates()
    ScanAndHideCoordsInFrame(Minimap, 0)
    ScanAndHideCoordsInFrame(MinimapCluster, 0)
end

local minimapHolder = nil

local function SetupMinimapHolder()
    if minimapHolder or not MinimapCluster or not ns.Amelie or not ns.AttachDragOverlay then return end

    local cfg = {
        id = "minimap",
        shortLabel = "Map",
        label = "Minimap",
        isBlizzMover = true,
        defaultPoint = { "TOPRIGHT", "UIParent", "TOPRIGHT", -20, -25 },
    }
    local holder = CreateFrame("Frame", "AmelieMinimapHolder", UIParent)
    holder:SetSize(Minimap:GetWidth() or 140, Minimap:GetHeight() or 140)
    holder:SetMovable(true)
    holder:SetClampedToScreen(true)
    holder.config = cfg
    ns.Amelie["minimap"] = holder
    minimapHolder = holder

    if ns.ApplySavedHolderPosition then
        ns.ApplySavedHolderPosition(holder, cfg)
    else
        holder:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -20, -25)
    end
    ns.AttachDragOverlay(holder, cfg)

    if not InCombatLockdown() then
        MinimapCluster:ClearAllPoints()
        MinimapCluster:SetPoint("CENTER", holder, "CENTER", 0, 0)
        if not MinimapCluster.AmeliePosHooked then
            MinimapCluster.AmeliePosHooked = true
            hooksecurefunc(MinimapCluster, "SetPoint", function(self, _, relativeTo)
                if minimapHolder and relativeTo ~= minimapHolder and not InCombatLockdown() then
                    self:ClearAllPoints()
                    self:SetPoint("CENTER", minimapHolder, "CENTER", 0, 0)
                end
            end)
        end
    end
end

local function ApplyCleanMinimapSkin()
    if not Minimap or minimapSkinFrame then return end

    HideElementSafe(MinimapCompassTexture)
    if MinimapCluster and MinimapCluster.BorderTop then
        HideElementSafe(MinimapCluster.BorderTop)
    end

    local zoneBtn = (MinimapCluster and MinimapCluster.ZoneTextButton) or MinimapZoneTextButton
    if zoneBtn then
        zoneBtn:ClearAllPoints()
        zoneBtn:SetPoint("BOTTOM", Minimap, "TOP", 0, 20)
        if MinimapZoneText then
            MinimapZoneText:ClearAllPoints()
            MinimapZoneText:SetPoint("CENTER", zoneBtn, "CENTER", 0, 0)
            MinimapZoneText:SetJustifyH("CENTER")
            MinimapZoneText:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
        end
    end

    -- Match Clock font, thin outline (no heavy drop shadow), crisp white color & 2px lower spacing
    if TimeManagerClockButton then
        TimeManagerClockButton:ClearAllPoints()
        TimeManagerClockButton:SetPoint("TOP", Minimap, "BOTTOM", 0, -18)
        for _, reg in ipairs({ TimeManagerClockButton:GetRegions() }) do
            if reg and reg:IsObjectType("Texture") then
                reg:SetAlpha(0)
            end
        end
        if TimeManagerClockTicker then
            TimeManagerClockTicker:ClearAllPoints()
            TimeManagerClockTicker:SetPoint("CENTER", TimeManagerClockButton, "CENTER", 0, 0)
            TimeManagerClockTicker:SetJustifyH("CENTER")
            TimeManagerClockTicker:SetFontObject(GameFontNormal)
            TimeManagerClockTicker:SetFont(STANDARD_TEXT_FONT, 13, "OUTLINE")
            TimeManagerClockTicker:SetShadowOffset(0, 0)
            TimeManagerClockTicker:SetShadowColor(0, 0, 0, 0)
            TimeManagerClockTicker:SetTextColor(1, 1, 1, 1)
            TimeManagerClockTicker:SetVertexColor(1, 1, 1, 1)
            if not TimeManagerClockTicker.AmelieColorHooked then
                TimeManagerClockTicker.AmelieColorHooked = true
                hooksecurefunc(TimeManagerClockTicker, "SetTextColor", function(self, r, g, b)
                    if r ~= 1 or g ~= 1 or b ~= 1 then
                        self:SetTextColor(1, 1, 1, 1)
                        self:SetVertexColor(1, 1, 1, 1)
                    end
                end)
            end
        end
    end

    local f = CreateFrame("Frame", "AmelieMinimapGlowFrame", Minimap)
    f:SetAllPoints(Minimap)
    f:SetFrameStrata(Minimap:GetFrameStrata())
    f:SetFrameLevel(Minimap:GetFrameLevel() + 6)
    minimapSkinFrame = f

    -- Hide N, E, S, W compass labels
    f.CompassLabels = {}

    UpdateCompassPositions(f)
    HideBottomCoordinates()

    hooksecurefunc(Minimap, "SetSize", function()
        UpdateCompassPositions(f)
    end)

    local compassAcc = 0
    local coordAcc = 0
    f:SetScript("OnUpdate", function(self, elapsed)
        compassAcc = compassAcc + elapsed
        if compassAcc >= 0.05 then
            compassAcc = 0
            if GetCVarBool("rotateMinimap") then
                UpdateCompassPositions(self)
            end
        end
        coordAcc = coordAcc + elapsed
        if coordAcc >= 0.25 then
            coordAcc = 0
            HideBottomCoordinates()
        end
    end)
end

local mapEvents = CreateFrame("Frame")
mapEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
mapEvents:RegisterEvent("ZONE_CHANGED")
mapEvents:RegisterEvent("ZONE_CHANGED_INDOORS")
mapEvents:RegisterEvent("ZONE_CHANGED_NEW_AREA")
mapEvents:RegisterEvent("CVAR_UPDATE")
mapEvents:SetScript("OnEvent", function(_, event, cvarName)
    if event == "PLAYER_ENTERING_WORLD" then
        SetupMinimapHolder()
        ApplyCleanMinimapSkin()
        UpdateCompassPositions(minimapSkinFrame)
        HideBottomCoordinates()
    elseif event == "CVAR_UPDATE" and cvarName == "ROTATE_MINIMAP" then
        UpdateCompassPositions(minimapSkinFrame)
    else
        HideBottomCoordinates()
    end
end)
-- Standalone override: hide N/E/S/W & apply a purple outer halo around the minimap
local function Amelie_HideCompassLabels()
    if minimapSkinFrame and minimapSkinFrame.CompassLabels then
        for _, fs in pairs(minimapSkinFrame.CompassLabels) do
            if fs then
                fs:SetText("")
                fs:SetAlpha(0)
                fs:Hide()
            end
        end
    end
    HideElementSafe(MinimapCompassTexture)
end

local function Amelie_ApplyPurpleMapOutline()
    if not Minimap then return end

    for _, name in ipairs({
        "AmelieMinimapOutline",
        "AmelieMinimapCircularOutline",
        "AmelieMinimapRoundOutline",
        "AmelieMinimapSmoothRing",
        "AmelieMinimapPurpleHalo",
    }) do
        local old = _G[name]
        if old then
            old:SetAlpha(0)
            old:Hide()
        end
    end

    local ringFrame = Minimap.AmelieCustomRing
    if not ringFrame then
        ringFrame = CreateFrame("Frame", "AmelieMinimapCustomRing", Minimap)
        ringFrame:SetFrameStrata(Minimap:GetFrameStrata())
        ringFrame:SetFrameLevel(Minimap:GetFrameLevel() + 6)

        local tex = ringFrame:CreateTexture(nil, "OVERLAY")
        tex:SetAllPoints(ringFrame)
        tex:SetTexture("Interface\\AddOns\\" .. addonName .. "\\Media\\MinimapRing.tga")
        ringFrame.Texture = tex

        Minimap.AmelieCustomRing = ringFrame
    end

    -- Slightly larger ring offset so the dragon ring clears the minimap edge
    ringFrame:ClearAllPoints()
    ringFrame:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -41, 41)
    ringFrame:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", 41, -41)
    ringFrame:Show()
end

local amelieMapFix = CreateFrame("Frame")
amelieMapFix:RegisterEvent("PLAYER_ENTERING_WORLD")
amelieMapFix:RegisterEvent("ZONE_CHANGED_NEW_AREA")
amelieMapFix:SetScript("OnEvent", function()
    if Amelie_HideCompassLabels then
        Amelie_HideCompassLabels()
    end
    Amelie_ApplyPurpleMapOutline()
end)