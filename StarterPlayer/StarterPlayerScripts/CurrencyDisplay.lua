-- CurrencyDisplay.lua
-- Displays player currency

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Create UI ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CurrencyDisplay"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- Currency frame (coins)
local currencyFrame = Instance.new("Frame")
currencyFrame.Name = "CurrencyFrame"
currencyFrame.Size = UDim2.new(0, 200, 0, 50)
currencyFrame.Position = UDim2.new(1, -210, 0, 10)
currencyFrame.BackgroundColor3 = Color3.new(0.2, 0.2, 0.2)
currencyFrame.BorderSizePixel = 0
currencyFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 5)
corner.Parent = currencyFrame

-- Currency label (coins)
local currencyLabel = Instance.new("TextLabel")
currencyLabel.Name = "CurrencyLabel"
currencyLabel.Size = UDim2.new(1, -10, 1, -10)
currencyLabel.Position = UDim2.new(0, 5, 0, 5)
currencyLabel.BackgroundTransparency = 1
currencyLabel.Text = "Coins: 1000"
currencyLabel.TextColor3 = Color3.new(1, 1, 0)
currencyLabel.TextSize = 20
currencyLabel.Font = Enum.Font.GothamBold
currencyLabel.TextXAlignment = Enum.TextXAlignment.Left
currencyLabel.Parent = currencyFrame

-- Pet Permit frame
local permitFrame = Instance.new("Frame")
permitFrame.Name = "PetPermitFrame"
permitFrame.Size = UDim2.new(0, 200, 0, 50)
permitFrame.Position = UDim2.new(1, -210, 0, 65)
permitFrame.BackgroundColor3 = Color3.new(0.2, 0.2, 0.2)
permitFrame.BorderSizePixel = 0
permitFrame.Parent = screenGui

local permitCorner = Instance.new("UICorner")
permitCorner.CornerRadius = UDim.new(0, 5)
permitCorner.Parent = permitFrame

-- Pet Permit label
local permitLabel = Instance.new("TextLabel")
permitLabel.Name = "PetPermitLabel"
permitLabel.Size = UDim2.new(1, -10, 1, -10)
permitLabel.Position = UDim2.new(0, 5, 0, 5)
permitLabel.BackgroundTransparency = 1
permitLabel.Text = "Pet Permits: 0"
permitLabel.TextColor3 = Color3.new(0.2, 0.8, 1)
permitLabel.TextSize = 20
permitLabel.Font = Enum.Font.GothamBold
permitLabel.TextXAlignment = Enum.TextXAlignment.Left
permitLabel.Parent = permitFrame

-- Update currency display
local function UpdateCurrency(amount)
	currencyLabel.Text = "Coins: " .. tostring(amount)
end

-- Update Pet Permit display
local function UpdatePetPermits(amount)
	permitLabel.Text = "Pet Permits: " .. tostring(amount)
end

-- RemoteEvent for currency updates (created by server)
local currencyUpdateEvent = ReplicatedStorage:WaitForChild("CurrencyUpdate", 10)
local petPermitUpdateEvent = ReplicatedStorage:WaitForChild("PetPermitUpdate", 10)

if currencyUpdateEvent then
	currencyUpdateEvent.OnClientEvent:Connect(function(amount)
		UpdateCurrency(amount)
	end)
else
	warn("CurrencyUpdate RemoteEvent not found. Currency UI will not update.")
end

if petPermitUpdateEvent then
	petPermitUpdateEvent.OnClientEvent:Connect(function(amount)
		UpdatePetPermits(amount)
	end)
else
	warn("PetPermitUpdate RemoteEvent not found. Pet Permit UI will not update.")
end
