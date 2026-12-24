-- ProfileShare.lua: Lightweight, Safe Export / Import Window for AmelieDB
local addonName, ns = ...

local HEADER = "!AMELIE1!"
local shareFrame = nil

-- Local runtime/history & War Crate keys that should stay personal to each user
local IGNORED_ROOT_KEYS = {
    chatHistory = true,
    potatoBackup = true,
    specHistory = true,
    specLoadoutIndex = true,
}

local function IsIgnoredRootKey(k)
    if IGNORED_ROOT_KEYS[k] then return true end
    if type(k) == "string" and k:sub(1, 8) == "warCrate" then
        return true
    end
    return false
end



local function EscapeStr(s)
    return tostring(s):gsub("\\", "\\\\"):gsub("\n", "\\n"):gsub("=", "\\e"):gsub(";", "\\s")
end

local function UnescapeStr(s)
    return tostring(s):gsub("\\s", ";"):gsub("\\e", "="):gsub("\\n", "\n"):gsub("\\\\", "\\")
end

local function SerializeValue(val)
    local t = type(val)
    if t == "number" then
        return "n:" .. tostring(val)
    elseif t == "boolean" then
        return val and "b:1" or "b:0"
    elseif t == "string" then
        return "s:" .. EscapeStr(val)
    end
    return nil
end

local function DeserializeValue(raw)
    if not raw or #raw < 3 then return nil end
    local prefix = raw:sub(1, 2)
    local body = raw:sub(3)
    if prefix == "n:" then
        return tonumber(body)
    elseif prefix == "b:" then
        return body == "1"
    elseif prefix == "s:" then
        return UnescapeStr(body)
    end
    return nil
end

-- Recursively flattens AmelieDB tables (supports nested positions/points tables up to 3 levels)
local function FlattenTable(tbl, prefix, outLines, depth)
    if depth > 3 then return end
    for k, v in pairs(tbl) do
        if not (depth == 1 and IsIgnoredRootKey(k)) then
            if type(k) == "string" or type(k) == "number" then
                local keyPart = type(k) == "number" and ("#" .. tostring(k)) or EscapeStr(k)
                local fullKey = prefix ~= "" and (prefix .. "." .. keyPart) or keyPart
                if type(v) == "table" then
                    FlattenTable(v, fullKey, outLines, depth + 1)
                else
                    local encoded = SerializeValue(v)
                    if encoded then
                        table.insert(outLines, fullKey .. "=" .. encoded)
                    end
                end
            end
        end
    end
end

local function ExportAmelieProfile()
    AmelieDB = AmelieDB or {}
    local lines = {}
    FlattenTable(AmelieDB, "", lines, 1)
    table.sort(lines)
    return HEADER .. table.concat(lines, ";")
end

local function SetNestedValue(root, path, val)
    local parts = {}
    for part in path:gmatch("[^%.]+") do
        table.insert(parts, part)
    end
    if #parts == 0 or #parts > 4 then return end

    local curr = root
    for i = 1, #parts - 1 do
        local rawKey = parts[i]
        local k = rawKey:sub(1, 1) == "#" and tonumber(rawKey:sub(2)) or UnescapeStr(rawKey)
        if k == nil then return end
        if type(curr[k]) ~= "table" then
            curr[k] = {}
        end
        curr = curr[k]
    end

    local lastRaw = parts[#parts]
    local lastKey = lastRaw:sub(1, 1) == "#" and tonumber(lastRaw:sub(2)) or UnescapeStr(lastRaw)
    if lastKey ~= nil then
        curr[lastKey] = val
    end
end

local function ImportAmelieProfile(str)
    if type(str) ~= "string" then
        return false, "Empty input."
    end
    str = str:match("^%s*(.-)%s*$")
    if str:sub(1, #HEADER) ~= HEADER then
        return false, "Invalid profile string (missing !AMELIE1! header)."
    end

    local payload = str:sub(#HEADER + 1)
    if payload == "" then
        return false, "Profile string has no settings."
    end

    local newDB = {}
    local count = 0
    for entry in payload:gmatch("[^;]+") do
        local k, v = entry:match("^([^=]+)=(.+)$")
        if k and v then
            local parsedVal = DeserializeValue(v)
            if parsedVal ~= nil then
                SetNestedValue(newDB, k, parsedVal)
                count = count + 1
            end
        end
    end

    if count == 0 then
        return false, "Could not parse any valid settings."
    end

    -- Preserve the importing user's own local history, graphics backups & War Crate data
    if AmelieDB then
        for k, v in pairs(AmelieDB) do
            if IsIgnoredRootKey(k) then
                newDB[k] = v
            end
        end
    end

    AmelieDB = newDB
    return true, count
end

function ns.ToggleProfileShareWindow()
    if not shareFrame then
        local f = CreateFrame("Frame", "AmelieProfileShareFrame", UIParent, "BackdropTemplate")
        f:SetSize(460, 290)
        f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
        f:SetFrameStrata("DIALOG")
        f:SetFrameLevel(120)
        f:SetMovable(true)
        f:EnableMouse(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", f.StartMoving)
        f:SetScript("OnDragStop", f.StopMovingOrSizing)
        f:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        f:SetBackdropColor(0.05, 0.08, 0.12, 0.96)
        f:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.90)

        local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -12)
        title:SetText("|cff47e0f0Amelie UI|r |cffffffff- Export / Import Profile|r")

        local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
        closeBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -2, -2)

        local hint = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        hint:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -32)
        hint:SetText("|cffaaaaaaPress Ctrl+C to copy your string, or paste a string below and click Import.|r")

        local scrollBG = CreateFrame("Frame", nil, f, "BackdropTemplate")
        scrollBG:SetPoint("TOPLEFT", f, "TOPLEFT", 14, -52)
        scrollBG:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 58)
        scrollBG:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\Buttons\\WHITE8X8",
            edgeSize = 1,
        })
        scrollBG:SetBackdropColor(0.02, 0.04, 0.06, 0.90)
        scrollBG:SetBackdropBorderColor(0.20, 0.55, 0.65, 0.75)

        local sf = CreateFrame("ScrollFrame", nil, scrollBG, "UIPanelScrollFrameTemplate")
        sf:SetPoint("TOPLEFT", scrollBG, "TOPLEFT", 6, -6)
        sf:SetPoint("BOTTOMRIGHT", scrollBG, "BOTTOMRIGHT", -26, 6)

        local eb = CreateFrame("EditBox", nil, sf)
        eb:SetMultiLine(true)
        eb:SetAutoFocus(false)
        eb:SetFontObject(ChatFontNormal)
        eb:SetWidth(395)
        eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        sf:SetScrollChild(eb)
        f.EditBox = eb

        local statusText = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        statusText:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14, 38)
        statusText:SetText("")
        f.StatusText = statusText

        local exportBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        exportBtn:SetSize(130, 24)
        exportBtn:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14, 10)
        exportBtn:SetText("Export Current")
        exportBtn:SetScript("OnClick", function()
            local str = ExportAmelieProfile()
            eb:SetText(str)
            eb:SetFocus()
            eb:HighlightText()
            statusText:SetText("|cff00ff66Exported! Press Ctrl+C to copy.|r")
            PlaySound(850)
        end)

        local importBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        importBtn:SetSize(145, 24)
        importBtn:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -14, 10)
        importBtn:SetText("Import & Reload")
        importBtn:SetScript("OnClick", function()
            local ok, res = ImportAmelieProfile(eb:GetText())
            if ok then
                statusText:SetText("|cff00ff66Imported " .. res .. " settings! Reloading...|r")
                PlaySound(850)
                ReloadUI()
            else
                statusText:SetText("|cffff5555" .. tostring(res) .. "|r")
                PlaySound(847)
            end
        end)

        shareFrame = f
    end

    if shareFrame:IsShown() then
        shareFrame:Hide()
    else
        local str = ExportAmelieProfile()
        shareFrame.EditBox:SetText(str)
        shareFrame:Show()
        shareFrame.EditBox:SetFocus()
        shareFrame.EditBox:HighlightText()
        shareFrame.StatusText:SetText("|cff47e0f0Current profile ready (Ctrl+C to copy).|r")
    end
end
local DEFAULT_AMELIE_PROFILE = "!AMELIE1!arenaCastbarHeight=n:27;arenaCastbarOffsetX=n:34;arenaCastbarWidth=n:90;arenaCellHeight=n:42;arenaCellWidth=n:130;autoAcceptSocial=b:1;autoGroupUtils=b:1;autoQuestGossip=b:1;autoSkipCinematics=b:1;autoTagAlong=b:0;bar4SkyridingPaging=b:0;bar4StancePaging=b:0;bar5Horizontal=b:1;barHoverOnly.#6=b:1;barHoverOnly.menu=b:1;barPositions.#1.#1=n:-95;barPositions.#1.#2=n:-464;barPositions.#2.#1=n:-645;barPositions.#2.#2=n:510;barPositions.#3.#1=n:-646;barPositions.#3.#2=n:457;barPositions.#4.#1=n:-646;barPositions.#4.#2=n:404;barPositions.#5.#1=n:361;barPositions.#5.#2=n:-464;barPositions.#6.#1=n:857;barPositions.#6.#2=n:-82;barPositions.arenacastbars.#1=n:572;barPositions.arenacastbars.#2=n:30;barPositions.arenaframes.#1=n:848;barPositions.arenaframes.#2=n:126;barPositions.bags.#1=n:611;barPositions.bags.#2=n:513;barPositions.buffs.#1=n:247;barPositions.buffs.#2=n:-389;barPositions.castbar.#1=n:-59;barPositions.castbar.#2=n:-404;barPositions.damagemeter.#1=n:850;barPositions.damagemeter.#2=n:472;barPositions.essential.#1=n:42;barPositions.essential.#2=n:-513;barPositions.friendlyarenaframes.#1=n:-818;barPositions.friendlyarenaframes.#2=n:58;barPositions.lfg.#1=n:928;barPositions.lfg.#2=n:-477;barPositions.menu.#1=n:506;barPositions.menu.#2=n:518;barPositions.minimap.#1=n:831;barPositions.minimap.#2=n:-345;barPositions.partyframes.#1=n:-854;barPositions.partyframes.#2=n:94;barPositions.pet.#1=n:-36;barPositions.pet.#2=n:-367;barPositions.playerframe.#1=n:-308;barPositions.playerframe.#2=n:-166;barPositions.raidframes.#1=n:-679;barPositions.raidframes.#2=n:122;barPositions.stance.#1=n:-180;barPositions.stance.#2=n:-365;barPositions.targetcastbar.#1=n:272;barPositions.targetcastbar.#2=n:-200;barPositions.targetframe.#1=n:272;barPositions.targetframe.#2=n:-166;barPositions.utility.#1=n:-48;barPositions.utility.#2=n:-291;buffDefaultPos=b:0;buffViewerIconZoom=n:98;buffViewerPadding=n:0;buffViewerScale=n:155;castbarHeight=n:24;castbarWidth=n:195;cdViewerCapStyle=s:CUSTOM_GRYPHON;cdViewerEndCaps=b:0;cdViewerPadding=n:-2;cdViewerRows=n:1;centerBuffGrowth=b:1;disableGhostScreenEffect=b:1;essViewerIconZoom=n:100;essViewerScale=n:95;friendlyArenaCellHeight=n:42;friendlyArenaCellWidth=n:135;hideArenaFrames=b:0;hideBagBar=b:1;hideButtonBG=b:1;hideCombatErrorText=b:1;hideDamageMeter=b:0;hideDefaultNameplateCastbar=b:1;hideEnemyPetNames=b:1;hideExecuteGlow=b:1;hideFPSDisplay=b:1;hideFriendlyNPCNames=b:1;hideMouseoverGlow=b:1;hidePetBar=b:1;hideQuestTracker=b:1;hideRareMarker=b:0;hideStackCounts=b:0;hideStanceBar=b:1;hideToggleBars=b:1;hideTooltipIDs=b:0;iconPadding=n:-2;iconScalePercent=n:95;invertBuffGrowth=b:0;muteErrorSpeech=b:1;nameplateCastSimCount=n:2;nameplateCastbarCount=n:2;nameplateCastbarHeight=n:24;nameplateCastbarOffsetX=n:14;nameplateCastbarOffsetY=n:-4;nameplateCastbarWidth=n:167;partyCellHeight=n:42;partyCellWidth=n:135;playerFrameHeight=n:38;playerFrameWidth=n:155;potatoMode=b:1;raidCellHeight=n:39;raidCellWidth=n:102;raidClassColor=b:1;raidDispellableOnly=b:1;revealWorldMap=b:1;showArenaCastBars=b:1;showUnitFrameHealth=b:1;suppressErrorsAll=b:1;tabPlayerOnly=b:0;targetCastbarHeight=n:24;targetCastbarWidth=n:120;targetFrameHeight=n:38;targetFrameWidth=n:155;thankBuffWhisper=b:0;useCustomUnitFrames=b:1"
ns.DEFAULT_AMELIE_PROFILE = DEFAULT_AMELIE_PROFILE
ns.ImportAmelieProfile = ImportAmelieProfile

local defaultProfileLoader = CreateFrame("Frame")
defaultProfileLoader:RegisterEvent("ADDON_LOADED")
defaultProfileLoader:SetScript("OnEvent", function(self, _, loadedAddon)
    if loadedAddon ~= addonName then return end
    self:UnregisterEvent("ADDON_LOADED")
    if not AmelieDB or not AmelieDB.barPositions then
        ImportAmelieProfile(DEFAULT_AMELIE_PROFILE)
    end
end)