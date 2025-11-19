-- NotificationUI.lua
-- Client-side notification display

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Wait for RemoteEvent with timeout (server creates this)
local notificationEvent = ReplicatedStorage:WaitForChild("Notification", 10)

if not notificationEvent then
	warn("Notification RemoteEvent not found! Make sure NotificationSystem.lua is running on the server.")
	return
end

-- Create UI ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "NotificationUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- Notification colors
local colors = {
	Success = Color3.new(0.2, 0.8, 0.2),
	Error = Color3.new(0.8, 0.2, 0.2),
	Info = Color3.new(0.2, 0.6, 0.8),
	Warning = Color3.new(0.8, 0.6, 0.2)
}

-- Create notification (smaller and near top)
local function ShowNotification(message, notificationType)
	local notificationFrame = Instance.new("Frame")
	notificationFrame.Name = "Notification"
	notificationFrame.Size = UDim2.new(0, 250, 0, 45)
	notificationFrame.Position = UDim2.new(0.5, -125, 0, -55)
	notificationFrame.BackgroundColor3 = colors[notificationType] or colors.Info
	notificationFrame.BorderSizePixel = 0
	notificationFrame.Parent = screenGui
	
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 5)
	corner.Parent = notificationFrame
	
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -16, 1, -8)
	label.Position = UDim2.new(0, 8, 0, 4)
	label.BackgroundTransparency = 1
	label.Text = message
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextSize = 13
	label.Font = Enum.Font.Gotham
	label.TextWrapped = true
	label.Parent = notificationFrame
	
	-- Animate in (closer to top: y = 10)
	local tweenIn = TweenService:Create(
		notificationFrame,
		TweenInfo.new(0.3, Enum.EasingStyle.Back),
		{Position = UDim2.new(0.5, -125, 0, 10)}
	)
	tweenIn:Play()
	
	-- Wait and animate out
	task.wait(3)
	
	local tweenOut = TweenService:Create(
		notificationFrame,
		TweenInfo.new(0.3, Enum.EasingStyle.Back),
		{Position = UDim2.new(0.5, -125, 0, -55), Transparency = 1}
	)
	tweenOut:Play()
	
	tweenOut.Completed:Wait()
	notificationFrame:Destroy()
end

-- Handle notification event
notificationEvent.OnClientEvent:Connect(function(message, notificationType)
	ShowNotification(message, notificationType)
end)


