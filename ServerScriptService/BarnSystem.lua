-- BarnSystem.lua
-- Handles barn leveling and pet deployment management

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

-- Cache module references
local Modules = ReplicatedStorage:WaitForChild("Modules")
local DataManager = require(Modules:WaitForChild("DataManager"))
local BarnSlotManager = require(Modules:WaitForChild("BarnSlotManager"))
local LevelConfig = require(Modules:WaitForChild("LevelConfig"))
local NotificationSystem = require(ServerScriptService:WaitForChild("NotificationSystem"))
local PetManager = require(ServerScriptService:WaitForChild("PetManager"))

local BarnSystem = {}

local function positionWithinSlot(player, rootPosition)
	local slotNumber = BarnSlotManager.GetPlayerSlot(player)
	if not slotNumber then
		slotNumber = BarnSlotManager.AssignSlot(player)
	end
	if not slotNumber then
		return nil
	end
	
	local boundaries = BarnSlotManager.GetSlotBoundaries(slotNumber)
	if not boundaries then
		return nil
	end
	
	return rootPosition.X >= boundaries.minX and rootPosition.X <= boundaries.maxX
		and rootPosition.Z >= boundaries.minZ and rootPosition.Z <= boundaries.maxZ
end

local function positionWithinBarnArea(rootPosition)
	local barnArea = workspace:FindFirstChild("BarnArea")
	if not barnArea then
		return true
	end
	
	local cf, size = barnArea:GetBoundingBox()
	if size.Magnitude == 0 then
		return true
	end
	
	local margin = 5
	local half = size * 0.5
	local relative = cf:PointToObjectSpace(rootPosition)
	return math.abs(relative.X) <= half.X + margin and math.abs(relative.Z) <= half.Z + margin
end

local function playerIsInBarn(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	
	local slotCheck = positionWithinSlot(player, root.Position)
	if slotCheck ~= nil then
		return slotCheck
	end
	
	return positionWithinBarnArea(root.Position)
end

-- Barn configuration
BarnSystem.MIN_DEPLOYMENT_SLOTS = 5 -- Minimum slots at barn level 1
BarnSystem.MAX_BARN_LEVEL = LevelConfig.MAX_BARN_LEVEL -- Maximum barn level
BarnSystem.SLOTS_PER_LEVEL = 1 -- Additional slots per level
BarnSystem.MAX_DEPLOYMENT_SLOTS = BarnSystem.MIN_DEPLOYMENT_SLOTS + (BarnSystem.MAX_BARN_LEVEL - 1) * BarnSystem.SLOTS_PER_LEVEL

-- Get max deployment slots for a barn level
function BarnSystem.GetMaxDeploymentSlots(barnLevel)
	barnLevel = math.max(1, math.min(BarnSystem.MAX_BARN_LEVEL, barnLevel or 1))
	return BarnSystem.MIN_DEPLOYMENT_SLOTS + (barnLevel - 1) * BarnSystem.SLOTS_PER_LEVEL
end

-- Get barn level up cost
function BarnSystem.GetBarnLevelUpCost(currentLevel)
	return LevelConfig.GetBarnLevelUpCost(currentLevel or 1)
end

-- RemoteEvents
print("[BarnSystem] Creating RemoteEvents...")

local levelUpBarnEvent = Instance.new("RemoteEvent")
levelUpBarnEvent.Name = "LevelUpBarn"
levelUpBarnEvent.Parent = ReplicatedStorage
print("[BarnSystem] Created LevelUpBarn")

local deployPetEvent = Instance.new("RemoteEvent")
deployPetEvent.Name = "DeployPet"
deployPetEvent.Parent = ReplicatedStorage
print("[BarnSystem] Created DeployPet")

local retrievePetEvent = Instance.new("RemoteEvent")
retrievePetEvent.Name = "RetrievePet"
retrievePetEvent.Parent = ReplicatedStorage
print("[BarnSystem] Created RetrievePet")

-- Level up barn
print("[BarnSystem] Connecting LevelUpBarn event handler...")
levelUpBarnEvent.OnServerEvent:Connect(function(player)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Check if already at max level
	if data.barnLevel >= BarnSystem.MAX_BARN_LEVEL then
		NotificationSystem.Error(player, "Barn is already at maximum level!")
		return
	end
	
	-- Calculate cost
	local cost = BarnSystem.GetBarnLevelUpCost(data.barnLevel)
	
	-- Check if player has enough currency
	if data.currency < cost then
		NotificationSystem.Error(player, "Not enough coins! Need " .. cost .. " coins.")
		return
	end
	
	-- Level up
	data.barnLevel = data.barnLevel + 1
	data.currency = data.currency - cost
	
	-- Update data
	dataModule.UpdateData(data)
	DataManager.SaveData(player, data)
	
	NotificationSystem.Success(player, "Barn leveled up to level " .. data.barnLevel .. "! Max deployment: " .. BarnSystem.GetMaxDeploymentSlots(data.barnLevel))
end)

-- Deploy pet to barn
print("[BarnSystem] Connecting DeployPet event handler...")
deployPetEvent.OnServerEvent:Connect(function(player, petId)
	print(("[BarnSystem] Deploy request from %s for pet %s"):format(player.Name, tostring(petId)))
	
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		print(("[BarnSystem] No PlayerData found for %s"):format(player.Name))
		NotificationSystem.Error(player, "PlayerData not found!")
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Check if pet exists
	local petData = nil
	for _, pet in ipairs(data.pets) do
		if pet.id == petId then
			petData = pet
			break
		end
	end
	
	if not petData then
		print(("[BarnSystem] Pet ID %s not found for %s"):format(tostring(petId), player.Name))
		NotificationSystem.Error(player, "Pet not found!")
		return
	end
	
	print(("[BarnSystem] Found pet: %s"):format(petData.name or "Unknown"))
	
	-- Check if in tower team - auto-remove if so
	local towerIndex = table.find(data.towerTeam or {}, petId)
	if towerIndex then
		table.remove(data.towerTeam, towerIndex)
		-- Update data immediately
		dataModule.UpdateData(data)
		DataManager.SaveData(player, data)
		print(("[BarnSystem] Removed %s from tower team before deploying"):format(petData.name))
		NotificationSystem.Info(player, petData.name .. " removed from tower team to deploy to barn.")
	end
	
	-- Check if already deployed
	if table.find(data.deployedPets, petId) then
		print(("[BarnSystem] Pet %s already deployed for %s"):format(petData.name, player.Name))
		NotificationSystem.Error(player, "Pet is already deployed!")
		return
	end
	
	local inBarn = playerIsInBarn(player)
	print(("[BarnSystem] Player %s in barn check: %s"):format(player.Name, tostring(inBarn)))
	
	if not inBarn then
		NotificationSystem.Error(player, "You must be inside your barn slot to deploy pets.")
		return
	end
	
	-- Check deployment limit
	local maxSlots = BarnSystem.GetMaxDeploymentSlots(data.barnLevel)
	if #data.deployedPets >= maxSlots then
		print(("[BarnSystem] Barn full for %s: %d/%d"):format(player.Name, #data.deployedPets, maxSlots))
		NotificationSystem.Error(player, "Barn is full! Max deployment: " .. maxSlots .. " (Level " .. data.barnLevel .. ")")
		return
	end
	
	print(("[BarnSystem] Attempting to spawn pet %s for %s"):format(petData.name, player.Name))
	
	-- Spawn pet first to ensure success before mutating data
	local spawnSuccess, petModel = pcall(PetManager.SpawnPet, player, petData)
	
	print(("[BarnSystem] Spawn result - success: %s, model: %s"):format(tostring(spawnSuccess), tostring(petModel)))
	
	if not spawnSuccess or not petModel then
		warn(("[BarnSystem] Failed to spawn pet %s for %s: %s"):format(petData.name or "Unknown", player.Name, tostring(petModel)))
		NotificationSystem.Error(player, "Failed to deploy pet. Please try again.")
		return
	end
	
	-- Deploy pet
	table.insert(data.deployedPets, petId)
	
	-- Update data
	dataModule.UpdateData(data)
	DataManager.SaveData(player, data)
	
	print(("[BarnSystem] Successfully deployed %s for %s"):format(petData.name, player.Name))
	NotificationSystem.Success(player, petData.name .. " deployed to barn!")
end)

-- Retrieve pet from barn
print("[BarnSystem] Connecting RetrievePet event handler...")
retrievePetEvent.OnServerEvent:Connect(function(player, petId)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Check if pet is deployed
	local petIndex = table.find(data.deployedPets, petId)
	if not petIndex then
		NotificationSystem.Error(player, "Pet is not deployed!")
		return
	end
	
	if not playerIsInBarn(player) then
		NotificationSystem.Error(player, "You must be inside your barn slot to retrieve pets.")
		return
	end
	
	-- Retrieve pet
	table.remove(data.deployedPets, petIndex)
	
	-- Update data
	dataModule.UpdateData(data)
	DataManager.SaveData(player, data)
	
	-- Remove pet model
	if PetManager.PlayerPets[player] then
		for i, petInfo in ipairs(PetManager.PlayerPets[player]) do
			if petInfo.data and petInfo.data.id == petId then
				if petInfo.model and petInfo.model.Parent then
					petInfo.model:Destroy()
				end
				table.remove(PetManager.PlayerPets[player], i)
				break
			end
		end
	end
	
	NotificationSystem.Success(player, "Pet retrieved from barn!")
end)

-- Get deployed pets count
function BarnSystem.GetDeployedCount(player)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return 0
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	return #(data.deployedPets or {})
end

-- Get max deployment slots for player
function BarnSystem.GetPlayerMaxSlots(player)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return BarnSystem.MIN_DEPLOYMENT_SLOTS
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	return BarnSystem.GetMaxDeploymentSlots(data.barnLevel)
end

return BarnSystem

