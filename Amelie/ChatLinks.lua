-- ChatLinks.lua: Clickable chat URLs, spell/quest IDs on tooltips, shift-click invite
-- (split from Amelie.lua, original lines 5166-5235)
local addonName, ns = ...

-- Shared from earlier files (see ns exports)
local OpenCopyTextSingle = ns.OpenCopyTextSingle

-- ============================================================================
-- 18. Amelie 3.0 — Clickable Chat URLs, Quest/Spell IDs & Shift-Click Invite
-- ============================================================================
local URL_PATTERNS = {
"(https?://[%w%.~:/%?#%[%]@!$&'%(%)%%+,;=-]+)",
"(www%.[%w%.~:/%?#%[%]@!$&'%(%)%%+,;=-]+)",
}
local function FormatChatURLs(self, event, msg, ...)
if AmelieDB and AmelieDB.hideChatURLs then return false end
if type(msg) ~= "string" or (issecretvalue and issecretvalue(msg)) then return false end
if msg:find("|Hurl:", 1, true) then return false end
local changed = false
for _, pat in ipairs(URL_PATTERNS) do
msg = msg:gsub(pat, function(url)
changed = true
return "|cff38e8ff|Hurl:" .. url .. "|h[" .. url .. "]|h|r"
end)
end
if changed then
return false, msg, ...
end
return false
end
local chatUrlEvents = {
"CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER",
"CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER",
"CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM",
"CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM", "CHAT_MSG_CHANNEL", "CHAT_MSG_SYSTEM",
}
for _, ev in ipairs(chatUrlEvents) do
ChatFrame_AddMessageEventFilter(ev, FormatChatURLs)
end
-- Hook Link Clicks: URLs open /copychat pre-highlighted; Shift+Click Player Name invites to group
if SetItemRef then
hooksecurefunc("SetItemRef", function(link, text, button)
if type(link) ~= "string" then return end
local url = link:match("^url:(.+)$")
if url then
OpenCopyTextSingle(url)
return
end
if IsShiftKeyDown() and button == "LeftButton" and not (AmelieDB and AmelieDB.hideShiftInvite) then
local playerName = link:match("^player:([^:]+)") or link:match("^playerCommunity:([^:]+)")
if playerName and playerName ~= "" then
if C_PartyInfo and C_PartyInfo.InviteUnit then
C_PartyInfo.InviteUnit(playerName)
elseif InviteUnit then
InviteUnit(playerName)
end
print("|cff00ccff[Amelie]|r Invited |cffffffff" .. playerName .. "|r to group.")
end
end
end)
end
-- Spell & Quest ID Display on Tooltips (Midnight TooltipDataProcessor)
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Spell, function(tooltip, data)
if AmelieDB and AmelieDB.hideTooltipIDs then return end
if data and data.id and (not issecretvalue or not issecretvalue(data.id)) then
tooltip:AddLine("|cff00ccffSpell ID:|r |cffffffff" .. tostring(data.id) .. "|r")
end
end)
TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Quest, function(tooltip, data)
if AmelieDB and AmelieDB.hideTooltipIDs then return end
if data and data.id and (not issecretvalue or not issecretvalue(data.id)) then
tooltip:AddLine("|cff00ccffQuest ID:|r |cffffffff" .. tostring(data.id) .. "|r")
end
end)
end
