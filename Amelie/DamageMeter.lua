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
local spellIconCache = {}
local spellScrollOffset = 0
local overallSpells = {}
local dmDirty = true

local function PreloadSpellIcons()
    if not C_SpellBook or not C_SpellBook.GetNumSpellBookSkillLines then return end
    local numLines = C_SpellBook.GetNumSpellBookSkillLines()
    for i = 1, numLines do
        local lineInfo = C_SpellBook.GetSpellBookSkillLineInfo(i)
        if lineInfo and lineInfo.itemIndexOffset and lineInfo.numSpellBookItems then
            for slot = lineInfo.itemIndexOffset + 1, lineInfo.itemIndexOffset + lineInfo.numSpellBookItems do
                local itemInfo = C_SpellBook.GetSpellBookItemInfo(slot, Enum.SpellBookSpellBank.Player)
                if itemInfo and itemInfo.iconID and itemInfo.name then
                    spellIconCache[itemInfo.name] = itemInfo.iconID
                    if itemInfo.spellID then
                        spellIconCache[itemInfo.spellID] = itemInfo.iconID
                    end
                end
            end
        end
    end
end
local sessionMode = "Current" -- "Current" or "Overall"
local viewMode = "Players"    -- "Players" or "Spells"

local SAMPLE_SPELL_DATA = {
    { rank = 1, name = "Vampiric Touch", class = "PRIEST", total = 48200000, isPlayer = true },
    { rank = 2, name = "Shadow Word: Pain", class = "PRIEST", total = 31500000, isPlayer = true },
    { rank = 3, name = "Devouring Plague", class = "PRIEST", total = 24900000, isPlayer = true },
    { rank = 4, name = "Mind Blast", class = "PRIEST", total = 18600000, isPlayer = true },
    { rank = 5, name = "Mind Flay", class = "PRIEST", total = 11200000, isPlayer = true },
}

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
    row:EnableMouse(true)
    row:SetScript("OnMouseUp", function(self, button)
        if button ~= "LeftButton" or not self.isPlayer then return end
        if ns.ToggleSpellBreakdownWindow then
            ns.ToggleSpellBreakdownWindow()
        end
        
    end)
    row:SetStatusBarColor(0.20, 0.76, 0.94, 0.78)
    row:SetHeight(ROW_HEIGHT)
    row:SetMinMaxValues(0, 100)
    row:SetValue(0)
    row:Hide()

    local rowBg = row:CreateTexture(nil, "BACKGROUND")
    rowBg:SetAllPoints(row)
    rowBg:SetColorTexture(0.03, 0.05, 0.08, 0.55)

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

local function GetSpellEntries()
    if ns.dmTestMode and ns.uiUnlocked then
        return SAMPLE_SPELL_DATA, 48200000
    end

    if sessionMode == "Overall" then
        local combined = {}
        for name, total in pairs(overallSpells) do
            combined[name] = total
        end

        -- Add live Current pull for display only (never modifies overallSpells)
        if InCombatLockdown() and C_DamageMeter and C_DamageMeter.GetCombatSessionSourceFromType and Enum and Enum.DamageMeterSessionType then
            local sType = Enum.DamageMeterSessionType.Current
            local dType = Enum.DamageMeterType and Enum.DamageMeterType.DamageDone or 0
            local playerGUID = UnitGUID("player")
            if sType and playerGUID then
                local ok, source = pcall(C_DamageMeter.GetCombatSessionSourceFromType, sType, dType, playerGUID)
                if ok and source and source.combatSpells then
                    for _, sp in ipairs(source.combatSpells) do
                        local total = sp.totalAmount
                        local isSecretTotal = issecretvalue and issecretvalue(total)
                        local spellID = (not issecretvalue or not issecretvalue(sp.spellID)) and sp.spellID or nil
                        local name = (not issecretvalue or not issecretvalue(sp.name)) and sp.name or nil
                        if not name and spellID and C_Spell and C_Spell.GetSpellName then
                            local okN, res = pcall(C_Spell.GetSpellName, spellID)
                            if okN and res then name = res end
                        end
                        local key = name or (spellID and ("Spell " .. tostring(spellID)))
                        if key and not isSecretTotal and type(total) == "number" then
                            combined[key] = (combined[key] or 0) + total
                        end
                    end
                end
            end
        end

        local entries = {}
        local maxVal = 0
        local _, playerClass = UnitClass("player")
        for name, total in pairs(combined) do
            if total > maxVal then
                maxVal = total
            end
            table.insert(entries, {
                name = name,
                class = playerClass,
                total = total,
                sortVal = total,
                isPlayer = true,
            })
        end
        table.sort(entries, function(a, b)
            return a.sortVal > b.sortVal
        end)
        for idx, e in ipairs(entries) do
            e.rank = idx
        end
        return entries, maxVal
    end

    if not C_DamageMeter or not C_DamageMeter.GetCombatSessionSourceFromType or not Enum or not Enum.DamageMeterSessionType then
        return {}, 0
    end

    local sType = Enum.DamageMeterSessionType.Current
    local dType = Enum.DamageMeterType and Enum.DamageMeterType.DamageDone or 0

    local playerGUID = UnitGUID("player")
    local fallbackSource = nil
    if C_DamageMeter.GetCombatSessionFromType then
        local okSess, session = pcall(C_DamageMeter.GetCombatSessionFromType, sType, dType)
        if okSess and session and session.combatSources then
            for _, src in ipairs(session.combatSources) do
                if src.isLocalPlayer == true then
                    fallbackSource = src
                    if src.sourceGUID and (not issecretvalue or not issecretvalue(src.sourceGUID)) then
                        playerGUID = src.sourceGUID
                    end
                    break
                end
            end
        end
    end

    local source = nil
    if playerGUID and not (issecretvalue and issecretvalue(playerGUID)) then
        local ok, src = pcall(C_DamageMeter.GetCombatSessionSourceFromType, sType, dType, playerGUID)
        if ok and src and src.combatSpells then
            source = src
        end
    end
    if not source then
        source = fallbackSource
    end
    if not source or not source.combatSpells then
        return {}, 0
    end

    local entries = {}
    local maxVal = source.maxAmount
    local isSecretMax = issecretvalue and issecretvalue(maxVal)
    if not maxVal or (not isSecretMax and maxVal <= 0) then
        maxVal = 0
    end

    local _, playerClass = UnitClass("player")
    local canSort = true
    for idx, sp in ipairs(source.combatSpells) do
        local total = sp.totalAmount
        local isSecretTotal = issecretvalue and issecretvalue(total)
        if isSecretTotal or type(total) ~= "number" then
            canSort = false
        elseif not isSecretMax and total > maxVal then
            maxVal = total
        end

        local spellName = sp.name
        local spellID = sp.spellID
        local isSecretSpellID = issecretvalue and issecretvalue(spellID)
        if not spellName and spellID and C_Spell and C_Spell.GetSpellName then
            local okName, resolved = pcall(C_Spell.GetSpellName, spellID)
            if okName and resolved then spellName = resolved end
        end

        local spellIcon = (not issecretvalue or not issecretvalue(sp.iconFileID)) and sp.iconFileID or nil
        if spellIcon and type(spellIcon) == "number" and spellIcon > 0 and spellID and not isSecretSpellID then
            spellIconCache[spellID] = spellIcon
        end
        if (not spellIcon or type(spellIcon) ~= "number" or spellIcon <= 0) and spellID and not isSecretSpellID then
            spellIcon = spellIconCache[spellID]
            if not spellIcon and C_Spell and C_Spell.GetSpellInfo then
                local okInfo, info = pcall(C_Spell.GetSpellInfo, spellID)
                if okInfo and info and info.iconID and (not issecretvalue or not issecretvalue(info.iconID)) then
                    spellIcon = info.iconID
                end
            end
            if not spellIcon and C_Spell and C_Spell.GetSpellTexture then
                local okTex, tex = pcall(C_Spell.GetSpellTexture, spellID)
                if okTex and tex and (not issecretvalue or not issecretvalue(tex)) then
                    spellIcon = tex
                end
            end
            if spellIcon then
                spellIconCache[spellID] = spellIcon
            end
        end
        local safeSpellName = (spellName and (not issecretvalue or not issecretvalue(spellName))) and spellName or nil
        if safeSpellName and (safeSpellName == "Auto Attack" or safeSpellName:find("Auto Attack")) then
            spellName = "Shadowfiend"
            safeSpellName = "Shadowfiend"
            if not spellIcon or type(spellIcon) ~= "number" or spellIcon <= 0 then
                spellIcon = 136197 -- Shadowfiend icon
            end
        end
        if (not spellIcon or type(spellIcon) ~= "number" or spellIcon <= 0) and safeSpellName then
            spellIcon = spellIconCache[safeSpellName]
            if not spellIcon and C_Spell and C_Spell.GetSpellInfo then
                local okInfo, info = pcall(C_Spell.GetSpellInfo, safeSpellName)
                if okInfo and info and info.iconID and (not issecretvalue or not issecretvalue(info.iconID)) then
                    spellIcon = info.iconID
                end
            end
            if not spellIcon and C_Spell and C_Spell.GetSpellTexture then
                local okTex, tex = pcall(C_Spell.GetSpellTexture, safeSpellName)
                if okTex and tex and (not issecretvalue or not issecretvalue(tex)) then
                    spellIcon = tex
                end
            end
        end
        if spellIcon and safeSpellName then
            spellIconCache[safeSpellName] = spellIcon
        end

        table.insert(entries, {
            rank = idx,
            spellID = (not isSecretSpellID) and spellID or nil,
            name = spellName or (not isSecretSpellID and spellID and ("Spell " .. tostring(spellID))) or ("Spell " .. idx),
            icon = spellIcon,
            class = playerClass,
            total = total,
            sortVal = (not isSecretTotal and type(total) == "number") and total or 0,
            isPlayer = true,
        })
    end

    if canSort and #entries > 1 then
        table.sort(entries, function(a, b)
            return a.sortVal > b.sortVal
        end)
        for idx, e in ipairs(entries) do
            e.rank = idx
        end
        if not isSecretMax and entries[1].sortVal > maxVal then
            maxVal = entries[1].sortVal
        end
    end

    return entries, maxVal
end

local function GetDamageEntries()
    if viewMode == "Spells" then
        return GetSpellEntries()
    end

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
    local maxVal = session.maxAmount
    local isSecretMax = issecretvalue and issecretvalue(maxVal)
    if not maxVal or (not isSecretMax and maxVal <= 0) then
        maxVal = 0
    end

    local canSort = true
    for idx, src in ipairs(session.combatSources) do
        local isPlayer = src.isLocalPlayer == true
        local rawClass = (not issecretvalue or not issecretvalue(src.classFilename)) and src.classFilename or nil
        local classFile = rawClass or (isPlayer and select(2, UnitClass("player"))) or nil
        local total = src.totalAmount
        local isSecretTotal = issecretvalue and issecretvalue(total)

        if isSecretTotal or type(total) ~= "number" then
            canSort = false
        elseif not isSecretMax and total > maxVal then
            maxVal = total
        end

        local inInstance, instanceType = IsInInstance()
        local isPvPInstance = inInstance and (instanceType == "pvp" or instanceType == "arena")
        local playerGUID = UnitGUID("player")
        local guid = (not issecretvalue or not issecretvalue(src.sourceGUID)) and src.sourceGUID or nil
        local srcName = (not issecretvalue or not issecretvalue(src.name)) and src.name or nil
        local relSecret = (issecretvalue and issecretvalue(src.relationship))
            or (canaccessvalue and not canaccessvalue(src.relationship))
        local rel = (not relSecret) and src.relationship or nil
        local enemyRel = Enum and Enum.DamageMeterRelationship and Enum.DamageMeterRelationship.Enemy
        local isExplicitEnemy = (enemyRel ~= nil and rel == enemyRel)

        local partyRel = Enum and Enum.DamageMeterRelationship and Enum.DamageMeterRelationship.Party
        local isFriendly = (not isPvPInstance)
            or isPlayer
            or (guid and playerGUID and guid == playerGUID)
            or (not isExplicitEnemy and (
                (partyRel ~= nil and rel == partyRel)
                or (srcName and (UnitInParty(srcName) or UnitInRaid(srcName)))
                or (rel == nil and guid == nil)
            ))

        local resolvedName = srcName
        if not resolvedName and isPlayer then
            resolvedName = UnitName("player")
        end
        if not resolvedName and guid and GetPlayerInfoByGUID then
            local okInfo, _, _, _, _, _, nameByGUID = pcall(GetPlayerInfoByGUID, guid)
            if okInfo and nameByGUID and nameByGUID ~= "" then
                resolvedName = nameByGUID
            end
        end

        if isFriendly then
            table.insert(entries, {
                rank = idx,
                name = resolvedName or ("Player " .. idx),
                class = classFile,
                total = total,
                sortVal = (not isSecretTotal and type(total) == "number") and total or 0,
                isPlayer = isPlayer,
            })
        end
    end

    if canSort and #entries > 1 then
        table.sort(entries, function(a, b)
            return a.sortVal > b.sortVal
        end)
        for idx, e in ipairs(entries) do
            e.rank = idx
        end
        if not isSecretMax and entries[1].sortVal > maxVal then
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

    row.isPlayer = entry.isPlayer == true
    row.PinDivider:SetShown(isPinnedBottom == true)

    local cc = entry.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[entry.class]
    if cc then
        row:SetStatusBarColor(cc.r, cc.g, cc.b, entry.isPlayer and 0.88 or 0.72)
    else
        row:SetStatusBarColor(0.20, 0.76, 0.94, 0.78)
    end

    local appliedBar = pcall(function()
        if maxVal ~= nil and entry.total ~= nil then
            row:SetMinMaxValues(0, maxVal)
            row:SetValue(entry.total)
        else
            row:SetMinMaxValues(0, 1)
            row:SetValue(1)
        end
    end)
    if not appliedBar then
        row:SetMinMaxValues(0, 1)
        row:SetValue(1)
    end

    row.NameText:SetTextColor(1, 1, 1, 1)
    local okName = pcall(function()
        row.NameText:SetText(entry.name or "")
    end)
    if not okName then
        row.NameText:SetText(tostring(entry.name or ""))
    end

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

local spellPopup = nil
local spellPopupRows = {}

local function CreateSpellPopupRow(parent)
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

local function RefreshSpellBreakdownWindow()
    if not spellPopup or not spellPopup:IsShown() then return end
    local entries, maxVal = GetSpellEntries()
    spellPopup.TitleText:SetText(sessionMode)

    local maxRows = math.max(1, math.floor((spellPopup:GetHeight() - HEADER_HEIGHT - 6 + ROW_GAP) / (ROW_HEIGHT + ROW_GAP)))
    for i = #spellPopupRows + 1, maxRows do
        spellPopupRows[i] = CreateSpellPopupRow(spellPopup)
    end

    if #entries == 0 then
        for i = 1, #spellPopupRows do spellPopupRows[i]:Hide() end
        spellPopup.EmptyText:Show()
        return
    end

    local maxOffset = math.max(0, #entries - maxRows)
    if spellScrollOffset > maxOffset then
        spellScrollOffset = maxOffset
    end
    spellPopup.EmptyText:Hide()

    for i = 1, #spellPopupRows do
        local row = spellPopupRows[i]
        local entry = entries[i + spellScrollOffset]
        if entry then
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", spellPopup, "TOPLEFT", 3, -(HEADER_HEIGHT + 3 + (i - 1) * (ROW_HEIGHT + ROW_GAP)))
            row:SetPoint("TOPRIGHT", spellPopup, "TOPRIGHT", -3, -(HEADER_HEIGHT + 3 + (i - 1) * (ROW_HEIGHT + ROW_GAP)))

            local cc = entry.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[entry.class]
            if cc then
                row:SetStatusBarColor(cc.r, cc.g, cc.b, 0.82)
            end

            local okBar = pcall(function()
                row:SetMinMaxValues(0, maxVal or 1)
                row:SetValue(entry.total or 0)
            end)
            if not okBar then
                row:SetMinMaxValues(0, 1)
                row:SetValue(1)
            end

            

            row.NameText:SetText(tostring(entry.name or ""))
            row:Show()
        else
            row:Hide()
        end
    end
end

ns.RefreshSpellBreakdownWindow = RefreshSpellBreakdownWindow

function ns.ToggleSpellBreakdownWindow()
    if not spellPopup then
        local f = CreateFrame("Frame", "AmelieSpellBreakdownFrame", UIParent, "BackdropTemplate")
        f:SetSize(250, 210)
        if dmFrame then
            f:SetPoint("BOTTOMRIGHT", dmFrame, "BOTTOMLEFT", -8, 0)
        else
            f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
        end
        f:SetFrameStrata("MEDIUM")
        f:SetBackdrop(nil)
        f:EnableMouseWheel(true)
        f:SetScript("OnMouseWheel", function(self, delta)
            spellScrollOffset = math.max(0, spellScrollOffset - delta)
            RefreshSpellBreakdownWindow()
        end)
        f:SetScript("OnShow", function(self)
            self:RegisterEvent("PLAYER_TARGET_CHANGED")
            self:RegisterEvent("GLOBAL_MOUSE_DOWN")
        end)
        f:SetScript("OnHide", function(self)
            self:UnregisterEvent("PLAYER_TARGET_CHANGED")
            self:UnregisterEvent("GLOBAL_MOUSE_DOWN")
        end)
        f:SetScript("OnEvent", function(self, event, button)
            if event == "PLAYER_TARGET_CHANGED" and not UnitExists("target") then
                self:Hide()
            elseif event == "GLOBAL_MOUSE_DOWN" and button == "LeftButton" and not InCombatLockdown() and not self:IsMouseOver() then
                ns._dmLastOutsideClose = GetTime()
                self:Hide()
            end
        end)
        local refreshElapsed = 0
        f:SetScript("OnUpdate", function(self, elapsed)
            refreshElapsed = refreshElapsed + elapsed
            local interval = InCombatLockdown() and 0.15 or 0.50
            if refreshElapsed >= interval then
                refreshElapsed = 0
                RefreshSpellBreakdownWindow()
            end
        end)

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
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        f:SetClampedToScreen(true)
        f:Hide()

        local title = f:CreateFontString(nil, "OVERLAY")
        title:SetPoint("LEFT", f, "TOPLEFT", 6, -(HEADER_HEIGHT * 0.5))
        title:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
        title:SetTextColor(0.28, 0.88, 0.94, 1)
        f.TitleText = title

        local closeBtn = CreateFrame("Button", nil, f)
        closeBtn:SetSize(18, HEADER_HEIGHT - 2)
        closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -4, -1)
        local closeTxt = closeBtn:CreateFontString(nil, "OVERLAY")
        closeTxt:SetPoint("CENTER", closeBtn, "CENTER", 0, 0)
        closeTxt:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
        closeTxt:SetTextColor(1, 1, 1, 1)
        closeTxt:SetText("×")
        closeBtn:SetScript("OnClick", function() f:Hide() end)

        local empty = f:CreateFontString(nil, "OVERLAY")
        empty:SetPoint("CENTER", f, "CENTER", 0, -8)
        empty:SetFont(STANDARD_TEXT_FONT, 12, "OUTLINE")
        empty:SetTextColor(1, 1, 1, 0.65)
        empty:SetText("No spell data recorded")
        f.EmptyText = empty

        spellPopup = f
    end

    if spellPopup:IsShown() then
        spellPopup:Hide()
        return
    end
    if ns._dmLastOutsideClose and (GetTime() - ns._dmLastOutsideClose) < 0.08 then
        ns._dmLastOutsideClose = nil
        return
    end
    spellPopup:Show()
    spellDirty = false
    RefreshSpellBreakdownWindow()
    if C_Timer and C_Timer.After then
        C_Timer.After(0.05, RefreshSpellBreakdownWindow)
    end
end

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
local f = CreateFrame("Frame", "AmelieDamageMeterFrame", UIParent)
f:SetAllPoints(holder)
f:SetFrameStrata("LOW")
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
local function ResetDamageMeterSessions(resetBlizzSessions)
    overallSpells = {}
    spellScrollOffset = 0
    if resetBlizzSessions and C_DamageMeter and C_DamageMeter.ResetAllCombatSessions then
        pcall(C_DamageMeter.ResetAllCombatSessions)
    end
    dmDirty = true
    RefreshAmelieDamageMeter()
    if ns.RefreshSpellBreakdownWindow then
        ns.RefreshSpellBreakdownWindow()
    end
end
ns.ResetDamageMeterSessions = ResetDamageMeterSessions

resetBtn:SetScript("OnClick", function()
    ResetDamageMeterSessions(true)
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
local function UpdateMeterTitle()
    if viewMode == "Spells" then
        titleText:SetText(sessionMode .. " • Spells")
    else
        titleText:SetText(sessionMode)
    end
end
f.UpdateMeterTitle = UpdateMeterTitle

modeBtn:SetScript("OnClick", function()
sessionMode = (sessionMode == "Current") and "Overall" or "Current"
spellScrollOffset = 0
UpdateMeterTitle()
RefreshAmelieDamageMeter()
if ns.RefreshSpellBreakdownWindow then
    ns.RefreshSpellBreakdownWindow()
end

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
    local interval = InCombatLockdown() and 0.35 or 1.50
    if ticker < interval then return end
    ticker = 0
    if dmDirty then
        dmDirty = false
        RefreshAmelieDamageMeter()
    end
end)

RefreshAmelieDamageMeter()
end
local dmEvents = CreateFrame("Frame")
dmEvents:RegisterEvent("PLAYER_ENTERING_WORLD")
dmEvents:RegisterEvent("ZONE_CHANGED_NEW_AREA")
dmEvents:RegisterEvent("PLAYER_REGEN_DISABLED")
dmEvents:RegisterEvent("PLAYER_REGEN_ENABLED")
dmEvents:RegisterEvent("GROUP_ROSTER_UPDATE")
dmEvents:RegisterEvent("SPELLS_CHANGED")
pcall(function() dmEvents:RegisterEvent("DAMAGE_METER_COMBAT_SESSION_UPDATED") end)

local lastPvPInstanceKey = nil
local function CheckArenaOrBGReset()
    local inInstance, instanceType = IsInInstance()
    if inInstance and (instanceType == "arena" or instanceType == "pvp") then
        local _, _, _, _, _, _, _, instanceMapID = GetInstanceInfo()
        local key = tostring(instanceType) .. ":" .. tostring(instanceMapID or 0)
        if key ~= lastPvPInstanceKey then
            lastPvPInstanceKey = key
            if ResetDamageMeterSessions then
                ResetDamageMeterSessions(false)
            elseif ns.ResetDamageMeterSessions then
                ns.ResetDamageMeterSessions(false)
            end
        end
    else
        lastPvPInstanceKey = nil
    end
end

dmEvents:SetScript("OnEvent", function(_, event, isInitialLogin, isReloadingUi)
    if event == "PLAYER_ENTERING_WORLD" then
        SuppressBlizzardDefaultDamageMeter()
        PreloadSpellIcons()
        SetupDamageMeter()
        CheckArenaOrBGReset()
        dmDirty = true
        RefreshAmelieDamageMeter()
    elseif event == "ZONE_CHANGED_NEW_AREA" then
        CheckArenaOrBGReset()
        dmDirty = true
        RefreshAmelieDamageMeter()
    elseif event == "SPELLS_CHANGED" then
        PreloadSpellIcons()
    elseif event == "PLAYER_REGEN_DISABLED" then
        dmDirty = true
        RefreshAmelieDamageMeter()
        if ns.RefreshSpellBreakdownWindow then
            ns.RefreshSpellBreakdownWindow()
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        -- Snapshot current combat spells into Overall
        local sType = Enum.DamageMeterSessionType and Enum.DamageMeterSessionType.Current
        local dType = Enum.DamageMeterType and Enum.DamageMeterType.DamageDone or 0
        local playerGUID = UnitGUID("player")
        if sType and playerGUID and C_DamageMeter and C_DamageMeter.GetCombatSessionSourceFromType then
            local ok, source = pcall(C_DamageMeter.GetCombatSessionSourceFromType, sType, dType, playerGUID)
            if ok and source and source.combatSpells then
                for _, sp in ipairs(source.combatSpells) do
                    local total = sp.totalAmount
                    local isSecretTotal = issecretvalue and issecretvalue(total)
                    local spellID = (not issecretvalue or not issecretvalue(sp.spellID)) and sp.spellID or nil
                    local name = (not issecretvalue or not issecretvalue(sp.name)) and sp.name or nil
                    if not name and spellID and C_Spell and C_Spell.GetSpellName then
                        local okN, res = pcall(C_Spell.GetSpellName, spellID)
                        if okN and res then name = res end
                    end
                    local key = name or (spellID and ("Spell " .. tostring(spellID)))
                    if key and not isSecretTotal and type(total) == "number" then
                        overallSpells[key] = (overallSpells[key] or 0) + total
                    end
                end
            end
        end
        RefreshAmelieDamageMeter()
        if ns.RefreshSpellBreakdownWindow then
            ns.RefreshSpellBreakdownWindow()
        end
    else
        dmDirty = true
        if spellPopup and spellPopup:IsShown() then
            RefreshSpellBreakdownWindow()
        end
    end
end)
