-- RaidFrames.lua: Independent Faded-Glass Party & Raid Frames (No Resource Bar, Energy-Deflector Absorbs, Shared Dispellable Debuffs & Test Preview)
local addonName, ns = ...

local DEFAULT_PARTY_CELL_W = 120
local DEFAULT_PARTY_CELL_H = 38
local DEFAULT_RAID_CELL_W = 92
local DEFAULT_RAID_CELL_H = 32
local DEFAULT_FRIENDLY_ARENA_CELL_W = 140
local DEFAULT_FRIENDLY_ARENA_CELL_H = 38
local CELL_GAP = 3
local MAX_PARTY_CELLS = 5
local MAX_FRIENDLY_ARENA_CELLS = 5
local MAX_COLS = 5
local MAX_RAID_CELLS = 40

ns.DEFAULT_PARTY_CELL_W = DEFAULT_PARTY_CELL_W
ns.DEFAULT_PARTY_CELL_H = DEFAULT_PARTY_CELL_H
ns.DEFAULT_RAID_CELL_W = DEFAULT_RAID_CELL_W
ns.DEFAULT_RAID_CELL_H = DEFAULT_RAID_CELL_H
ns.DEFAULT_FRIENDLY_ARENA_CELL_W = DEFAULT_FRIENDLY_ARENA_CELL_W
ns.DEFAULT_FRIENDLY_ARENA_CELL_H = DEFAULT_FRIENDLY_ARENA_CELL_H

local partyHolder = nil
local raidHolder = nil
local friendlyArenaHolder = nil
local partyCells = {}
local raidCells = {}
local friendlyArenaCells = {}

ns.partyFrameTestMode = false
ns.raidFrameTestMode = false
ns.friendlyArenaFrameTestMode = false

local function IsInArenaInstance()
    local _, instanceType = IsInInstance()
    return instanceType == "arena"
end

local DEBUFF_TYPE_COLORS = {
    Magic   = { 0.20, 0.60, 1.00 },
    Curse   = { 0.65, 0.25, 0.95 },
    Disease = { 0.72, 0.52, 0.18 },
    Poison  = { 0.15, 0.78, 0.28 },
    None    = { 0.85, 0.24, 0.24 },
}

local TEST_RAID_DATA = {
    { name = "Amelie",     class = "MONK",        hp = 100, absorb = 35, debuffs = { { type = "Magic", icon = 135812 }, { type = "Poison", icon = 136085 } }, buffs = { 119611, 124682 } },
    { name = "Kaelen",     class = "MAGE",        hp = 82,  absorb = 0,  debuffs = { { type = "Poison", icon = 136085 } }, buffs = { 135934 } },
    { name = "Lyra",       class = "PRIEST",      hp = 94,  absorb = 20, debuffs = { { type = "Curse", icon = 136139 }, { type = "Magic", icon = 135739 }, { type = "Disease", icon = 136066 } }, buffs = { 139, 17 } },
    { name = "Thoren",     class = "WARRIOR",     hp = 68,  absorb = 45, debuffs = { { type = "Disease", icon = 136066 } }, buffs = { 135934 } },
    { name = "Seraphina",  class = "PALADIN",     hp = 100, absorb = 0,  debuffs = {}, buffs = { 53563, 156910 } },
    { name = "Vaelen",     class = "DEMONHUNTER", hp = 74,  absorb = 15, debuffs = { { type = "Magic", icon = 135848 } }, buffs = {} },
    { name = "Draven",     class = "DEATHKNIGHT", hp = 91,  absorb = 0,  debuffs = {}, buffs = { 135934 } },
    { name = "Elowen",     class = "DRUID",       hp = 58,  absorb = 30, debuffs = { { type = "Poison", icon = 132104 }, { type = "Curse", icon = 136175 } }, buffs = { 774, 8936 } },
    { name = "Garrick",    class = "HUNTER",      hp = 100, absorb = 0,  debuffs = {}, buffs = {} },
    { name = "Mira",       class = "WARLOCK",     hp = 87,  absorb = 25, debuffs = { { type = "Curse", icon = 136175 } }, buffs = {} },
    { name = "Sylas",      class = "ROGUE",       hp = 63,  absorb = 0,  debuffs = { { type = "Disease", icon = 135978 } }, buffs = {} },
    { name = "Nymeria",    class = "SHAMAN",      hp = 96,  absorb = 10, debuffs = {}, buffs = { 61295 } },
    { name = "Torin",      class = "EVOKER",      hp = 100, absorb = 0,  debuffs = {}, buffs = { 355941 } },
    { name = "Isolde",     class = "PRIEST",      hp = 79,  absorb = 40, debuffs = { { type = "Magic", icon = 135739 } }, buffs = { 139 } },
    { name = "Ronan",      class = "PALADIN",     hp = 88,  absorb = 0,  debuffs = {}, buffs = { 53563 } },
    { name = "Freya",      class = "MONK",        hp = 71,  absorb = 18, debuffs = { { type = "Poison", icon = 136085 } }, buffs = { 119611 } },
    { name = "Bram",       class = "WARRIOR",     hp = 95,  absorb = 0,  debuffs = {}, buffs = {} },
    { name = "Talia",      class = "MAGE",        hp = 66,  absorb = 22, debuffs = { { type = "Curse", icon = 136139 } }, buffs = {} },
    { name = "Corin",      class = "DRUID",       hp = 100, absorb = 0,  debuffs = {}, buffs = { 774 } },
    { name = "Aria",       class = "HUNTER",      hp = 84,  absorb = 12, debuffs = {}, buffs = {} },
}

local function IsRaidClassColorEnabled()
    return AmelieDB and AmelieDB.raidClassColor == true
end

local function IsCustomRaidFramesEnabled()
    return AmelieDB == nil or AmelieDB.useCustomRaidFrames ~= false
end
ns.IsCustomRaidFramesEnabled = IsCustomRaidFramesEnabled

local function IsDispellableOnlyEnabled()
    return AmelieDB == nil or AmelieDB.raidDispellableOnly ~= false
end

local function GetPlayerDispelCapabilities()
    local _, classFile = UnitClass("player")
    local spec = GetSpecialization and GetSpecialization()
    local canDispel = {}

    if classFile == "MONK" then
        canDispel.Poison = true
        canDispel.Disease = true
        if spec == 2 then canDispel.Magic = true end
    elseif classFile == "PRIEST" then
        canDispel.Magic = true
        if spec == 1 or spec == 2 then canDispel.Disease = true end
    elseif classFile == "PALADIN" then
        canDispel.Poison = true
        canDispel.Disease = true
        if spec == 1 then canDispel.Magic = true end
    elseif classFile == "SHAMAN" then
        canDispel.Curse = true
        if spec == 3 then canDispel.Magic = true end
    elseif classFile == "DRUID" then
        canDispel.Curse = true
        canDispel.Poison = true
        if spec == 4 then canDispel.Magic = true end
    elseif classFile == "MAGE" then
        canDispel.Curse = true
    elseif classFile == "EVOKER" then
        canDispel.Poison = true
        if spec == 2 then canDispel.Magic = true end
        if IsPlayerSpell and IsPlayerSpell(374251) then
            canDispel.Curse = true
            canDispel.Disease = true
        end
    elseif classFile == "WARLOCK" then
        if IsSpellKnown and IsSpellKnown(89808, true) then
            canDispel.Magic = true
        end
    end

    return canDispel
end

local function SetBlizzardCompactFramesHidden(hide)
    if InCombatLockdown() then return end
    for _, frame in ipairs({ CompactRaidFrameManager, CompactRaidFrameContainer, PartyFrame }) do
        if frame then
            frame:SetAlpha(hide and 0 or 1)
            frame:EnableMouse(not hide)
            if hide then
                frame:Hide()
            end
        end
    end
    if PartyFrame and PartyFrame.PartyMemberFramePool then
        for memberFrame in PartyFrame.PartyMemberFramePool:EnumerateActive() do
            memberFrame:SetAlpha(hide and 0 or 1)
            memberFrame:EnableMouse(not hide)
        end
    end
end

local function AttachEnergyDeflectorAbsorb(hb)
    local sb = CreateFrame("StatusBar", nil, hb)
    sb:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    sb:SetStatusBarColor(0.28, 0.88, 0.94, 0.85)
    sb:SetReverseFill(true)
    sb:SetFrameStrata(hb:GetFrameStrata())
    sb:SetFrameLevel(hb:GetFrameLevel() + 5)
    sb:SetAllPoints(hb)
    sb:SetMinMaxValues(0, 1)
    sb:SetValue(0)
    sb:EnableMouse(false)
    sb:Hide()

    local fillTex = sb:GetStatusBarTexture()

    local sheen = sb:CreateTexture(nil, "OVERLAY")
    sheen:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark")
    sheen:SetBlendMode("ADD")
    sheen:SetVertexColor(0.68, 0.94, 1.0, 0.75)
    sheen:SetAllPoints(fillTex or sb)

    local shieldCrest = sb:CreateTexture(nil, "OVERLAY", nil, 4)
    shieldCrest:SetBlendMode("ADD")
    shieldCrest:SetSize(8, (hb:GetHeight() or 28) + 4)
    shieldCrest:SetPoint("LEFT", fillTex or sb, "LEFT", -1, 0)
    shieldCrest:SetTexture("Interface\\CastingBar\\UI-CastingBar-Arena-Shield")
    shieldCrest:SetTexCoord(0.12, 0.48, 0.14, 0.86)
    shieldCrest:SetVertexColor(0.65, 0.97, 1.0, 1.0)
    sb.ShieldCrest = shieldCrest

    local shieldBackCap = sb:CreateTexture(nil, "OVERLAY", nil, 4)
    shieldBackCap:SetBlendMode("ADD")
    shieldBackCap:SetSize(8, (hb:GetHeight() or 28) + 4)
    shieldBackCap:SetPoint("RIGHT", sb, "RIGHT", 1, 0)
    shieldBackCap:SetTexture("Interface\\CastingBar\\UI-CastingBar-Arena-Shield")
    shieldBackCap:SetTexCoord(0.48, 0.12, 0.14, 0.86)
    shieldBackCap:SetVertexColor(0.55, 0.94, 1.0, 0.95)
    sb.ShieldBackCap = shieldBackCap

    local topRail = sb:CreateTexture(nil, "OVERLAY", nil, 3)
    topRail:SetBlendMode("ADD")
    topRail:SetHeight(1.5)
    topRail:SetPoint("TOPLEFT", fillTex or sb, "TOPLEFT", 1, 0)
    topRail:SetPoint("TOPRIGHT", sb, "TOPRIGHT", -1, 0)
    topRail:SetColorTexture(0.65, 0.97, 1.0, 0.85)

    local botRail = sb:CreateTexture(nil, "OVERLAY", nil, 3)
    botRail:SetBlendMode("ADD")
    botRail:SetHeight(1.5)
    botRail:SetPoint("BOTTOMLEFT", fillTex or sb, "BOTTOMLEFT", 1, 0)
    botRail:SetPoint("BOTTOMRIGHT", sb, "BOTTOMRIGHT", -1, 0)
    botRail:SetColorTexture(0.18, 0.96, 0.72, 0.90)

    return sb
end

local function CreateGroupCell(globalName)
    local cell = CreateFrame("Button", globalName, UIParent, "SecureUnitButtonTemplate")
    cell:SetFrameStrata("LOW")
    cell:SetAttribute("*type1", "target")
    cell:SetAttribute("*type2", "togglemenu")
    cell:RegisterForClicks("AnyUp")
    cell:Show()

    local visual = CreateFrame("Frame", nil, cell, "BackdropTemplate")
    visual:SetAllPoints(cell)
    visual:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    visual:SetBackdropColor(0.05, 0.08, 0.12, 0.75)
    visual:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.85)
    visual:SetAlpha(0)
    cell.Visual = visual

    local topSheen = visual:CreateTexture(nil, "ARTWORK")
    topSheen:SetHeight(1)
    topSheen:SetPoint("TOPLEFT", visual, "TOPLEFT", 1, -1)
    topSheen:SetPoint("TOPRIGHT", visual, "TOPRIGHT", -1, -1)
    topSheen:SetColorTexture(0.55, 0.96, 1.0, 0.45)

    local hp = CreateFrame("StatusBar", nil, visual)
    hp:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    hp:SetStatusBarColor(0.20, 0.76, 0.94, 0.78)
    hp:SetPoint("TOPLEFT", visual, "TOPLEFT", 2, -2)
    hp:SetPoint("BOTTOMRIGHT", visual, "BOTTOMRIGHT", -2, 2)
    cell.HealthBar = hp

    local hpBG = hp:CreateTexture(nil, "BACKGROUND")
    hpBG:SetAllPoints(hp)
    hpBG:SetColorTexture(0.04, 0.07, 0.11, 0.58)

    local glassGrad = hp:CreateTexture(nil, "ARTWORK")
    glassGrad:SetAllPoints(hp)
    glassGrad:SetTexture("Interface\\Buttons\\WHITE8X8")
    if glassGrad.SetGradient and CreateColor then
        glassGrad:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.18), CreateColor(1, 1, 1, 0.14))
    else
        glassGrad:SetVertexColor(1, 1, 1, 0.08)
    end

    cell.AbsorbBar = AttachEnergyDeflectorAbsorb(hp)
    if visual and visual.EnableMouse then visual:EnableMouse(false) end
    if cell.AbsorbBar and cell.AbsorbBar.EnableMouse then cell.AbsorbBar:EnableMouse(false) end

    local overlay = CreateFrame("Frame", nil, visual)
    overlay:SetAllPoints(hp)
    overlay:SetFrameLevel(hp:GetFrameLevel() + 8)

    local roleIcon = overlay:CreateTexture(nil, "OVERLAY")
    roleIcon:SetSize(13, 13)
    roleIcon:SetPoint("BOTTOMLEFT", overlay, "BOTTOMLEFT", 4, 2)
    roleIcon:SetTexture("Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES")
    roleIcon:Hide()
    cell.RoleIcon = roleIcon

    local nameText = overlay:CreateFontString(nil, "OVERLAY")
    nameText:SetPoint("TOPLEFT", overlay, "TOPLEFT", 5, -3)
    nameText:SetPoint("TOPRIGHT", overlay, "TOPRIGHT", -4, -3)
    nameText:SetJustifyH("LEFT")
    nameText:SetWordWrap(false)
    nameText:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
    nameText:SetShadowColor(0, 0, 0, 0)
    nameText:SetShadowOffset(0, 0)
    nameText:SetTextColor(1, 1, 1, 1)
    cell.NameText = nameText

    local hpText = overlay:CreateFontString(nil, "OVERLAY")
    hpText:SetPoint("BOTTOMLEFT", overlay, "BOTTOMLEFT", 5, 3)
    hpText:SetJustifyH("LEFT")
    hpText:SetFont("Fonts/ARIALN.TTF", 10, "OUTLINE")
    hpText:SetTextColor(0.85, 0.98, 1.0, 1)
    hpText:Hide()
    cell.HealthText = hpText

    -- Single clean Cyan Leader Crown next to role icon (bottom-left)
    local leaderIcon = overlay:CreateTexture(nil, "OVERLAY")
    leaderIcon:SetSize(11, 11)
    leaderIcon:SetPoint("BOTTOMLEFT", overlay, "BOTTOMLEFT", 19, 3)
    leaderIcon:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon")
    leaderIcon:SetDesaturated(true)
    leaderIcon:SetVertexColor(0.35, 0.94, 1.0, 1)
    leaderIcon:Hide()
    cell.LeaderIcon = leaderIcon
cell.DebuffIcons = {}
    for d = 1, 2 do
        local dFrame = CreateFrame("Frame", nil, overlay, "BackdropTemplate")
        dFrame:SetSize(12, 12)
        dFrame:SetPoint("BOTTOMRIGHT", overlay, "BOTTOMRIGHT", -3 - ((d - 1) * 14), 3)
        dFrame:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        dFrame:SetBackdropColor(0.04, 0.06, 0.09, 0.92)
        dFrame:SetBackdropBorderColor(0.85, 0.24, 0.24, 0.95)
        local iconTex = dFrame:CreateTexture(nil, "ARTWORK")
        iconTex:SetPoint("TOPLEFT", dFrame, "TOPLEFT", 1, -1)
        iconTex:SetPoint("BOTTOMRIGHT", dFrame, "BOTTOMRIGHT", -1, 1)
        iconTex:SetTexCoord(0.10, 0.90, 0.10, 0.90)
        dFrame.Icon = iconTex
        dFrame:Hide()
        cell.DebuffIcons[d] = dFrame
    end

    cell.BuffIcons = {}

    local dispelOutline = CreateFrame("Frame", nil, visual, "BackdropTemplate")
    dispelOutline:SetPoint("TOPLEFT", visual, "TOPLEFT", -2, 2)
    dispelOutline:SetPoint("BOTTOMRIGHT", visual, "BOTTOMRIGHT", 2, -2)
    dispelOutline:SetFrameLevel(overlay:GetFrameLevel() + 10)
    dispelOutline:SetBackdrop({
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 3,
    })
    dispelOutline:SetBackdropBorderColor(0.20, 0.60, 1.00, 1)
    dispelOutline:Hide()
    cell.DispelOutline = dispelOutline

    return cell
end
local function GetActivePartyUnitList()
    local units = {}
    if IsInArenaInstance() then return units end
    if IsInGroup() and not IsInRaid() then
        table.insert(units, "player")
        local count = GetNumSubgroupMembers()
        for i = 1, math.min(4, count) do
            table.insert(units, "party" .. i)
        end
    end
    return units
end
local function GetActiveRaidUnitList()
    local units = {}
    if IsInArenaInstance() then return units end
    if IsInRaid() then
        local count = GetNumGroupMembers()
        for i = 1, math.min(MAX_RAID_CELLS, count) do
            table.insert(units, "raid" .. i)
        end
    end
    return units
end
local function GetActiveFriendlyArenaUnitList()
    local units = {}
    if not IsInArenaInstance() then return units end
    table.insert(units, "player")
    if IsInRaid() then
        local count = GetNumGroupMembers()
        for i = 1, math.min(MAX_FRIENDLY_ARENA_CELLS, count) do
            local u = "raid" .. i
            if UnitExists(u) and not UnitIsUnit(u, "player") then
                table.insert(units, u)
            end
        end
    elseif IsInGroup() then
        local count = GetNumSubgroupMembers()
        for i = 1, math.min(4, count) do
            table.insert(units, "party" .. i)
        end
    end
    return units
end
local function SetCellDispelOutline(cell, dispelType)
    local outline = cell and cell.DispelOutline
    if not outline then return end
    if not dispelType then
        outline:Hide()
        return
    end
    local col = DEBUFF_TYPE_COLORS[dispelType] or DEBUFF_TYPE_COLORS.None
    outline:SetBackdropBorderColor(col[1], col[2], col[3], 1)
    outline:Show()
end

local function UpdateCellDebuffs(cell, unit, isTest)
    if type(cell) ~= "table" or type(cell.DebuffIcons) ~= "table" then return end
    for d = 1, #cell.DebuffIcons do
        local dFrame = cell.DebuffIcons[d]
        if dFrame and dFrame.Hide then
            dFrame:Hide()
        end
    end
SetCellDispelOutline(cell, nil)

    local dispelOnly = IsDispellableOnlyEnabled()
    if not dispelOnly then
        return
    end

    local canDispel = GetPlayerDispelCapabilities()
    local activeOutlineType = nil

    if isTest and ns.uiUnlocked then
        local sample = TEST_RAID_DATA[cell.index]
        if sample and type(sample.debuffs) == "table" then
            local hasCapabilities = next(canDispel) ~= nil
            local shown = 0
            for _, entry in ipairs(sample.debuffs) do
                local matches = entry.icon and (hasCapabilities and canDispel[entry.type] or (not hasCapabilities and entry.type ~= nil))
                if matches and not activeOutlineType then
                    activeOutlineType = entry.type
                end
            end
        end
        SetCellDispelOutline(cell, activeOutlineType)
        return
    end

    if not unit or not UnitExists(unit) then return end
    if not C_UnitAuras or not C_UnitAuras.GetDebuffDataByIndex then return end
    local shownCount = 0
    for i = 1, 40 do
        local ok, auraData = pcall(C_UnitAuras.GetDebuffDataByIndex, unit, i)
        if not ok or not auraData then break end
        local icon = auraData.icon
        local dispelName = auraData.dispelName
        local isSecretType = issecretvalue and issecretvalue(dispelName)
        local isSecretIcon = issecretvalue and issecretvalue(icon)
        local isDispellable = (not isSecretType) and dispelName ~= nil and canDispel[dispelName] == true
        if isDispellable and not activeOutlineType then
            activeOutlineType = dispelName
        end
    end
    SetCellDispelOutline(cell, activeOutlineType)
end

local function UpdateCellBuffs(cell, unit, isTest)
    if type(cell) ~= "table" or type(cell.BuffIcons) ~= "table" then return end
    for b = 1, #cell.BuffIcons do
        local bFrame = cell.BuffIcons[b]
        if bFrame and bFrame.Hide then
            bFrame:Hide()
        end
    end
end
local function UpdateCellAbsorb(cell, unit, isTest)
local sb = cell.AbsorbBar
if not sb then return end
if AmelieDB and AmelieDB.showCustomAbsorbs == false then
sb:Hide()
return
end
if isTest and ns.uiUnlocked then
local sample = TEST_RAID_DATA[cell.index]
if sample and sample.absorb and sample.absorb > 0 then
sb:SetMinMaxValues(0, 100)
sb:SetValue(sample.absorb)
sb:Show()
else
sb:Hide()
end
return
end
if not unit or not UnitExists(unit) then
sb:Hide()
return
end
local ok = pcall(function()
local maxHP = UnitHealthMax(unit)
local absorb = UnitGetTotalAbsorbs(unit)
if maxHP and absorb then
sb:SetMinMaxValues(0, maxHP)
sb:SetValue(absorb)
sb:Show()
else
sb:SetValue(0)
end
end)
if not ok then
sb:SetValue(0)
end
end
local function UpdateSingleGroupCell(cell, unit, isTest)
if not cell then return end
if not IsCustomRaidFramesEnabled() then
cell.Visual:SetAlpha(0)
if not InCombatLockdown() then cell:EnableMouse(false) end
return
end
if isTest and ns.uiUnlocked then
local sample = TEST_RAID_DATA[cell.index]
if sample then
cell.Visual:SetAlpha(1)
if not InCombatLockdown() then
    cell:EnableMouse(true)
    if ns.Amelie_DisableOverlayMouse then ns.Amelie_DisableOverlayMouse(cell) end
end
cell.HealthBar:SetMinMaxValues(0, 100)
cell.HealthBar:SetValue(sample.hp)
local testRole = (cell.index == 1 and "TANK") or (cell.index == 2 and "HEALER") or "DAMAGER"
if (testRole == "TANK" or testRole == "HEALER") and cell.RoleIcon and GetTexCoordsForRoleSmallCircle then
local l, r, t, b = GetTexCoordsForRoleSmallCircle(testRole)
cell.RoleIcon:SetTexCoord(l, r, t, b)
cell.RoleIcon:Show()
elseif cell.RoleIcon then
cell.RoleIcon:Hide()
end
cell.NameText:ClearAllPoints()
cell.NameText:SetPoint("TOPLEFT", cell.Visual, "TOPLEFT", 5, -3)
cell.NameText:SetPoint("TOPRIGHT", cell.Visual, "TOPRIGHT", -4, -3)
cell.NameText:SetJustifyH("LEFT")
local cc = IsRaidClassColorEnabled() and sample.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[sample.class]
if cc then
cell.HealthBar:SetStatusBarColor(cc.r, cc.g, cc.b, 0.78)
else
cell.HealthBar:SetStatusBarColor(0.20, 0.76, 0.94, 0.78)
end
cell.NameText:SetText(sample.name)
cell.NameText:SetTextColor(1, 1, 1, 1)
cell.HealthText:Hide()
if cell.LeaderIcon then
if cell.index == 1 then
cell.LeaderIcon:Show()
else
cell.LeaderIcon:Hide()
end
end
UpdateCellAbsorb(cell, nil, true)
UpdateCellDebuffs(cell, nil, true)
UpdateCellBuffs(cell, nil, true)
else
cell.Visual:SetAlpha(0)
if not InCombatLockdown() then cell:EnableMouse(false) end
end
return
end
if not unit or not UnitExists(unit) then
cell.Visual:SetAlpha(0)
SetCellDispelOutline(cell, nil)
if not InCombatLockdown() then
cell:SetAttribute("unit", nil)
cell:EnableMouse(false)
end
return
end
cell.Visual:SetAlpha(1)
if not InCombatLockdown() then
if cell:GetAttribute("unit") ~= unit then
cell:SetAttribute("unit", unit)
end
cell:EnableMouse(true)
if ns.Amelie_DisableOverlayMouse then ns.Amelie_DisableOverlayMouse(cell) end
end
local uName = UnitName(unit)
pcall(function() cell.NameText:SetText(uName or "") end)
if not UnitIsConnected(unit) or UnitIsDeadOrGhost(unit) then
    cell.NameText:SetTextColor(0.65, 0.65, 0.65, 0.85)
else
    cell.NameText:SetTextColor(1, 1, 1, 1)
end
local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit)
local isSecretRole = issecretvalue and issecretvalue(role)
local showRole = (not isSecretRole) and (role == "TANK" or role == "HEALER") and cell.RoleIcon and GetTexCoordsForRoleSmallCircle
if showRole then
local l, r, t, b = GetTexCoordsForRoleSmallCircle(role)
cell.RoleIcon:SetTexCoord(l, r, t, b)
cell.RoleIcon:Show()
elseif cell.RoleIcon then
cell.RoleIcon:Hide()
end
cell.NameText:ClearAllPoints()
cell.NameText:SetPoint("TOPLEFT", cell.Visual, "TOPLEFT", 5, -3)
cell.NameText:SetPoint("TOPRIGHT", cell.Visual, "TOPRIGHT", -4, -3)
cell.NameText:SetJustifyH("LEFT")
local isLeader = UnitIsGroupLeader and UnitIsGroupLeader(unit)
local showLeader = isLeader and (not issecretvalue or not issecretvalue(isLeader))
if not UnitIsConnected(unit) then
cell.HealthBar:SetMinMaxValues(0, 1)
cell.HealthBar:SetValue(0)
cell.HealthBar:SetStatusBarColor(0.45, 0.45, 0.45, 0.65)
cell.HealthText:SetText("Offline")
cell.HealthText:SetTextColor(1, 1, 1, 1)
cell.HealthText:Show()
if cell.LeaderIcon then cell.LeaderIcon:Hide() end
elseif UnitIsDeadOrGhost(unit) then
cell.HealthBar:SetMinMaxValues(0, 1)
cell.HealthBar:SetValue(0)
cell.HealthBar:SetStatusBarColor(0.75, 0.20, 0.20, 0.65)
cell.HealthText:SetText("Dead")
cell.HealthText:SetTextColor(1, 1, 1, 1)
cell.HealthText:Show()
if cell.LeaderIcon then cell.LeaderIcon:Hide() end
else
local cc = nil
if IsRaidClassColorEnabled() then
local _, classFile = UnitClass(unit)
cc = classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
end
if cc then
cell.HealthBar:SetStatusBarColor(cc.r, cc.g, cc.b, 0.78)
else
cell.HealthBar:SetStatusBarColor(0.20, 0.76, 0.94, 0.78)
end
local curHP = UnitHealth(unit)
local maxHP = UnitHealthMax(unit)
pcall(function()
cell.HealthBar:SetMinMaxValues(0, maxHP)
cell.HealthBar:SetValue(curHP)
end)
cell.HealthText:Hide()
if cell.LeaderIcon then
if showLeader then
cell.LeaderIcon:Show()
else
cell.LeaderIcon:Hide()
end
end
end
UpdateCellAbsorb(cell, unit, false)
UpdateCellDebuffs(cell, unit, false)
UpdateCellBuffs(cell, unit, false)
end
local function RefreshAllCustomPartyCells()
local units = GetActivePartyUnitList()
for i = 1, MAX_PARTY_CELLS do
local cell = partyCells[i]
if cell then
cell.activeUnit = units[i]
UpdateSingleGroupCell(cell, units[i], ns.partyFrameTestMode)
end
end
end
ns.RefreshAllCustomPartyCells = RefreshAllCustomPartyCells
local function RefreshAllCustomFriendlyArenaCells()
    local units = GetActiveFriendlyArenaUnitList()
    for i = 1, MAX_FRIENDLY_ARENA_CELLS do
        local cell = friendlyArenaCells[i]
        if cell then
            cell.activeUnit = units[i]
            UpdateSingleGroupCell(cell, units[i], ns.friendlyArenaFrameTestMode)
        end
    end
end
ns.RefreshAllCustomFriendlyArenaCells = RefreshAllCustomFriendlyArenaCells
local function RefreshAllCustomRaidCells()
    RefreshAllCustomPartyCells()
    RefreshAllCustomFriendlyArenaCells()
    local units = GetActiveRaidUnitList()
    for i = 1, MAX_RAID_CELLS do
        local cell = raidCells[i]
        if cell then
            cell.activeUnit = units[i]
            UpdateSingleGroupCell(cell, units[i], ns.raidFrameTestMode)
        end
    end
end
ns.RefreshAllCustomRaidCells = RefreshAllCustomRaidCells
function ns.RefreshCustomRaidAbsorbs()
for i = 1, MAX_PARTY_CELLS do
local cell = partyCells[i]
if cell and cell.Visual:GetAlpha() > 0 then
UpdateCellAbsorb(cell, cell.activeUnit, ns.partyFrameTestMode)
end
end
for i = 1, MAX_RAID_CELLS do
local cell = raidCells[i]
if cell and cell.Visual:GetAlpha() > 0 then
UpdateCellAbsorb(cell, cell.activeUnit, ns.raidFrameTestMode)
end
end
end
local function ApplyCustomPartyFrameLayout()
if InCombatLockdown() or not partyHolder then return end
AmelieDB = AmelieDB or {}
local cw = AmelieDB.partyCellWidth or DEFAULT_PARTY_CELL_W
local ch = AmelieDB.partyCellHeight or DEFAULT_PARTY_CELL_H
local totalW = cw
local totalH = (MAX_PARTY_CELLS * ch) + ((MAX_PARTY_CELLS - 1) * CELL_GAP)
partyHolder:SetSize(totalW, totalH)
local nameFont = math.max(9, math.floor(ch * 0.34))
local hpFont = math.max(8, math.floor(ch * 0.30))
for i = 1, MAX_PARTY_CELLS do
local cell = partyCells[i]
if cell then
cell:ClearAllPoints()
cell:SetSize(cw, ch)
cell:SetPoint("TOPLEFT", partyHolder, "TOPLEFT", 0, -((i - 1) * (ch + CELL_GAP)))
if cell.ClassIcon then
local iconSz = math.max(10, math.floor(ch * 0.36))
cell.ClassIcon:SetSize(iconSz, iconSz)
end
local fontPath = (ChatFontNormal and select(1, ChatFontNormal:GetFont())) or STANDARD_TEXT_FONT
cell.NameText:SetFont(fontPath, nameFont, "OUTLINE")
cell.NameText:SetJustifyH("LEFT")
cell.NameText:SetShadowColor(0, 0, 0, 0)
cell.NameText:SetShadowOffset(0, 0)
cell.HealthText:SetFont(STANDARD_TEXT_FONT, hpFont, "OUTLINE")
if cell.AbsorbBar and cell.AbsorbBar.ShieldCrest then
cell.AbsorbBar.ShieldCrest:SetHeight(ch + 2)
cell.AbsorbBar.ShieldBackCap:SetHeight(ch + 2)
end
end
end
RefreshAllCustomPartyCells()
end
ns.ApplyCustomPartyFrameLayout = ApplyCustomPartyFrameLayout
local function ApplyCustomRaidFrameLayout()
if InCombatLockdown() or not raidHolder then return end
AmelieDB = AmelieDB or {}
local cw = AmelieDB.raidCellWidth or DEFAULT_RAID_CELL_W
local ch = AmelieDB.raidCellHeight or DEFAULT_RAID_CELL_H
local totalW = (MAX_COLS * cw) + ((MAX_COLS - 1) * CELL_GAP)
local totalH = (4 * ch) + (3 * CELL_GAP)
raidHolder:SetSize(totalW, totalH)
local nameFont = math.max(9, math.floor(ch * 0.34))
local hpFont = math.max(8, math.floor(ch * 0.30))
for i = 1, MAX_RAID_CELLS do
local cell = raidCells[i]
if cell then
local col = math.floor((i - 1) / 5)
local row = (i - 1) % 5
cell:ClearAllPoints()
cell:SetSize(cw, ch)
cell:SetPoint("TOPLEFT", raidHolder, "TOPLEFT", col * (cw + CELL_GAP), -(row * (ch + CELL_GAP)))
if cell.ClassIcon then
local iconSz = math.max(10, math.floor(ch * 0.36))
cell.ClassIcon:SetSize(iconSz, iconSz)
end
local fontPath = (ChatFontNormal and select(1, ChatFontNormal:GetFont())) or STANDARD_TEXT_FONT
cell.NameText:SetFont(fontPath, nameFont, "OUTLINE")
cell.NameText:SetJustifyH("LEFT")
cell.NameText:SetShadowColor(0, 0, 0, 0)
cell.NameText:SetShadowOffset(0, 0)
cell.HealthText:SetFont(STANDARD_TEXT_FONT, hpFont, "OUTLINE")
if cell.AbsorbBar and cell.AbsorbBar.ShieldCrest then
cell.AbsorbBar.ShieldCrest:SetHeight(ch + 2)
cell.AbsorbBar.ShieldBackCap:SetHeight(ch + 2)
end
end
end
RefreshAllCustomRaidCells()
end
ns.ApplyCustomRaidFrameLayout = ApplyCustomRaidFrameLayout
local function UpdateCustomPartyTestPreview()
RefreshAllCustomPartyCells()
end
ns.UpdateCustomPartyTestPreview = UpdateCustomPartyTestPreview
local function ApplyCustomFriendlyArenaFrameLayout()
    if InCombatLockdown() or not friendlyArenaHolder then return end
    AmelieDB = AmelieDB or {}
    local cw = AmelieDB.friendlyArenaCellWidth or DEFAULT_FRIENDLY_ARENA_CELL_W
    local ch = AmelieDB.friendlyArenaCellHeight or DEFAULT_FRIENDLY_ARENA_CELL_H
    local totalH = (MAX_FRIENDLY_ARENA_CELLS * ch) + ((MAX_FRIENDLY_ARENA_CELLS - 1) * CELL_GAP)
    friendlyArenaHolder:SetSize(cw, totalH)
    local nameFont = math.max(9, math.floor(ch * 0.34))
    local hpFont = math.max(8, math.floor(ch * 0.30))
    for i = 1, MAX_FRIENDLY_ARENA_CELLS do
        local cell = friendlyArenaCells[i]
        if cell then
            cell:ClearAllPoints()
            cell:SetSize(cw, ch)
            cell:SetPoint("TOPLEFT", friendlyArenaHolder, "TOPLEFT", 0, -((i - 1) * (ch + CELL_GAP)))
            cell.NameText:SetFont(STANDARD_TEXT_FONT, math.max(10, math.floor(ch * 0.34)), "OUTLINE")
            cell.NameText:SetJustifyH("LEFT")
            cell.NameText:SetShadowColor(0, 0, 0, 0)
            cell.NameText:SetShadowOffset(0, 0)
            cell.NameText:SetTextColor(1, 1, 1, 1)
            cell.HealthText:SetFont(STANDARD_TEXT_FONT, hpFont, "OUTLINE")
            if cell.AbsorbBar and cell.AbsorbBar.ShieldCrest then
                cell.AbsorbBar.ShieldCrest:SetHeight(ch + 2)
                cell.AbsorbBar.ShieldBackCap:SetHeight(ch + 2)
            end
        end
    end
    RefreshAllCustomFriendlyArenaCells()
end
ns.ApplyCustomFriendlyArenaFrameLayout = ApplyCustomFriendlyArenaFrameLayout
local function UpdateCustomFriendlyArenaTestPreview()
    RefreshAllCustomFriendlyArenaCells()
end
ns.UpdateCustomFriendlyArenaTestPreview = UpdateCustomFriendlyArenaTestPreview
local function UpdateCustomRaidTestPreview()
    RefreshAllCustomRaidCells()
end
ns.UpdateCustomRaidTestPreview = UpdateCustomRaidTestPreview
local function RefreshCustomRaidFramesVisibility()
if InCombatLockdown() then return end
local enabled = IsCustomRaidFramesEnabled()
SetBlizzardCompactFramesHidden(enabled)
RefreshAllCustomRaidCells()
end
ns.RefreshCustomRaidFramesVisibility = RefreshCustomRaidFramesVisibility
local function SetupCustomRaidFrames()
if partyHolder or raidHolder or not ns.Amelie or not ns.AttachDragOverlay then return end
AmelieDB = AmelieDB or {}
-- 1. Independent Party Frames Holder
local pw = AmelieDB.partyCellWidth or DEFAULT_PARTY_CELL_W
local ph = AmelieDB.partyCellHeight or DEFAULT_PARTY_CELL_H
local partyCfg = {
id = "partyframes",
shortLabel = "Party",
label = "Party Frames",
isBlizzMover = true,
defaultPoint = { "CENTER", "UIParent", "CENTER", -520, 120 },
}
partyHolder = CreateFrame("Frame", "AmeliePartyFramesHolder", UIParent)
partyHolder:SetSize(pw, (MAX_PARTY_CELLS * ph) + ((MAX_PARTY_CELLS - 1) * CELL_GAP))
partyHolder:SetMovable(true)
partyHolder:SetClampedToScreen(true)
partyHolder.config = partyCfg
ns.Amelie["partyframes"] = partyHolder
if ns.ApplySavedHolderPosition then
ns.ApplySavedHolderPosition(partyHolder, partyCfg)
else
partyHolder:SetPoint("CENTER", UIParent, "CENTER", -520, 120)
end
ns.AttachDragOverlay(partyHolder, partyCfg)
for i = 1, MAX_PARTY_CELLS do
local cell = CreateGroupCell("AmeliePartyCell" .. i)
cell.index = i
partyCells[i] = cell
end
-- 2. Independent Raid Frames Holder
local cw = AmelieDB.raidCellWidth or DEFAULT_RAID_CELL_W
local ch = AmelieDB.raidCellHeight or DEFAULT_RAID_CELL_H
local raidCfg = {
id = "raidframes",
shortLabel = "Raid",
label = "Raid Frames",
isBlizzMover = true,
defaultPoint = { "CENTER", "UIParent", "CENTER", -680, 120 },
}
raidHolder = CreateFrame("Frame", "AmelieRaidFramesHolder", UIParent)
raidHolder:SetSize((MAX_COLS * cw) + ((MAX_COLS - 1) * CELL_GAP), (4 * ch) + (3 * CELL_GAP))
raidHolder:SetMovable(true)
raidHolder:SetClampedToScreen(true)
raidHolder.config = raidCfg
ns.Amelie["raidframes"] = raidHolder
if ns.ApplySavedHolderPosition then
ns.ApplySavedHolderPosition(raidHolder, raidCfg)
else
raidHolder:SetPoint("CENTER", UIParent, "CENTER", -680, 120)
end
ns.AttachDragOverlay(raidHolder, raidCfg)
for i = 1, MAX_RAID_CELLS do
local cell = CreateGroupCell("AmelieRaidCell" .. i)
cell.index = i
raidCells[i] = cell
end
-- 3. Independent Friendly Arena Frames Holder
local faw = AmelieDB.friendlyArenaCellWidth or DEFAULT_FRIENDLY_ARENA_CELL_W
local fah = AmelieDB.friendlyArenaCellHeight or DEFAULT_FRIENDLY_ARENA_CELL_H
local friendlyArenaCfg = {
    id = "friendlyarenaframes",
    shortLabel = "F.Arena",
    label = "Friendly Arena Frames",
    isBlizzMover = true,
    defaultPoint = { "CENTER", "UIParent", "CENTER", -420, 60 },
}
friendlyArenaHolder = CreateFrame("Frame", "AmelieFriendlyArenaFramesHolder", UIParent)
friendlyArenaHolder:SetSize(faw, (MAX_FRIENDLY_ARENA_CELLS * fah) + ((MAX_FRIENDLY_ARENA_CELLS - 1) * CELL_GAP))
friendlyArenaHolder:SetMovable(true)
friendlyArenaHolder:SetClampedToScreen(true)
friendlyArenaHolder.config = friendlyArenaCfg
ns.Amelie["friendlyarenaframes"] = friendlyArenaHolder
if ns.ApplySavedHolderPosition then
    ns.ApplySavedHolderPosition(friendlyArenaHolder, friendlyArenaCfg)
else
    friendlyArenaHolder:SetPoint("CENTER", UIParent, "CENTER", -420, 60)
end
ns.AttachDragOverlay(friendlyArenaHolder, friendlyArenaCfg)
for i = 1, MAX_FRIENDLY_ARENA_CELLS do
    local cell = CreateGroupCell("AmelieFriendlyArenaCell" .. i)
    cell.index = i
    friendlyArenaCells[i] = cell
end
ApplyCustomPartyFrameLayout()
ApplyCustomRaidFrameLayout()
ApplyCustomFriendlyArenaFrameLayout()
RefreshCustomRaidFramesVisibility()
end
local raidEvents = CreateFrame("Frame")
raidEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
raidEvents:RegisterEvent("GROUP_ROSTER_UPDATE")
raidEvents:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
raidEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
raidEvents:RegisterEvent("UNIT_HEALTH")
raidEvents:RegisterEvent("UNIT_MAXHEALTH")
raidEvents:RegisterEvent("UNIT_ABSORB_AMOUNT_CHANGED")
raidEvents:RegisterEvent("UNIT_AURA")
raidEvents:RegisterEvent("UNIT_CONNECTION")
raidEvents:RegisterEvent("UNIT_NAME_UPDATE")
raidEvents:SetScript("OnEvent", function(_, event, unit)
if event == "PLAYER_ENTERING_WORLD" then
SetupCustomRaidFrames()
RefreshAllCustomRaidCells()
elseif event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_REGEN_ENABLED" then
RefreshCustomRaidFramesVisibility()
C_Timer.After(0.15, RefreshCustomRaidFramesVisibility)
elseif event == "PLAYER_SPECIALIZATION_CHANGED" then
RefreshAllCustomRaidCells()
elseif unit and (unit == "player" or unit:match("^party%d+$") or unit:match("^raid%d+$")) then
for i = 1, MAX_PARTY_CELLS do
local cell = partyCells[i]
if cell and cell.activeUnit == unit then
UpdateSingleGroupCell(cell, unit, ns.partyFrameTestMode)
break
end
end
        for i = 1, MAX_FRIENDLY_ARENA_CELLS do
            local cell = friendlyArenaCells[i]
            if cell and cell.activeUnit == unit then
                UpdateSingleGroupCell(cell, unit, ns.friendlyArenaFrameTestMode)
                break
            end
        end
    end
end)