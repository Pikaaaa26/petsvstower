-- DebugUI.lua
-- Debug UI for development/testing

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- RemoteEvents / RemoteFunctions (must be created on the server in DebugSystem)
local debugShowTargetsEvent = ReplicatedStorage:WaitForChild("DebugShowTargets", 10)
local debugPullPetEvent = ReplicatedStorage:WaitForChild("DebugPullPet", 10)
local debugSetCurrencyEvent = ReplicatedStorage:WaitForChild("DebugSetCurrency", 10)
local debugGetPetListEvent = ReplicatedStorage:WaitForChild("DebugGetPetList", 10)
local debugResetPlayerEvent = ReplicatedStorage:WaitForChild("DebugResetPlayerData", 10)

if not debugShowTargetsEvent or not debugPullPetEvent or not debugSetCurrencyEvent or not debugGetPetListEvent or not debugResetPlayerEvent then
	warn("DebugUI: One or more debug RemoteEvents/RemoteFunctions are missing. Debug UI will be disabled.")
	return
end

-- Create ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "DebugUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.DisplayOrder = 100 -- Ensure debug UI is on top
screenGui.Enabled = false
screenGui.Parent = playerGui

-- Main Frame
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 400, 0, 600)
mainFrame.Position = UDim2.new(1, -420, 0.5, -300)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = mainFrame

-- Title
local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "TitleLabel"
titleLabel.Size = UDim2.new(1, 0, 0, 40)
titleLabel.Position = UDim2.new(0, 0, 0, 0)
titleLabel.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
titleLabel.TextColor3 = Color3.new(1, 1, 1)
titleLabel.TextSize = 20
titleLabel.Font = Enum.Font.GothamBold
titleLabel.Text = "🔧 Debug Menu"
titleLabel.Parent = mainFrame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 8)
titleCorner.Parent = titleLabel

-- Close Button
local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.Size = UDim2.new(0, 30, 0, 30)
closeButton.Position = UDim2.new(1, -35, 0, 5)
closeButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
closeButton.TextColor3 = Color3.new(1, 1, 1)
closeButton.TextSize = 18
closeButton.Font = Enum.Font.GothamBold
closeButton.Text = "X"
closeButton.Parent = titleLabel

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 4)
closeCorner.Parent = closeButton

-- Scroll Frame for content
local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Name = "ScrollFrame"
scrollFrame.Size = UDim2.new(1, -20, 1, -50)
scrollFrame.Position = UDim2.new(0, 10, 0, 50)
scrollFrame.BackgroundTransparency = 1
scrollFrame.BorderSizePixel = 0
scrollFrame.ScrollBarThickness = 6
scrollFrame.Parent = mainFrame

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 10)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = scrollFrame

-- Section 1: Target Lines
local targetSection = Instance.new("Frame")
targetSection.Name = "TargetSection"
targetSection.Size = UDim2.new(1, 0, 0, 80)
targetSection.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
targetSection.BorderSizePixel = 0
targetSection.LayoutOrder = 1
targetSection.Parent = scrollFrame

local targetCorner = Instance.new("UICorner")
targetCorner.CornerRadius = UDim.new(0, 6)
targetCorner.Parent = targetSection

local targetLabel = Instance.new("TextLabel")
targetLabel.Name = "TargetLabel"
targetLabel.Size = UDim2.new(1, -20, 0, 30)
targetLabel.Position = UDim2.new(0, 10, 0, 5)
targetLabel.BackgroundTransparency = 1
targetLabel.TextColor3 = Color3.new(1, 1, 1)
targetLabel.TextSize = 16
targetLabel.Font = Enum.Font.GothamBold
targetLabel.Text = "Target Visualization"
targetLabel.TextXAlignment = Enum.TextXAlignment.Left
targetLabel.Parent = targetSection

local targetToggle = Instance.new("TextButton")
targetToggle.Name = "TargetToggle"
targetToggle.Size = UDim2.new(1, -20, 0, 35)
targetToggle.Position = UDim2.new(0, 10, 0, 35)
targetToggle.BackgroundColor3 = Color3.fromRGB(100, 100, 100)
targetToggle.TextColor3 = Color3.new(1, 1, 1)
targetToggle.TextSize = 14
targetToggle.Font = Enum.Font.Gotham
targetToggle.Text = "Show Target Lines: OFF"
targetToggle.Parent = targetSection

local targetToggleCorner = Instance.new("UICorner")
targetToggleCorner.CornerRadius = UDim.new(0, 4)
targetToggleCorner.Parent = targetToggle

local targetLinesEnabled = false
targetToggle.MouseButton1Click:Connect(function()
	targetLinesEnabled = not targetLinesEnabled
	targetToggle.Text = "Show Target Lines: " .. (targetLinesEnabled and "ON" or "OFF")
	targetToggle.BackgroundColor3 = targetLinesEnabled and Color3.fromRGB(0, 150, 0) or Color3.fromRGB(100, 100, 100)
	debugShowTargetsEvent:FireServer(targetLinesEnabled)
end)

-- Section 2: Pull Pet
local pullSection = Instance.new("Frame")
pullSection.Name = "PullSection"
pullSection.Size = UDim2.new(1, 0, 0, 200)
pullSection.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
pullSection.BorderSizePixel = 0
pullSection.LayoutOrder = 2
pullSection.Parent = scrollFrame

local pullCorner = Instance.new("UICorner")
pullCorner.CornerRadius = UDim.new(0, 6)
pullCorner.Parent = pullSection

local pullLabel = Instance.new("TextLabel")
pullLabel.Name = "PullLabel"
pullLabel.Size = UDim2.new(1, -20, 0, 30)
pullLabel.Position = UDim2.new(0, 10, 0, 5)
pullLabel.BackgroundTransparency = 1
pullLabel.TextColor3 = Color3.new(1, 1, 1)
pullLabel.TextSize = 16
pullLabel.Font = Enum.Font.GothamBold
pullLabel.Text = "Pull Pet"
pullLabel.TextXAlignment = Enum.TextXAlignment.Left
pullLabel.Parent = pullSection

local petDropdown = Instance.new("TextButton")
petDropdown.Name = "PetDropdown"
petDropdown.Size = UDim2.new(1, -20, 0, 35)
petDropdown.Position = UDim2.new(0, 10, 0, 35)
petDropdown.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
petDropdown.TextColor3 = Color3.new(1, 1, 1)
petDropdown.TextSize = 14
petDropdown.Font = Enum.Font.Gotham
petDropdown.Text = "Select Pet..."
petDropdown.Parent = pullSection

local petDropdownCorner = Instance.new("UICorner")
petDropdownCorner.CornerRadius = UDim.new(0, 4)
petDropdownCorner.Parent = petDropdown

local pullButton = Instance.new("TextButton")
pullButton.Name = "PullButton"
pullButton.Size = UDim2.new(1, -20, 0, 35)
pullButton.Position = UDim2.new(0, 10, 0, 75)
pullButton.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
pullButton.TextColor3 = Color3.new(1, 1, 1)
pullButton.TextSize = 14
pullButton.Font = Enum.Font.GothamBold
pullButton.Text = "Pull Selected Pet"
pullButton.Parent = pullSection

local pullButtonCorner = Instance.new("UICorner")
pullButtonCorner.CornerRadius = UDim.new(0, 4)
pullButtonCorner.Parent = pullButton

-- Pet selection popup
local petPopup = Instance.new("Frame")
petPopup.Name = "PetPopup"
petPopup.Size = UDim2.new(0, 350, 0, 400)
petPopup.Position = UDim2.new(0.5, -175, 0.5, -200)
petPopup.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
petPopup.BorderSizePixel = 0
petPopup.Visible = false
petPopup.ZIndex = 10
petPopup.Parent = screenGui

local petPopupCorner = Instance.new("UICorner")
petPopupCorner.CornerRadius = UDim.new(0, 8)
petPopupCorner.Parent = petPopup

local petPopupTitle = Instance.new("TextLabel")
petPopupTitle.Name = "Title"
petPopupTitle.Size = UDim2.new(1, 0, 0, 40)
petPopupTitle.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
petPopupTitle.TextColor3 = Color3.new(1, 1, 1)
petPopupTitle.TextSize = 18
petPopupTitle.Font = Enum.Font.GothamBold
petPopupTitle.Text = "Select Pet to Pull"
petPopupTitle.Parent = petPopup

local petPopupClose = Instance.new("TextButton")
petPopupClose.Name = "CloseButton"
petPopupClose.Size = UDim2.new(0, 30, 0, 30)
petPopupClose.Position = UDim2.new(1, -35, 0, 5)
petPopupClose.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
petPopupClose.TextColor3 = Color3.new(1, 1, 1)
petPopupClose.TextSize = 18
petPopupClose.Font = Enum.Font.GothamBold
petPopupClose.Text = "X"
petPopupClose.Parent = petPopupTitle

local petScroll = Instance.new("ScrollingFrame")
petScroll.Name = "PetScroll"
petScroll.Size = UDim2.new(1, -20, 1, -50)
petScroll.Position = UDim2.new(0, 10, 0, 50)
petScroll.BackgroundTransparency = 1
petScroll.BorderSizePixel = 0
petScroll.ScrollBarThickness = 6
petScroll.Parent = petPopup

local petListLayout = Instance.new("UIListLayout")
petListLayout.Padding = UDim.new(0, 5)
petListLayout.SortOrder = Enum.SortOrder.LayoutOrder
petListLayout.Parent = petScroll

local selectedPetName = nil

petDropdown.MouseButton1Click:Connect(function()
	-- Request pet list from server
	local success, petList = pcall(function()
		return debugGetPetListEvent:InvokeServer()
	end)
	
	if success and petList then
		-- Clear existing items
		for _, child in ipairs(petScroll:GetChildren()) do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		
		-- Populate list
		for i, petName in ipairs(petList) do
			local petButton = Instance.new("TextButton")
			petButton.Name = petName
			petButton.Size = UDim2.new(1, 0, 0, 35)
			petButton.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
			petButton.TextColor3 = Color3.new(1, 1, 1)
			petButton.TextSize = 14
			petButton.Font = Enum.Font.Gotham
			petButton.Text = petName
			petButton.LayoutOrder = i
			petButton.Parent = petScroll
			
			local petButtonCorner = Instance.new("UICorner")
			petButtonCorner.CornerRadius = UDim.new(0, 4)
			petButtonCorner.Parent = petButton
			
			petButton.MouseButton1Click:Connect(function()
				selectedPetName = petName
				petDropdown.Text = "Selected: " .. petName
				petPopup.Visible = false
			end)
		end
		
		petPopup.Visible = true
	end
end)

petPopupClose.MouseButton1Click:Connect(function()
	petPopup.Visible = false
end)

pullButton.MouseButton1Click:Connect(function()
	if selectedPetName then
		debugPullPetEvent:FireServer(selectedPetName)
		petDropdown.Text = "Select Pet..."
		selectedPetName = nil
	else
		warn("No pet selected!")
	end
end)

-- Section 3: Currency Editor
local currencySection = Instance.new("Frame")
currencySection.Name = "CurrencySection"
currencySection.Size = UDim2.new(1, 0, 0, 150)
currencySection.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
currencySection.BorderSizePixel = 0
currencySection.LayoutOrder = 3
currencySection.Parent = scrollFrame

local currencyCorner = Instance.new("UICorner")
currencyCorner.CornerRadius = UDim.new(0, 6)
currencyCorner.Parent = currencySection

local currencyLabel = Instance.new("TextLabel")
currencyLabel.Name = "CurrencyLabel"
currencyLabel.Size = UDim2.new(1, -20, 0, 30)
currencyLabel.Position = UDim2.new(0, 10, 0, 5)
currencyLabel.BackgroundTransparency = 1
currencyLabel.TextColor3 = Color3.new(1, 1, 1)
currencyLabel.TextSize = 16
currencyLabel.Font = Enum.Font.GothamBold
currencyLabel.Text = "Currency Editor"
currencyLabel.TextXAlignment = Enum.TextXAlignment.Left
currencyLabel.Parent = currencySection

local currencyInput = Instance.new("TextBox")
currencyInput.Name = "CurrencyInput"
currencyInput.Size = UDim2.new(1, -20, 0, 35)
currencyInput.Position = UDim2.new(0, 10, 0, 35)
currencyInput.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
currencyInput.TextColor3 = Color3.new(1, 1, 1)
currencyInput.TextSize = 14
currencyInput.Font = Enum.Font.Gotham
currencyInput.PlaceholderText = "Enter amount (e.g., 1000 or -500)"
currencyInput.Text = ""
currencyInput.Parent = currencySection

local currencyInputCorner = Instance.new("UICorner")
currencyInputCorner.CornerRadius = UDim.new(0, 4)
currencyInputCorner.Parent = currencyInput

local currencyApplyButton = Instance.new("TextButton")
currencyApplyButton.Name = "CurrencyApplyButton"
currencyApplyButton.Size = UDim2.new(1, -20, 0, 35)
currencyApplyButton.Position = UDim2.new(0, 10, 0, 75)
currencyApplyButton.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
currencyApplyButton.TextColor3 = Color3.new(1, 1, 1)
currencyApplyButton.TextSize = 14
currencyApplyButton.Font = Enum.Font.GothamBold
currencyApplyButton.Text = "Apply Currency Change"
currencyApplyButton.Parent = currencySection

local currencyApplyCorner = Instance.new("UICorner")
currencyApplyCorner.CornerRadius = UDim.new(0, 4)
currencyApplyCorner.Parent = currencyApplyButton

currencyApplyButton.MouseButton1Click:Connect(function()
	local amount = tonumber(currencyInput.Text)
	if amount then
		debugSetCurrencyEvent:FireServer(amount)
		currencyInput.Text = ""
	else
		warn("Invalid amount!")
	end
end)

-- Section 4: Player Reset
local resetSection = Instance.new("Frame")
resetSection.Name = "ResetSection"
resetSection.Size = UDim2.new(1, 0, 0, 90)
resetSection.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
resetSection.BorderSizePixel = 0
resetSection.LayoutOrder = 4
resetSection.Parent = scrollFrame

local resetCorner = Instance.new("UICorner")
resetCorner.CornerRadius = UDim.new(0, 6)
resetCorner.Parent = resetSection

local resetLabel = Instance.new("TextLabel")
resetLabel.Name = "ResetLabel"
resetLabel.Size = UDim2.new(1, -20, 0, 30)
resetLabel.Position = UDim2.new(0, 10, 0, 5)
resetLabel.BackgroundTransparency = 1
resetLabel.TextColor3 = Color3.new(1, 0.8, 0.2)
resetLabel.TextSize = 16
resetLabel.Font = Enum.Font.GothamBold
resetLabel.Text = "Player Reset (DEBUG)"
resetLabel.TextXAlignment = Enum.TextXAlignment.Left
resetLabel.Parent = resetSection

local resetButton = Instance.new("TextButton")
resetButton.Name = "ResetButton"
resetButton.Size = UDim2.new(1, -20, 0, 35)
resetButton.Position = UDim2.new(0, 10, 0, 45)
resetButton.BackgroundColor3 = Color3.fromRGB(160, 60, 60)
resetButton.TextColor3 = Color3.new(1, 1, 1)
resetButton.TextSize = 14
resetButton.Font = Enum.Font.GothamBold
resetButton.Text = "Reset This Player's Progress"
resetButton.Parent = resetSection

local resetButtonCorner = Instance.new("UICorner")
resetButtonCorner.CornerRadius = UDim.new(0, 4)
resetButtonCorner.Parent = resetButton

resetButton.MouseButton1Click:Connect(function()
	debugResetPlayerEvent:FireServer()
end)

-- Update scroll frame size
listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	scrollFrame.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + 20)
end)

-- Toggle UI visibility
closeButton.MouseButton1Click:Connect(function()
	screenGui.Enabled = false
end)

-- Toggle with key (F9)
local UserInputService = game:GetService("UserInputService")
UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then return end
	
	if input.KeyCode == Enum.KeyCode.F9 then
		screenGui.Enabled = not screenGui.Enabled
	end
end)

