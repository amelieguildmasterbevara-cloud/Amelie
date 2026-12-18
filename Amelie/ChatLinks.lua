-- ChatLinks.lua: Clickable chat URLs, PvP iLvl on tooltips, shift-click invite
-- (split from Amelie.lua, original lines 5166-5235)
local addonName, ns = ...

-- Shared from earlier files (see ns exports)
local OpenCopyTextSingle = ns.OpenCopyTextSingle

-- ============================================================================
-- 18. Amelie 3.0 — Clickable Chat URLs, PvP iLvl Tooltips & Shift-Click Invite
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

-- True PvP Item Level Display on Player Tooltips (Midnight 12.0+ Compatible)
local pvpIlvlCache = {}
local pendingInspectUnit = nil
local lastInspectTime = 0
local INSPECT_SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17 }

local scanTip = CreateFrame("GameTooltip", "AmeliePvPScanTooltip", nil, "GameTooltipTemplate")
scanTip:SetOwner(UIParent, "ANCHOR_NONE")

local function ExtractPvPiLvlFromLines(lines)
	if not lines then return nil end
	for _, line in ipairs(lines) do
		local txt = line.leftText
		if txt and (not issecretvalue or not issecretvalue(txt)) then
			if txt:find("Arenas", 1, true) or txt:find("Battlegrounds", 1, true) or txt:find("PvP", 1, true) then
				-- Match the number right after "to" or "of" (e.g. "to 639" or "minimum of 639")
				local scaled = txt:match("to a minimum of (%d+)") or txt:match("to (%d+)") or txt:match("(%d%d%d+)")
				if scaled then return tonumber(scaled) end
			end
		end
	end
	return nil
end

local function GetSlotPvPiLvl(unit, slot)
	-- Check if the slot actually has a texture (item equipped) even if link is still loading
	local tex = GetInventoryItemTexture(unit, slot)
	if not tex then
		return 0, false -- Empty slot, not loading
	end

	local link = GetInventoryItemLink(unit, slot)
	if not link or (issecretvalue and issecretvalue(link)) then
		return nil, true -- Slot has an item, but link hasn't arrived from server yet!
	end

	local baseIlvl = C_Item.GetDetailedItemLevelInfo(link) or 0

	-- 1. Try GetInventoryItem tooltip first (has exact inspect state)
	if C_TooltipInfo and C_TooltipInfo.GetInventoryItem then
		local invData = C_TooltipInfo.GetInventoryItem(unit, slot)
		local scaled = ExtractPvPiLvlFromLines(invData and invData.lines)
		if scaled then return scaled, false end
	end

	-- 2. Try GetHyperlink tooltip
	if C_TooltipInfo and C_TooltipInfo.GetHyperlink then
		local linkData = C_TooltipInfo.GetHyperlink(link)
		local scaled = ExtractPvPiLvlFromLines(linkData and linkData.lines)
		if scaled then return scaled, false end
	end

	-- 3. Classic hidden GameTooltip fallback
	scanTip:ClearLines()
	scanTip:SetHyperlink(link)
	for i = 2, scanTip:NumLines() do
		local lineObj = _G["AmeliePvPScanTooltipTextLeft" .. i]
		local txt = lineObj and lineObj:GetText()
		if txt and (not issecretvalue or not issecretvalue(txt)) then
			if txt:find("Arenas", 1, true) or txt:find("Battlegrounds", 1, true) or txt:find("PvP", 1, true) then
				local scaled = txt:match("to a minimum of (%d+)") or txt:match("to (%d+)") or txt:match("(%d%d%d+)")
				if scaled then return tonumber(scaled), false end
			end
		end
	end

	return baseIlvl, false
end

local function ComputeUnitPvPiLvl(unit)
	local total, count = 0, 0
	local stillLoading = false

	local mh, mhLoading = GetSlotPvPiLvl(unit, 16)
	local oh, ohLoading = GetSlotPvPiLvl(unit, 17)
	if mhLoading or ohLoading then stillLoading = true end

	for _, slot in ipairs(INSPECT_SLOTS) do
		if slot ~= 16 and slot ~= 17 then
			local ilvl, loading = GetSlotPvPiLvl(unit, slot)
			if loading then
				stillLoading = true
			elseif ilvl and ilvl > 0 then
				total = total + ilvl
				count = count + 1
			end
		end
	end

	if mh and mh > 0 then
		if oh and oh > 0 then
			total = total + mh + oh
		else
			total = total + (mh * 2)
		end
		count = count + 2
	end

	-- Require at least 10 loaded items before trusting the average
	if count < 10 then
		return nil, true
	end

	return math.floor((total / count) + 0.5), stillLoading
end

local function GetSafeUnitKey(unit)
	if not UnitExists(unit) then return nil end
	local guid = UnitGUID(unit)
	if guid and (not issecretvalue or not issecretvalue(guid)) then
		return guid
	end
	local name, realm = UnitName(unit)
	if name and (not issecretvalue or not issecretvalue(name)) then
		return name .. "-" .. (realm or GetRealmName() or "")
	end
	return nil
end

local function ProcessInspectResult(unit, retriesLeft)
	if not unit or not UnitExists(unit) then return end
	local key = GetSafeUnitKey(unit)
	if not key then return end

	local pvpIlvl, stillLoading = ComputeUnitPvPiLvl(unit)

	if pvpIlvl and not stillLoading then
		pvpIlvlCache[key] = pvpIlvl
		if GameTooltip:IsShown() and UnitExists("mouseover") and GetSafeUnitKey("mouseover") == key then
			GameTooltip:AddLine("|cff00ccffPvP iLvl:|r |cffffffff" .. tostring(pvpIlvl) .. "|r")
			GameTooltip:Show()
		end
	elseif retriesLeft and retriesLeft > 0 then
		-- Wait 0.25s for remaining item links to download from the server
		C_Timer.After(0.25, function()
			ProcessInspectResult(unit, retriesLeft - 1)
		end)
	elseif pvpIlvl then
		-- Save best available after retries finish
		pvpIlvlCache[key] = pvpIlvl
	end
end

local inspectFrame = CreateFrame("Frame")
inspectFrame:RegisterEvent("INSPECT_READY")
inspectFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
inspectFrame:SetScript("OnEvent", function(_, event)
	if AmelieDB and AmelieDB.hideTooltipIDs then return end

	if event == "PLAYER_TARGET_CHANGED" then
		if UnitExists("target") and UnitIsPlayer("target") and CanInspect("target") and not InCombatLockdown() then
			local now = GetTime()
			if now - lastInspectTime > 1.2 then
				lastInspectTime = now
				pendingInspectUnit = "target"
				NotifyInspect("target")
			end
		end
		return
	end

	local unit = pendingInspectUnit or (UnitExists("mouseover") and "mouseover") or (UnitExists("target") and "target")
	-- Give the server 0.15s after INSPECT_READY for item links to populate, with up to 4 retries
	C_Timer.After(0.15, function()
		ProcessInspectResult(unit, 4)
	end)
end)

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tooltip)
		if tooltip ~= GameTooltip then return end
		if AmelieDB and AmelieDB.hideTooltipIDs then return end
		if InCombatLockdown() then return end

		local unit = UnitExists("mouseover") and "mouseover" or (UnitExists("target") and "target")
		if not unit or not UnitIsPlayer(unit) then return end

		if UnitIsUnit(unit, "player") then
			local selfPvp = ComputeUnitPvPiLvl("player")
			if selfPvp then
				tooltip:AddLine("|cff00ccffPvP iLvl:|r |cffffffff" .. tostring(selfPvp) .. "|r")
			end
			return
		end

		local key = GetSafeUnitKey(unit)
		if key and pvpIlvlCache[key] then
			tooltip:AddLine("|cff00ccffPvP iLvl:|r |cffffffff" .. tostring(pvpIlvlCache[key]) .. "|r")
		elseif CanInspect(unit) then
			local now = GetTime()
			if now - lastInspectTime > 1.2 then
				lastInspectTime = now
				pendingInspectUnit = unit
				NotifyInspect(unit)
			end
		end
	end)
end
