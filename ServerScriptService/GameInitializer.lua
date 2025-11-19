-- GameInitializer.lua
-- Initializes the game systems when server starts

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

print("🚀 GAME INITIALIZER STARTING...")

-- Don't wait for game.Loaded in Studio - it's already loaded
task.wait(0.5)

print("✓ Starting module loading...")

-- Safe module loading with error handling
local function safeRequire(modulePath, moduleName)
	local success, result = pcall(function()
		return require(modulePath)
	end)

	if success then
		print("✓ Loaded: " .. moduleName)
		return result
	else
		warn("❌ Failed to load " .. moduleName .. ": " .. tostring(result))
		return nil
	end
end

-- Wait for Modules folder
local Modules = ReplicatedStorage:WaitForChild("Modules", 10)
if not Modules then
	error("❌ CRITICAL: Modules folder not found in ReplicatedStorage!")
end

print("✓ Found Modules folder")

-- Load core modules first
local DataManager = safeRequire(Modules:WaitForChild("DataManager", 5), "DataManager")
local PlayerStructureManager = safeRequire(Modules:WaitForChild("PlayerStructureManager", 5), "PlayerStructureManager")
local TowerSlotManager = safeRequire(Modules:WaitForChild("TowerSlotManager", 5), "TowerSlotManager")

if not DataManager then
	error("❌ CRITICAL: DataManager failed to load!")
end

if not PlayerStructureManager then
	error("❌ CRITICAL: PlayerStructureManager failed to load!")
end

print("✓ Core modules loaded")

-- Initialize all server systems with error handling
-- IMPORTANT: We'll load these in SPAWN threads so one hanging doesn't block others
local systemsToLoad = {
	"NotificationSystem",
	"SummoningSystem",
	"InteractionHandler",
	"BarnSystem",
	"TowerTeamSystem",
	"TowerSystem",
	"RebirthSystem",
	"EquipmentSystem",
	"DecorationSystem",
	"DiggingSystem",
	"ArenaSystem",
	"PetManager",
	"TeleportSystem",
	"SummoningPlatform",
	"DebugSystem"
}

print("📦 Loading server systems (sequential)...")

local loadedSystems = {}

for _, systemName in ipairs(systemsToLoad) do
	print("🔄 Loading " .. systemName .. "...")

	local system = ServerScriptService:FindFirstChild(systemName)
	if system then
		local loadStart = tick()
		local success, result = pcall(function()
			return require(system)
		end)
		local loadTime = tick() - loadStart

		if success then
			loadedSystems[systemName] = result
			print("✅ Loaded " .. systemName .. " (" .. math.floor(loadTime * 1000) .. "ms)")
		else
			warn("❌ Failed to load " .. systemName .. ": " .. tostring(result))
		end
	else
		warn("⚠️ System not found: " .. systemName)
	end
end

print("✓ Server systems loading complete")
local loadedCount = 0
for _ in pairs(loadedSystems) do
	loadedCount = loadedCount + 1
end
print("✓ Loaded " .. loadedCount .. " / " .. #systemsToLoad .. " systems")

-- Initialize area structures
print("🏗️ Initializing area structures...")
local initSuccess = pcall(function()
	PlayerStructureManager.InitializeAreas()
end)

if initSuccess then
	print("✓ Area structures initialized")
else
	warn("⚠️ Area structure initialization had issues")
end

if loadedSystems.TeleportSystem and loadedSystems.TeleportSystem.Initialize then
	pcall(function()
		loadedSystems.TeleportSystem.Initialize()
	end)
end

if loadedSystems.SummoningPlatform and loadedSystems.SummoningPlatform.Initialize then
	pcall(function()
		loadedSystems.SummoningPlatform.Initialize()
	end)
end

-- **CRITICAL**: Handle existing players immediately
print("👥 Processing existing players...")

local function initializePlayerData(player)
	print("🔧 Initializing " .. player.Name .. "...")

	-- Wait for character
	local character = player.Character or player.CharacterAdded:Wait()
	print("✓ Character ready for " .. player.Name)

	-- Force PlayerData creation with detailed error reporting
	print("📝 Creating PlayerData for " .. player.Name)

	local success, err = pcall(function()
		DataManager.InitializePlayer(player)
	end)

	if success then
		print("✅ PlayerData created for " .. player.Name)

		-- Wait a moment for the ModuleScript to be created
		task.wait(0.5)

		-- Verify creation
		local playerData = player:FindFirstChild("PlayerData")
		if playerData then
			print("✅ PlayerData verified for " .. player.Name)

			-- Initialize structures
			local structSuccess = pcall(function()
				PlayerStructureManager.InitializePlayerStructures(player)
			end)

			if structSuccess then
				print("✅ Structures initialized for " .. player.Name)
			else
				warn("⚠️ Structure initialization failed for " .. player.Name)
			end

			-- Build tower visual floors up to highest cleared floor on server entry
			if TowerSlotManager then
				local ok, towerErr = pcall(function()
					local dataModule = require(playerData)
					local data = dataModule.GetData()
					local highestCleared = data.highestTowerFloor or 0
					if highestCleared > 0 then
						for floorNumber = 1, highestCleared do
							TowerSlotManager.AddFloor(player, floorNumber)
						end
					end
				end)
				if not ok then
					warn("⚠️ Failed to build tower visuals for " .. player.Name .. ": " .. tostring(towerErr))
				end
			end
			
			-- Load deployed pets immediately after structures are ready
			if loadedSystems.PetManager then
				task.wait(1)
				print("🐾 Loading deployed pets for " .. player.Name)
				local petLoadSuccess = pcall(function()
					loadedSystems.PetManager.LoadPlayerPets(player)
				end)
				
				if petLoadSuccess then
					print("✅ Deployed pets loaded for " .. player.Name)
				else
					warn("⚠️ Failed to load deployed pets for " .. player.Name)
				end
			end

			-- Load barn decorations once data and structures are ready
			if loadedSystems.DecorationSystem and loadedSystems.DecorationSystem.LoadPlayerDecorations then
				local ok, decErr = pcall(function()
					loadedSystems.DecorationSystem.LoadPlayerDecorations(player)
				end)
				if not ok then
					warn("⚠️ Failed to load decorations for " .. player.Name .. ": " .. tostring(decErr))
				end
			end

			-- Setup TowerInfo interaction for this player's tower
			if loadedSystems.TowerSystem and loadedSystems.TowerSystem.SetupTowerInfoForPlayer then
				local ok, infoErr = pcall(function()
					loadedSystems.TowerSystem.SetupTowerInfoForPlayer(player)
				end)
				if not ok then
					warn("⚠️ Failed to setup TowerInfo for " .. player.Name .. ": " .. tostring(infoErr))
				end
			end
		else
			warn("❌ PlayerData missing after creation for " .. player.Name)
		end
	else
		warn("❌ Failed to create PlayerData for " .. player.Name)
		warn("Error details: " .. tostring(err))
	end
end

-- Process existing players
for _, player in ipairs(Players:GetPlayers()) do
	print("Found existing player: " .. player.Name)
	task.spawn(function()
		initializePlayerData(player)
	end)
end

-- Handle new players
Players.PlayerAdded:Connect(function(player)
	print("🆕 NEW PLAYER JOINED: " .. player.Name)
	task.spawn(function()
		initializePlayerData(player)
	end)
end)

-- Handle player leaving
Players.PlayerRemoving:Connect(function(player)
	print("👋 PLAYER LEAVING: " .. player.Name)

	local cleanupSuccess = pcall(function()
		PlayerStructureManager.CleanupPlayerStructures(player)
	end)

	if cleanupSuccess then
		print("✅ Cleanup completed for " .. player.Name)
	else
		warn("⚠️ Cleanup had issues for " .. player.Name)
	end
end)

print("✅✅✅ GameInitializer fully loaded and monitoring all players!")
print("✅ Server is ready to handle player data")