-- ChatHistory.lua: Up/Down arrow chat history recall
-- (split from Amelie.lua, original lines 7118-7199)
local addonName, ns = ...

-- Up/Down Arrow Chat History Recall (Single-step + Midnight Send capture)
do
    local historyIndex = 0
    local recalledText = nil

    local function AttachToEditBox(editBox)
        if not editBox or editBox._amelieArrowHooked then return end
        editBox._amelieArrowHooked = true

        AmelieDB = AmelieDB or {}
        AmelieDB.chatHistory = AmelieDB.chatHistory or {}
        local hist = AmelieDB.chatHistory
        historyIndex = #hist + 1

        if editBox.SetArrowKeysIgnored then
            editBox:SetArrowKeysIgnored(false)
        end
        if editBox.SetAltArrowKeyMode then
            editBox:SetAltArrowKeyMode(false)
        end

        local function SaveLine(text)
            if text and text ~= "" and hist[#hist] ~= text then
                table.insert(hist, text)
                if #hist > 50 then
                    table.remove(hist, 1)
                end
            end
            historyIndex = #hist + 1
            recalledText = nil
        end

        local function StepHistory(self, dir)
            if #hist == 0 then return end
            local cur = self:GetText() or ""
            if cur ~= "" and cur ~= recalledText then return end

            if dir == "UP" then
                historyIndex = math.max(1, historyIndex - 1)
            else
                historyIndex = math.min(#hist + 1, historyIndex + 1)
            end
            recalledText = hist[historyIndex] or ""
            self:SetText(recalledText)
            self:SetCursorPosition(#recalledText)
        end

        editBox:HookScript("OnShow", function(self)
            if self.SetArrowKeysIgnored then self:SetArrowKeysIgnored(false) end
            if self.SetAltArrowKeyMode then self:SetAltArrowKeyMode(false) end
            historyIndex = #hist + 1
            recalledText = nil
        end)

        editBox:HookScript("OnKeyDown", function(self, key)
            if key == "ENTER" or key == "NUMPADENTER" then
                SaveLine(self:GetText())
            end
        end)

        if editBox:HasScript("OnArrowPressed") then
            editBox:HookScript("OnArrowPressed", function(self, key)
                if key == "UP" or key == "DOWN" then
                    StepHistory(self, key)
                end
            end)
        end
    end

    local function HookAllChatBoxes()
        for i = 1, (NUM_CHAT_WINDOWS or 10) do
            AttachToEditBox(_G["ChatFrame" .. i .. "EditBox"])
        end
        if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.editBox then
            AttachToEditBox(DEFAULT_CHAT_FRAME.editBox)
        end
    end

    local arrowLoader = CreateFrame("Frame")
    arrowLoader:RegisterEvent("PLAYER_LOGIN")
    arrowLoader:SetScript("OnEvent", HookAllChatBoxes)
end
