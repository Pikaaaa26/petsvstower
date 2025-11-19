-- PullSpawnEffects.lua
-- Client-side handler to play portal effects when pets/enemies spawn

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

local Modules = ReplicatedStorage:WaitForChild("Modules")
local VFXManager = require(Modules:WaitForChild("VFXManager"))

local spawnPullEffectEvent = ReplicatedStorage:WaitForChild("SpawnPullEffect")

-- Map pet rarities to portal visual configs
local rarityVisuals = {
	["Common"] = {
		name = "Common",
		color1 = Color3.fromRGB(180, 180, 180),
		color2 = Color3.fromRGB(220, 220, 220),
		dramLevel = 1,
	},
	["Rare"] = {
		name = "Rare",
		color1 = Color3.fromRGB(80, 170, 255),
		color2 = Color3.fromRGB(140, 210, 255),
		dramLevel = 3,
	},
	["Epic"] = {
		name = "Epic",
		color1 = Color3.fromRGB(170, 90, 255),
		color2 = Color3.fromRGB(220, 160, 255),
		dramLevel = 5,
	},
	["Legendary"] = {
		name = "Legendary",
		color1 = Color3.fromRGB(255, 200, 80),
		color2 = Color3.fromRGB(255, 240, 150),
		dramLevel = 6, -- Divine-like
	},
}

spawnPullEffectEvent.OnClientEvent:Connect(function(rarityName, position)
	local rarityConfig = rarityVisuals[rarityName] or rarityVisuals["Common"]
	if not rarityConfig or not position then
		return
	end

	VFXManager.createPortal(
		rarityConfig,
		position,
		player,
		false, -- not a special "Oh?" moment
		workspace.CurrentCamera and workspace.CurrentCamera.CFrame or nil
	)
end)


