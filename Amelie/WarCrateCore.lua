-- WarCrateCore.lua: War Supply Crate tracker: zones, DB, map pins, shard detection, drop coordinates
-- (split from Amelie.lua, original lines 5700-6000)
local addonName, ns = ...
-- Shared mutable state accessed as ns.<name> in this file: CRATE_INTERVAL, GetPlayerCrateZone, activeCratePinZone, crateWasVisibleInZone

-- ============================================================================
-- 20. War Supply Crate Tracker (Midnight 12.1.7+ — Auto-Sort, Shard Sync & Smart Promote)
-- ============================================================================
-- (IIFE wrapper removed during file split)
    ns.CRATE_INTERVAL = 1140
    local PROMOTE_BUFFER = 180
ns.PROMOTE_BUFFER = PROMOTE_BUFFER
    local ADDON_PREFIX   = "Amelie_WC"
ns.ADDON_PREFIX = ADDON_PREFIX
    ns.activeCratePinZone = nil
    ns.crateWasVisibleInZone = false

    local function ClearCrateMapPin()
        ns.activeCratePinZone = nil
        if C_Map and C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() and C_Map.ClearUserWaypoint then
            C_Map.ClearUserWaypoint()
        end
    end
ns.ClearCrateMapPin = ClearCrateMapPin

    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
        C_ChatInfo.RegisterAddonMessagePrefix(ADDON_PREFIX)
    end

    local CRATE_ZONES = {
        {
            key = "coiled", name = "The Coiled Isle", short = "Coiled Isle", defaultMapID = 2512,
            defaultPos = { 0.50, 0.50 },
            startLoc = nil, -- Learns automatically on first flight
            nodes = {},
        },
        {
            key = "slayers", name = "Slayer's Rise", short = "Slayer's Rise", defaultMapID = 2444,
            defaultPos = { 0.52, 0.42 },
            startLoc = { 0.588, 0.312 },
            nodes = {
                {0.715,0.580}, {0.291,0.347}, {0.456,0.533}, {0.521,0.829},
                {0.612,0.832}, {0.451,0.630}, {0.484,0.711}, {0.538,0.425},
                {0.508,0.589}, {0.595,0.541}, {0.537,0.417},
            },
        },
        {
            key = "voidstorm", name = "Voidstorm", short = "Voidstorm", defaultMapID = 2405,
            defaultPos = { 0.48, 0.55 },
            startLoc = { 0.622, 0.935 },
            nodes = {
                {0.462,0.806}, {0.346,0.645}, {0.595,0.666}, {0.534,0.653},
                {0.595,0.543}, {0.382,0.568}, {0.397,0.683}, {0.493,0.355},
            },
        },
        {
            key = "eversong", name = "Eversong Woods", short = "Eversong", defaultMapID = 2395,
            defaultPos = { 0.51, 0.51 },
            startLoc = { 0.342, 0.652 },
            nodes = {
                {0.413,0.481}, {0.477,0.753}, {0.514,0.510}, {0.577,0.727},
                {0.590,0.670}, {0.434,0.872}, {0.600,0.508}, {0.395,0.158},
                {0.605,0.754}, {0.413,0.578}, {0.758,0.621}, {0.423,0.495},
            },
        },
        {
            key = "zulaman", name = "Zul'Aman", short = "Zul'Aman", defaultMapID = 2437,
            defaultPos = { 0.46, 0.62 },
            startLoc = { 0.381, 0.210 },
            nodes = {
                {0.398,0.275}, {0.468,0.621}, {0.402,0.784}, {0.457,0.377},
                {0.469,0.672}, {0.369,0.679}, {0.328,0.776}, {0.444,0.298},
                {0.375,0.341}, {0.489,0.693},
            },
        },
        {
            key = "harandar", name = "Harandar", short = "Harandar", defaultMapID = 2413,
            defaultPos = { 0.49, 0.50 },
            startLoc = { 0.474, 0.151 },
            nodes = {
                {0.432,0.467}, {0.491,0.727}, {0.593,0.528}, {0.374,0.674},
                {0.389,0.506}, {0.634,0.392}, {0.430,0.614}, {0.565,0.414},
            },
        },
    }
ns.CRATE_ZONES = CRATE_ZONES

    local ZONE_BY_KEY = {}
ns.ZONE_BY_KEY = ZONE_BY_KEY
    local MAPID_TO_KEY = {}
    local NAME_TO_KEY = {}
    for idx, z in ipairs(CRATE_ZONES) do
        z.defaultOrder = idx
        ZONE_BY_KEY[z.key] = z
        NAME_TO_KEY[z.name:lower()] = z.key
    end
    NAME_TO_KEY["coiling isles"] = "coiled"
    NAME_TO_KEY["the coiled isle"] = "coiled"
    NAME_TO_KEY["eversong forest"] = "eversong"
    NAME_TO_KEY["eversong woods"] = "eversong"
    NAME_TO_KEY["zul'aman"] = "zulaman"
    NAME_TO_KEY["zulaman"] = "zulaman"
    NAME_TO_KEY["slayer's rise"] = "slayers"

    -- Dynamically resolve exact live Midnight uiMapIDs (Zone maps only, never Micro/sub-maps)
    local function ResolveMidnightMapIDs()
        if not C_Map or not C_Map.GetMapInfo then return end
        for mapID = 2200, 2700 do
            local info = C_Map.GetMapInfo(mapID)
            if info and info.name and info.mapType == Enum.UIMapType.Zone then
                local k = NAME_TO_KEY[info.name:lower()]
                if k and ZONE_BY_KEY[k] then
                    if not ZONE_BY_KEY[k].resolvedMapID or mapID == ZONE_BY_KEY[k].defaultMapID then
                        ZONE_BY_KEY[k].resolvedMapID = mapID
                    end
                    MAPID_TO_KEY[mapID] = k
                end
            end
        end
    end
ns.ResolveMidnightMapIDs = ResolveMidnightMapIDs

    ns.GetPlayerCrateZone = nil

    local function PlaceCrateMapPin(zoneKey, x, y, overrideMapID)
        local z = ZONE_BY_KEY[zoneKey]
        if not z then return false end

        if not z.resolvedMapID then
            ResolveMidnightMapIDs()
        end

        local candidates = {}
        if z.resolvedMapID then table.insert(candidates, z.resolvedMapID) end
        if z.defaultMapID then table.insert(candidates, z.defaultMapID) end
        if overrideMapID then table.insert(candidates, overrideMapID) end
        local curZoneKey, curMapID = ns.GetPlayerCrateZone()
        if curZoneKey == zoneKey and curMapID then table.insert(candidates, curMapID) end

        local placed = false
        local usedMapID = candidates[1]

        if C_Map and C_Map.SetUserWaypoint and UiMapPoint then
            for _, mapID in ipairs(candidates) do
                if not C_Map.CanSetUserWaypointOnMap or C_Map.CanSetUserWaypointOnMap(mapID) then
                    C_Map.ClearUserWaypoint()
                    local ok = pcall(function()
                        local point = UiMapPoint.CreateFromCoordinates(mapID, x, y)
                        C_Map.SetUserWaypoint(point)
                    end)
                    if ok then
                        if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
                            C_SuperTrack.SetSuperTrackedUserWaypoint(true)
                        end
                        placed = true
                        usedMapID = mapID
                        z.resolvedMapID = mapID
                        break
                    end
                end
            end
        end

        if TomTom and TomTom.AddWaypoint and usedMapID then
            pcall(function()
                TomTom:AddWaypoint(usedMapID, x, y, { title = "War Crate: " .. z.name, from = "Amelie" })
                placed = true
            end)
        end

        return placed, usedMapID
    end
ns.PlaceCrateMapPin = PlaceCrateMapPin

    local function EnsureWarCrateDB()
        AmelieDB = AmelieDB or {}
        AmelieDB.warCrateTimers = AmelieDB.warCrateTimers or {}
        AmelieDB.warCrateCoords = AmelieDB.warCrateCoords or {}
        for _, z in ipairs(CRATE_ZONES) do
            if not AmelieDB.warCrateCoords[z.key] or #AmelieDB.warCrateCoords[z.key] == 0 then
                AmelieDB.warCrateCoords[z.key] = {}
                for _, pt in ipairs(z.nodes or { z.defaultPos }) do
                    table.insert(AmelieDB.warCrateCoords[z.key], { x = pt[1], y = pt[2], count = 1 })
                end
            end
        end
        if AmelieDB.warCrateMuted == nil then
            AmelieDB.warCrateMuted = {}
            for _, z in ipairs(CRATE_ZONES) do
                AmelieDB.warCrateMuted[z.key] = true
            end
        end
        AmelieDB.warCrateOrder = AmelieDB.warCrateOrder or {}
        local inOrder = {}
        for _, k in ipairs(AmelieDB.warCrateOrder) do inOrder[k] = true end
        for _, z in ipairs(CRATE_ZONES) do
            if not inOrder[z.key] then
                table.insert(AmelieDB.warCrateOrder, z.key)
            end
        end
        if AmelieDB.warCrateAutoAnnounce == nil then
            AmelieDB.warCrateAutoAnnounce = true
        end
        if AmelieDB.warCrateSoundEnabled == nil then
            AmelieDB.warCrateSoundEnabled = true
        end
        if AmelieDB.warCrateEnabled == nil then
            AmelieDB.warCrateEnabled = false
        end
    end
ns.EnsureWarCrateDB = EnsureWarCrateDB

    ns.GetPlayerCrateZone = function()
        local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
        if not mapID then return nil, nil end

        if MAPID_TO_KEY[mapID] then
            return MAPID_TO_KEY[mapID], mapID
        end

        local curID = mapID
        for _ = 1, 4 do
            if not curID or curID == 0 then break end
            if MAPID_TO_KEY[curID] then
                MAPID_TO_KEY[mapID] = MAPID_TO_KEY[curID]
                return MAPID_TO_KEY[curID], mapID
            end
            local info = C_Map.GetMapInfo(curID)
            if info and info.name then
                local k = NAME_TO_KEY[info.name:lower()]
                if k then
                    MAPID_TO_KEY[mapID] = k
                    MAPID_TO_KEY[curID] = k
                    return k, mapID
                end
            end
            curID = info and info.parentMapID
        end

        local subText = (GetSubZoneText and GetSubZoneText() or ""):lower()
        if NAME_TO_KEY[subText] then
            MAPID_TO_KEY[mapID] = NAME_TO_KEY[subText]
            return NAME_TO_KEY[subText], mapID
        end

        return nil, mapID
    end

    local cachedShardID = nil
    ns.ResetCachedShardID = function()
        cachedShardID = nil
    end
    local function DetectCurrentShardID()
        for _, unit in ipairs({ "target", "mouseover", "focus", "npc" }) do
            if UnitExists(unit) then
                local guid = UnitGUID(unit)
                if guid and (not issecretvalue or not issecretvalue(guid)) then
                    local unitType, _, _, _, shardID = strsplit("-", guid)
                    if (unitType == "Creature" or unitType == "Vehicle" or unitType == "GameObject") and shardID and shardID ~= "0" then
                        cachedShardID = shardID
                        return shardID
                    end
                end
            end
        end
        if C_NamePlate and C_NamePlate.GetNamePlates then
            for _, plate in pairs(C_NamePlate.GetNamePlates()) do
                local unit = (plate.UnitFrame and plate.UnitFrame.unit) or plate.namePlateUnitToken
                if unit and UnitExists(unit) then
                    local guid = UnitGUID(unit)
                    if guid and (not issecretvalue or not issecretvalue(guid)) then
                        local unitType, _, _, _, shardID = strsplit("-", guid)
                        if (unitType == "Creature" or unitType == "Vehicle") and shardID and shardID ~= "0" then
                            cachedShardID = shardID
                            return shardID
                        end
                    end
                end
            end
        end
        return cachedShardID
    end
ns.DetectCurrentShardID = DetectCurrentShardID

    local function RecordLearnedDropCoord(zoneKey, x, y)
        if not zoneKey or not x or not y or x <= 0 or y <= 0 then return end
        EnsureWarCrateDB()
        local list = AmelieDB.warCrateCoords[zoneKey]
        if not list then
            list = {}
            AmelieDB.warCrateCoords[zoneKey] = list
        end
        for _, node in ipairs(list) do
            if math.abs(node.x - x) < 0.03 and math.abs(node.y - y) < 0.03 then
                node.x = (node.x * node.count + x) / (node.count + 1)
                node.y = (node.y * node.count + y) / (node.count + 1)
                node.count = node.count + 1
                return
            end
        end
        table.insert(list, { x = x, y = y, count = 1 })
    end
ns.RecordLearnedDropCoord = RecordLearnedDropCoord

    local function GetBestDropCoord(zoneKey)
        EnsureWarCrateDB()
        local t = AmelieDB.warCrateTimers[zoneKey]
        if t and t.x and t.y and t.x > 0 and t.y > 0 then
            return t.x, t.y
        end
        local list = AmelieDB.warCrateCoords[zoneKey]
        if list and #list > 0 then
            table.sort(list, function(a, b) return (a.count or 1) > (b.count or 1) end)
            return list[1].x, list[1].y
        end
        local z = ZONE_BY_KEY[zoneKey]
        return (z and z.defaultPos[1]) or 0.50, (z and z.defaultPos[2]) or 0.50
    end
ns.GetBestDropCoord = GetBestDropCoord

-- Bridge API: Allows AmelieBugGrabber (and future expansion logging) to feed exact drop coords into War Crate tracker
_G.Amelie_ImportWarCrateCoord = function(mapID, x, y, zoneName)
    if not x or not y or x <= 0 or y <= 0 then return end
    local zKey = (mapID and MAPID_TO_KEY[mapID]) or (zoneName and NAME_TO_KEY[zoneName:lower()])
    if not zKey and mapID and C_Map and C_Map.GetMapInfo then
        local info = C_Map.GetMapInfo(mapID)
        if info and info.name then
            zKey = NAME_TO_KEY[info.name:lower()]
        end
    end
    if zKey then
        RecordLearnedDropCoord(zKey, x, y)
    end
end

-- Also let War Crate tracker send learned/looted crates back to Amelie's permanent log
local originalRecordLearnedDropCoord = RecordLearnedDropCoord
RecordLearnedDropCoord = function(zoneKey, x, y)
    originalRecordLearnedDropCoord(zoneKey, x, y)
    if _G.AmelieLog and zoneKey and x and y and x > 0 and y > 0 then
        local z = ZONE_BY_KEY[zoneKey]
        local zName = (z and z.name) or zoneKey
        pcall(_G.AmelieLog, "WARCRATE", string.format("Learned drop in %s (%.3f, %.3f)", zName, x, y), "VaultSecret_99482")
    end
end
ns.RecordLearnedDropCoord = RecordLearnedDropCoord
