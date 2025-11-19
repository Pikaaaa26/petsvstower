-- DataManager.lua
-- Handles player data loading and saving using DataStore

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ModulesFolder = ReplicatedStorage:WaitForChild("Modules")
local PlayerDataTemplate = ModulesFolder:WaitForChild("PlayerDataTemplate")

local currencyEvent = ReplicatedStorage:FindFirstChild("CurrencyUpdate")
if not currencyEvent then
	currencyEvent = Instance.new("RemoteEvent")
	currencyEvent.Name = "CurrencyUpdate"
	currencyEvent.Parent = ReplicatedStorage
end

local petPermitEvent = ReplicatedStorage:FindFirstChild("PetPermitUpdate")
if not petPermitEvent then
	petPermitEvent = Instance.new("RemoteEvent")
	petPermitEvent.Name = "PetPermitUpdate"
	petPermitEvent.Parent = ReplicatedStorage
end

local getPlayerDataFunction = ReplicatedStorage:FindFirstChild("GetPlayerData")
if not getPlayerDataFunction then
	getPlayerDataFunction = Instance.new("RemoteFunction")
	getPlayerDataFunction.Name = "GetPlayerData"
	getPlayerDataFunction.Parent = ReplicatedStorage
end

local DataManager = {}

-- Create DataStore
local playerDataStore = DataStoreService:GetDataStore("PlayerData")

-- Throttled save queue to avoid spamming DataStore
local pendingSaves = {}
local lastSaveTime = {}
local MIN_SAVE_INTERVAL = 6 -- seconds between saves per player

-- Allowed value types for DataStore (numbers, strings, booleans, tables)
local function sanitizeValue(value, depth, visited)
	depth = depth or 0
	visited = visited or {}

	if depth > 12 then
		return nil
	end

	local valueType = typeof(value)

	if valueType == "number" or valueType == "string" or valueType == "boolean" then
		return value
	elseif valueType == "table" then
		if visited[value] then
			return nil
		end

		visited[value] = true
		local result = {}

		for key, childValue in pairs(value) do
			local keyType = typeof(key)
			if keyType == "string" or keyType == "number" then
				local sanitizedChild = sanitizeValue(childValue, depth + 1, visited)
				if sanitizedChild ~= nil then
					result[key] = sanitizedChild
				end
			end
		end

		visited[value] = nil
		return result
	elseif valueType == "nil" then
		return nil
	else
		-- Unsupported (Instance, userdata, Vector3, etc.) - drop it
		return nil
	end
end

function DataManager.SanitizeData(data)
	if data == nil then
		return {}
	end

	local sanitized = sanitizeValue(data, 0, {})
	if sanitized == nil then
		return {}
	end
	return sanitized
end

-- Default player data template
function DataManager.GetDefaultData()
	return {
		pets = {},
		decorations = {},
		currency = 1000, -- Starting currency (coins)
		petPermits = 10, -- Pet Permits for summoning pets (starting amount)
		highestTowerFloor = 0,
		towerLikes = 0, -- Like counter for TowerInfo slab
		towerComments = {}, -- Comment wall entries
		arenaWins = 0,
		arenaLosses = 0,
		-- Barn system
		barnLevel = 1, -- Barn level (1-10), determines max deployed pets (5-15)
		deployedPets = {}, -- Array of pet IDs currently deployed to barn
		-- Tower system
		towerTeam = {}, -- Array of pet IDs selected for tower (max 3)
		-- Rebirth system
		rebirthLevel = 0, -- Player's rebirth level
		-- Pet ascension data (stored per pet in pet data)
		-- Each pet will have: 
		--   ascensionLevel = 0 (can ascend up to rebirthLevel)
		--   originalBaseStats = original stats before any ascension (for proper doubling)
		-- Equipment system
		equipmentInventory = {}, -- Array of equipment items
		-- Pet inventory
		maxPetInventory = 50, -- Maximum pets player can own (prevents infinite pulling)
		-- Auto-sell configuration for equipment (by rarity)
		autoSellConfig = {
			Common = false,
			Rare = false,
			Epic = false,
			Legendary = false
		}
	}
end

-- Load player data
function DataManager.LoadData(player)
	local success, data = pcall(function()
		local userId = tostring(player.UserId)
		return playerDataStore:GetAsync(userId)
	end)
	
	if success and data then
		data = DataManager.SanitizeData(data)
		-- Merge with default data to ensure all fields exist
		local defaultData = DataManager.GetDefaultData()
		for key, value in pairs(defaultData) do
			if data[key] == nil then
				data[key] = value
			end
		end
		return data
	else
		-- Return default data if load fails
		return DataManager.GetDefaultData()
	end
end

-- Save player data
function DataManager.SaveData(player, data)
	local sanitizedData = DataManager.SanitizeData(data)
	local success, err = pcall(function()
		local userId = tostring(player.UserId)
		playerDataStore:SetAsync(userId, sanitizedData)
	end)
	
	if not success then
		warn("Failed to save data for " .. player.Name .. ": " .. tostring(err))
		return false
	end
	
	return true
end

-- Request a save for this player (throttled)
function DataManager.RequestSave(player)
	if not player or not player.UserId then
		return
	end
	pendingSaves[player] = true
end

-- Background saver loop (server-only)
task.spawn(function()
	while true do
		task.wait(2)
		local now = os.clock()
		for player, _ in pairs(pendingSaves) do
			-- Player might have left already
			if player.Parent then
				local last = lastSaveTime[player] or 0
				if now - last >= MIN_SAVE_INTERVAL then
					local playerData = player:FindFirstChild("PlayerData")
					if playerData then
						local okRequire, moduleInterfaceOrError = pcall(function()
							return require(playerData)
						end)
						if okRequire and moduleInterfaceOrError and moduleInterfaceOrError.GetData then
							local data = moduleInterfaceOrError.GetData()
							DataManager.SaveData(player, data)
						end
					end
					lastSaveTime[player] = now
					pendingSaves[player] = nil
				end
			else
				pendingSaves[player] = nil
			end
		end
	end
end)

function DataManager.PushCurrencyUpdate(player, amount)
	if currencyEvent then
		currencyEvent:FireClient(player, amount or 0)
	end
end

function DataManager.PushPetPermitUpdate(player, amount)
	if petPermitEvent then
		petPermitEvent:FireClient(player, amount or 0)
	end
end

-- Auto-save player data (call this periodically)
function DataManager.AutoSave(player)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local success, moduleInterfaceOrError = pcall(function()
		return require(playerData)
	end)
	
	if not success then
		warn("AutoSave require failed for " .. player.Name .. ": " .. tostring(moduleInterfaceOrError))
		return
	end
	
	local moduleInterface = moduleInterfaceOrError
	if not moduleInterface or not moduleInterface.GetData then
		warn("AutoSave missing GetData for " .. player.Name)
		return
	end
	
	local data = moduleInterface.GetData()
	DataManager.SaveData(player, data)
end

-- Initialize player data on join
function DataManager.InitializePlayer(player)
	print("Starting PlayerData initialization for " .. player.Name)
	
	-- Check if PlayerData already exists (avoid duplicates)
	local existingData = player:FindFirstChild("PlayerData")
	if existingData then
		print("PlayerData already exists for " .. player.Name .. " - skipping initialization")
		return
	end
	
	-- Load data from DataStore
	print("Loading data for " .. player.Name)
	local data = DataManager.LoadData(player)
	print("Data loaded for " .. player.Name .. ": " .. tostring(data and "success" or "failed"))
	
	-- Encode data to JSON (with error handling)
	local sanitizedData = DataManager.SanitizeData(data)
	local success, encodedData = pcall(function()
		return HttpService:JSONEncode(sanitizedData)
	end)
	
	if not success then
		warn("Failed to encode player data for " .. player.Name .. ": " .. tostring(encodedData))
		-- Use a safe fallback
		encodedData = HttpService:JSONEncode(DataManager.GetDefaultData())
	end
	
	-- Clone PlayerData template
	print("Creating PlayerData module instance for " .. player.Name)
	local dataModule = PlayerDataTemplate:Clone()
	dataModule.Name = "PlayerData"
	dataModule.Parent = player
	
	-- Require module to set data
	local requireSuccess, moduleInterfaceOrError = pcall(function()
		return require(dataModule)
	end)
	
	local moduleInterface = moduleInterfaceOrError
	
	if not requireSuccess or not moduleInterface then
		warn("Failed to require PlayerData module for " .. player.Name .. ": " .. tostring(moduleInterfaceOrError))
		dataModule:Destroy()
		return false
	end
	
	if moduleInterface.SetUpdateHook then
		moduleInterface.SetUpdateHook(function(updatedData)
			DataManager.PushCurrencyUpdate(player, (updatedData and updatedData.currency) or 0)
			DataManager.PushPetPermitUpdate(player, (updatedData and updatedData.petPermits) or 0)
		end)
	end
	
	moduleInterface.UpdateData(DataManager.SanitizeData(data))
	DataManager.PushCurrencyUpdate(player, data.currency or 0)
	DataManager.PushPetPermitUpdate(player, data.petPermits or 0)
	print("PlayerData successfully initialized for " .. player.Name)
	
	-- Auto-save on player leaving
	player.CharacterRemoving:Connect(function()
		print("Auto-saving data for " .. player.Name)
		DataManager.AutoSave(player)
	end)
	
	return true
end

-- Clean up on player leaving
Players.PlayerRemoving:Connect(function(player)
	DataManager.AutoSave(player)
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		DataManager.AutoSave(player)
	end
end)

getPlayerDataFunction.OnServerInvoke = function(player)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return DataManager.GetDefaultData()
	end
	
	local success, moduleInterfaceOrError = pcall(function()
		return require(playerData)
	end)
	
	if not success then
		warn("GetPlayerData failed for " .. player.Name .. ": " .. tostring(moduleInterfaceOrError))
		return DataManager.GetDefaultData()
	end
	
	local interface = moduleInterfaceOrError
	if interface and interface.GetData then
		local data = interface.GetData()
		return DataManager.SanitizeData(data)
	end
	
	return DataManager.GetDefaultData()
end

return DataManager


