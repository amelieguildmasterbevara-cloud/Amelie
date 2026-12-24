-- ChatLoot.lua: Faster auto-loot and copy chat window (/copychat, /cc)
-- (split from Amelie.lua, original lines 4019-4125)
local addonName, ns = ...

-- ============================================================================
-- 10B. Faster Auto-Loot & Copy Chat Window (/copychat, /cc, Shift + Click Tab)
-- ============================================================================
local fastLootFrame = CreateFrame("Frame")
fastLootFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
fastLootFrame:RegisterEvent("LOOT_READY")
local lastLootTime = 0
fastLootFrame:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_ENTERING_WORLD" then
        self:UnregisterEvent("PLAYER_ENTERING_WORLD")
        C_Timer.After(1.0, function()
            if GetCVar("autoLootDefault") ~= "1" then
                SetCVar("autoLootDefault", "1")
            end
        end)
    elseif event == "LOOT_READY" then
        if GetCVarBool("autoLootDefault") ~= IsModifiedClick("AUTOLOOTTOGGLE") then
            local now = GetTime()
            if (now - lastLootTime) >= 0.15 then
                lastLootTime = now
                for i = GetNumLootItems(), 1, -1 do
                    LootSlot(i)
                end
            end
        end
    end
end)
-- Clean Copy Chat Window (/copychat or Shift + Click any Chat Tab)
local copyChatFrame = CreateFrame("Frame", "AmelieCopyChatFrame", UIParent, "BackdropTemplate")
copyChatFrame:SetSize(620, 340)
copyChatFrame:SetPoint("CENTER")
copyChatFrame:SetFrameStrata("DIALOG")
copyChatFrame:SetBackdrop({
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    edgeSize = 1,
})
copyChatFrame:SetBackdropColor(0.06, 0.06, 0.08, 0.95)
copyChatFrame:SetBackdropBorderColor(0.25, 0.25, 0.3, 1)
copyChatFrame:EnableMouse(true)
copyChatFrame:SetMovable(true)
copyChatFrame:RegisterForDrag("LeftButton")
copyChatFrame:SetScript("OnDragStart", copyChatFrame.StartMoving)
copyChatFrame:SetScript("OnDragStop", copyChatFrame.StopMovingOrSizing)
copyChatFrame:Hide()

local copyTitle = copyChatFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
copyTitle:SetPoint("TOPLEFT", 12, -10)
copyTitle:SetText("|cff00ccffAmelie Copy Chat|r  |cffaaaaaa(Ctrl + A then Ctrl + C to copy, Esc to close)|r")

local closeBtn = CreateFrame("Button", nil, copyChatFrame, "UIPanelCloseButton")
closeBtn:SetPoint("TOPRIGHT", -2, -2)

local scrollFrame = CreateFrame("ScrollFrame", "AmelieCopyChatScroll", copyChatFrame, "UIPanelScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", 12, -32)
scrollFrame:SetPoint("BOTTOMRIGHT", -32, 12)

local editBox = CreateFrame("EditBox", nil, scrollFrame)
editBox:SetMultiLine(true)
editBox:SetFontObject(ChatFontNormal)
editBox:SetWidth(565)
editBox:SetMaxLetters(0)
editBox:SetAutoFocus(true)
editBox:SetScript("OnEscapePressed", function() copyChatFrame:Hide() end)
scrollFrame:SetScrollChild(editBox)

local function IsSecretString(val)
    if val == nil then return true end
    if issecretvalue and issecretvalue(val) then return true end
    if canaccessvalue and not canaccessvalue(val) then return true end
    return false
end

local function OpenCopyChat(chatFrame)
    chatFrame = chatFrame or DEFAULT_CHAT_FRAME
    local lines = {}
    local numMessages = chatFrame:GetNumMessages()
    for i = 1, numMessages do
        local okMsg, text = pcall(chatFrame.GetMessageInfo, chatFrame, i)
        if okMsg and type(text) == "string" and not IsSecretString(text) then
            local okClean, clean = pcall(function(s)
                return s:gsub("|c%x%x%x%x%x%x%x%x", "")
                        :gsub("|r", "")
                        :gsub("|T.-|t", "")
                        :gsub("|H.-|h(.-)|h", "%1")
            end, text)
            if okClean and clean then
                table.insert(lines, clean)
            end
        end
    end
    editBox:SetText(table.concat(lines, "\n"))
    copyChatFrame:Show()
    editBox:SetFocus()
    editBox:HighlightText()
end

local function OpenCopyTextSingle(singleText)
    editBox:SetText(singleText or "")
    copyChatFrame:Show()
    editBox:SetFocus()
    editBox:HighlightText()
end
ns.OpenCopyTextSingle = OpenCopyTextSingle

for i = 1, NUM_CHAT_WINDOWS do
    local tab = _G["ChatFrame" .. i .. "Tab"]
    if tab then
        tab:HookScript("OnClick", function(_, button)
            if button == "LeftButton" and IsShiftKeyDown() then
                OpenCopyChat(_G["ChatFrame" .. i])
            end
        end)
    end
end

SLASH_AmelieCOPYCHAT1 = "/copychat"
SLASH_AmelieCOPYCHAT2 = "/cc"
SlashCmdList["AmelieCOPYCHAT"] = function()
    OpenCopyChat(DEFAULT_CHAT_FRAME)
end
