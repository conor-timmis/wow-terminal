---@diagnostic disable: undefined-global
WoWTerminal = WoWTerminal or {}
WoWTerminal.UI = WoWTerminal.UI or {}
local Terminal = WoWTerminal

-- UI Constants
local UI_CONFIG = {
    WINDOW_WIDTH = 580,
    WINDOW_HEIGHT = 360,
    WINDOW_OFFSET_Y = 100,
    TITLE_BAR_HEIGHT = 26,
    INPUT_HEIGHT = 38,
    SUGGESTION_HEIGHT = 130,
    OUTPUT_SCROLL_OFFSET = 60,
    BORDER_SIZE = 2,
    INNER_PADDING = 8,
}

-- Command history
Terminal.UI.commandHistory = {}
Terminal.UI.historyIndex = 0

-- Create the terminal UI frame
function Terminal.UI:Create()
    local success, err = pcall(function()
        local frame = self:CreateMainFrame()
        local titleBar = self:CreateTitleBar(frame)
        local scrollFrame, outputText = self:CreateOutputArea(frame, titleBar)
        local inputFrame, input = self:CreateInputArea(frame)
        local suggestionFrame, suggestionText = self:CreateSuggestionArea(frame, inputFrame)
        
        self:SetupInputHandlers(input, suggestionFrame)
        self:StoreReferences(frame, outputText, scrollFrame, input, suggestionFrame, suggestionText)
        
        -- Pre-load command cache
        if Terminal.Autocomplete then
            Terminal.Autocomplete:GetAllCommands()
        end
        
        frame:Hide()
    end)
    
    if not success then
        -- Silent error handling - Create() will be retried on next toggle
    end
end

-- Create main frame
function Terminal.UI:CreateMainFrame()
    local frame = CreateFrame("Frame", "WoWTerminalFrame", UIParent, "BackdropTemplate")
    frame:SetSize(UI_CONFIG.WINDOW_WIDTH, UI_CONFIG.WINDOW_HEIGHT)
    frame:SetPoint("CENTER", 0, UI_CONFIG.WINDOW_OFFSET_Y)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetClampedToScreen(true)
    frame:SetFrameStrata("DIALOG")
    
    -- Terminal-themed backdrop
    frame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = false,
        tileSize = 1,
        edgeSize = UI_CONFIG.BORDER_SIZE,
        insets = { left = 0, right = 0, top = 0, bottom = 0 }
    })
    frame:SetBackdropColor(0.05, 0.05, 0.05, 0.98)
    frame:SetBackdropBorderColor(0, 0.7, 0.3, 0.9)
    
    -- Inner glow effect
    local innerGlow = frame:CreateTexture(nil, "BORDER")
    innerGlow:SetPoint("TOPLEFT", UI_CONFIG.BORDER_SIZE, -UI_CONFIG.BORDER_SIZE)
    innerGlow:SetPoint("BOTTOMRIGHT", -UI_CONFIG.BORDER_SIZE, UI_CONFIG.BORDER_SIZE)
    innerGlow:SetColorTexture(0, 0.25, 0.1, 0.12)
    
    return frame
end

-- Create title bar
function Terminal.UI:CreateTitleBar(frame)
    local titleBar = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    titleBar:SetHeight(UI_CONFIG.TITLE_BAR_HEIGHT)
    titleBar:SetPoint("TOPLEFT", UI_CONFIG.BORDER_SIZE, -UI_CONFIG.BORDER_SIZE)
    titleBar:SetPoint("TOPRIGHT", -UI_CONFIG.BORDER_SIZE, UI_CONFIG.BORDER_SIZE)
    titleBar:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        tile = false,
    })
    titleBar:SetBackdropColor(0.08, 0.25, 0.12, 0.95)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function() frame:StartMoving() end)
    titleBar:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)
    
    -- Title bar bottom border
    local titleBorder = titleBar:CreateTexture(nil, "OVERLAY")
    titleBorder:SetHeight(1)
    titleBorder:SetPoint("BOTTOMLEFT", 0, 0)
    titleBorder:SetPoint("BOTTOMRIGHT", 0, 0)
    titleBorder:SetColorTexture(0, 0.6, 0.3, 0.6)
    
    -- Title text - high contrast for readability
    local titleText = titleBar:CreateFontString(nil, "OVERLAY")
    titleText:SetFont("Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
    titleText:SetPoint("LEFT", UI_CONFIG.INNER_PADDING, 0)
    titleText:SetText(Terminal.ADDON_NAME)
    titleText:SetTextColor(0.9, 0.95, 0.9, 1)
    
    -- Version text
    local versionText = titleBar:CreateFontString(nil, "OVERLAY")
    versionText:SetFont("Fonts\\ARIALN.TTF", 9, "OUTLINE")
    versionText:SetPoint("RIGHT", -28, 0)
    versionText:SetText("v" .. Terminal.VERSION)
    versionText:SetTextColor(0.7, 0.85, 0.75, 0.85)
    
    -- Close button
    local closeBtn = CreateFrame("Button", nil, titleBar)
    closeBtn:SetSize(18, 18)
    closeBtn:SetPoint("RIGHT", -4, 0)
    closeBtn:SetNormalTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
    closeBtn:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
    closeBtn:SetPushedTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
    closeBtn:SetScript("OnClick", function()
        frame:Hide()
    end)
    
    return titleBar
end

-- Create output area
function Terminal.UI:CreateOutputArea(frame, titleBar)
    local scrollFrame = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", titleBar, "BOTTOMLEFT", UI_CONFIG.INNER_PADDING, -UI_CONFIG.INNER_PADDING)
    scrollFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -30, UI_CONFIG.OUTPUT_SCROLL_OFFSET)
    
    local output = CreateFrame("Frame", nil, scrollFrame)
    output:SetSize(scrollFrame:GetWidth(), 1)
    scrollFrame:SetScrollChild(output)
    
    local outputText = output:CreateFontString(nil, "OVERLAY")
    outputText:SetFont("Fonts\\ARIALN.TTF", 11, "")
    outputText:SetPoint("TOPLEFT", 4, -4)
    outputText:SetJustifyH("LEFT")
    outputText:SetJustifyV("TOP")
    outputText:SetWidth(scrollFrame:GetWidth() - UI_CONFIG.INNER_PADDING)
    outputText:SetTextColor(0.2, 1, 0.3, 1)
    outputText:SetText("")
    outputText:SetSpacing(1)
    
    return scrollFrame, outputText
end

-- Create input area
function Terminal.UI:CreateInputArea(frame)
    local inputFrame = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    inputFrame:SetHeight(UI_CONFIG.INPUT_HEIGHT)
    inputFrame:SetPoint("BOTTOMLEFT", UI_CONFIG.INNER_PADDING, UI_CONFIG.INNER_PADDING)
    inputFrame:SetPoint("BOTTOMRIGHT", -UI_CONFIG.INNER_PADDING, UI_CONFIG.INNER_PADDING)
    inputFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = false,
        edgeSize = 1.5,
        insets = { left = 0, right = 0, top = 0, bottom = 0 }
    })
    inputFrame:SetBackdropColor(0.05, 0.12, 0.05, 0.85)
    inputFrame:SetBackdropBorderColor(0, 0.6, 0.3, 0.9)
    
    -- Prompt symbol
    local prompt = inputFrame:CreateFontString(nil, "OVERLAY")
    prompt:SetFont("Fonts\\ARIALN.TTF", 13, "OUTLINE")
    prompt:SetPoint("LEFT", 10, 0)
    prompt:SetText(">")
    prompt:SetTextColor(0.2, 1, 0.4, 1)
    
    -- Input box
    local input = CreateFrame("EditBox", nil, inputFrame)
    input:SetFont("Fonts\\ARIALN.TTF", 13, "")
    input:SetPoint("LEFT", prompt, "RIGHT", 8, 0)
    input:SetPoint("RIGHT", -10, 0)
    input:SetHeight(32)
    input:SetAutoFocus(false)
    input:SetTextInsets(0, 0, 0, 0)
    input:SetTextColor(0.2, 1, 0.3, 1)
    input:SetMaxLetters(0)
    
    return inputFrame, input
end

-- Create suggestion area
function Terminal.UI:CreateSuggestionArea(frame, inputFrame)
    local suggestionFrame = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    suggestionFrame:SetPoint("BOTTOMLEFT", inputFrame, "TOPLEFT", 0, 4)
    suggestionFrame:SetPoint("BOTTOMRIGHT", inputFrame, "TOPRIGHT", 0, 4)
    suggestionFrame:SetHeight(UI_CONFIG.SUGGESTION_HEIGHT)
    suggestionFrame:Hide()
    
    suggestionFrame:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        tile = false,
        edgeSize = 1.5,
        insets = { left = 0, right = 0, top = 0, bottom = 0 }
    })
    suggestionFrame:SetBackdropColor(0.05, 0.08, 0.05, 0.96)
    suggestionFrame:SetBackdropBorderColor(0, 0.6, 0.3, 0.85)
    
    -- Suggestion text display
    local suggestionText = suggestionFrame:CreateFontString(nil, "OVERLAY")
    suggestionText:SetFont("Fonts\\ARIALN.TTF", 10, "")
    suggestionText:SetPoint("TOPLEFT", UI_CONFIG.INNER_PADDING, -UI_CONFIG.INNER_PADDING)
    suggestionText:SetPoint("BOTTOMRIGHT", -UI_CONFIG.INNER_PADDING, UI_CONFIG.INNER_PADDING)
    suggestionText:SetJustifyH("LEFT")
    suggestionText:SetJustifyV("TOP")
    suggestionText:SetTextColor(0.2, 1, 0.3, 1)
    suggestionText:SetSpacing(1)
    
    return suggestionFrame, suggestionText
end

-- Setup input event handlers
function Terminal.UI:SetupInputHandlers(input, suggestionFrame)
    input:SetScript("OnTextChanged", function(self, isUserInput)
        Terminal.UI:UpdateSuggestions(self:GetText())
    end)
    
    input:SetScript("OnEnterPressed", function(self)
        local text = self:GetText()
        if text ~= "" then
            table.insert(Terminal.UI.commandHistory, text)
            Terminal.UI.historyIndex = 0
            Terminal.CommandHandler:Execute(text)
            self:SetText("")
            Terminal.UI:HideSuggestions()
        end
    end)
    
    input:SetScript("OnEscapePressed", function(self)
        self:ClearFocus()
        Terminal.UI.frame:Hide()
    end)
    
    input:SetScript("OnTabPressed", function(self)
        Terminal.UI:CompleteFirstSuggestion()
    end)
    
    -- Arrow keys for navigation
    input:SetScript("OnKeyDown", function(self, key)
        if key == "UP" then
            Terminal.UI:HandleArrowUp()
        elseif key == "DOWN" then
            Terminal.UI:HandleArrowDown()
        end
    end)
end

-- Handle arrow up key
function Terminal.UI:HandleArrowUp()
    if Terminal.UI.suggestionFrame and Terminal.UI.suggestionFrame:IsShown() then
        Terminal.UI:NavigateSuggestions(-1)
    else
        Terminal.UI:NavigateHistoryUp()
    end
end

-- Handle arrow down key
function Terminal.UI:HandleArrowDown()
    if Terminal.UI.suggestionFrame and Terminal.UI.suggestionFrame:IsShown() then
        Terminal.UI:NavigateSuggestions(1)
    else
        Terminal.UI:NavigateHistoryDown()
    end
end

-- Navigate command history up
function Terminal.UI:NavigateHistoryUp()
    local historySize = #Terminal.UI.commandHistory
    if historySize > 0 then
        if Terminal.UI.historyIndex == 0 then
            Terminal.UI.historyIndex = historySize
        else
            Terminal.UI.historyIndex = math.max(1, Terminal.UI.historyIndex - 1)
        end
        Terminal.UI.input:SetText(Terminal.UI.commandHistory[Terminal.UI.historyIndex])
        Terminal.UI.input:SetCursorPosition(#Terminal.UI.input:GetText())
    end
end

-- Navigate command history down
function Terminal.UI:NavigateHistoryDown()
    local historySize = #Terminal.UI.commandHistory
    if historySize > 0 and Terminal.UI.historyIndex > 0 then
        Terminal.UI.historyIndex = Terminal.UI.historyIndex + 1
        if Terminal.UI.historyIndex > historySize then
            Terminal.UI.historyIndex = 0
            Terminal.UI.input:SetText("")
        else
            Terminal.UI.input:SetText(Terminal.UI.commandHistory[Terminal.UI.historyIndex])
            Terminal.UI.input:SetCursorPosition(#Terminal.UI.input:GetText())
        end
    end
end

-- Store UI references
function Terminal.UI:StoreReferences(frame, outputText, scrollFrame, input, suggestionFrame, suggestionText)
    Terminal.UI.frame = frame
    Terminal.UI.outputText = outputText
    Terminal.UI.scrollFrame = scrollFrame
    Terminal.UI.input = input
    Terminal.UI.suggestionFrame = suggestionFrame
    Terminal.UI.suggestionText = suggestionText
    Terminal.UI.currentSuggestions = {}
    Terminal.UI.selectedSuggestion = 0
end

-- Update suggestions based on input
function Terminal.UI:UpdateSuggestions(text)
    if not text or text == "" then
        Terminal.UI:HideSuggestions()
        return
    end
    
    if Terminal.Autocomplete then
        local suggestions = Terminal.Autocomplete:GetSuggestions(text)
        if suggestions and #suggestions > 0 then
            Terminal.UI.currentSuggestions = suggestions
            Terminal.UI.selectedSuggestion = 1
            Terminal.UI:ShowSuggestions()
        else
            Terminal.UI:HideSuggestions()
        end
    end
end

-- Show suggestions
function Terminal.UI:ShowSuggestions()
    if not Terminal.UI.suggestionFrame or 
       not Terminal.UI.currentSuggestions or 
       #Terminal.UI.currentSuggestions == 0 then
        return
    end
    
    local lines = {}
    for i, suggestion in ipairs(Terminal.UI.currentSuggestions) do
        local prefix = (i == Terminal.UI.selectedSuggestion) and "> " or "  "
        local color = (i == Terminal.UI.selectedSuggestion) and "|cff33ff55" or "|cff22cc44"
        table.insert(lines, color .. prefix .. suggestion.text .. "|r")
    end
    
    Terminal.UI.suggestionText:SetText(table.concat(lines, "\n"))
    Terminal.UI.suggestionFrame:Show()
end

-- Hide suggestions
function Terminal.UI:HideSuggestions()
    if Terminal.UI.suggestionFrame then
        Terminal.UI.suggestionFrame:Hide()
    end
    Terminal.UI.currentSuggestions = {}
    Terminal.UI.selectedSuggestion = 0
end

-- Navigate suggestions
function Terminal.UI:NavigateSuggestions(direction)
    if not Terminal.UI.currentSuggestions or #Terminal.UI.currentSuggestions == 0 then
        return
    end
    
    Terminal.UI.selectedSuggestion = Terminal.UI.selectedSuggestion + direction
    
    if Terminal.UI.selectedSuggestion < 1 then
        Terminal.UI.selectedSuggestion = #Terminal.UI.currentSuggestions
    elseif Terminal.UI.selectedSuggestion > #Terminal.UI.currentSuggestions then
        Terminal.UI.selectedSuggestion = 1
    end
    
    Terminal.UI:ShowSuggestions()
end

-- Complete first/selected suggestion
function Terminal.UI:CompleteFirstSuggestion()
    if not Terminal.UI.currentSuggestions or #Terminal.UI.currentSuggestions == 0 then
        return
    end
    
    local suggestion = Terminal.UI.currentSuggestions[Terminal.UI.selectedSuggestion] or Terminal.UI.currentSuggestions[1]
    if suggestion and Terminal.UI.input then
        Terminal.UI.input:SetText(suggestion.fullCommand .. " ")
        Terminal.UI.input:SetCursorPosition(#Terminal.UI.input:GetText())
        Terminal.UI:HideSuggestions()
    end
end

-- Update suggestion highlight (called by Autocomplete)
function Terminal.UI:UpdateSuggestionHighlight()
    Terminal.UI:ShowSuggestions()
end

-- Add text to output
function Terminal.UI:AddOutput(text, color)
    if not Terminal.UI.outputText then
        return
    end
    
    color = color or {0, 1, 0}
    local currentText = Terminal.UI.outputText:GetText() or ""
    local newText = currentText .. (currentText ~= "" and "\n" or "") .. 
                    string.format("|cff%02x%02x%02x%s|r", 
                    color[1] * 255, color[2] * 255, color[3] * 255, text)
    Terminal.UI.outputText:SetText(newText)
    
    -- Auto-resize output frame
    local height = Terminal.UI.outputText:GetStringHeight() + 8
    Terminal.UI.scrollFrame:GetScrollChild():SetHeight(math.max(height, Terminal.UI.scrollFrame:GetHeight()))
    
    -- Scroll to bottom
    C_Timer.After(0.01, function()
        if Terminal.UI.scrollFrame then
            Terminal.UI.scrollFrame:SetVerticalScroll(Terminal.UI.scrollFrame:GetVerticalScrollRange())
        end
    end)
end

-- Clear output
function Terminal.UI:ClearOutput()
    if Terminal.UI.outputText then
        Terminal.UI.outputText:SetText("")
        Terminal.UI.scrollFrame:GetScrollChild():SetHeight(1)
    end
end

-- Focus input
function Terminal.UI:FocusInput()
    if Terminal.UI.input then
        Terminal.UI.input:SetFocus()
    end
end

-- Initialize UI
function Terminal.UI:Initialize()
    if not Terminal.UI.frame then
        Terminal.UI:Create()
    end
end
