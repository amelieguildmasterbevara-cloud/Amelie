-- Vendor.lua: Auto-repair, auto-sell, session-marked sell items, instant delete confirmation
-- (split from Amelie.lua, original lines 72-208)
local addonName, ns = ...

-- ============================================================================
-- 2. Auto-Repair, Session Auto-Sell & Instant Delete Confirmation
-- ============================================================================
local sessionAutoSellItems = {}

local function IsItemMarkedForSessionSell(bag, slot, itemID)
    if not bag or not slot or not itemID then return false end
    return sessionAutoSellItems[bag .. ":" .. slot] == itemID
end
ns.IsItemMarkedForSessionSell = IsItemMarkedForSessionSell

local function ToggleItemSessionAutoSell(bag, slot, itemID)
    if not bag or not slot or not itemID then return end
    local key = bag .. ":" .. slot
    if sessionAutoSellItems[key] == itemID then
        sessionAutoSellItems[key] = nil
    else
        sessionAutoSellItems[key] = itemID
    end

    if Amelie_RefreshBagSellCoins then
        Amelie_RefreshBagSellCoins()
    end
end

-- Hook Ctrl + Right-Click on Bag Slots (Exact Slot Only)
local function HookBagButtonForSessionSell(button)
    if not button or button.AmelieSessionSellHooked then return end
    button.AmelieSessionSellHooked = true

    button:HookScript("PostClick", function(self, mouseButton)
        if mouseButton == "RightButton" and IsControlKeyDown() and not IsShiftKeyDown() and not IsAltKeyDown() then
            local bagID, slotID
            if self.GetSlotAndBagID then
                slotID, bagID = self:GetSlotAndBagID()
            else
                bagID = (self.GetBagID and self:GetBagID()) or self.bagID or (self:GetParent() and self:GetParent():GetID())
                slotID = (self.GetID and self:GetID()) or self.slotID
            end
            if bagID and slotID and C_Container and C_Container.GetContainerItemID then
                local itemID = C_Container.GetContainerItemID(bagID, slotID)
                if itemID then
                    ToggleItemSessionAutoSell(bagID, slotID, itemID)
                end
            end
        end
    end)
end
ns.HookBagButtonForSessionSell = HookBagButtonForSessionSell


-- Auto-Repair + Auto-Sell Junk & Session-Marked Items at Vendor
local merchantFrame = CreateFrame("Frame")
merchantFrame:RegisterEvent("PLAYER_LOGIN")
merchantFrame:RegisterEvent("MERCHANT_SHOW")
merchantFrame:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        -- Wipe any legacy persistent autoSellItems so old test items never sell on login
        if AmelieDB and AmelieDB.autoSellItems then
            AmelieDB.autoSellItems = nil
        end
        return
    end

        -- 1. Auto-Repair (Guild Bank first, then personal gold)
    if CanMerchantRepair and CanMerchantRepair() then
        local repairCost, canRepair = GetRepairAllCost()
        if canRepair and repairCost and repairCost > 0 then
            local formatCoin = (C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString) or GetCoinTextureString
            local coinText = formatCoin and formatCoin(repairCost) or tostring(repairCost)
            if IsInGuild() and CanGuildBankRepair and CanGuildBankRepair() then
                local guildMoney = GetGuildBankWithdrawMoney()
                local guildTotal = GetGuildBankMoney()
                if (guildMoney == -1 or guildMoney >= repairCost) and guildTotal >= repairCost then
                    RepairAllItems(true)
                    print("|cff00ccff[Auto-Repair]|r Repaired (Guild): " .. coinText)
                elseif GetMoney() >= repairCost then
                    RepairAllItems(false)
                    print("|cff00ccff[Auto-Repair]|r Repaired (Personal): " .. coinText)
                end
            elseif GetMoney() >= repairCost then
                RepairAllItems(false)
                print("|cff00ccff[Auto-Repair]|r Repaired (Personal): " .. coinText)
            end
        end
    end


    -- 2. Auto-Sell Gray Junk + Session-Marked Items
    if C_Container and C_Container.GetContainerNumSlots then
        local soldCount = 0
        for bag = 0, (NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5) do
            local numSlots = C_Container.GetContainerNumSlots(bag)
            for slot = 1, numSlots do
                local info = C_Container.GetContainerItemInfo(bag, slot)
                if info and info.itemID and not info.hasNoValue then
                                        local isGray = (info.quality == Enum.ItemQuality.Poor or info.quality == 0)
                    local isSessionMarked = IsItemMarkedForSessionSell(bag, slot, info.itemID)
                    if isGray or isSessionMarked then
                        if isSessionMarked then
                            ToggleItemSessionAutoSell(bag, slot, info.itemID)
                        end
                        C_Container.UseContainerItem(bag, slot)
                        soldCount = soldCount + 1
                    end

                end
            end
        end
        if soldCount > 0 then
            print("|cff00ff00[Auto-Sell]|r Sold |cffffffff" .. soldCount .. "|r item stack(s).")
        end
    end
end)

-- Auto-fill "DELETE" and fix Blizzard's Midnight Enter-key popup bug
local deleteFixFrame = CreateFrame("Frame")
deleteFixFrame:RegisterEvent("PLAYER_LOGIN")
deleteFixFrame:SetScript("OnEvent", function()
    local dialogs = { "DELETE_GOOD_ITEM", "DELETE_GOOD_QUEST_ITEM" }
    for _, key in ipairs(dialogs) do
        local dlg = StaticPopupDialogs and StaticPopupDialogs[key]
        if dlg then
            hooksecurefunc(dlg, "OnShow", function(self)
                local editBox = self.editBox or self.EditBox or (self.GetName and _G[self:GetName() .. "EditBox"])
                if editBox then
                    editBox:SetText(DELETE_ITEM_CONFIRM_STRING or "DELETE")
                end
            end)
            dlg.EditBoxOnEnterPressed = function(editBox)
                local dialog = editBox.owningDialog or editBox:GetParent()
                local btn = dialog and ((dialog.ButtonContainer and dialog.ButtonContainer.Button1) or dialog.Button1)
                if btn and btn:IsEnabled() then
                    btn:Click()
                end
            end
        end
    end
end)
