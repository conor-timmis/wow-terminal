---@diagnostic disable: undefined-global
local addonName, addon = ...

-- Main addon namespace
WoWTerminal = WoWTerminal or {}
local Terminal = WoWTerminal

-- Constants
Terminal.ADDON_NAME = "WoW Terminal"
Terminal.VERSION = "1.0.0"
Terminal.SLASH_COMMANDS = {"/terminal", "/term"}

-- Register slash commands immediately (can be done at file load time)
SlashCmdList.TERMINAL = function(msg)
    if WoWTerminal then
        WoWTerminal:Toggle()
    end
end
SLASH_TERMINAL1 = Terminal.SLASH_COMMANDS[1]
SLASH_TERMINAL2 = Terminal.SLASH_COMMANDS[2]

-- Initialize the addon
function Terminal:OnInitialize()
    -- UI is created lazily when user opens terminal
end

-- Toggle terminal visibility
function Terminal:Toggle()
    if not Terminal.UI or not Terminal.UI.frame then
        if Terminal.UI and Terminal.UI.Initialize then
            Terminal.UI:Initialize()
        else
            return
        end
    end
    
    if Terminal.UI.frame:IsShown() then
        Terminal.UI.frame:Hide()
    else
        Terminal.UI.frame:Show()
        Terminal.UI:FocusInput()
        Terminal:ShowWelcomeMessage()
    end
end

-- Show welcome message on first open
function Terminal:ShowWelcomeMessage()
    if Terminal.UI.welcomeShown then
        return
    end
    
    Terminal.UI:AddOutput(string.format("%s v%s", Terminal.ADDON_NAME, Terminal.VERSION), {0, 1, 0.5})
    Terminal.UI:AddOutput("Type 'help' for available commands.", {0, 0.8, 0})
    
    if Terminal.Autocomplete then
        local commands = Terminal.Autocomplete:GetAllCommands()
        if commands and #commands > 0 then
            Terminal.UI:AddOutput(string.format("Loaded %d console commands", #commands), {0, 0.6, 0})
        else
            Terminal.UI:AddOutput("Warning: No console commands loaded", {1, 0.5, 0})
        end
    end
    
    Terminal.UI:AddOutput("", {0, 1, 0})
    Terminal.UI.welcomeShown = true
end

-- Initialize on ADDON_LOADED
local initialized = false
local frame = CreateFrame("Frame")

local function Initialize()
    if initialized then
        return
    end
    initialized = true
    Terminal:OnInitialize()
end

frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, event, loadedAddonName)
    if loadedAddonName then
        local nameLower = loadedAddonName:lower()
        local folderName = "wow-terminal"
        
        if nameLower == folderName:lower() or 
           nameLower == folderName:gsub("-", "_"):lower() or
           loadedAddonName == Terminal.ADDON_NAME then
            Initialize()
            frame:UnregisterEvent("ADDON_LOADED")
        end
    end
end)

-- Fallback initialization on PLAYER_LOGIN
local loginFrame = CreateFrame("Frame")
loginFrame:RegisterEvent("PLAYER_LOGIN")
loginFrame:SetScript("OnEvent", function(self, event)
    if not initialized then
        Initialize()
    end
    self:UnregisterEvent("PLAYER_LOGIN")
end)
