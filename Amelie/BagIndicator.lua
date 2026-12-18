-- BagIndicator.lua: Auto-sell bag slot indicator, hide talking heads/quick join/status bar, anchors
-- (split from Amelie.lua, original lines 4438-4697)
local addonName, ns = ...

-- Shared from earlier files (see ns exports)
local IsItemMarkedForSessionSell = ns.IsItemMarkedForSessionSell
local HookBagButtonForSessionSell = ns.HookBagButtonForSessionSell

-- 14. Auto-Sell Bag Slot Indicator (Cyan-Jade Coin & Border Overlay)
local hookedBagFrames = {}

local function GetButtonBagAndSlot(button)
    if not button then return nil, nil end
    if button.GetSlotAndBagID then
        local slotID, bagID = button:GetSlotAndBagID()
        if bagID and slotID then return bagID, slotID end
    end
    local bagID = (button.GetBagID and button:GetBagID()) or button.bagID or (button:GetParent() and button:GetParent():GetID())
    local slotID = (button.GetID and button:GetID()) or button.slotID
    return bagID, slotID
end

local function UpdateBagButtonAutoSellCoin(button)
    if not button then return end
    HookBagButtonForSessionSell(button)

    local bagID, slotID = GetButtonBagAndSlot(button)
    if not bagID or not slotID then return end

        local itemID = C_Container and C_Container.GetContainerItemID and C_Container.GetContainerItemID(bagID, slotID)
    local isMarked = itemID and IsItemMarkedForSessionSell(bagID, slotID, itemID)


    if isMarked then
        if not button.AmelieSellOverlay then
            local overlay = CreateFrame("Frame", nil, button)
            overlay:SetAllPoints(button)
            overlay:SetFrameLevel(button:GetFrameLevel() + 10)

            -- Electric cyan-jade inner border glow around the slot
            local border = overlay:CreateTexture(nil, "OVERLAY")
            border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
            border:SetBlendMode("ADD")
            border:SetVertexColor(0.16, 0.88, 0.82, 0.90)
            border:SetPoint("TOPLEFT", overlay, "TOPLEFT", -6, 6)
            border:SetPoint("BOTTOMRIGHT", overlay, "BOTTOMRIGHT", 6, -6)

            -- Dark backing badge so the coin stands out clearly
            local bg = overlay:CreateTexture(nil, "ARTWORK")
            bg:SetSize(16, 16)
            bg:SetPoint("TOPLEFT", overlay, "TOPLEFT", 1, -1)
            bg:SetColorTexture(0.03, 0.08, 0.10, 0.85)

            -- Celestial cyan-jade tinted coin icon
            local coin = overlay:CreateTexture(nil, "OVERLAY")
            coin:SetSize(14, 14)
            coin:SetPoint("CENTER", bg, "CENTER", 0, 0)
            coin:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon")
            coin:SetVertexColor(0.35, 1.0, 0.92, 1.0)

            -- Diamond sparkle glint on the coin
            local glint = overlay:CreateTexture(nil, "OVERLAY")
            glint:SetTexture("Interface\\Cooldown\\star4")
            glint:SetBlendMode("ADD")
            glint:SetVertexColor(0.75, 1.0, 0.98, 0.95)
            glint:SetSize(12, 12)
            glint:SetPoint("TOPLEFT", coin, "TOPLEFT", -2, 2)

            button.AmelieSellOverlay = overlay
        end
        button.AmelieSellOverlay:Show()
    elseif button.AmelieSellOverlay then
        button.AmelieSellOverlay:Hide()
    end
end

Amelie_RefreshBagSellCoins = function()
    if ContainerFrameCombinedBags and ContainerFrameCombinedBags:IsShown() then
        if ContainerFrameCombinedBags.EnumerateValidItems then
            for _, button in ContainerFrameCombinedBags:EnumerateValidItems() do
                UpdateBagButtonAutoSellCoin(button)
            end
        elseif ContainerFrameCombinedBags.Items then
            for _, button in ipairs(ContainerFrameCombinedBags.Items) do
                UpdateBagButtonAutoSellCoin(button)
            end
        end
    end

    for i = 1, 13 do
        local frame = _G["ContainerFrame" .. i]
        if frame and frame:IsShown() then
            if frame.EnumerateValidItems then
                for _, button in frame:EnumerateValidItems() do
                    UpdateBagButtonAutoSellCoin(button)
                end
            elseif frame.Items then
                for _, button in ipairs(frame.Items) do
                    UpdateBagButtonAutoSellCoin(button)
                end
            end
        end
    end
end

local function EnsureBagHooks()
    if ContainerFrameCombinedBags and not hookedBagFrames[ContainerFrameCombinedBags] then
        hookedBagFrames[ContainerFrameCombinedBags] = true
        if ContainerFrameCombinedBags.UpdateItems then
            hooksecurefunc(ContainerFrameCombinedBags, "UpdateItems", Amelie_RefreshBagSellCoins)
        end
        ContainerFrameCombinedBags:HookScript("OnShow", function()
            C_Timer.After(0.05, Amelie_RefreshBagSellCoins)
        end)
    end

    for i = 1, 13 do
        local frame = _G["ContainerFrame" .. i]
        if frame and not hookedBagFrames[frame] then
            hookedBagFrames[frame] = true
            if frame.UpdateItems then
                hooksecurefunc(frame, "UpdateItems", Amelie_RefreshBagSellCoins)
            end
            frame:HookScript("OnShow", function()
                C_Timer.After(0.05, Amelie_RefreshBagSellCoins)
            end)
        end
    end
end

local bagCoinWatcher = CreateFrame("Frame")
bagCoinWatcher:RegisterEvent("PLAYER_LOGIN")
bagCoinWatcher:RegisterEvent("PLAYER_ENTERING_WORLD")
bagCoinWatcher:RegisterEvent("BAG_UPDATE_DELAYED")
bagCoinWatcher:SetScript("OnEvent", function()
    EnsureBagHooks()
    Amelie_RefreshBagSellCoins()
end)

-- Auto-Sell Grey Junk & Session-Marked Items on Vendor Open (Hold Shift to skip)
local merchantAutoSell = CreateFrame("Frame")
merchantAutoSell:RegisterEvent("MERCHANT_SHOW")
merchantAutoSell:SetScript("OnEvent", function()
    if IsShiftKeyDown() then return end
    C_Timer.After(0.15, function()
        if not MerchantFrame or not MerchantFrame:IsShown() then return end
        if C_MerchantFrame and C_MerchantFrame.SellAllJunkItems then
            pcall(C_MerchantFrame.SellAllJunkItems)
        end
        if C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemID and C_Container.UseContainerItem then
            for bag = 0, (NUM_BAG_SLOTS or 4) do
                local numSlots = C_Container.GetContainerNumSlots(bag) or 0
                for slot = 1, numSlots do
                    local itemID = C_Container.GetContainerItemID(bag, slot)
                    if itemID and IsItemMarkedForSessionSell and IsItemMarkedForSessionSell(bag, slot, itemID) then
                        pcall(C_Container.UseContainerItem, bag, slot)
                    end
                end
            end
        end
        if Amelie_RefreshBagSellCoins then
            C_Timer.After(0.25, Amelie_RefreshBagSellCoins)
        end
    end)
end)

-- Fast Auto-Loot (LOOT_READY)
local fastAutoLoot = CreateFrame("Frame")
fastAutoLoot:RegisterEvent("PLAYER_LOGIN")
fastAutoLoot:RegisterEvent("LOOT_READY")
fastAutoLoot:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        if SetCVar and GetCVar("autoLootDefault") ~= "1" then
            SetCVar("autoLootDefault", "1")
        end
        return
    end
    if GetCVarBool and not GetCVarBool("autoLootDefault") then return end
    if IsModifiedClick and IsModifiedClick("AUTOLOOTTOGGLE") then return end
    local numItems = GetNumLootItems and GetNumLootItems() or 0
    for slot = numItems, 1, -1 do
        if LootSlot then
            pcall(LootSlot, slot)
        end
    end
end)

-- 15. Hide Talking Heads, Quick Join Toast & Raid Frame Manager Tab
local function SuppressClutterFrame(frame, unregisterEvents)
if not frame or frame.AmelieClutterHidden then return end
frame.AmelieClutterHidden = true
if unregisterEvents then
frame:UnregisterAllEvents()
end
frame:SetAlpha(0)
            frame:EnableMouse(false)
            if not InCombatLockdown() then
                frame:ClearAllPoints()
                frame:SetPoint("TOP", UIParent, "BOTTOM", 0, -5000)
            end
frame:Hide()
frame:HookScript("OnShow", function(self)
self:SetAlpha(0)
if not InCombatLockdown() then
self:Hide()
end
end)
end
local function ApplyExtraUIClutterRemoval()
if TalkingHeadFrame then
SuppressClutterFrame(TalkingHeadFrame, true)
if TalkingHeadFrame.PlayCurrent and not TalkingHeadFrame.AmeliePlayHooked then
hooksecurefunc(TalkingHeadFrame, "PlayCurrent", function(self)
self:Hide()
if self.voHandle then
StopSound(self.voHandle)
end
end)
TalkingHeadFrame.AmeliePlayHooked = true
end
end
if QuickJoinToastButton then
SuppressClutterFrame(QuickJoinToastButton, true)
end
if FriendsMicroButton then
SuppressClutterFrame(FriendsMicroButton, false)
end
if CompactRaidFrameManagerToggleButton then
    CompactRaidFrameManagerToggleButton:SetAlpha(0)
    CompactRaidFrameManagerToggleButton:EnableMouse(false)
end
if CompactRaidFrameManagerDisplayFrameLeaderOptionsRaidWorldMarkerButton then
    CompactRaidFrameManagerDisplayFrameLeaderOptionsRaidWorldMarkerButton:SetAlpha(0)
    CompactRaidFrameManagerDisplayFrameLeaderOptionsRaidWorldMarkerButton:EnableMouse(false)
end
if CompactRaidFrameManager then
    for _, region in ipairs({ CompactRaidFrameManager:GetRegions() }) do
        if region and region.SetAlpha then
            region:SetAlpha(0)
        end
    end
    for _, child in ipairs({ CompactRaidFrameManager:GetChildren() }) do
        if child and child ~= CompactRaidFrameManager.displayFrame then
            child:SetAlpha(0)
            if child.EnableMouse then child:EnableMouse(false) end
        end
    end
end
end
local clutterWatcher = CreateFrame("Frame")
clutterWatcher:RegisterEvent("PLAYER_ENTERING_WORLD")
clutterWatcher:RegisterEvent("ADDON_LOADED")
clutterWatcher:SetScript("OnEvent", function(_, event, arg1)
if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
if event == "ADDON_LOADED" and arg1 ~= "Blizzard_TalkingHeadUI" and arg1 ~= "Blizzard_CompactRaidFrames" then
return
end
ApplyExtraUIClutterRemoval()
end)
-- Stop background chat tabs from flashing/blinking on unread messages
if hooksecurefunc and FCF_StartAlertFlash and FCF_StopAlertFlash then
    hooksecurefunc("FCF_StartAlertFlash", function(chatFrame)
        FCF_StopAlertFlash(chatFrame)
    end)
end

-- Hide Status Tracking Bar (XP / Reputation / Honor / Renown bar) cleanly without Edit Mode taint
local function HideStatusTrackingBars()
    if StatusTrackingBarManager then
        StatusTrackingBarManager:SetAlpha(0)
        StatusTrackingBarManager:EnableMouse(false)
        if not InCombatLockdown() then
            StatusTrackingBarManager:Hide()
        end
    end
    for _, bar in ipairs({ MainStatusTrackingBarContainer, SecondaryStatusTrackingBarContainer }) do
        if bar then
            bar:SetAlpha(0)
            bar:EnableMouse(false)
            if not InCombatLockdown() then
                bar:Hide()
            end
        end
    end
end
HideStatusTrackingBars()

-- Lock Extra Action Button / Zone Ability to the right of bottom bars (only when ExtraActionBar is actually active)
local function PositionExtraAbility()
    if not ExtraAbilityContainer or InCombatLockdown() then return end
    if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
    if not (HasExtraActionBar and HasExtraActionBar()) then return end
    ExtraAbilityContainer:ClearAllPoints()
    ExtraAbilityContainer:SetPoint("BOTTOMLEFT", UIParent, "BOTTOM", 285, 25)
end


local extraPosFrame = CreateFrame("Frame")
extraPosFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
extraPosFrame:RegisterEvent("UPDATE_EXTRA_ACTIONBAR")
extraPosFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
extraPosFrame:SetScript("OnEvent", PositionExtraAbility)


-- Lock Dungeon Finder / LFG Ready Popup to top-center
if LFGDungeonReadyPopup then
    local isMovingLFG = false
    local function LockLFGPopup()
        if isMovingLFG then return end
        isMovingLFG = true
        LFGDungeonReadyPopup:ClearAllPoints()
        LFGDungeonReadyPopup:SetPoint("TOP", UIParent, "TOP", 0, -135)
        isMovingLFG = false
    end
    LockLFGPopup()
    hooksecurefunc(LFGDungeonReadyPopup, "SetPoint", LockLFGPopup)
end
