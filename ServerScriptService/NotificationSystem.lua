-- NotificationSystem.lua
-- Simple notification system for player feedback

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local NotificationSystem = {}

-- RemoteEvent for notifications (use FindFirstChild to avoid duplicates)
local notificationEvent = ReplicatedStorage:FindFirstChild("Notification")
if not notificationEvent then
	notificationEvent = Instance.new("RemoteEvent")
	notificationEvent.Name = "Notification"
	notificationEvent.Parent = ReplicatedStorage
end

-- Send notification to player
function NotificationSystem.Notify(player, message, notificationType)
	-- notificationType: "Success", "Error", "Info", "Warning"
	notificationType = notificationType or "Info"
	notificationEvent:FireClient(player, message, notificationType)
end

-- Helper functions
function NotificationSystem.Success(player, message)
	NotificationSystem.Notify(player, message, "Success")
end

function NotificationSystem.Error(player, message)
	NotificationSystem.Notify(player, message, "Error")
end

function NotificationSystem.Info(player, message)
	NotificationSystem.Notify(player, message, "Info")
end

function NotificationSystem.Warning(player, message)
	NotificationSystem.Notify(player, message, "Warning")
end

return NotificationSystem


