-- InteractionHandler.lua
-- Handles pet interactions (Level Up, Sell, Pet)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

-- Cache module references
local Modules = ReplicatedStorage:WaitForChild("Modules")
local StatCalculator = require(Modules:WaitForChild("StatCalculator"))
local LevelConfig = require(Modules:WaitForChild("LevelConfig"))
local DataManager = require(Modules:WaitForChild("DataManager"))
local NotificationSystem = require(ServerScriptService:WaitForChild("NotificationSystem"))

local InteractionHandler = {}

-- RemoteEvents
-- Note: PetInteractionEvent removed - pet interactions now handled by PetInventoryUI.lua
local levelUpEvent = Instance.new("RemoteEvent")
levelUpEvent.Name = "LevelUpPet"
levelUpEvent.Parent = ReplicatedStorage

local sellPetEvent = Instance.new("RemoteEvent")
sellPetEvent.Name = "SellPet"
sellPetEvent.Parent = ReplicatedStorage

local petPetEvent = Instance.new("RemoteEvent")
petPetEvent.Name = "PetPet"
petPetEvent.Parent = ReplicatedStorage

-- Level up pet
levelUpEvent.OnServerEvent:Connect(function(player, petId)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Find pet
	local petIndex = nil
	local petData = nil
	for i, pet in ipairs(data.pets) do
		if pet.id == petId then
			petIndex = i
			petData = pet
			break
		end
	end
	
	if not petData then
		return
	end
	
	-- Enforce level cap: global max AND barn-based cap
	local currentLevel = petData.level or 1
	local globalMax = LevelConfig.MAX_PET_LEVEL
	local barnLevel = data.barnLevel or 1
	local barnCap = LevelConfig.GetPetMaxLevelForBarn(barnLevel)
	local effectiveCap = math.min(globalMax, barnCap)

	if currentLevel >= effectiveCap then
		if barnCap < globalMax and currentLevel >= barnCap then
			NotificationSystem.Error(player, "Level cap reached for current barn level. Upgrade your barn to level up this pet further.")
		else
			NotificationSystem.Error(player, "This pet has reached the max level (" .. effectiveCap .. "). Ascend it to grow further.")
		end
		return
	end

	-- Calculate cost (centralized in LevelConfig)
	local rebirthLevel = data.rebirthLevel or 0
	local cost = LevelConfig.GetPetLevelUpCost(currentLevel, rebirthLevel)
	
	-- Check if player has enough currency
	if data.currency < cost then
		NotificationSystem.Error(player, "Not enough coins! Need " .. cost .. " coins.")
		return
	end
	
	-- Level up
	petData.level = (petData.level or 1) + 1
	data.currency = data.currency - cost
	
	-- Update data
	dataModule.UpdateData(data)
	DataManager.SaveData(player, data)
	
	-- Respawn pet with new level at same position
	local PetManager = require(ServerScriptService:WaitForChild("PetManager"))
	
	-- Save current positions before removing
	local petPositions = {}
	if PetManager.PlayerPets[player] then
		for _, petInfo in ipairs(PetManager.PlayerPets[player]) do
			if petInfo.data and petInfo.model and petInfo.model.PrimaryPart then
				petPositions[petInfo.data.id] = petInfo.model.PrimaryPart.Position
			end
		end
	end
	
	PetManager.RemovePlayerPets(player)
	
	-- Respawn with saved positions
	local deployedPets = data.deployedPets or {}
	for _, deployedPetId in ipairs(deployedPets) do
		for _, pet in ipairs(data.pets) do
			if pet.id == deployedPetId then
				local spawnPos = petPositions[pet.id]
				PetManager.SpawnPet(player, pet, spawnPos)
				break
			end
		end
	end
	
	NotificationSystem.Success(player, petData.name .. " leveled up to level " .. petData.level .. "!")
end)

-- Sell pet
sellPetEvent.OnServerEvent:Connect(function(player, petId)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Find pet
	local petIndex = nil
	local petData = nil
	for i, pet in ipairs(data.pets) do
		if pet.id == petId then
			petIndex = i
			petData = pet
			break
		end
	end
	
	if not petData then
		return
	end
	
	-- Calculate sell value
	local value = StatCalculator.GetSellValue(petData)
	
	-- Remove pet
	table.remove(data.pets, petIndex)

	-- Clean up from deployedPets (barn)
	if data.deployedPets then
		for i = #data.deployedPets, 1, -1 do
			if data.deployedPets[i] == petId then
				table.remove(data.deployedPets, i)
			end
		end
	end

	-- Clean up from towerTeam
	if data.towerTeam then
		for i = #data.towerTeam, 1, -1 do
			if data.towerTeam[i] == petId then
				table.remove(data.towerTeam, i)
			end
		end
	end

	-- Add currency
	data.currency = data.currency + value
	
	-- Update data
	dataModule.UpdateData(data)
	DataManager.SaveData(player, data)
	
	-- Remove pet model
	local PetManager = require(ServerScriptService:WaitForChild("PetManager"))
	PetManager.RemovePlayerPets(player)
	PetManager.LoadPlayerPets(player)
end)

-- Pet pet (cosmetic)
petPetEvent.OnServerEvent:Connect(function(player, petId)
	-- Find pet model
	local petModel = workspace:FindFirstChild(petId, true)
	if not petModel then
		return
	end
	
	-- Play petting effect (particles, sound, etc.)
	-- This is cosmetic, so just visual feedback
	local humanoid = petModel:FindFirstChildOfClass("Humanoid")
	if humanoid then
		-- Could play animation here
	end
	
	-- Optional: Small temporary stat boost or happiness system
end)

return InteractionHandler

