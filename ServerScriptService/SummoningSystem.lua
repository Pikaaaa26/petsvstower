-- SummoningSystem.lua
-- Handles pet summoning/pulling system

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")

-- Cache module references
local Modules = ReplicatedStorage:WaitForChild("Modules")
local PetData = require(Modules:WaitForChild("PetData"))
local DataManager = require(Modules:WaitForChild("DataManager"))
local NotificationSystem = require(ServerScriptService:WaitForChild("NotificationSystem"))

local SummoningSystem = {}

-- Pull cost (now uses Pet Permits instead of coins)
SummoningSystem.PULL_COST = 1 -- 1 Pet Permit per pull

-- RemoteEvents (create at top level so clients can access them)
local summonEvent = ReplicatedStorage:FindFirstChild("SummonPet")
if not summonEvent then
	summonEvent = Instance.new("RemoteEvent")
summonEvent.Name = "SummonPet"
summonEvent.Parent = ReplicatedStorage
end

local summonResultEvent = ReplicatedStorage:FindFirstChild("SummonResult")
if not summonResultEvent then
	summonResultEvent = Instance.new("RemoteEvent")
	summonResultEvent.Name = "SummonResult"
	summonResultEvent.Parent = ReplicatedStorage
end

-- Handle summon request
summonEvent.OnServerEvent:Connect(function(player)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Check if player has enough Pet Permits
	if (data.petPermits or 0) < SummoningSystem.PULL_COST then
		NotificationSystem.Error(player, "Not enough Pet Permits! Need " .. SummoningSystem.PULL_COST .. " Pet Permit(s).")
		return
	end
	
	-- Check pet inventory limit
	local maxPetInventory = data.maxPetInventory or 50
	if #data.pets >= maxPetInventory then
		NotificationSystem.Error(player, "Pet inventory is full! (" .. maxPetInventory .. " pets max)")
		return
	end
	
	-- Deduct Pet Permits
	data.petPermits = (data.petPermits or 0) - SummoningSystem.PULL_COST
	
	-- Get random pet
	local petTemplate = PetData.GetRandomPet()
	
	-- Generate pet instance
	local petInstance = {
		id = HttpService:GenerateGUID(false),
		name = petTemplate.name,
		rarity = petTemplate.rarity,
		level = 1,
		baseStats = {},
		equipment = {},
		ascensionLevel = 0, -- No ascension initially
		skillLevel = 1 -- Skill level starts at 1
	}
	
	-- Add random stat variation (±10%) to base stats
	for stat, value in pairs(petTemplate.baseStats) do
		local variation = math.random(-10, 10) / 100
		petInstance.baseStats[stat] = math.floor(value * (1 + variation))
	end
	
	-- Store original base stats (before any ascension)
	petInstance.originalBaseStats = {}
	for stat, value in pairs(petInstance.baseStats) do
		petInstance.originalBaseStats[stat] = value
	end
	
	-- Add to player's pets
	table.insert(data.pets, petInstance)
	
	-- Save data (UpdateData for immediate UI, RequestSave for throttled persistence)
	dataModule.UpdateData(data)
	DataManager.RequestSave(player)
	
	-- Push Pet Permit update to client
	DataManager.PushPetPermitUpdate(player, data.petPermits or 0)
	
	-- Note: Pet is NOT automatically spawned - player must deploy it to barn
	-- This allows players to manage their deployment slots
	
	-- Fire client event to show summon result
	summonResultEvent:FireClient(player, petInstance)
end)

return SummoningSystem

