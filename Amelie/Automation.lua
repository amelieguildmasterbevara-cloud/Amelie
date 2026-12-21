-- Automation.lua: Cinematics, quests/gossip and group utilities (summon, rez, ready/role checks)
-- (split from Amelie.lua, original lines 3764-4018)
local addonName, ns = ...

-- ============================================================================
-- 10. Automation — Cinematics, Quests/Gossip & Group Utilities (Managed in /pq)
-- ============================================================================
local cinematicFrame = CreateFrame("Frame")
cinematicFrame:RegisterEvent("CINEMATIC_START")
cinematicFrame:RegisterEvent("PLAY_MOVIE")
cinematicFrame:SetScript("OnEvent", function(_, event)
    if not (AmelieDB and AmelieDB.autoSkipCinematics) then return end
    if event == "CINEMATIC_START" then
        C_Timer.After(0.1, function()
            if CinematicFrame_CancelCinematic then
                CinematicFrame_CancelCinematic()
            elseif StopCinematic then
                StopCinematic()
            elseif CinematicFrame and CinematicFrame:IsShown() then
                CinematicFrame:Hide()
            end
        end)
    elseif event == "PLAY_MOVIE" then
        C_Timer.After(0.1, function()
            if MovieFrame and MovieFrame:IsShown() and MovieFrame.StopMovie then
                MovieFrame:StopMovie()
            end
        end)
    end
end)

local questGossipFrame = CreateFrame("Frame")
questGossipFrame:RegisterEvent("GOSSIP_SHOW")
questGossipFrame:RegisterEvent("GOSSIP_CONFIRM")
questGossipFrame:RegisterEvent("QUEST_GREETING")
questGossipFrame:RegisterEvent("QUEST_DETAIL")
questGossipFrame:RegisterEvent("QUEST_PROGRESS")
questGossipFrame:RegisterEvent("QUEST_COMPLETE")
questGossipFrame:RegisterEvent("QUEST_ACCEPTED")
questGossipFrame:SetScript("OnEvent", function(_, event, ...)
local autoAll = AmelieDB and AmelieDB.autoQuestGossip
if not autoAll then return end
if IsShiftKeyDown() then return end

if event == "GOSSIP_SHOW" then
        if IsInRaid() then return end

        local function ProcessGossip()
            if IsShiftKeyDown() or IsInRaid() then return end
            if not (AmelieDB and AmelieDB.autoQuestGossip) then return end

            local activeQuests = C_GossipInfo and C_GossipInfo.GetActiveQuests and C_GossipInfo.GetActiveQuests()
            if activeQuests then
                for _, q in ipairs(activeQuests) do
                    if q.isComplete and q.questID then
                        C_GossipInfo.SelectActiveQuest(q.questID)
                        return
                    end
                end
            end

            local availableQuests = C_GossipInfo and C_GossipInfo.GetAvailableQuests and C_GossipInfo.GetAvailableQuests()
            if availableQuests and #availableQuests > 0 then
                for _, q in ipairs(availableQuests) do
                    if q.questID then
                        C_GossipInfo.SelectAvailableQuest(q.questID)
                        return
                    end
                end
            end

            local options = C_GossipInfo and C_GossipInfo.GetOptions and C_GossipInfo.GetOptions()
            if options then
                                local function IsBlockedService(opt)
                    local icon = opt.icon
                    return icon == 132057 or icon == 528409 or icon == 132060
                end

                local count = 0
                local singleOpt = nil

                -- Use pairs() so 0-based or sparse Midnight tables are never skipped!
                for _, opt in pairs(options) do
                    count = count + 1
                    singleOpt = opt
                    local hasQuestFlag = opt.flags and Enum and Enum.GossipOptionRecFlags and Enum.GossipOptionRecFlags.QuestLabelPrepend
                        and FlagsUtil and FlagsUtil.IsSet(opt.flags, Enum.GossipOptionRecFlags.QuestLabelPrepend)
                    local isQuestGossip = opt.questID or hasQuestFlag or (opt.flags and opt.flags > 0)
                    if opt.gossipOptionID and isQuestGossip and not IsBlockedService(opt) then
                        C_GossipInfo.SelectOption(opt.gossipOptionID)
                        return
                    end
                end

                -- Otherwise auto-select if there is a single non-service dialogue option
                if count == 1 and singleOpt and singleOpt.gossipOptionID and (not activeQuests or #activeQuests == 0) and (not availableQuests or #availableQuests == 0) then
                    if not IsBlockedService(singleOpt) then
                        C_GossipInfo.SelectOption(singleOpt.gossipOptionID)
                    end
                end
            end
        end

        C_Timer.After(0.05, ProcessGossip)

    elseif event == "QUEST_GREETING" then
        if IsInRaid() then return end
        C_Timer.After(0.05, function()
            if IsShiftKeyDown() or IsInRaid() then return end
            if not (AmelieDB and AmelieDB.autoQuestGossip) then return end

            local numActive = GetNumActiveQuests and GetNumActiveQuests() or 0
            for i = 1, numActive do
                local _, isComplete = GetActiveTitle(i)
                if isComplete then
                    SelectActiveQuest(i)
                    return
                end
            end

            local numAvailable = GetNumAvailableQuests and GetNumAvailableQuests() or 0
            if numAvailable > 0 then
                SelectAvailableQuest(1)
            end
        end)

    elseif event == "QUEST_DETAIL" then
        C_Timer.After(0.05, function()
            if IsShiftKeyDown() then return end
            if QuestGetAutoAccept and QuestGetAutoAccept() then
                CloseQuest()
            else
                AcceptQuest()
            end
        end)

    elseif event == "QUEST_PROGRESS" then
        C_Timer.After(0.05, function()
            if IsShiftKeyDown() then return end
            if IsQuestCompletable() then
                CompleteQuest()
            end
        end)

        elseif event == "QUEST_COMPLETE" then
        C_Timer.After(0.05, function()
            if IsShiftKeyDown() then return end
            local numChoices = GetNumQuestChoices() or 0
            if numChoices <= 1 then
                GetQuestReward(numChoices == 1 and 1 or 0)
            end
        end)
    end
end)

-- Direct Midnight GossipFrame Hook (fires every time GossipFrame updates or opens)
local lastGossipSelectTime = 0
local function RunAmelieGossipAuto()
    if not (AmelieDB and AmelieDB.autoQuestGossip) then return end
    if IsShiftKeyDown() or IsInRaid() then return end

    local now = GetTime()
    if (now - lastGossipSelectTime) < 0.25 then return end

    local activeQuests = C_GossipInfo and C_GossipInfo.GetActiveQuests and C_GossipInfo.GetActiveQuests()
    if activeQuests then
        for _, q in pairs(activeQuests) do
            if q.isComplete and q.questID then
                lastGossipSelectTime = now
                pcall(C_GossipInfo.SelectActiveQuest, q.questID)
                return
            end
        end
    end

    local availableQuests = C_GossipInfo and C_GossipInfo.GetAvailableQuests and C_GossipInfo.GetAvailableQuests()
    if availableQuests then
        for _, q in pairs(availableQuests) do
            if q.questID then
                lastGossipSelectTime = now
                pcall(C_GossipInfo.SelectAvailableQuest, q.questID)
                return
            end
        end
    end

    local options = C_GossipInfo and C_GossipInfo.GetOptions and C_GossipInfo.GetOptions()
    if options then
        local count, singleOpt = 0, nil
        for _, opt in pairs(options) do
            count = count + 1
            singleOpt = opt
            local isBlocked = (opt.icon == 132057 or opt.icon == 528409 or opt.icon == 132060)
            if opt.gossipOptionID and not isBlocked and (opt.questID or (opt.flags and opt.flags > 0)) then
                lastGossipSelectTime = now
                pcall(C_GossipInfo.SelectOption, opt.gossipOptionID)
                return
            end
        end
        if count == 1 and singleOpt and singleOpt.gossipOptionID and (not activeQuests or #activeQuests == 0) and (not availableQuests or #availableQuests == 0) then
            local isBlocked = (singleOpt.icon == 132057 or singleOpt.icon == 528409 or singleOpt.icon == 132060)
            if not isBlocked then
                lastGossipSelectTime = now
                pcall(C_GossipInfo.SelectOption, singleOpt.gossipOptionID)
            end
        end
    end
end

local function HookAmelieGossipFrame()
    if GossipFrame and not GossipFrame.AmelieHooked then
        GossipFrame.AmelieHooked = true
        if GossipFrame.Update then
            hooksecurefunc(GossipFrame, "Update", RunAmelieGossipAuto)
        end
        GossipFrame:HookScript("OnShow", function()
            C_Timer.After(0.05, RunAmelieGossipAuto)
        end)
    end
end

HookAmelieGossipFrame()
local gossipHookLoader = CreateFrame("Frame")
gossipHookLoader:RegisterEvent("ADDON_LOADED")
gossipHookLoader:RegisterEvent("GOSSIP_SHOW")
gossipHookLoader:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == "Blizzard_GossipFrame" then
        HookAmelieGossipFrame()
    elseif event == "GOSSIP_SHOW" then
        HookAmelieGossipFrame()
        RunAmelieGossipAuto()
    end
end)

-- Auto-Summon, Auto-Battle Rez, BG Spirit Release, Ready Check & Role Check (Managed in /pq)

local groupAutoFrame = CreateFrame("Frame")
groupAutoFrame:RegisterEvent("CONFIRM_SUMMON")
groupAutoFrame:RegisterEvent("RESURRECT_REQUEST")
groupAutoFrame:RegisterEvent("PLAYER_DEAD")
groupAutoFrame:RegisterEvent("READY_CHECK")
groupAutoFrame:RegisterEvent("LFG_ROLE_CHECK_SHOW")
groupAutoFrame:SetScript("OnEvent", function(_, event)
    if not (AmelieDB and AmelieDB.autoGroupUtils) then return end
    if IsShiftKeyDown() then return end -- Hold Shift to temporarily bypass

    if event == "CONFIRM_SUMMON" then
        if C_SummonInfo and C_SummonInfo.ConfirmSummon then
            C_SummonInfo.ConfirmSummon()
        elseif ConfirmSummon then
            ConfirmSummon()
        end
        StaticPopup_Hide("CONFIRM_SUMMON")

    elseif event == "RESURRECT_REQUEST" then
        -- Auto-accept Battle Rez in combat (and normal rez if enabled)
        if UnitAffectingCombat("player") or InCombatLockdown() then
            AcceptResurrect()
            StaticPopup_Hide("RESURRECT")
            StaticPopup_Hide("RESURRECT_NO_SICKNESS")
            StaticPopup_Hide("RESURRECT_NO_TIMER")
        end

    elseif event == "PLAYER_DEAD" then
        -- Auto-release spirit inside Battlegrounds so you never miss a graveyard wave
        if UnitInBattleground("player") then
            RepopMe()
        end

    elseif event == "READY_CHECK" then
        if ConfirmReadyCheck then
            ConfirmReadyCheck(true)
        end

    elseif event == "LFG_ROLE_CHECK_SHOW" then
        if AmelieDB and AmelieDB.autoTagAlong and CompleteLFGRoleCheck then
            CompleteLFGRoleCheck(true)
        end
    end
end)
-- Slash command /gg: Cleanly leave Arena, Battleground, Solo Shuffle, or Blitz
SLASH_AMELIEGG1 = "/gg"
SlashCmdList["AMELIEGG"] = function()
    local inInstance, instanceType = IsInInstance()
    if inInstance and (instanceType == "arena" or instanceType == "pvp") then
        if C_PvP and C_PvP.LeaveBattlefield then
            C_PvP.LeaveBattlefield()
        elseif LeaveBattlefield then
            LeaveBattlefield()
        end
    else
        print("|cff47e0f0Amelie:|r /gg can only be used inside an Arena or Battleground.")
    end
end