-- DamageMeter.lua: Single-Window Faded-Glass Damage Meter (Larger Size, No Numbers, Current/Overall Toggle)
local addonName, ns = ...

local DEFAULT_DM_WIDTH = 245
local DEFAULT_DM_HEIGHT = 168
local ROW_HEIGHT = 21
local ROW_GAP = 2
local HEADER_HEIGHT = 22

ns.DEFAULT_DM_WIDTH = DEFAULT_DM_WIDTH
ns.DEFAULT_DM_HEIGHT = DEFAULT_DM_HEIGHT
ns.dmTestMode = false

local dmHolder = nil
local dmFrame = nil
local dmRows = {}
local sessionMode = "Current" -- "Current" or "Overall"

local SAMPLE_OVERALL_DATA = {
    { rank = 1, name = "Vaelen",  class = "DEMONHUNTER", total = 482500000, isPlayer = false },
    { rank = 2, name = "Kaelen",  class = "MAGE",        total = 459200000, isPlayer = false },
    { rank = 3, name = "Thoren",  class = "WARRIOR",     total = 431400000, isPlayer = false },
    { rank = 4, name = "Mira",    class = "WARLOCK",     total = 402800000, isPlayer = false },
    { rank = 5, name = "Garrick", class = "HUNTER",      total = 385600000, isPlayer = false },
    { rank = 8, name = "Amelie",  class = "MONK",        total = 358400000, isPlayer = true  },
}

local SAMPLE_CURRENT_DATA = {
    { rank = 1, name = "Kaelen",  class = "MAGE",        total = 139200000, isPlayer = false },
    { rank = 2, name = "Vaelen",  class = "DEMONHUNTER", total = 134500000, isPlayer = false },
    { rank = 3, name = "Thoren",  class = "WARRIOR",     total = 121400000, isPlayer = false },
    { rank = 4, name = "Garrick", class = "HUNTER",      total = 115600000, isPlayer = false },
    { rank = 5, name = "Mira",    class = "WARLOCK",     total = 108900000, isPlayer = false },
    { rank = 7, name = "Amelie",  class = "MONK",        total = 98400000,  isPlayer = true  },
}

local function SuppressBlizzardDefaultDamageMeter()
    if GetCVar("damageMeterEnabled") ~= nil and not GetCVarBool("damageMeterEnabled") then
        SetCVar("damageMeterEnabled", "1")
    end
    if DamageMeter then
        DamageMeter:SetAlpha(0)
        DamageMeter:Hide()
        if not DamageMeter.AmelieHiddenHook then
            DamageMeter.AmelieHiddenHook = true
            hooksecurefunc(DamageMeter, "Show", function(self)
                self:SetAlpha(0)
                self:Hide()
            end)
        end
    end
end

local function CreateDamageRow(parent)
    local row = CreateFrame("StatusBar", nil, parent)
    row:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    row:SetStatusBarColor(0.20, 0.76, 0.94, 0.78)
    row:SetHeight(ROW_HEIGHT)
    row:SetMinMaxValues(0, 100)
    row:SetValue(0)
    row:Hide()

    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(row)
    bg:SetColorTexture(0.03, 0.05, 0.08, 0.55)

    local glassGrad = row:CreateTexture(nil, "ARTWORK")
    glassGrad:SetAllPoints(row)
    glassGrad:SetTexture("Interface\\Buttons\\WHITE8X8")
    if glassGrad.SetGradient and CreateColor then
        glassGrad:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.16), CreateColor(1, 1, 1, 0.12))
    else
        glassGrad:SetVertexColor(1, 1, 1, 0.06)
    end

    local pinDivider = row:CreateTexture(nil, "OVERLAY")
    pinDivider:SetHeight(1)
    pinDivider:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 1)
    pinDivider:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, 1)
    pinDivider:SetColorTexture(0.28, 0.88, 0.94, 0.75)
    pinDivider:Hide()
    row.PinDivider = pinDivider

    local nameText = row:CreateFontString(nil, "OVERLAY")
    nameText:SetPoint("LEFT", row, "LEFT", 6, 0)
    nameText:SetPoint("RIGHT", row, "RIGHT", -6, 0)
    nameText:SetJustifyH("LEFT")
    nameText:SetWordWrap(false)
    nameText:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
    nameText:SetTextColor(1, 1, 1, 1)
    row.NameText = nameText

    return row
end

local function GetDamageEntries()
    if ns.dmTestMode and ns.uiUnlocked then
        if sessionMode == "Overall" then
            return SAMPLE_OVERALL_DATA, 482500000
        else
            return SAMPLE_CURRENT_DATA, 139200000
        end
    end

    if not C_DamageMeter or not C_DamageMeter.GetCombatSessionFromType or not Enum or not Enum.DamageMeterSessionType then
        return {}, 0
    end

    local sType = (sessionMode == "Overall") and Enum.DamageMeterSessionType.Overall or Enum.DamageMeterSessionType.Current
    local dType = Enum.DamageMeterType and Enum.DamageMeterType.DamageDone or 0
    local ok, session = pcall(C_DamageMeter.GetCombatSessionFromType, sType, dType)
    if not ok or not session or not session.combatSources then
        return {}, 0
    end

    local entries = {}
    local maxVal = 0
    local isSecretMax = issecretvalue and issecretvalue(session.maxAmount)
    if session.maxAmount and not isSecretMax then
        maxVal = session.maxAmount
    end

        -- Build GUID -> Name/Class lookup from party/raid roster so secret names in combat resolve cleanly
    local guidNames, guidClasses = {}, {}
    local function CacheUnit(u)
        if UnitExists(u) then
            local g = UnitGUID(u)
            if g and (not issecretvalue or not issecretvalue(g)) then
                guidNames[g] = UnitName(u)
                guidClasses[g] = select(2, UnitClass(u))
            end
        end
    end
    CacheUnit("player")
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do CacheUnit("raid" .. i) end
    elseif IsInGroup() then
        for i = 1, GetNumSubgroupMembers() do CacheUnit("party" .. i) end
    end

    local canSort = true
    for idx, src in ipairs(session.combatSources) do
        local isPlayer = src.isLocalPlayer == true
        local guid = (not issecretvalue or not issecretvalue(src.sourceGUID)) and src.sourceGUID or nil
        local rawName = (not issecretvalue or not issecretvalue(src.name)) and src.name or nil
        local name = rawName or (isPlayer and UnitName("player")) or (guid and guidNames[guid]) or ("Player " .. idx)
        local rawClass = (not issecretvalue or not issecretvalue(src.classFilename)) and src.classFilename or nil
        local classFile = rawClass or (isPlayer and select(2, UnitClass("player"))) or (guid and guidClasses[guid]) or nil
        local total = src.totalAmount
        local isSecretTotal = issecretvalue and issecretvalue(total)

        if isSecretTotal or type(total) ~= "number" then
            canSort = false
        elseif total > maxVal then
            maxVal = total
        end

        table.insert(entries, {
            rank = idx,
            name = name,
            class = classFile,
            total = total,
            sortVal = (not isSecretTotal and type(total) == "number") and total or 0,
            isPlayer = isPlayer,
        })
    end

    if canSort and #entries > 1 then
        table.sort(entries, function(a, b)
            return a.sortVal > b.sortVal
        end)
        for idx, e in ipairs(entries) do
            e.rank = idx
        end
        if entries[1].sortVal > maxVal then
            maxVal = entries[1].sortVal
        end
    end

    return entries, maxVal

end

local function RenderRow(row, entry, maxVal, isPinnedBottom)
    if not entry then
        row:Hide()
        return
    end

    row.PinDivider:SetShown(isPinnedBottom == true)

    local cc = entry.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[entry.class]
    if cc then
        row:SetStatusBarColor(cc.r, cc.g, cc.b, entry.isPlayer and 0.88 or 0.72)
    else
        row:SetStatusBarColor(0.20, 0.76, 0.94, 0.78)
    end

    pcall(function()
        if maxVal and maxVal > 0 and entry.total then
            row:SetMinMaxValues(0, maxVal)
            row:SetValue(entry.total)
        else
            row:SetMinMaxValues(0, 1)
            row:SetValue(1)
        end
    end)

    row.NameText:SetTextColor(1, 1, 1, 1)
    row.NameText:SetText(string.format("%d. %s", entry.rank, tostring(entry.name or "")))

    row:Show()
end

local function RefreshAmelieDamageMeter()
    if not dmFrame or not dmFrame:IsShown() then return end

    local bodyH = (dmFrame:GetHeight() or DEFAULT_DM_HEIGHT) - HEADER_HEIGHT - 6
    local maxVisibleRows = math.max(1, math.floor((bodyH + ROW_GAP) / (ROW_HEIGHT + ROW_GAP)))

    for i = #dmRows + 1, maxVisibleRows do
        dmRows[i] = CreateDamageRow(dmFrame)
    end

    local entries, maxVal = GetDamageEntries()
    local totalEntries = #entries

    if totalEntries == 0 then
        for i = 1, #dmRows do
            dmRows[i]:Hide()
        end
        if dmFrame.EmptyText then
            dmFrame.EmptyText:Show()
        end
        return
    end

    if dmFrame.EmptyText then
        dmFrame.EmptyText:Hide()
    end

    local playerEntry = nil
    local playerIndex = nil
    for idx, e in ipairs(entries) do
        if e.isPlayer then
            playerEntry = e
            playerIndex = idx
            break
        end
    end

    local displayList = {}
    local pinnedLast = false

    if playerEntry and playerIndex and playerIndex > maxVisibleRows and maxVisibleRows >= 2 then
        for i = 1, maxVisibleRows - 1 do
            displayList[i] = entries[i]
        end
        displayList[maxVisibleRows] = playerEntry
        pinnedLast = true
    else
        for i = 1, math.min(maxVisibleRows, totalEntries) do
            displayList[i] = entries[i]
        end
    end

    for i = 1, #dmRows do
        local row = dmRows[i]
        local entry = displayList[i]
        if entry then
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", dmFrame, "TOPLEFT", 3, -(HEADER_HEIGHT + 3 + (i - 1) * (ROW_HEIGHT + ROW_GAP)))
            row:SetPoint("TOPRIGHT", dmFrame, "TOPRIGHT", -3, -(HEADER_HEIGHT + 3 + (i - 1) * (ROW_HEIGHT + ROW_GAP)))
            RenderRow(row, entry, maxVal, pinnedLast and i == maxVisibleRows)
        else
            row:Hide()
        end
    end
end
ns.RefreshAmelieDamageMeter = RefreshAmelieDamageMeter

local function ApplyDamageMeterSize()
    if not dmHolder or not dmFrame then return end
    AmelieDB = AmelieDB or {}
    local w = AmelieDB.dmWidth or DEFAULT_DM_WIDTH
    local h = AmelieDB.dmHeight or DEFAULT_DM_HEIGHT
    dmHolder:SetSize(w, h)
    dmFrame:SetSize(w, h)
    RefreshAmelieDamageMeter()
end
ns.ApplyDamageMeterSize = ApplyDamageMeterSize

local function ToggleAmelieDamageMeter()
    if not dmFrame then return end
    AmelieDB = AmelieDB or {}
    local shouldHide = dmFrame:IsShown()
    AmelieDB.hideDamageMeter = shouldHide
    if shouldHide then
        dmFrame:Hide()
    else
        dmFrame:Show()
        RefreshAmelieDamageMeter()
    end
    local status = shouldHide and "|cffff3333[OFF]|r" or "|cff00ff00[ON]|r"
    print("|cffffd100[UI Toggle]|r Damage Meter: " .. status)
end
ns.ToggleAmelieDamageMeter = ToggleAmelieDamageMeter

local function SetupDamageMeter()
    if dmHolder or not ns.Amelie or not ns.AttachDragOverlay then return end
    AmelieDB = AmelieDB or {}
    local w = AmelieDB.dmWidth or DEFAULT_DM_WIDTH
    local h = AmelieDB.dmHeight or DEFAULT_DM_HEIGHT

    local cfg = {
        id = "damagemeter",
        shortLabel = "DPS",
        label = "Damage Meter",
        isBlizzMover = true,
        defaultPoint = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -24, 180 },
    }
    local holder = CreateFrame("Frame", "AmelieDamageMeterHolder", UIParent)
    holder:SetSize(w, h)
    holder:SetMovable(true)
    holder:SetClampedToScreen(true)
    holder.config = cfg
    ns.Amelie["damagemeter"] = holder
	dmHolder = holder
if ns.ApplySavedHolderPosition then
ns.ApplySavedHolderPosition(holder, cfg)
else
holder:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -24, 180)
end
ns.AttachDragOverlay(holder, cfg)
local f = CreateFrame("Frame", "AmelieDamageMeterFrame", UIParent, "BackdropTemplate")
f:SetAllPoints(holder)
f:SetFrameStrata("LOW")
f:SetBackdrop({
bgFile = "Interface\Buttons\WHITE8X8",
edgeFile = "Interface\Buttons\WHITE8X8",
edgeSize = 1,
})
f:SetBackdropColor(0.05, 0.08, 0.12, 0.78)
f:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.85)
dmFrame = f
local topSheen = f:CreateTexture(nil, "ARTWORK")
topSheen:SetHeight(1)
topSheen:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
topSheen:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
topSheen:SetColorTexture(0.55, 0.96, 1.0, 0.45)
local headerDivider = f:CreateTexture(nil, "ARTWORK")
headerDivider:SetHeight(1)
headerDivider:SetPoint("TOPLEFT", f, "TOPLEFT", 3, -HEADER_HEIGHT)
headerDivider:SetPoint("TOPRIGHT", f, "TOPRIGHT", -3, -HEADER_HEIGHT)
headerDivider:SetColorTexture(0.28, 0.88, 0.94, 0.35)
-- Header Title ("Current" or "Overall")
local titleText = f:CreateFontString(nil, "OVERLAY")
titleText:SetPoint("LEFT", f, "TOPLEFT", 6, -(HEADER_HEIGHT * 0.5))
titleText:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
titleText:SetTextColor(0.28, 0.88, 0.94, 1)
titleText:SetText(sessionMode)
f.TitleText = titleText
-- Reset Button ("R") on far right
local resetBtn = CreateFrame("Button", nil, f)
resetBtn:SetSize(18, HEADER_HEIGHT - 2)
resetBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -1)
local resetText = resetBtn:CreateFontString(nil, "OVERLAY")
resetText:SetPoint("CENTER", resetBtn, "CENTER", 0, 0)
resetText:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
resetText:SetTextColor(1, 1, 1, 1)
resetText:SetText("R")
resetBtn:SetScript("OnEnter", function()
resetText:SetTextColor(0.28, 0.98, 0.78, 1)
end)
resetBtn:SetScript("OnLeave", function()
resetText:SetTextColor(1, 1, 1, 1)
end)
resetBtn:SetScript("OnClick", function()
if C_DamageMeter and C_DamageMeter.ResetAllCombatSessions then
pcall(C_DamageMeter.ResetAllCombatSessions)
end
RefreshAmelieDamageMeter()
PlaySound(850)
end)
-- Mode Toggle Button ("M") right next to "R" to switch between Current & Overall
local modeBtn = CreateFrame("Button", nil, f)
modeBtn:SetSize(18, HEADER_HEIGHT - 2)
modeBtn:SetPoint("RIGHT", resetBtn, "LEFT", -2, 0)
local modeText = modeBtn:CreateFontString(nil, "OVERLAY")
modeText:SetPoint("CENTER", modeBtn, "CENTER", 0, 0)
modeText:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
modeText:SetTextColor(1, 1, 1, 1)
modeText:SetText("M")
modeBtn:SetScript("OnEnter", function()
modeText:SetTextColor(0.28, 0.98, 0.78, 1)
end)
modeBtn:SetScript("OnLeave", function()
modeText:SetTextColor(1, 1, 1, 1)
end)
modeBtn:SetScript("OnClick", function()
sessionMode = (sessionMode == "Current") and "Overall" or "Current"
titleText:SetText(sessionMode)
RefreshAmelieDamageMeter()
PlaySound(850)
end)
local emptyText = f:CreateFontString(nil, "OVERLAY")
emptyText:SetPoint("CENTER", f, "CENTER", 0, -8)
emptyText:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
emptyText:SetTextColor(1, 1, 1, 0.65)
emptyText:SetText("No damage recorded")
f.EmptyText = emptyText
if AmelieDB.hideDamageMeter then
f:Hide()
else
f:Show()
end
local ticker = 0
f:SetScript("OnUpdate", function(_, elapsed)
ticker = ticker + elapsed
local interval = InCombatLockdown() and 0.15 or 0.50
if ticker < interval then return end
ticker = 0
RefreshAmelieDamageMeter()
end)

RefreshAmelieDamageMeter()
end
local dmEvents = CreateFrame("Frame")
dmEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
dmEvents:RegisterEvent("PLAYER_REGEN_DISABLED")
dmEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
dmEvents:RegisterEvent("GROUP_ROSTER_UPDATE")
pcall(function() dmEvents:RegisterEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED") end)

dmEvents:SetScript("OnEvent", function(_, event, isInitialLogin, isReloadingUi)
    if event == "PLAYER_ENTERING_WORLD" then
        SuppressBlizzardDefaultDamageMeter()
        local inInstance, instanceType = IsInInstance()
        local enteringInstancedContent = inInstance and (instanceType == "party" or instanceType == "raid" or instanceType == "arena" or instanceType == "pvp" or instanceType == "scenario")
        if isInitialLogin or isReloadingUi or enteringInstancedContent then
            if C_DamageMeter and C_DamageMeter.ResetAllCombatSessions then
                pcall(C_DamageMeter.ResetAllCombatSessions)
            end
        end
        SetupDamageMeter()
        RefreshAmelieDamageMeter()
    else
        RefreshAmelieDamageMeter()
    end
end)
