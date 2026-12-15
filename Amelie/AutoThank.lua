-- AutoThank.lua: Auto-thank for outside buffs
-- (split from Amelie.lua, original lines 5236-5328)
local addonName, ns = ...

-- ============================================================================
-- 18B. Auto-Thank for Outside Buffs (Modern Midnight-Safe TFTB — Fun Edition)
-- ============================================================================
local THANKABLE_BUFFS = {
    [21562]  = true, -- Power Word: Fortitude
    [1459]   = true, -- Arcane Intellect
    [1126]   = true, -- Mark of the Wild
    [29166]  = true, -- Innervate
    [6673]   = true, -- Battle Shout
    [381748] = true, -- Blessing of the Bronze
    [1022]   = true, -- Blessing of Protection
    [1044]   = true, -- Blessing of Freedom
    [6940]   = true, -- Blessing of Sacrifice
    [546]    = true, -- Water Walking
    [5697]   = true, -- Unending Breath
    [20707]  = true, -- Soulstone
}

local FUN_THANK_EMOTES = {
    "THANK",
    "CHEER",
    "SALUTE",
    "BOW",
    "FLEX",
    "DANCE",
    "HIGHFIVE",
    "APPLAUD",
}

local FUN_THANK_WHISPERS = {
    "You're an absolute legend—thanks for %s!",
    "May your next vault be nothing but bis! Thanks for %s :)",
    "10/10 buff delivery, would get buffed again!",
    "Powered up by %s! Appreciate you!",
    "Certified hero of Azeroth—thanks for the %s!",
    "Sending good RNG your way! Thanks for %s!",
    "Feel the power! Appreciate the %s buff!",
    "You just made my day 20%% stronger—thanks for %s!",
}

local thankedPlayers = {}
local lastZoneTime = 0

local thankBuffFrame = CreateFrame("Frame")
thankBuffFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
thankBuffFrame:RegisterUnitEvent("UNIT_AURA", "player")
thankBuffFrame:SetScript("OnEvent", function(_, event, unit, updateInfo)
    if event == "PLAYER_ENTERING_WORLD" then
        lastZoneTime = GetTime()
        return
    end

    if (AmelieDB and AmelieDB.autoThankBuffs == false) and not (AmelieDB and AmelieDB.thankBuffWhisper) then return end
    if InCombatLockdown() or UnitAffectingCombat("player") then return end
    if IsInInstance() then return end
    if (GetTime() - lastZoneTime) < 4 then return end
    if not updateInfo or not updateInfo.addedAuras then return end

    for _, aura in ipairs(updateInfo.addedAuras) do
        if aura and not (issecretvalue and (issecretvalue(aura.spellId) or issecretvalue(aura.sourceUnit) or issecretvalue(aura.name))) then
            local spellID = aura.spellId
            local source = aura.sourceUnit
            local duration = aura.duration or 0

            local isLongBuff = (not (issecretvalue and issecretvalue(duration))) and duration >= 300
            if source and source ~= "player" and UnitIsPlayer(source) and not UnitInParty(source) and not UnitInRaid(source) then
                if THANKABLE_BUFFS[spellID] or isLongBuff then
                    local fullName = GetUnitName(source, true)
                    local now = GetTime()
                    if fullName and not (issecretvalue and issecretvalue(fullName)) and (not thankedPlayers[fullName] or (now - thankedPlayers[fullName]) > 300) then
                        thankedPlayers[fullName] = now
                        local buffName = (type(aura.name) == "string" and aura.name ~= "") and aura.name or "the buff"
                        local delay = 0.7 + (math.random() * 0.9)

                        C_Timer.After(delay, function()
                            if InCombatLockdown() or UnitAffectingCombat("player") or IsInInstance() then return end
                            if not (AmelieDB and AmelieDB.autoThankBuffs == false) then
                                local emote = FUN_THANK_EMOTES[math.random(#FUN_THANK_EMOTES)]
                                DoEmote(emote, fullName)
                            end
                            if AmelieDB and AmelieDB.thankBuffWhisper then
                                local template = FUN_THANK_WHISPERS[math.random(#FUN_THANK_WHISPERS)]
                                local msg = string.format(template, buffName)
                                SendChatMessage(msg, "WHISPER", nil, fullName)
                            end
                        end)
                        break
                    end
                end
            end
        end
    end
end)
