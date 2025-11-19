-- DebugSystem.lua
-- Server-side debug system for development/testing

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")

-- Cache module references
local Modules = ReplicatedStorage:WaitForChild("Modules")
local PetData = require(Modules:WaitForChild("PetData"))
local DataManager = require(Modules:WaitForChild("DataManager"))
local NotificationSystem = require(ServerScriptService:WaitForChild("NotificationSystem"))
local PetManager = require(ServerScriptService:WaitForChild("PetManager"))

local DebugSystem = {}

-- RemoteEvents
local debugShowTargetsEvent = ReplicatedStorage:FindFirstChild("DebugShowTargets")
if not debugShowTargetsEvent then
	debugShowTargetsEvent = Instance.new("RemoteEvent")
	debugShowTargetsEvent.Name = "DebugShowTargets"
	debugShowTargetsEvent.Parent = ReplicatedStorage
end

local debugPullPetEvent = ReplicatedStorage:FindFirstChild("DebugPullPet")
if not debugPullPetEvent then
	debugPullPetEvent = Instance.new("RemoteEvent")
	debugPullPetEvent.Name = "DebugPullPet"
	debugPullPetEvent.Parent = ReplicatedStorage
end

local debugSetCurrencyEvent = ReplicatedStorage:FindFirstChild("DebugSetCurrency")
if not debugSetCurrencyEvent then
	debugSetCurrencyEvent = Instance.new("RemoteEvent")
	debugSetCurrencyEvent.Name = "DebugSetCurrency"
	debugSetCurrencyEvent.Parent = ReplicatedStorage
end

local debugGetPetListEvent = ReplicatedStorage:FindFirstChild("DebugGetPetList")
if not debugGetPetListEvent then
	debugGetPetListEvent = Instance.new("RemoteFunction")
	debugGetPetListEvent.Name = "DebugGetPetList"
	debugGetPetListEvent.Parent = ReplicatedStorage
end

local debugResetPlayerEvent = ReplicatedStorage:FindFirstChild("DebugResetPlayerData")
if not debugResetPlayerEvent then
	debugResetPlayerEvent = Instance.new("RemoteEvent")
	debugResetPlayerEvent.Name = "DebugResetPlayerData"
	debugResetPlayerEvent.Parent = ReplicatedStorage
end

-- Store target line connections per player
local targetLineConnections = {}

-- Show/hide target lines
debugShowTargetsEvent.OnServerEvent:Connect(function(player, enabled)
	if enabled then
		-- Create target line visualization
		local connection
		connection = RunService.Heartbeat:Connect(function()
			-- Find all pets for this player (barn pets)
			if PetManager.PlayerPets[player] then
				for _, petInfo in ipairs(PetManager.PlayerPets[player]) do
					if petInfo.model and petInfo.model.Parent and petInfo.controller then
						local controller = petInfo.controller
						if controller.target and controller.target.Parent and controller.target.PrimaryPart then
							-- Create or update target line
							local targetLine = petInfo.model:FindFirstChild("DebugTargetLine")
							if not targetLine then
								targetLine = Instance.new("Part")
								targetLine.Name = "DebugTargetLine"
								targetLine.Anchored = true
								targetLine.CanCollide = false
								targetLine.Transparency = 0.3
								targetLine.Color = Color3.new(1, 0, 0) -- Red
								targetLine.Material = Enum.Material.Neon
								targetLine.Parent = petInfo.model
							end
							
							-- Update line position and size
							local petPos = petInfo.model.PrimaryPart.Position
							local targetPos = controller.target.PrimaryPart.Position
							local distance = (petPos - targetPos).Magnitude
							local midpoint = (petPos + targetPos) / 2
							
							targetLine.Size = Vector3.new(0.2, 0.2, distance)
							targetLine.CFrame = CFrame.lookAt(midpoint, targetPos)
						else
							-- Remove target line if no target
							local targetLine = petInfo.model:FindFirstChild("DebugTargetLine")
							if targetLine then
								targetLine:Destroy()
							end
						end
					end
				end
			end
			
			-- Also check tower combat pets and enemies
			local TowerSystem = require(ServerScriptService:WaitForChild("TowerSystem"))
			if TowerSystem.ActiveRuns then
				for _, run in ipairs(TowerSystem.ActiveRuns) do
					if run.player == player then
						-- Player pets in tower
						for _, pet in ipairs(run.spawnedPets or {}) do
							if pet.model and pet.model.Parent and pet.controller then
								local controller = pet.controller
								if controller.target and controller.target.Parent and controller.target.PrimaryPart then
									local targetLine = pet.model:FindFirstChild("DebugTargetLine")
									if not targetLine then
										targetLine = Instance.new("Part")
										targetLine.Name = "DebugTargetLine"
										targetLine.Anchored = true
										targetLine.CanCollide = false
										targetLine.Transparency = 0.3
										targetLine.Color = Color3.new(1, 0, 0) -- Red
										targetLine.Material = Enum.Material.Neon
										targetLine.Parent = pet.model
									end
									
									local petPos = pet.model.PrimaryPart.Position
									local targetPos = controller.target.PrimaryPart.Position
									local distance = (petPos - targetPos).Magnitude
									local midpoint = (petPos + targetPos) / 2
									
									targetLine.Size = Vector3.new(0.2, 0.2, distance)
									targetLine.CFrame = CFrame.lookAt(midpoint, targetPos)
								else
									local targetLine = pet.model:FindFirstChild("DebugTargetLine")
									if targetLine then
										targetLine:Destroy()
									end
								end
							end
						end
						
						-- Enemies in tower (for this player's run)
						for _, enemy in ipairs(run.enemies or {}) do
							if enemy.model and enemy.model.Parent and enemy.controller then
								local controller = enemy.controller
								if controller.target and controller.target.Parent and controller.target.PrimaryPart then
									local targetLine = enemy.model:FindFirstChild("DebugTargetLine")
									if not targetLine then
										targetLine = Instance.new("Part")
										targetLine.Name = "DebugTargetLine"
										targetLine.Anchored = true
										targetLine.CanCollide = false
										targetLine.Transparency = 0.3
										targetLine.Color = Color3.new(1, 0, 0) -- Red
										targetLine.Material = Enum.Material.Neon
										targetLine.Parent = enemy.model
									end
									
									local enemyPos = enemy.model.PrimaryPart.Position
									local targetPos = controller.target.PrimaryPart.Position
									local distance = (enemyPos - targetPos).Magnitude
									local midpoint = (enemyPos + targetPos) / 2
									
									targetLine.Size = Vector3.new(0.2, 0.2, distance)
									targetLine.CFrame = CFrame.lookAt(midpoint, targetPos)
								else
									local targetLine = enemy.model:FindFirstChild("DebugTargetLine")
									if targetLine then
										targetLine:Destroy()
									end
								end
							end
						end
					end
				end
			end
		end)
		
		targetLineConnections[player] = connection
	else
		-- Disconnect and remove all target lines
		if targetLineConnections[player] then
			targetLineConnections[player]:Disconnect()
			targetLineConnections[player] = nil
		end
		
		-- Remove all target lines from player's pets (barn)
		if PetManager.PlayerPets[player] then
			for _, petInfo in ipairs(PetManager.PlayerPets[player]) do
				if petInfo.model and petInfo.model.Parent then
					local targetLine = petInfo.model:FindFirstChild("DebugTargetLine")
					if targetLine then
						targetLine:Destroy()
					end
				end
			end
		end
		
		-- Remove target lines from tower pets and enemies
		local TowerSystem = require(ServerScriptService:WaitForChild("TowerSystem"))
		if TowerSystem.ActiveRuns then
			for _, run in ipairs(TowerSystem.ActiveRuns) do
				if run.player == player then
					for _, pet in ipairs(run.spawnedPets or {}) do
						if pet.model and pet.model.Parent then
							local targetLine = pet.model:FindFirstChild("DebugTargetLine")
							if targetLine then
								targetLine:Destroy()
							end
						end
					end
					for _, enemy in ipairs(run.enemies or {}) do
						if enemy.model and enemy.model.Parent then
							local targetLine = enemy.model:FindFirstChild("DebugTargetLine")
							if targetLine then
								targetLine:Destroy()
							end
						end
					end
				end
			end
		end
	end
end)

-- Get pet list for dropdown
debugGetPetListEvent.OnServerInvoke = function(player)
	local petList = {}
	
	-- Get all pets from PetData
	local allPets = PetData.GetAllPets()
	if allPets then
		for _, pet in ipairs(allPets) do
			table.insert(petList, pet.name)
		end
	end
	
	-- Fallback: try to get from PetData.Pets directly
	if #petList == 0 and PetData.Pets then
		for _, pet in ipairs(PetData.Pets) do
			table.insert(petList, pet.name)
		end
	end
	
	return petList
end

-- Pull specific pet
debugPullPetEvent.OnServerEvent:Connect(function(player, petName)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		NotificationSystem.Error(player, "PlayerData not found!")
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Check pet inventory limit
	local maxPetInventory = data.maxPetInventory or 50
	if #data.pets >= maxPetInventory then
		NotificationSystem.Error(player, "Pet inventory is full! (" .. maxPetInventory .. " pets max)")
		return
	end
	
	-- Find pet template
	local petTemplate = PetData.GetPetByName(petName)
	if not petTemplate then
		NotificationSystem.Error(player, "Pet not found: " .. tostring(petName))
		return
	end
	
	-- Generate pet instance
	local HttpService = game:GetService("HttpService")
	local petInstance = {
		id = HttpService:GenerateGUID(false),
		name = petTemplate.name,
		rarity = petTemplate.rarity,
		level = 1,
		baseStats = {},
		equipment = {},
		ascensionLevel = 0,
		skillLevel = 1
	}
	
	-- Copy base stats
	for stat, value in pairs(petTemplate.baseStats) do
		petInstance.baseStats[stat] = value
	end
	
	-- Store original base stats
	petInstance.originalBaseStats = {}
	for stat, value in pairs(petInstance.baseStats) do
		petInstance.originalBaseStats[stat] = value
	end
	
	-- Add to player's pets
	table.insert(data.pets, petInstance)
	
	-- Save data
	dataModule.UpdateData(data)
	DataManager.RequestSave(player)
	
	NotificationSystem.Success(player, "Pulled " .. petName .. " via Debug Menu!")
end)

-- Set currency
debugSetCurrencyEvent.OnServerEvent:Connect(function(player, amount)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		NotificationSystem.Error(player, "PlayerData not found!")
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Apply currency change (can be positive or negative)
	data.currency = math.max(0, (data.currency or 0) + amount)
	
	-- Save data
	dataModule.UpdateData(data)
	DataManager.RequestSave(player)
	
	-- Push currency update so client UI reflects the new value immediately
	if DataManager.PushCurrencyUpdate then
		DataManager.PushCurrencyUpdate(player, data.currency)
	end
	
	if amount >= 0 then
		NotificationSystem.Success(player, "Added " .. amount .. " coins! Total: " .. data.currency)
	else
		NotificationSystem.Info(player, "Removed " .. math.abs(amount) .. " coins! Total: " .. data.currency)
	end
end)

-- Reset player data to default (debug)
debugResetPlayerEvent.OnServerEvent:Connect(function(player)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		NotificationSystem.Error(player, "PlayerData not found!")
		return
	end

	local defaultData = DataManager.GetDefaultData()
	local dataModule = require(playerData)

	-- Overwrite in-memory data
	dataModule.UpdateData(defaultData)
	-- Persist to DataStore (throttled)
	DataManager.RequestSave(player)

	-- Clear deployed pets from world
	pcall(function()
		PetManager.RemovePlayerPets(player)
	end)

	NotificationSystem.Info(player, "Player progress has been reset via Debug.")
end)

-- Clean up on player leaving
Players.PlayerRemoving:Connect(function(player)
	if targetLineConnections[player] then
		targetLineConnections[player]:Disconnect()
		targetLineConnections[player] = nil
	end
end)

return DebugSystem

