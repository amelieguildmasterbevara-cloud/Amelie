-- WarCrateEvents.lua: War Supply Crate tracker: announce/broadcast, shard calibration, minimap vignette scanner, events
-- (split from Amelie.lua, original lines 6001-6490)
local addonName, ns = ...

-- Shared from earlier files (see ns exports)
local ADDON_PREFIX = ns.ADDON_PREFIX
local ClearCrateMapPin = ns.ClearCrateMapPin
local CRATE_ZONES = ns.CRATE_ZONES
local ZONE_BY_KEY = ns.ZONE_BY_KEY
local ResolveMidnightMapIDs = ns.ResolveMidnightMapIDs
local PlaceCrateMapPin = ns.PlaceCrateMapPin
local EnsureWarCrateDB = ns.EnsureWarCrateDB
local DetectCurrentShardID = ns.DetectCurrentShardID
local RecordLearnedDropCoord = ns.RecordLearnedDropCoord
local GetBestDropCoord = ns.GetBestDropCoord
-- Shared mutable state accessed as ns.<name> in this file: CRATE_INTERVAL, GetPlayerCrateZone, RefreshWarCrateUI, activeCratePinZone, crateWasVisibleInZone

local guildMemberCache = {}
local lastZoneAlertAt = {}
local function RefreshGuildMemberCache()
    wipe(guildMemberCache)
    if IsInGuild() and GetNumGuildMembers then
        for i = 1, GetNumGuildMembers() do
            local gName = GetGuildRosterInfo(i)
            if gName then
                guildMemberCache[Ambiguate(gName, "short")] = true
            end
        end
    end
end

local function AnnounceCrateDrop(zoneKey, isLiveVignette, exactX, exactY, overrideMapID, skipPin)
    EnsureWarCrateDB()

    local z = ZONE_BY_KEY[zoneKey]
    if not z then return end
    if not isLiveVignette then return end

    local now = GetServerTime()
    local nowMono = GetTime()
    AmelieDB.warCrateTimers[zoneKey] = AmelieDB.warCrateTimers[zoneKey] or {}
    local t = AmelieDB.warCrateTimers[zoneKey]
    local isNewAlert = (not lastZoneAlertAt[zoneKey] or (nowMono - lastZoneAlertAt[zoneKey]) >= 60)
        and (not t.lastAlertAt or (now - t.lastAlertAt) >= 480)
    if isNewAlert then
        lastZoneAlertAt[zoneKey] = nowMono
        t.lastAlertAt = now
    end

    local mapID = overrideMapID or t.mapID or z.defaultMapID
    local x, y = exactX, exactY
    if not skipPin then
        if not x or not y then
            x, y = GetBestDropCoord(zoneKey)
        end
        if x and y and x > 0 and y > 0 then
            local _, resolvedID = PlaceCrateMapPin(zoneKey, x, y, mapID)
            mapID = resolvedID or mapID
        end
    end

    if not isNewAlert then
        return
    end

    local coordText = (x and y and x > 0 and y > 0) and string.format(" (%.1f, %.1f)", x * 100, y * 100) or ""
    print(string.format("|cff20e0b0[War Crates]|r |cffffd100Airdrop flying in %s%s!|r", z.name or zoneKey, coordText))

    -- Only play sound if the player is currently in this zone
    local playerZoneKey = ns.GetPlayerCrateZone and ns.GetPlayerCrateZone()
    if AmelieDB.warCrateSoundEnabled ~= false and (not playerZoneKey or playerZoneKey == zoneKey) then
        PlaySoundFile("Interface\\AddOns\\Amelie\\Media\\jurassic_park.ogg", "Master")
    end
end

local function BroadcastTimer(zoneKey, targetChannel)
    EnsureWarCrateDB()
    local t = AmelieDB.warCrateTimers[zoneKey]
    if not t or not t.nextDrop or not C_ChatInfo or not C_ChatInfo.SendAddonMessage then return end
    local payload = string.format(
        "SYNC:%s:%d:%s:%d:%.4f:%.4f:%d",
        zoneKey,
        math.floor(t.nextDrop),
        tostring(t.shardID or "0"),
        t.confirmed and 1 or 0,
        t.x or 0,
        t.y or 0,
        t.mapID or 0
    )
    if targetChannel then
        C_ChatInfo.SendAddonMessage(ADDON_PREFIX, payload, targetChannel)
    else
        if IsInRaid() then
            C_ChatInfo.SendAddonMessage(ADDON_PREFIX, payload, "RAID")
        elseif IsInGroup() then
            C_ChatInfo.SendAddonMessage(ADDON_PREFIX, payload, "PARTY")
        end
        if IsInGuild() then
            C_ChatInfo.SendAddonMessage(ADDON_PREFIX, payload, "GUILD")
        end
    end
end

local function BroadcastAllTimers(targetChannel)
    EnsureWarCrateDB()
    for _, z in ipairs(CRATE_ZONES) do
        if AmelieDB.warCrateTimers[z.key] and AmelieDB.warCrateTimers[z.key].nextDrop then
            BroadcastTimer(z.key, targetChannel)
        end
    end
end
ns.BroadcastAllTimers = BroadcastAllTimers

-- Default staggered ~3-minute rotation offsets across the 6 Midnight zones (in seconds)
-- Automatically self-calibrates in AmelieDB.warCrateOffsets whenever 2+ real drops are seen on the same shard
local DEFAULT_ZONE_OFFSETS = {
    eversong  = 0,
    zulaman   = 185,
    harandar  = 370,
    voidstorm = 555,
    slayers   = 740,
    coiled    = 925,
}

local function GetZoneRotationOffset(zoneKey)
    EnsureWarCrateDB()
    AmelieDB.warCrateOffsets = AmelieDB.warCrateOffsets or {}
    return AmelieDB.warCrateOffsets[zoneKey] or DEFAULT_ZONE_OFFSETS[zoneKey] or 0
end

-- Self-calibrate exact offset when a real drop is observed on the same shard as another known drop
local function CalibrateShardRotation(confirmedZoneKey, confirmedDropTS, shardID)
    EnsureWarCrateDB()
    AmelieDB.warCrateOffsets = AmelieDB.warCrateOffsets or {}
    if AmelieDB.warCrateOffsets[confirmedZoneKey] == nil then
        AmelieDB.warCrateOffsets[confirmedZoneKey] = DEFAULT_ZONE_OFFSETS[confirmedZoneKey] or 0
    end

    local baseOffset = AmelieDB.warCrateOffsets[confirmedZoneKey]
    local now = GetServerTime()

    for _, z in ipairs(CRATE_ZONES) do
        if z.key ~= confirmedZoneKey then
            local existing = AmelieDB.warCrateTimers[z.key]
            if existing and existing.confirmed and existing.shardID == shardID and existing.lastSeen and (now - existing.lastSeen) < 3600 then
                -- Learn the true relative offset between these two zones on this shard
                local diff = (existing.nextDrop - confirmedDropTS) % ns.CRATE_INTERVAL
                AmelieDB.warCrateOffsets[z.key] = (baseOffset + diff) % ns.CRATE_INTERVAL
            end
        end
    end
end

ns.RefreshWarCrateUI = nil
local function RegisterCrateDrop(zoneKey, dropTimestamp, shardID, confirmed, x, y, mapID, fromSync)
    if not zoneKey or not ZONE_BY_KEY[zoneKey] then return end
    EnsureWarCrateDB()
    AmelieDB.warCrateAltShards = AmelieDB.warCrateAltShards or {}

    local now = GetServerTime()
    local existing = AmelieDB.warCrateTimers[zoneKey]
    local effectiveShard = (shardID and shardID ~= "0") and shardID or (existing and existing.shardID)
    local playerZoneKey = ns.GetPlayerCrateZone and ns.GetPlayerCrateZone()
    local isCurrentPlayerZone = (playerZoneKey == zoneKey) and not fromSync

    -- Store off-shard scouted timers in bottom Track Only pool (never push your current zone to alt shards)
    if not isCurrentPlayerZone and existing and existing.confirmed and existing.shardID and effectiveShard
        and existing.shardID ~= effectiveShard and (now - (existing.lastSeen or 0)) < 3600 then
        local function ScoreAltShard(alt)
            if not alt or not alt.nextDrop then return -9999 end
            local rem = alt.nextDrop - now
            if rem < 45 then return -9999 end
            local score = math.max(0, 50 - ((now - (alt.lastSeen or 0)) / 12))
            if rem >= 120 and rem <= 480 then
                score = score + 40
            elseif rem > 480 then
                score = score + 20
            end
            if alt.confirmed then score = score + 25 end
            return score
        end

        local candidate = {
            zoneKey   = zoneKey,
            nextDrop  = dropTimestamp,
            shardID   = effectiveShard,
            confirmed = confirmed and true or false,
            lastSeen  = now,
            x         = (x and x > 0) and x or existing.x,
            y         = (y and y > 0) and y or existing.y,
            mapID     = (mapID and mapID > 0) and mapID or existing.mapID or ZONE_BY_KEY[zoneKey].defaultMapID,
            liveUntil = (not fromSync) and (now + 240) or 0,
        }
        local existingAlt = AmelieDB.warCrateAltShards[zoneKey]
        if ScoreAltShard(candidate) >= ScoreAltShard(existingAlt) then
            AmelieDB.warCrateAltShards[zoneKey] = candidate
        end
        if x and y and x > 0 and y > 0 then
            RecordLearnedDropCoord(zoneKey, x, y)
        end
        if ns.RefreshWarCrateUI then ns.RefreshWarCrateUI() end
        return
    end

    if fromSync and existing and existing.confirmed and existing.lastSeen and (now - existing.lastSeen) < 60 then
        if not confirmed or math.abs((existing.nextDrop or 0) - dropTimestamp) < 15 then
            return
        end
    end

    if not existing and AmelieDB.warCrateMuted[zoneKey] then
        AmelieDB.warCrateMuted[zoneKey] = nil
    end

    if confirmed and existing and existing.confirmed and existing.shardID == effectiveShard and existing.nextDrop then
        local measured = ns.CRATE_INTERVAL + (dropTimestamp - existing.nextDrop)
        if measured >= 1020 and measured <= 1260 then
            ns.CRATE_INTERVAL = math.floor((ns.CRATE_INTERVAL + measured) / 2)
            AmelieDB.warCrateLearnedInterval = ns.CRATE_INTERVAL
        end
    end

    local isSameDrop = existing and math.abs((existing.nextDrop or 0) - dropTimestamp) < 150
    AmelieDB.warCrateTimers[zoneKey] = {
        nextDrop      = dropTimestamp,
        shardID       = effectiveShard,
        confirmed     = confirmed and true or false,
        missedCycles  = 0,
        lastSeen      = now,
        x             = (x and x > 0) and x or (existing and existing.x),
        y             = (y and y > 0) and y or (existing and existing.y),
        mapID         = (mapID and mapID > 0) and mapID or (existing and existing.mapID) or ZONE_BY_KEY[zoneKey].defaultMapID,
        announcedDrop = isSameDrop and existing.announcedDrop or 0,
        lastAlertAt   = existing and existing.lastAlertAt or nil,
        liveUntil     = (not fromSync) and (now + 240) or (existing and existing.liveUntil or 0),
        outcome       = isSameDrop and existing.outcome or nil,
    }

    if x and y and x > 0 and y > 0 then
        RecordLearnedDropCoord(zoneKey, x, y)
    end

    if confirmed and effectiveShard and effectiveShard ~= "0" then
        CalibrateShardRotation(zoneKey, dropTimestamp, effectiveShard)
    end

    if not fromSync then
        BroadcastTimer(zoneKey)
end
if ns.RefreshWarCrateUI then
ns.RefreshWarCrateUI()
end
end
local FLYING_VIGNETTE_ID = 3689
local CRATE_VIGNETTE_IDS = { [2967] = true, [6066] = true, [6067] = true, [6068] = true }
local LANDING_OFFSET     = 65
local MIN_VECTOR_DIST_SQ = 0.000016 -- ~0.004 map units for fast first-tick vector lock
-- Stores the plane's first seen coordinates so we can compute a true 2-point flight vector
local planeVectorSamples = {}
local retryScanScheduled = false
-- Predict landing spot strictly from listed/known drop coordinates (never projects raw points into water):
-- Uses the live flight heading and speed to pick the best-aligned listed node ahead of the plane
local function PredictLandingFromFlightVector(zoneKey, points, elapsedSinceSpawn)
    if not points or #points < 2 then return nil, nil end

    local first = points[1]
    local last = points[#points]
    local totalDx = last.x - first.x
    local totalDy = last.y - first.y
    local totalDist = math.sqrt(totalDx * totalDx + totalDy * totalDy)
    if totalDist < 0.003 then return nil, nil end

    local dirX, dirY = totalDx / totalDist, totalDy / totalDist

    local totalDt = last.t - first.t
    local speed = (totalDt > 0.15) and (totalDist / totalDt) or 0.0075
    speed = math.max(0.0055, math.min(0.011, speed))

    local remainingFlight = math.max(15, LANDING_OFFSET - (elapsedSinceSpawn or totalDt))
    local expectedProjDist = speed * remainingFlight

    -- Gather all listed/learned drop nodes for this zone
    local candidates = {}
    if AmelieDB.warCrateCoords and AmelieDB.warCrateCoords[zoneKey] then
        for _, node in ipairs(AmelieDB.warCrateCoords[zoneKey]) do
            if node.x and node.y then
                table.insert(candidates, { x = node.x, y = node.y })
            end
        end
    end
    local z = ZONE_BY_KEY[zoneKey]
    if z and z.nodes then
        for _, node in ipairs(z.nodes) do
            local nx = node.x or node[1]
            local ny = node.y or node[2]
            if nx and ny then
                table.insert(candidates, { x = nx, y = ny })
            end
        end
    end

    if #candidates == 0 then
        return nil, nil
    end

    -- Score only listed nodes ahead of the plane (angle < ~45 deg / 0.78 rad) by alignment + flight distance
    local bestX, bestY
    local bestScore = 9999
    for _, node in ipairs(candidates) do
        local dx1, dy1 = node.x - last.x, node.y - last.y
        local distFromPlane = math.sqrt(dx1 * dx1 + dy1 * dy1)
        if distFromPlane > 0.03 then
            local dot = math.max(-1, math.min(1, (dx1 * dirX + dy1 * dirY) / distFromPlane))
            local angle = math.acos(dot)
            if angle < 0.78 then
                local distDiff = math.abs(distFromPlane - expectedProjDist)
                local score = (angle * 2.5) + distDiff
                if score < bestScore then
                    bestScore = score
                    bestX, bestY = node.x, node.y
                end
            end
        end
    end

    return bestX, bestY
end


local function ScanMinimapVignettes(isRetry)
if not C_VignetteInfo or not C_VignetteInfo.GetVignettes then return end
local zoneKey, rawMapID = ns.GetPlayerCrateZone()
if not zoneKey then return end
local z = ZONE_BY_KEY[zoneKey]
if z and not z.resolvedMapID then
ResolveMidnightMapIDs()
end
local zoneMapID = (z and z.resolvedMapID) or rawMapID or (z and z.defaultMapID)
local guids = C_VignetteInfo.GetVignettes()
if not guids then return end
local activePlaneGUID, activeCrateGUID
for _, vGUID in ipairs(guids) do
local info = C_VignetteInfo.GetVignetteInfo(vGUID)
if info and info.vignetteID then
local vid = info.vignetteID
local vName = (info.name or ""):lower()
local vAtlas = (info.atlasName or ""):lower()
if vid == FLYING_VIGNETTE_ID then
activePlaneGUID = vGUID
break -- Active plane always takes priority over unlooted ground crates
elseif not activeCrateGUID and (CRATE_VIGNETTE_IDS[vid]
or vAtlas:find("airdrop", 1, true)
or vName:find("war supply", 1, true)
or vName:find("war crate", 1, true)) then
activeCrateGUID = vGUID
end
end
end
local targetGUID = activePlaneGUID or activeCrateGUID
local isPlane = (activePlaneGUID ~= nil)
if targetGUID then
local pos = (zoneMapID and C_VignetteInfo.GetVignettePosition and C_VignetteInfo.GetVignettePosition(targetGUID, zoneMapID))
or (rawMapID and C_VignetteInfo.GetVignettePosition and C_VignetteInfo.GetVignettePosition(targetGUID, rawMapID))
local vx = pos and pos.x or nil
local vy = pos and pos.y or nil
-- Retry after 0.6s if WoW hasn't populated the vignette's coordinates yet
if not vx or not vy then
if not retryScanScheduled then
retryScanScheduled = true
C_Timer.After(0.6, function()
retryScanScheduled = false
ScanMinimapVignettes(true)
end)
end
return
end
-- Ignore Eversong's dormant staging plane parked at (0.342, 0.652) before the event actually starts
if isPlane and zoneKey:lower() == "eversong" and math.abs(vx - 0.342) < 0.006 and math.abs(vy - 0.652) < 0.006 then
return
end
local shard = DetectCurrentShardID()
local now = GetServerTime()
EnsureWarCrateDB()
local cur = AmelieDB.warCrateTimers[zoneKey]
local expectedNext = now + (isPlane and LANDING_OFFSET or 0) + ns.CRATE_INTERVAL
local alreadyAnnouncedThisDrop = cur and cur.announcedDrop and cur.announcedDrop > 0 and math.abs(cur.announcedDrop - expectedNext) < 300
            if isPlane then
                local nowPrecise = GetTime()
                local sample = planeVectorSamples[targetGUID]
                if not sample or (now - sample.time) > 120 then
                    -- Step 0: Record initial spawn point, wait for plane to start moving
                    planeVectorSamples[targetGUID] = {
                        time = now,
                        spawnPrecise = nowPrecise,
                        points = { { x = vx, y = vy, t = nowPrecise } },
                        stepCount = 0,
                    }
                    local nextDropTS = (alreadyAnnouncedThisDrop and cur.nextDrop) or (now + LANDING_OFFSET + ns.CRATE_INTERVAL)
                    RegisterCrateDrop(zoneKey, nextDropTS, shard, true, nil, nil, zoneMapID, false)
                    C_Timer.After(0.3, function() ScanMinimapVignettes(true) end)
                    C_Timer.After(0.6, function() ScanMinimapVignettes(true) end)
                    C_Timer.After(1.0, function() ScanMinimapVignettes(true) end)
                elseif sample.stepCount < 2 then
                    local lastPt = sample.points[#sample.points]
                    local dx, dy = vx - lastPt.x, vy - lastPt.y
                    local dtStep = nowPrecise - lastPt.t
                    -- Lock listed-node pin immediately on first real move (~0.5-1.0s), refine on second move
                    if (dx * dx + dy * dy) >= MIN_VECTOR_DIST_SQ and dtStep >= 0.20 then
                        sample.stepCount = sample.stepCount + 1
                        table.insert(sample.points, { x = vx, y = vy, t = nowPrecise })

                        local elapsed = nowPrecise - sample.spawnPrecise
                        local predX, predY = PredictLandingFromFlightVector(zoneKey, sample.points, elapsed)
                        if predX and predY then
                            local nextDropTS = (alreadyAnnouncedThisDrop and cur.nextDrop) or (now + LANDING_OFFSET + ns.CRATE_INTERVAL)
                            RegisterCrateDrop(zoneKey, nextDropTS, shard, true, predX, predY, zoneMapID, false)
                            AmelieDB.warCrateTimers[zoneKey].announcedDrop = nextDropTS
                            AnnounceCrateDrop(zoneKey, true, predX, predY, zoneMapID, false)
                        end

                        if sample.stepCount < 2 then
                            C_Timer.After(0.35, function() ScanMinimapVignettes(true) end)
                        end
                    end
                end

else
-- Crate has physically dropped/landed: lock exact landing spot & learn it permanently
RecordLearnedDropCoord(zoneKey, vx, vy)
local nextDropTS = (alreadyAnnouncedThisDrop and cur.nextDrop) or (now + ns.CRATE_INTERVAL)
RegisterCrateDrop(zoneKey, nextDropTS, shard, true, vx, vy, zoneMapID, false)
AmelieDB.warCrateTimers[zoneKey].announcedDrop = nextDropTS
AnnounceCrateDrop(zoneKey, true, vx, vy, zoneMapID, false)
end
ns.crateWasVisibleInZone = true
ns.activeCratePinZone = zoneKey
return
end
local curTimer = AmelieDB.warCrateTimers and AmelieDB.warCrateTimers[zoneKey]
local stillLive = curTimer and curTimer.liveUntil and GetServerTime() <= curTimer.liveUntil and curTimer.outcome ~= "CAPTURED"
if not stillLive and ns.crateWasVisibleInZone and ns.activeCratePinZone == zoneKey then
ns.crateWasVisibleInZone = false
ClearCrateMapPin()
end
end
ns.ScanMinimapVignettes = ScanMinimapVignettes
local scannerFrame = CreateFrame("Frame")
scannerFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
scannerFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
scannerFrame:RegisterEvent("ZONE_CHANGED")
scannerFrame:RegisterEvent("VIGNETTE_MINIMAP_UPDATED")
scannerFrame:RegisterEvent("VIGNETTES_UPDATED")
scannerFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
scannerFrame:RegisterEvent("GUILD_ROSTER_UPDATE")
scannerFrame:RegisterEvent("CHAT_MSG_ADDON")
scannerFrame:RegisterEvent("LOOT_OPENED")
scannerFrame:RegisterEvent("TALKINGHEAD_REQUESTED")
scannerFrame:RegisterEvent("CHAT_MSG_MONSTER_SAY")
scannerFrame:RegisterEvent("CHAT_MSG_MONSTER_YELL")
scannerFrame:RegisterEvent("CHAT_MSG_RAID_BOSS_EMOTE")
scannerFrame:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, arg4)
EnsureWarCrateDB()
if event == "GUILD_ROSTER_UPDATE" then
RefreshGuildMemberCache()
elseif event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED" then
if event == "PLAYER_ENTERING_WORLD" then
RefreshGuildMemberCache()
end
if ns.ResetCachedShardID then
ns.ResetCachedShardID()
end
ResolveMidnightMapIDs()
local function RunZoneCrateCheck()
            local zKey = ns.GetPlayerCrateZone()
            local shard = DetectCurrentShardID()
            if zKey and shard and AmelieDB.warCrateTimers[zKey] then
                local t = AmelieDB.warCrateTimers[zKey]
                if not t.shardID then
                    t.shardID = shard
                    t.confirmed = true
                elseif t.shardID ~= shard and not t.confirmed then
                    t.shardID = shard
                end
                local isStillActive = t.liveUntil and GetServerTime() <= t.liveUntil and t.outcome ~= "CAPTURED"
                if not isStillActive then
                    ns.crateWasVisibleInZone = false
                    ClearCrateMapPin()
                end
            end
ScanMinimapVignettes()
if ns.RefreshWarCrateUI then ns.RefreshWarCrateUI() end
end
RunZoneCrateCheck()
C_Timer.After(1.0, RunZoneCrateCheck)
C_Timer.After(2.5, RunZoneCrateCheck)
elseif event == "VIGNETTE_MINIMAP_UPDATED" or event == "VIGNETTES_UPDATED" then
ScanMinimapVignettes()
elseif event == "LOOT_OPENED" then
local zKey = ns.GetPlayerCrateZone and ns.GetPlayerCrateZone()
local t = zKey and AmelieDB.warCrateTimers[zKey]
if t then
local targetName = UnitName("target") or ""
local npcName = UnitName("npc") or ""
local isCrateLoot = ((not issecretvalue or not issecretvalue(targetName)) and targetName:lower():find("war supply", 1, true))
or ((not issecretvalue or not issecretvalue(npcName)) and npcName:lower():find("war supply", 1, true))
if not isCrateLoot and C_VignetteInfo and C_VignetteInfo.GetVignettes then
for _, guid in ipairs(C_VignetteInfo.GetVignettes()) do
local info = C_VignetteInfo.GetVignetteInfo(guid)
if info and (CRATE_VIGNETTE_IDS[info.vignetteID] or (info.name and info.name:lower():find("war supply", 1, true))) then
isCrateLoot = true
break
end
end
end
if not isCrateLoot and t.liveUntil and GetServerTime() <= t.liveUntil and t.outcome ~= "CAPTURED" then
isCrateLoot = true
end
if isCrateLoot then
t.outcome = "CAPTURED"
t.liveUntil = 0
ns.crateWasVisibleInZone = false
ClearCrateMapPin()
if ns.RefreshWarCrateUI then ns.RefreshWarCrateUI() end
end
end
elseif event == "GROUP_ROSTER_UPDATE" then
if IsInGroup() and C_ChatInfo and C_ChatInfo.SendAddonMessage then
local ch = IsInRaid() and "RAID" or "PARTY"
C_ChatInfo.SendAddonMessage(ADDON_PREFIX, "REQ", ch)
C_Timer.After(1.0, function() BroadcastAllTimers(ch) end)
end
elseif event == "TALKINGHEAD_REQUESTED" or event == "CHAT_MSG_MONSTER_SAY" or event == "CHAT_MSG_MONSTER_YELL" or event == "CHAT_MSG_RAID_BOSS_EMOTE" then
local sender, text = "", ""
if event == "TALKINGHEAD_REQUESTED" then
if C_TalkingHead and C_TalkingHead.GetCurrentLineInfo then
local _, _, _, thName, thText = C_TalkingHead.GetCurrentLineInfo()
sender = (type(thName) == "string" and (not issecretvalue or not issecretvalue(thName))) and thName:lower() or ""
text = (type(thText) == "string" and (not issecretvalue or not issecretvalue(thText))) and thText:lower() or ""
end
else
sender = (type(arg2) == "string" and (not issecretvalue or not issecretvalue(arg2))) and arg2:lower() or ""
text = (type(arg1) == "string" and (not issecretvalue or not issecretvalue(arg1))) and arg1:lower() or ""
end
local isCrateNPC = sender:find("vidious", 1, true) or sender:find("ziadan", 1, true) or sender:find("ruffious", 1, true) or sender:find("malicia", 1, true)
        local isCrateText = text:find("war supply", 1, true) or text:find("incoming supplies", 1, true) or text:find("supply crate", 1, true) or text:find("you like goods", 1, true)
        local isClaimText = text:find("claimed", 1, true) or text:find("secured", 1, true) or text:find("captured", 1, true)
        if isCrateNPC or isCrateText then
            local zKey, rawMapID = ns.GetPlayerCrateZone()
            if zKey then
                local now = GetServerTime()
                local cur = AmelieDB.warCrateTimers[zKey]
                if isClaimText and cur and cur.nextDrop then
                    -- Crate was claimed (by Horde or Alliance): preserve confirmed next-drop timer and clear active pin
                    cur.confirmed = true
                    cur.outcome = "CAPTURED"
                    cur.liveUntil = 0
                    cur.lastSeen = now
                    ns.crateWasVisibleInZone = false
                    ClearCrateMapPin()
                    BroadcastTimer(zKey)
                    if ns.RefreshWarCrateUI then ns.RefreshWarCrateUI() end
                else
                    local nextDropTS = now + LANDING_OFFSET + ns.CRATE_INTERVAL
                    if not cur or not cur.lastSeen or (now - cur.lastSeen) > 150 then
                        RegisterCrateDrop(zKey, nextDropTS, DetectCurrentShardID(), true, nil, nil, rawMapID, false)
                    end
                    AmelieDB.warCrateTimers[zKey].announcedDrop = nextDropTS
                    -- Skip placing a random guess pin on yell; let ScanMinimapVignettes place the real vector pin in 0.5s
                    AnnounceCrateDrop(zKey, true, nil, nil, rawMapID, true)
                    ScanMinimapVignettes()
                    C_Timer.After(0.55, function() ScanMinimapVignettes(true) end)
                    C_Timer.After(1.1, function() ScanMinimapVignettes(true) end)
                end
            end
        end
elseif event == "CHAT_MSG_ADDON" and arg1 == ADDON_PREFIX and type(arg2) == "string" then
local shortSender = arg4 and Ambiguate(arg4, "short") or ""
if shortSender == UnitName("player") then return end
-- Trust filter: allow guild, officer, party, or raid leader/assist/guildmates
local trusted = (arg3 == "GUILD" or arg3 == "OFFICER" or arg3 == "PARTY")
if not trusted and (arg3 == "RAID" or arg3 == "INSTANCE_CHAT") then
if UnitIsGroupLeader(shortSender) or UnitIsGroupAssistant(shortSender) then
trusted = true
elseif guildMemberCache[shortSender] then
trusted = true
end
end
if not trusted then return end
if arg2 == "REQ" then
BroadcastAllTimers(arg3)
elseif arg2:find("^ANNOUNCED:") then
local _, zKey, ts = strsplit(":", arg2)
if zKey and ZONE_BY_KEY[zKey] and AmelieDB.warCrateTimers[zKey] then
AmelieDB.warCrateTimers[zKey].groupAnnouncedAt = tonumber(ts) or GetServerTime()
end
elseif arg2:find("^SYNC:") then
local _, zKey, nextDrop, shardID, conf, sx, sy, sMap = strsplit(":", arg2)
local dropTS = tonumber(nextDrop)
local now = GetServerTime()
if zKey and ZONE_BY_KEY[zKey] and dropTS and dropTS > (now - 20) and dropTS <= (now + ns.CRATE_INTERVAL * 2) then
RegisterCrateDrop(zKey, dropTS, shardID, conf == "1", tonumber(sx), tonumber(sy), tonumber(sMap), true)
end
end
end
end)
local function GetZoneCountdownState(zoneKey, now)
EnsureWarCrateDB()
local t = AmelieDB.warCrateTimers[zoneKey]
if not t or not t.nextDrop then
return nil
end
local target = t.nextDrop
local missed = 0
while target < (now - 20) and missed < 12 do
target = target + ns.CRATE_INTERVAL
missed = missed + 1
end
if missed >= 12 then
AmelieDB.warCrateTimers[zoneKey] = nil
return nil
end
if missed > 0 then
t.nextDrop = target
t.missedCycles = (t.missedCycles or 0) + missed
end
local remaining = target - now
local isLive = (t.liveUntil and now <= t.liveUntil) or (remaining <= 0 and remaining >= -15)
if not isLive and not t.outcome and t.announcedDrop and t.announcedDrop > 0 and (ns.CRATE_INTERVAL - remaining) > 300 then
t.outcome = "MISSED"
end
return {
remaining    = remaining,
target       = target,
confirmed    = t.confirmed and true or false,
shardID      = t.shardID,
isLive       = isLive,
missedCycles = t.missedCycles or 0,
outcome      = t.outcome,
}
end
ns.GetZoneCountdownState = GetZoneCountdownState