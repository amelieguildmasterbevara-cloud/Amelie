-- Options.lua: /pq options panel (faded glass) and potato/anti-stutter presets
-- (split from Amelie.lua, original lines 5329-5699)
local addonName, ns = ...

-- Shared from earlier files (see ns exports)
local CreateBluePanelButton = ns.CreateBluePanelButton
local RefreshAllNameplate3Features = ns.RefreshAllNameplate3Features

-- ============================================================================
-- 19. Minimalist Options Panel (/pq or /Amelie) — Amelie 3.0 Faded Glass
-- ============================================================================
local pqOptionsFrame
local pqCheckboxes = {}
local POTATO_CVARS = {
    Sound_NumChannels         = "28",       -- Low audio channel mixing (28 channels)
    Sound_MaxCacheSizeInBytes = "16777216", -- Small Audio Cache (16 MB)
    ResampleQuality           = "0",        -- Point / Bilinear Resample
    textureFilteringMode      = "0",        -- Bilinear Texture Filtering
    gxMTDisable               = "0",        -- Multithreaded Rendering On (uses all CPU cores)
    gxMTPrepass               = "1",        -- Multithreaded Prepass On
    gxMTShadow                = "0",        -- Shadows Off anyway
    gxMTMisc                  = "1",        -- Multithreaded Misc On
    gxMTOpaque                = "1",        -- Multithreaded Opaque On
    vsync                     = "0",        -- V-Sync Off (eliminates V-Sync frame drops & input lag)
    RAIDsettingsEnabled       = "0",        -- Stops Raid/BG graphics preset from overriding these
    graphicsQuality           = "1",        -- Base Game Quality 1/10
    graphicsShadowQuality     = "0",        -- Shadows Disabled
    graphicsLiquidDetail      = "0",        -- Liquid Detail Low
    graphicsSSAO              = "0",        -- SSAO Disabled
    graphicsComputeEffects    = "0",        -- Compute Effects Disabled
    graphicsViewDistance      = "3",        -- View Distance 3/10 (so ranged mechanics stay visible)
    graphicsEnvironmentDetail = "1",        -- Environment Detail 1/10
    graphicsGroundClutter     = "1",        -- Ground Clutter 1/10
    graphicsParticleDensity   = "1",        -- Particle Density Low (1/10)
    projectedTextures         = "1",        -- Projected Textures Enabled (keeps boss swirlies visible)
}

local applyingPotato = false

local function ApplyPotatoMode(enabled, skipRestart)
    AmelieDB = AmelieDB or {}
    applyingPotato = true
    local changed = false

    if enabled then
        if not AmelieDB.potatoBackup then
            AmelieDB.potatoBackup = {}
            for cvar in pairs(POTATO_CVARS) do
                local val = GetCVar(cvar)
                if val ~= nil then
                    AmelieDB.potatoBackup[cvar] = val
                end
            end
        end
        for cvar, potatoVal in pairs(POTATO_CVARS) do
            if tostring(GetCVar(cvar)) ~= potatoVal then
                SetCVar(cvar, potatoVal)
                changed = true
            end
        end
    else
        if AmelieDB.potatoBackup then
            for cvar, origVal in pairs(AmelieDB.potatoBackup) do
                if tostring(GetCVar(cvar)) ~= tostring(origVal) then
                    SetCVar(cvar, origVal)
                    changed = true
                end
            end
            AmelieDB.potatoBackup = nil
        end
    end

    if changed and not skipRestart and RestartGx and not InCombatLockdown() then
        RestartGx()
    end

    applyingPotato = false
end

local function IsFriendlyInviter(inviterName)
    if not inviterName or inviterName == "" then return false end
    local shortName = Ambiguate and Ambiguate(inviterName, "none") or inviterName:match("^([^%-]+)") or inviterName

    if C_FriendList and C_FriendList.IsFriend then
        local ok, isFr = pcall(C_FriendList.IsFriend, inviterName)
        if ok and isFr then return true end
    end

    if BNGetNumFriends and C_BattleNet and C_BattleNet.GetFriendAccountInfo then
        local numBNet = BNGetNumFriends() or 0
        for i = 1, numBNet do
            local acct = C_BattleNet.GetFriendAccountInfo(i)
            local gameAcct = acct and acct.gameAccountInfo
            if gameAcct and gameAcct.characterName and gameAcct.characterName == shortName then
                return true
            end
        end
    end

    if IsInGuild and IsInGuild() and GetNumGuildMembers and GetGuildRosterInfo then
        local numGuild = GetNumGuildMembers() or 0
        for i = 1, numGuild do
            local memberName = GetGuildRosterInfo(i)
            if memberName then
                local gShort = Ambiguate and Ambiguate(memberName, "none") or memberName:match("^([^%-]+)") or memberName
                if gShort == shortName then
                    return true
                end
            end
        end
    end

    return false
end

local potatoWatcher = CreateFrame("Frame")
potatoWatcher:RegisterEvent("PLAYER_LOGIN")
potatoWatcher:RegisterEvent("CVAR_UPDATE")
potatoWatcher:RegisterEvent("LFG_OFFER_CONTINUE")
potatoWatcher:RegisterEvent("PLAYER_REGEN_DISABLED")
potatoWatcher:RegisterEvent("PLAYER_REGEN_ENABLED")
potatoWatcher:RegisterEvent("PARTY_INVITE_REQUEST")
potatoWatcher:RegisterEvent("TRADE_SHOW")
potatoWatcher:SetScript("OnEvent", function(_, event, cvarName, newValue)
    if event == "PLAYER_LOGIN" then
        if AmelieDB and AmelieDB.potatoMode then
            ApplyPotatoMode(true, true)
        end

        if AmelieDB and AmelieDB.hideFPSDisplay and AmeliePerfFrame then
            AmeliePerfFrame:Hide()
        end

        if AmelieDB and AmelieDB.suppressErrorsAll then
         if SetCVar then SetCVar("Sound_EnableErrorSpeech", "0") end
     end
          

     return
    end
    if event == "PLAYER_REGEN_DISABLED" then
        if AmelieDB and AmelieDB.suppressErrorsAll and UIErrorsFrame then
            UIErrorsFrame:UnregisterEvent("UI_ERROR_MESSAGE")
        end
        return
    end
    if event == "PLAYER_REGEN_ENABLED" then
        if UIErrorsFrame then
            UIErrorsFrame:RegisterEvent("UI_ERROR_MESSAGE")
        end
        return
    end
    if event == "PARTY_INVITE_REQUEST" then
        if AmelieDB and AmelieDB.autoAcceptSocial and IsFriendlyInviter(cvarName) then
            AcceptGroup()
            StaticPopup_Hide("PARTY_INVITE")
        end
        return
    end
    if event == "TRADE_SHOW" then
        if AmelieDB and AmelieDB.autoAcceptSocial then
            local tradeTarget = UnitName("npc")
            if (UnitInParty("npc") or UnitInRaid("npc") or IsFriendlyInviter(tradeTarget)) then
                if AcceptTrade then
                    C_Timer.After(0.25, function()
                        if TradeFrame and TradeFrame:IsShown() then
                            AcceptTrade()
                        end
                    end)
                end
            end
        end
        return
    end

    if event == "PLAYER_REGEN_ENABLED" then
        if UIErrorsFrame then
            UIErrorsFrame:RegisterEvent("UI_ERROR_MESSAGE")
        end
        return
    end

    if event == "LFG_OFFER_CONTINUE" then
        if AmelieDB and AmelieDB.autoTagAlong == true then
            for i = 1, 4 do
                local popup = _G["StaticPopup" .. i]
                if popup and popup:IsShown() and popup.which == "LFG_OFFER_CONTINUE" then
                    local btn = _G["StaticPopup" .. i .. "Button1"]
                    if btn and btn:IsEnabled() then
                        btn:Click()
                    end
                end
            end
        end
        return
    end
    if applyingPotato then return end
    if AmelieDB and AmelieDB.potatoMode and POTATO_CVARS[cvarName] then
        if tostring(newValue) ~= POTATO_CVARS[cvarName] then
            AmelieDB.potatoMode = false
            AmelieDB.potatoBackup = nil
            if pqOptionsFrame and pqOptionsFrame:IsShown() then
                for _, cb in ipairs(pqCheckboxes) do
                    if cb.refresh then cb:refresh() end
                end
            end
        end
    end
end)

local function CreatePQOptionsPanel()
    if pqOptionsFrame then return pqOptionsFrame end
    local f = CreateFrame("Frame", "AmelieOptionsFrame", UIParent, "BackdropTemplate")
    f:SetSize(435, 592)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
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
    f:SetBackdropColor(0.05, 0.08, 0.12, 0.62)
    f:SetBackdropBorderColor(0.28, 0.88, 0.94, 0.85)
    local topAccent = f:CreateTexture(nil, "ARTWORK")
    topAccent:SetHeight(2)
    topAccent:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
    topAccent:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -1)
    topAccent:SetColorTexture(0.28, 0.88, 0.94, 0.95)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -12)
    title:SetText("|cff00ccffAmelie 1.0|r |cffffffffOptions|r")
    local closeBtn = CreateBluePanelButton(f, 22, 20, "X", false)
    closeBtn:SetPoint("TOPRIGHT", -10, -10)
    closeBtn:SetScript("OnClick", function() f:Hide() end)

    local optionsList = {
        {
            label = "Disable Greyscale Ghost Screen Effect When Dead",
            get = function() return AmelieDB and AmelieDB.disableGhostScreenEffect and true or false end,
            set = function(val)
                AmelieDB = AmelieDB or {}
                AmelieDB.disableGhostScreenEffect = val and true or false
                if SetCVar then
                    SetCVar("ffxDeath", val and "0" or "1")
                end
            end,
        },

        {
            label = "Quest Objective (!) & Rare (* RARE) Markers",
            get = function() return not (AmelieDB and AmelieDB.hideQuestRareMarkers) end,
            set = function(val)
                AmelieDB = AmelieDB or {}
                AmelieDB.hideQuestRareMarkers = not val
                RefreshAllNameplate3Features()
            end,
        },
        {
            label = "Clickable Chat URLs (Opens /copychat box)",
            get = function() return not (AmelieDB and AmelieDB.hideChatURLs) end,
            set = function(val)
                AmelieDB = AmelieDB or {}
                AmelieDB.hideChatURLs = not val
            end,
        },
        {
            label = "Shift + Click Player Name in Chat to Invite",
            get = function() return not (AmelieDB and AmelieDB.hideShiftInvite) end,
            set = function(val)
                AmelieDB = AmelieDB or {}
                AmelieDB.hideShiftInvite = not val
            end,
        },
                {
            label = "Show True PvP iLvl on Player Tooltips",
            get = function() return not (AmelieDB and AmelieDB.hideTooltipIDs) end,
            set = function(val)
                AmelieDB = AmelieDB or {}
                AmelieDB.hideTooltipIDs = not val
            end,
        },

        {
            label = "Combat Leave Banner & Cursor Ring",
            get = function() return not (AmelieDB and AmelieDB.hideCombatAlert) end,
            set = function(val)
                AmelieDB = AmelieDB or {}
                AmelieDB.hideCombatAlert = not val
                AmelieDB.hideCursorRing = not val
            end,
        },
        -- New Toggles migrated from /qtoggle:
        {
            label = "Auto-Skip Cinematics & Movies",
            get = function() return (AmelieDB and AmelieDB.autoSkipCinematics) and true or false end,
            set = function(val)
                AmelieDB = AmelieDB or {}
                AmelieDB.autoSkipCinematics = val
            end,
        },
        {
            label = "Auto-Accept/Turn-In Quests & Skip Gossip",
            get = function() return (AmelieDB and AmelieDB.autoQuestGossip) and true or false end,
            set = function(val)
                AmelieDB = AmelieDB or {}
                AmelieDB.autoQuestGossip = val
            end,
        },
        {
            label = "Auto-Summon, Brez, BG Release & Ready Check",
            get = function() return (AmelieDB and AmelieDB.autoGroupUtils) and true or false end,
            set = function(val)
                AmelieDB = AmelieDB or {}
                AmelieDB.autoGroupUtils = val
            end,
        },
        {
            label = "FPS & World Latency Readout (Shift + Drag)",
            get = function() return not (AmelieDB and AmelieDB.hideFPSDisplay) end,
            set = function(val)
                AmelieDB = AmelieDB or {}
AmelieDB.hideFPSDisplay = not val
if AmeliePerfFrame then
AmeliePerfFrame:SetShown(val)
end
end,
},
{
label = "Potato / Anti-Stutter Mode (Low Audio & GFX)",
get = function() return AmelieDB and AmelieDB.potatoMode or false end,
set = function(val)
AmelieDB = AmelieDB or {}
AmelieDB.potatoMode = val
ApplyPotatoMode(val)
print("|cff00ccffAmelie:|r Potato Mode " .. (val and "|cff00ff66ENABLED|r" or "|cffff5555DISABLED|r") .. " (type |cffffff00/rl|r if render thread changed).")
end,
},
{
label = "Auto-Accept Dungeon 'Tag Along' Re-Queue",
get = function() return (AmelieDB and AmelieDB.autoTagAlong) and true or false end,
set = function(val)
AmelieDB = AmelieDB or {}
AmelieDB.autoTagAlong = val
end,
},
{
label = "Auto-Thank Buffs: /thank Emote",
get = function() return not (AmelieDB and AmelieDB.autoThankBuffs == false) end,
set = function(val)
AmelieDB = AmelieDB or {}
AmelieDB.autoThankBuffs = val
end,
},
{
label = "Auto-Thank Buffs: Send Whisper",
get = function() return (AmelieDB and AmelieDB.thankBuffWhisper) and true or false end,
set = function(val)
AmelieDB = AmelieDB or {}
AmelieDB.thankBuffWhisper = val
end,
},
{
label = "Mute Error Speech & Hide Combat Error Text",
get = function() return (AmelieDB and AmelieDB.suppressErrorsAll) and true or false end,
set = function(val)
AmelieDB = AmelieDB or {}
AmelieDB.suppressErrorsAll = val
if SetCVar then
SetCVar("Sound_EnableErrorSpeech", val and "0" or "1")
end
if UIErrorsFrame then
if val and InCombatLockdown() then
UIErrorsFrame:UnregisterEvent("UI_ERROR_MESSAGE")
else
UIErrorsFrame:RegisterEvent("UI_ERROR_MESSAGE")
end
end
end,
},

{
label = "Auto-Accept Friend/Guild Invites & Trades",
get = function() return (AmelieDB and AmelieDB.autoAcceptSocial) and true or false end,
set = function(val)
AmelieDB = AmelieDB or {}
AmelieDB.autoAcceptSocial = val
end,
},

{
    label = "Hide Action Bar Stack & Charge Counts",
    get = function()
        return (AmelieDB == nil or AmelieDB.hideStackCounts ~= false)
    end,
    set = function(val)
        AmelieDB = AmelieDB or {}
        AmelieDB.hideStackCounts = val and true or false
        if ns.RefreshAllActionButtonCounts then
            ns.RefreshAllActionButtonCounts()
        end
    end,
},



}
for idx, opt in ipairs(optionsList) do
    local cb = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
    cb:SetSize(22, 22)
    cb:SetPoint("TOPLEFT", 16, -16 - (idx * 27))
    cb.Text:SetText(opt.label)
    cb.Text:SetFontObject("GameFontHighlightSmall")
    local function updateColor(checked)
        if checked then
            cb.Text:SetTextColor(1, 1, 1)
        else
            cb.Text:SetTextColor(0.53, 0.53, 0.53)
        end
    end
    cb:SetScript("OnClick", function(self)
        local checked = self:GetChecked() and true or false
        opt.set(checked)
        updateColor(checked)
    end)
    cb.refresh = function(self)
        local checked = opt.get() and true or false
        self:SetChecked(checked)
        updateColor(checked)
    end
    pqCheckboxes[idx] = cb
end

local wcCheck = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
wcCheck:SetSize(22, 22)
wcCheck:SetPoint("TOPLEFT", 16, -505)
local wcCheckLabel = wcCheck:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
wcCheckLabel:SetPoint("LEFT", wcCheck, "RIGHT", 0, 0)
wcCheckLabel:SetText("Enable War Supply Crate Tracker (/wc)")
local function updateWcColor(checked)
    if checked then
        wcCheckLabel:SetTextColor(1, 1, 1)
    else
        wcCheckLabel:SetTextColor(0.53, 0.53, 0.53)
    end
end
wcCheck.refresh = function(self)
    local checked = (AmelieDB and AmelieDB.warCrateEnabled) and true or false
    self:SetChecked(checked)
    updateWcColor(checked)
end
wcCheck:SetScript("OnClick", function(self)
    local enable = self:GetChecked() and true or false
    if Amelie_SetWarCrateEnabled then
        Amelie_SetWarCrateEnabled(enable)
    end
    updateWcColor(enable)
    PlaySound(850)
end)

table.insert(pqCheckboxes, wcCheck)
Amelie_RefreshWarCrateOptionCheckbox = function()
if wcCheck and wcCheck.refresh then
wcCheck:refresh()
end
end
local function ExecuteSlashCommand(cmd)
    local editBox = ChatFrame1EditBox or DEFAULT_CHAT_FRAME.editBox
    if editBox and ChatEdit_SendText then
        editBox:SetText(cmd)
        ChatEdit_SendText(editBox)
    end
end

local uiBtn = CreateBluePanelButton(f, 96, 24, "Unlock Bars", false)
uiBtn:SetPoint("BOTTOMLEFT", 16, 14)
uiBtn:SetScript("OnClick", function()
    f:Hide()
    ExecuteSlashCommand("/ui")
end)
local amelieBtn = CreateBluePanelButton(f, 96, 24, "Amelie", false)
amelieBtn:SetPoint("LEFT", uiBtn, "RIGHT", 6, 0)
amelieBtn:SetScript("OnClick", function()
    PlaySoundFile(5520041, "Master")
	PlaySoundFile(5520041, "Master")
end)

local kbBtn = CreateBluePanelButton(f, 96, 24, "Hover Keybind", true)
kbBtn:SetPoint("LEFT", amelieBtn, "RIGHT", 6, 0)
kbBtn:SetScript("OnClick", function()
    f:Hide()
    ExecuteSlashCommand("/kb")
end)

local framesBtn = CreateBluePanelButton(f, 96, 24, "Frames", false)
framesBtn:SetPoint("LEFT", kbBtn, "RIGHT", 6, 0)
framesBtn:SetScript("OnClick", function()
f:Hide()
if ns.OpenFramesPanel then
ns.OpenFramesPanel()
else
print("|cff00ccffAmelie:|r Frames panel coming soon.")
end
end)
f:SetScript("OnShow", function()
        for _, cb in ipairs(pqCheckboxes) do
            cb:refresh()
        end
    end)
    f:Hide()
    pqOptionsFrame = f
    return f
end

SLASH_AMELIE1 = "/options"
SLASH_AMELIE2 = "/option"
SLASH_AMELIE3 = "/op"
SlashCmdList["AMELIE"] = function()
    local f = CreatePQOptionsPanel()
    f:SetShown(not f:IsShown())
end