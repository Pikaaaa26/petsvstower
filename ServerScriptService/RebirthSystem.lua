-- RebirthSystem.lua
-- Handles player rebirth and pet ascension system

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

-- Cache module references
local Modules = ReplicatedStorage:WaitForChild("Modules")
local DataManager = require(Modules:WaitForChild("DataManager"))
local NotificationSystem = require(ServerScriptService:WaitForChild("NotificationSystem"))
local PetManager = require(ServerScriptService:WaitForChild("PetManager"))
local BarnSystem = require(ServerScriptService:WaitForChild("BarnSystem"))
local StatCalculator = require(Modules:WaitForChild("StatCalculator"))

local RebirthSystem = {}

-- RemoteEvents
local rebirthEvent = Instance.new("RemoteEvent")
rebirthEvent.Name = "Rebirth"
rebirthEvent.Parent = ReplicatedStorage

local ascendPetEvent = Instance.new("RemoteEvent")
ascendPetEvent.Name = "AscendPet"
ascendPetEvent.Parent = ReplicatedStorage

-- Perform rebirth
rebirthEvent.OnServerEvent:Connect(function(player)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Confirm rebirth (you might want to add a confirmation dialog)
	-- For now, we'll proceed directly
	
	-- Retrieve all deployed pets first
	local deployedPets = data.deployedPets or {}
	for _, petId in ipairs(deployedPets) do
		-- Remove from deployed list (pets will be retrieved)
		-- The actual model removal is handled by retrieving
	end
	
	-- Reset barn level to 1
	data.barnLevel = 1
	data.deployedPets = {} -- Clear deployed pets
	
	-- Increment rebirth level
	data.rebirthLevel = (data.rebirthLevel or 0) + 1
	
	-- Clear tower team
	data.towerTeam = {}
	
	-- NOTE: Tower progress (highestTowerFloor) is NOT reset
	
	-- Update data
	dataModule.UpdateData(data)
	DataManager.SaveData(player, data)
	
	-- Remove all spawned pets
	PetManager.RemovePlayerPets(player)
	
	NotificationSystem.Success(player, "Rebirth complete! You are now at Rebirth Level " .. data.rebirthLevel .. ". Your pets can now ascend up to level " .. data.rebirthLevel .. "!")
end)

	-- Ascend a pet
ascendPetEvent.OnServerEvent:Connect(function(player, petId)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Check rebirth level
	local rebirthLevel = data.rebirthLevel or 0
	if rebirthLevel == 0 then
		NotificationSystem.Error(player, "You must rebirth at least once before ascending pets!")
		return
	end
	
	-- Find pet
	local petData = nil
	for _, pet in ipairs(data.pets) do
		if pet.id == petId then
			petData = pet
			break
		end
	end
	
	if not petData then
		NotificationSystem.Error(player, "Pet not found!")
		return
	end
	
	-- Get pet's current ascension level
	local petAscensionLevel = petData.ascensionLevel or 0
	
	-- Check if pet can ascend further
	if petAscensionLevel >= rebirthLevel then
		NotificationSystem.Error(player, "Pet cannot ascend beyond your rebirth level (" .. rebirthLevel .. ")!")
		return
	end
	
	-- Store original base stats on first ascension (if not already stored)
	if not petData.originalBaseStats then
		-- Store a copy of the original base stats
		petData.originalBaseStats = {}
		for stat, value in pairs(petData.baseStats or {}) do
			petData.originalBaseStats[stat] = value
		end
	end
	
	-- Ascend pet
	petAscensionLevel = petAscensionLevel + 1
	petData.ascensionLevel = petAscensionLevel
	
	-- New ascension formula: R(n)L1 = 1.2 * R(n-1)L50
	-- Calculate stats at level 50 of the current ascension (before ascending), then multiply by 1.2
	
	-- Get the base stats for the current ascension (before ascending)
	-- For first ascension, use original base stats; otherwise use current base stats
	local currentAscensionBaseStats = {}
	if petAscensionLevel == 1 then
		-- First ascension: use original base stats
		currentAscensionBaseStats = petData.originalBaseStats
	else
		-- For higher ascensions, use current base stats (which are from previous ascension)
		currentAscensionBaseStats = petData.baseStats
	end
	
	-- Calculate what stats would be at level 50 of current ascension
	-- Use StatCalculator to get level 50 stats (without equipment/decorations)
	local level50Stats = StatCalculator.CalculateStats({
		baseStats = currentAscensionBaseStats,
		level = 50,
		equipment = {},
		decorationBuffs = {},
		rarity = petData.rarity or "Common"
	})
	
	-- New base stats = 1.2 * level 50 stats of current ascension
	local newBaseStats = {}
	for stat, value in pairs(level50Stats) do
		newBaseStats[stat] = math.floor(value * 1.2)
	end
	petData.baseStats = newBaseStats
	
	-- Reset level to 1
	petData.level = 1
	
	-- Reset skill level to 1 (if skill level is stored)
	if petData.skillLevel then
		petData.skillLevel = 1
	end
	
	-- Update data
	dataModule.UpdateData(data)
	DataManager.SaveData(player, data)
	
	-- Respawn pet if deployed
	if table.find(data.deployedPets or {}, petId) then
		PetManager.RemovePlayerPets(player)
		PetManager.LoadPlayerPets(player)
	end
	
	NotificationSystem.Success(player, petData.name .. " ascended to Ascension Level " .. petAscensionLevel .. "! Base stats increased, level and skill reset to 1.")
end)

-- Get rebirth level
function RebirthSystem.GetRebirthLevel(player)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return 0
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	return data.rebirthLevel or 0
end

-- Get pet ascension level
function RebirthSystem.GetPetAscensionLevel(petData)
	return petData.ascensionLevel or 0
end

return RebirthSystem

