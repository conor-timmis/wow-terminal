---@diagnostic disable: undefined-global
WoWTerminal = WoWTerminal or {}
WoWTerminal.CommandHandler = WoWTerminal.CommandHandler or {}
local Terminal = WoWTerminal

-- Command definitions
local COMMANDS = {
    CONSOLE = "console",
    CLEAR = "clear",
    CLS = "cls",
    HELP = "help",
    RELOAD = "reload",
}

-- Color constants
local COLORS = {
    SUCCESS = {0, 1, 0},
    ERROR = {1, 0.3, 0},
    WARNING = {1, 0.8, 0},
    INFO = {0, 0.9, 0.5},
    COMMAND_ECHO = {0, 0.8, 0},
    HELP_HEADER = {0, 1, 0.5},
    HELP_TEXT = {0, 1, 0},
    HELP_NOTE = {0, 0.7, 0},
}

-- Execute a command
function Terminal.CommandHandler:Execute(command)
    command = strtrim(command)
    if command == "" then
        return
    end
    
    -- Echo the command
    Terminal.UI:AddOutput("> " .. command, COLORS.COMMAND_ECHO)
    
    -- Parse command
    local parts = self:ParseCommand(command)
    if #parts == 0 then
        return
    end
    
    local cmd = parts[1]:lower()
    
    -- Route to appropriate handler
    if cmd == COMMANDS.CONSOLE then
        self:HandleConsole(parts)
    elseif cmd == COMMANDS.HELP or cmd == "?" then
        self:HandleHelp()
    elseif (cmd == COMMANDS.CLEAR or cmd == COMMANDS.CLS) and #parts == 1 then
        self:HandleClear()
    elseif cmd == COMMANDS.RELOAD and #parts == 1 then
        self:HandleReload()
    else
        self:HandleDirectCVar(cmd, parts)
    end
end

-- Parse command into parts
function Terminal.CommandHandler:ParseCommand(command)
    local parts = {}
    for part in command:gmatch("%S+") do
        table.insert(parts, part)
    end
    return parts
end

-- Handle console command
function Terminal.CommandHandler:HandleConsole(parts)
    if #parts < 2 then
        Terminal.UI:AddOutput("Usage: console <cvar> [value]", COLORS.WARNING)
        return
    end
    
    local cvar = parts[2]
    local value = parts[3]
    
    if value then
        self:SetCVar(cvar, value)
    else
        self:GetCVar(cvar)
    end
end

-- Set a CVar
function Terminal.CommandHandler:SetCVar(cvar, value)
    local success, err = pcall(function()
        SetCVar(cvar, value)
    end)
    
    if success then
        local currentValue = GetCVar(cvar)
        Terminal.UI:AddOutput(string.format("Set %s = %s", cvar, tostring(currentValue)), COLORS.SUCCESS)
    else
        Terminal.UI:AddOutput(string.format("Error setting %s: %s", cvar, tostring(err)), COLORS.ERROR)
    end
end

-- Get a CVar
function Terminal.CommandHandler:GetCVar(cvar)
    local currentValue, defaultValue = C_CVar.GetCVarInfo(cvar)
    if currentValue then
        Terminal.UI:AddOutput(string.format("%s = %s (default: %s)", cvar, tostring(currentValue), tostring(defaultValue or "N/A")), COLORS.INFO)
    else
        Terminal.UI:AddOutput(string.format("CVar '%s' not found", cvar), COLORS.ERROR)
    end
end

-- Handle help command
function Terminal.CommandHandler:HandleHelp()
    Terminal.UI:AddOutput("Available commands:", COLORS.HELP_HEADER)
    Terminal.UI:AddOutput("  console <cvar> [value] - Get or set a CVar", COLORS.HELP_TEXT)
    Terminal.UI:AddOutput("  clear - Clear terminal output", COLORS.HELP_TEXT)
    Terminal.UI:AddOutput("  help - Show this help message", COLORS.HELP_TEXT)
    Terminal.UI:AddOutput("", COLORS.HELP_TEXT)
    Terminal.UI:AddOutput("Use /reload to reload the UI", COLORS.HELP_NOTE)
end

-- Handle clear command
function Terminal.CommandHandler:HandleClear()
    Terminal.UI:ClearOutput()
end

-- Handle reload command
function Terminal.CommandHandler:HandleReload()
    Terminal.UI:AddOutput("Use /reload to reload the UI", COLORS.WARNING)
    Terminal.UI:AddOutput("(ReloadUI cannot be called from addon code)", {0.7, 0.7, 0.7})
end

-- Handle direct CVar access (without "console" prefix)
function Terminal.CommandHandler:HandleDirectCVar(cmd, parts)
    local allCommands = Terminal.Autocomplete:GetAllCommands()
    if not allCommands then
        Terminal.UI:AddOutput(string.format("Unknown command: %s. Type 'help' for available commands.", cmd), COLORS.ERROR)
        return
    end
    
    local found = false
    for _, info in ipairs(allCommands) do
        if info.command:lower() == cmd then
            found = true
            if info.commandType == 0 then
                -- It's a CVar
                if #parts >= 2 then
                    self:SetCVar(info.command, parts[2])
                else
                    self:GetCVar(info.command)
                end
            else
                -- It's a script command
                Terminal.UI:AddOutput("Script commands not yet supported", COLORS.WARNING)
            end
            break
        end
    end
    
    if not found then
        Terminal.UI:AddOutput(string.format("Unknown command: %s. Type 'help' for available commands.", cmd), COLORS.ERROR)
    end
end
