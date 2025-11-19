-- TowerResultUI.lua
-- Handles tower floor clear/defeat popup UI

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Wait for RemoteEvents
local towerResultEvent = ReplicatedStorage:WaitForChild("TowerResult", 10)
local continueTowerEvent = ReplicatedStorage:WaitForChild("ContinueTower", 10)
local exitTowerEvent = ReplicatedStorage:WaitForChild("ExitTower", 10)

if not towerResultEvent or not continueTowerEvent or not exitTowerEvent then
	warn("TowerResultUI: RemoteEvents not found!")
	return
end

-- Create UI
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "TowerResultUI"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

-- Main frame
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 400, 0, 300)
mainFrame.Position = UDim2.new(0.5, -200, 0.5, -150)
mainFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
mainFrame.BorderSizePixel = 2
mainFrame.BorderColor3 = Color3.fromRGB(100, 100, 100)
mainFrame.Visible = false
mainFrame.Parent = screenGui

-- Title
local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "TitleLabel"
titleLabel.Size = UDim2.new(1, 0, 0, 50)
titleLabel.Position = UDim2.new(0, 0, 0, 0)
titleLabel.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
titleLabel.BorderSizePixel = 0
titleLabel.Text = "Floor Cleared!"
titleLabel.TextColor3 = Color3.new(1, 1, 1)
titleLabel.TextSize = 28
titleLabel.Font = Enum.Font.GothamBold
titleLabel.Parent = mainFrame

-- Floor label
local floorLabel = Instance.new("TextLabel")
floorLabel.Name = "FloorLabel"
floorLabel.Size = UDim2.new(1, -20, 0, 30)
floorLabel.Position = UDim2.new(0, 10, 0, 55)
floorLabel.BackgroundTransparency = 1
floorLabel.Text = "Floor 1"
floorLabel.TextColor3 = Color3.new(0.8, 0.8, 0.8)
floorLabel.TextSize = 20
floorLabel.Font = Enum.Font.Gotham
floorLabel.TextXAlignment = Enum.TextXAlignment.Left
floorLabel.Parent = mainFrame

-- Rewards label
local rewardsLabel = Instance.new("TextLabel")
rewardsLabel.Name = "RewardsLabel"
rewardsLabel.Size = UDim2.new(1, -20, 0, 60)
rewardsLabel.Position = UDim2.new(0, 10, 0, 90)
rewardsLabel.BackgroundTransparency = 1
rewardsLabel.Text = "Rewards:\nCoins: 0\nEquipment: None"
rewardsLabel.TextColor3 = Color3.new(1, 1, 1)
rewardsLabel.TextSize = 18
rewardsLabel.Font = Enum.Font.Gotham
rewardsLabel.TextXAlignment = Enum.TextXAlignment.Left
rewardsLabel.TextYAlignment = Enum.TextYAlignment.Top
rewardsLabel.TextWrapped = true
rewardsLabel.Parent = mainFrame

-- Continue button
local continueButton = Instance.new("TextButton")
continueButton.Name = "ContinueButton"
continueButton.Size = UDim2.new(0, 150, 0, 40)
continueButton.Position = UDim2.new(0.5, -160, 1, -60)
continueButton.BackgroundColor3 = Color3.fromRGB(0, 150, 0)
continueButton.BorderSizePixel = 0
continueButton.Text = "Continue"
continueButton.TextColor3 = Color3.new(1, 1, 1)
continueButton.TextSize = 20
continueButton.Font = Enum.Font.GothamBold
continueButton.Parent = mainFrame

-- Exit button
local exitButton = Instance.new("TextButton")
exitButton.Name = "ExitButton"
exitButton.Size = UDim2.new(0, 150, 0, 40)
exitButton.Position = UDim2.new(0.5, 10, 1, -60)
exitButton.BackgroundColor3 = Color3.fromRGB(150, 0, 0)
exitButton.BorderSizePixel = 0
exitButton.Text = "Exit"
exitButton.TextColor3 = Color3.new(1, 1, 1)
exitButton.TextSize = 20
exitButton.Font = Enum.Font.GothamBold
exitButton.Parent = mainFrame

-- Button hover effects
local function setupButtonHover(button, hoverColor, normalColor)
	button.MouseEnter:Connect(function()
		local tween = TweenService:Create(button, TweenInfo.new(0.2), {BackgroundColor3 = hoverColor})
		tween:Play()
	end)
	button.MouseLeave:Connect(function()
		local tween = TweenService:Create(button, TweenInfo.new(0.2), {BackgroundColor3 = normalColor})
		tween:Play()
	end)
end

setupButtonHover(continueButton, Color3.fromRGB(0, 200, 0), Color3.fromRGB(0, 150, 0))
setupButtonHover(exitButton, Color3.fromRGB(200, 0, 0), Color3.fromRGB(150, 0, 0))

-- Show popup function
local function showPopup(resultType, floorNumber, reward, equipmentReward)
	-- Update title based on result
	if resultType == "FloorCleared" then
		titleLabel.Text = "Floor Cleared!"
		titleLabel.BackgroundColor3 = Color3.fromRGB(0, 100, 0)
		continueButton.Visible = true
	elseif resultType == "Defeated" then
		titleLabel.Text = "Defeated!"
		titleLabel.BackgroundColor3 = Color3.fromRGB(100, 0, 0)
		continueButton.Visible = false
	end
	
	-- Update floor label
	floorLabel.Text = "Floor " .. floorNumber
	
	-- Update rewards
	local rewardsText = "Rewards:\nCoins: " .. reward
	if equipmentReward then
		rewardsText = rewardsText .. "\nEquipment: " .. equipmentReward.name .. " (" .. equipmentReward.rarity .. ")"
	else
		rewardsText = rewardsText .. "\nEquipment: None"
	end
	rewardsLabel.Text = rewardsText
	
	-- Show popup with animation
	mainFrame.Visible = true
	mainFrame.Size = UDim2.new(0, 0, 0, 0)
	local tween = TweenService:Create(mainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = UDim2.new(0, 400, 0, 300)
	})
	tween:Play()
end

-- Hide popup function
local function hidePopup()
	local tween = TweenService:Create(mainFrame, TweenInfo.new(0.2), {
		Size = UDim2.new(0, 0, 0, 0)
	})
	tween:Play()
	tween.Completed:Wait()
	mainFrame.Visible = false
end

-- Button click handlers
continueButton.MouseButton1Click:Connect(function()
	continueTowerEvent:FireServer()
	hidePopup()
end)

exitButton.MouseButton1Click:Connect(function()
	exitTowerEvent:FireServer()
	hidePopup()
end)

-- Listen for tower results
towerResultEvent.OnClientEvent:Connect(function(resultType, floorNumber, reward, equipmentReward)
	showPopup(resultType, floorNumber, reward, equipmentReward)
end)

