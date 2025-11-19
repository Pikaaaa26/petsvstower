-- SummoningUI.lua
-- Client-side UI for pet summoning

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Wait for RemoteEvents with timeout (server creates these)
local summonEvent = ReplicatedStorage:WaitForChild("SummonPet", 10)
local summonResultEvent = ReplicatedStorage:WaitForChild("SummonResult", 10)

if not summonEvent then
	warn("SummonPet RemoteEvent not found! Make sure SummoningSystem.lua is running on the server.")
	return
end

if not summonResultEvent then
	warn("SummonResult RemoteEvent not found! Make sure SummoningSystem.lua is running on the server.")
	return
end

-- Create UI ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SummoningUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- Main frame (hidden by default)
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 500, 0, 400)
mainFrame.Position = UDim2.new(0.5, -250, 0.5, -200)
mainFrame.BackgroundColor3 = Color3.new(0.2, 0.2, 0.2)
mainFrame.BorderSizePixel = 0
mainFrame.Visible = false
mainFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = mainFrame

-- Title
local title = Instance.new("TextLabel")
title.Name = "Title"
title.Size = UDim2.new(1, 0, 0, 60)
title.Position = UDim2.new(0, 0, 0, 0)
title.BackgroundColor3 = Color3.new(0.3, 0.3, 0.3)
title.BorderSizePixel = 0
title.Text = "Pet Summoning"
title.TextColor3 = Color3.new(1, 1, 1)
title.TextSize = 28
title.Font = Enum.Font.GothamBold
title.Parent = mainFrame

local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 10)
titleCorner.Parent = title

-- Close button
local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.Size = UDim2.new(0, 40, 0, 40)
closeButton.Position = UDim2.new(1, -45, 0, 10)
closeButton.BackgroundColor3 = Color3.new(0.8, 0.2, 0.2)
closeButton.BorderSizePixel = 0
closeButton.Text = "X"
closeButton.TextColor3 = Color3.new(1, 1, 1)
closeButton.TextSize = 20
closeButton.Font = Enum.Font.GothamBold
closeButton.Parent = mainFrame

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 5)
closeCorner.Parent = closeButton

closeButton.MouseButton1Click:Connect(function()
	mainFrame.Visible = false
end)

-- Summon button
local summonButton = Instance.new("TextButton")
summonButton.Name = "SummonButton"
summonButton.Size = UDim2.new(0, 300, 0, 80)
summonButton.Position = UDim2.new(0.5, -150, 0.5, -40)
summonButton.BackgroundColor3 = Color3.new(0.2, 0.6, 0.8)
summonButton.BorderSizePixel = 0
	summonButton.Text = "Summon Pet (1 Pet Permit)"
summonButton.TextColor3 = Color3.new(1, 1, 1)
summonButton.TextSize = 24
summonButton.Font = Enum.Font.GothamBold
summonButton.Parent = mainFrame

local summonCorner = Instance.new("UICorner")
summonCorner.CornerRadius = UDim.new(0, 10)
summonCorner.Parent = summonButton

-- Result display
local resultFrame = Instance.new("Frame")
resultFrame.Name = "ResultFrame"
resultFrame.Size = UDim2.new(1, -40, 0, 150)
resultFrame.Position = UDim2.new(0, 20, 0, 80)
resultFrame.BackgroundColor3 = Color3.new(0.15, 0.15, 0.15)
resultFrame.BorderSizePixel = 0
resultFrame.Visible = false
resultFrame.Parent = mainFrame

local resultCorner = Instance.new("UICorner")
resultCorner.CornerRadius = UDim.new(0, 5)
resultCorner.Parent = resultFrame

local resultLabel = Instance.new("TextLabel")
resultLabel.Name = "ResultLabel"
resultLabel.Size = UDim2.new(1, -20, 1, -20)
resultLabel.Position = UDim2.new(0, 10, 0, 10)
resultLabel.BackgroundTransparency = 1
resultLabel.Text = ""
resultLabel.TextColor3 = Color3.new(1, 1, 1)
resultLabel.TextSize = 18
resultLabel.Font = Enum.Font.Gotham
resultLabel.TextWrapped = true
resultLabel.Parent = resultFrame

-- Summon button click
summonButton.MouseButton1Click:Connect(function()
	summonEvent:FireServer()
	
	-- Disable button temporarily
	summonButton.Active = false
	summonButton.BackgroundColor3 = Color3.new(0.3, 0.3, 0.3)
	
	-- Re-enable after delay
	task.wait(1)
	summonButton.Active = true
	summonButton.BackgroundColor3 = Color3.new(0.2, 0.6, 0.8)
end)

-- Handle summon result
summonResultEvent.OnClientEvent:Connect(function(petData)
	resultFrame.Visible = true
	
	local rarityColors = {
		Common = Color3.new(0.7, 0.7, 0.7),
		Rare = Color3.new(0.2, 0.6, 1),
		Epic = Color3.new(0.6, 0.2, 1),
		Legendary = Color3.new(1, 0.8, 0.2)
	}
	
	local color = rarityColors[petData.rarity] or Color3.new(1, 1, 1)
	
	resultLabel.Text = string.format(
		"You summoned: %s\nRarity: %s",
		petData.name,
		petData.rarity
	)
	resultLabel.TextColor3 = color
	
	-- Animate result
	local tween = TweenService:Create(
		resultFrame,
		TweenInfo.new(0.5, Enum.EasingStyle.Elastic),
		{Size = UDim2.new(1, -40, 0, 150)}
	)
	tween:Play()
	
	-- Hide after 5 seconds
	task.wait(5)
	resultFrame.Visible = false
end)

local openUIEvent = ReplicatedStorage:WaitForChild("OpenSummoningUI", 10)
if openUIEvent then
	openUIEvent.OnClientEvent:Connect(function()
		mainFrame.Visible = true
	end)
else
	warn("OpenSummoningUI RemoteEvent not found; summoning prompt will not open UI.")
end


