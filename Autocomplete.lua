---@diagnostic disable: undefined-global
WoWTerminal = WoWTerminal or {}
WoWTerminal.Autocomplete = WoWTerminal.Autocomplete or {}
local Terminal = WoWTerminal

-- Constants
local MAX_SUGGESTIONS = 15
local MAX_HELP_LENGTH = 60
local MAX_HELP_LENGTH_SHORT = 50

-- Cache of all commands
Terminal.Autocomplete.commandCache = nil
Terminal.Autocomplete.selectedIndex = 0
Terminal.Autocomplete.currentSuggestions = {}

-- Built-in commands for autocomplete
local BUILT_IN_COMMANDS = {
    {cmd = "console", desc = "Get or set a CVar"},
    {cmd = "clear", desc = "Clear terminal output"},
    {cmd = "help", desc = "Show help message"},
}

-- Get all console commands
function Terminal.Autocomplete:GetAllCommands()
    if not self.commandCache then
        self.commandCache = {}
        local getAllCommands = ConsoleGetAllCommands or (C_Console and C_Console.GetAllCommands)
        if getAllCommands then
            local commands = getAllCommands()
            if commands then
                for _, info in ipairs(commands) do
                    table.insert(self.commandCache, info)
                end
            end
        end
    end
    return self.commandCache
end

-- Get suggestions based on input
function Terminal.Autocomplete:GetSuggestions(input)
    input = strtrim(input)
    if input == "" then
        return {}
    end
    
    local parts = self:ParseInput(input)
    if #parts == 0 then
        return {}
    end
    
    local firstPart = parts[1]:lower()
    local secondPart = parts[2] and parts[2]:lower() or ""
    
    -- Handle "console" command suggestions
    if firstPart == "console" then
        return self:GetConsoleSuggestions(parts, secondPart, input)
    else
        return self:GetGeneralSuggestions(firstPart)
    end
end

-- Parse input into parts
function Terminal.Autocomplete:ParseInput(input)
    local parts = {}
    for part in input:gmatch("%S+") do
        table.insert(parts, part)
    end
    return parts
end

-- Get suggestions for console command
function Terminal.Autocomplete:GetConsoleSuggestions(parts, searchTerm, input)
    -- Wait for space after "console"
    if #parts == 1 and not input:match("%s$") then
        return {}
    end
    
    local allCommands = self:GetAllCommands()
    if not allCommands or #allCommands == 0 then
        return {}
    end
    
    local suggestions = {}
    
    for _, info in ipairs(allCommands) do
        if info.commandType == 0 then -- CVar
            local cvarLower = info.command:lower()
            if searchTerm == "" or cvarLower:find(searchTerm, 1, true) then
                local suggestion = self:CreateConsoleSuggestion(info, searchTerm)
                table.insert(suggestions, suggestion)
            end
        end
    end
    
    self:SortSuggestions(suggestions, searchTerm)
    return self:LimitSuggestions(suggestions)
end

-- Create a console command suggestion
function Terminal.Autocomplete:CreateConsoleSuggestion(info, searchTerm)
    local valueType = self:GetValueType(info.command)
    local suggestionText = string.format("console %s %s", info.command, valueType)
    
    if info.help and info.help ~= "" then
        local helpText = self:TruncateText(info.help, MAX_HELP_LENGTH)
        suggestionText = suggestionText .. " - " .. helpText
    end
    
    return {
        text = suggestionText,
        command = info.command,
        fullCommand = string.format("console %s", info.command),
    }
end

-- Get value type for a CVar
function Terminal.Autocomplete:GetValueType(cvar)
    local success, currentValue, defaultValue = pcall(function()
        return C_CVar.GetCVarInfo(cvar)
    end)
    
    if success and defaultValue then
        local defaultStr = tostring(defaultValue)
        if defaultStr == "0" or defaultStr == "1" or defaultStr == "true" or defaultStr == "false" then
            return "0|1"
        elseif tonumber(defaultValue) then
            return "Number"
        end
    end
    return "Value"
end

-- Get general suggestions (built-in commands and CVars)
function Terminal.Autocomplete:GetGeneralSuggestions(firstPart)
    local suggestions = {}
    
    -- Add built-in commands
    for _, cmdInfo in ipairs(BUILT_IN_COMMANDS) do
        if cmdInfo.cmd:find("^" .. firstPart, 1, true) == 1 then
            table.insert(suggestions, {
                text = cmdInfo.cmd .. " - " .. cmdInfo.desc,
                command = cmdInfo.cmd,
                fullCommand = cmdInfo.cmd,
            })
        end
    end
    
    -- Add CVars
    local allCommands = self:GetAllCommands()
    if allCommands then
        for _, info in ipairs(allCommands) do
            if info.commandType == 0 then
                local cmdLower = info.command:lower()
                if cmdLower:find("^" .. firstPart, 1, true) == 1 then
                    local suggestion = self:CreateCVarSuggestion(info)
                    table.insert(suggestions, suggestion)
                end
            end
        end
    end
    
    return self:LimitSuggestions(suggestions)
end

-- Create a CVar suggestion
function Terminal.Autocomplete:CreateCVarSuggestion(info)
    local suggestionText = info.command
    if info.help and info.help ~= "" then
        local helpText = self:TruncateText(info.help, MAX_HELP_LENGTH_SHORT)
        suggestionText = suggestionText .. " - " .. helpText
    end
    
    return {
        text = suggestionText,
        command = info.command,
        fullCommand = info.command,
    }
end

-- Sort suggestions by relevance
function Terminal.Autocomplete:SortSuggestions(suggestions, searchTerm)
    table.sort(suggestions, function(a, b)
        local aStarts = a.command:lower():find("^" .. searchTerm, 1, true) == 1
        local bStarts = b.command:lower():find("^" .. searchTerm, 1, true) == 1
        if aStarts and not bStarts then
            return true
        elseif not aStarts and bStarts then
            return false
        else
            return a.command:lower() < b.command:lower()
        end
    end)
end

-- Limit suggestions to max count
function Terminal.Autocomplete:LimitSuggestions(suggestions)
    if #suggestions > MAX_SUGGESTIONS then
        for i = MAX_SUGGESTIONS + 1, #suggestions do
            suggestions[i] = nil
        end
    end
    return suggestions
end

-- Truncate text to max length
function Terminal.Autocomplete:TruncateText(text, maxLength)
    if string.len(text) > maxLength then
        return string.sub(text, 1, maxLength - 3) .. "..."
    end
    return text
end

-- Handle input change
function Terminal.Autocomplete:OnInputChanged(input)
    local suggestions = self:GetSuggestions(input)
    self.currentSuggestions = suggestions
    self.selectedIndex = 0
    
    if Terminal.UI then
        Terminal.UI:ShowSuggestions(suggestions, 0)
    end
end

-- Complete current suggestion
function Terminal.Autocomplete:Complete()
    if self.selectedIndex > 0 and self.selectedIndex <= #self.currentSuggestions then
        self:SelectSuggestion(self.selectedIndex)
    elseif #self.currentSuggestions > 0 then
        self:SelectSuggestion(1)
    end
end

-- Navigate suggestions
function Terminal.Autocomplete:NavigateSuggestions(direction)
    if #self.currentSuggestions == 0 then
        return
    end
    
    self.selectedIndex = self.selectedIndex + direction
    
    if self.selectedIndex < 0 then
        self.selectedIndex = #self.currentSuggestions
    elseif self.selectedIndex > #self.currentSuggestions then
        self.selectedIndex = 0
    end
    
    self:UpdateSuggestionHighlight()
end

-- Select a suggestion
function Terminal.Autocomplete:SelectSuggestion(index)
    if index > 0 and index <= #self.currentSuggestions then
        local suggestion = self.currentSuggestions[index]
        if Terminal.UI and Terminal.UI.input then
            Terminal.UI.input:SetText(suggestion.fullCommand .. " ")
            Terminal.UI.input:SetCursorPosition(#Terminal.UI.input:GetText())
            self:ClearSuggestions()
        end
    end
end

-- Update suggestion highlight
function Terminal.Autocomplete:UpdateSuggestionHighlight()
    if Terminal.UI then
        Terminal.UI:UpdateSuggestionHighlight()
    end
end

-- Clear suggestions
function Terminal.Autocomplete:ClearSuggestions()
    self.currentSuggestions = {}
    self.selectedIndex = 0
    if Terminal.UI then
        Terminal.UI:ShowSuggestions({}, 0)
    end
end
