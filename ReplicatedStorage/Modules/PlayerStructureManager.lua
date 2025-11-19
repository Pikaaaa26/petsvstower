-- PlayerStructureManager.lua
-- Coordinates spawning of all player structures (Barn, Tower, Hub buildings, etc.)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local ModulesFolder = ReplicatedStorage:WaitForChild("Modules")
local BarnSlotManager = require(ModulesFolder:WaitForChild("BarnSlotManager"))
local TowerSlotManager = require(ModulesFolder:WaitForChild("TowerSlotManager"))

local PlayerStructureManager = {}

-- Initialize all structures for a player when they join
function PlayerStructureManager.InitializePlayerStructures(player)
	-- Assign barn slot
	local barnSlot = BarnSlotManager.GetPlayerSlot(player)
	if not barnSlot then
		barnSlot = BarnSlotManager.AssignSlot(player)
	end
	
	-- Assign tower slot
	local towerSlot = TowerSlotManager.GetPlayerSlot(player)
	if not towerSlot then
		towerSlot = TowerSlotManager.AssignSlot(player)
	end
	
	-- Create tower structure
	if towerSlot then
		TowerSlotManager.GetOrCreateTower(player)
	end
	
	-- Future: Initialize Hub buildings/stalls here
	-- HubSlotManager.AssignSlot(player)
	-- HubSlotManager.CreateStall(player)
	
	return {
		barnSlot = barnSlot,
		towerSlot = towerSlot
	}
end

-- Clean up all structures when player leaves
function PlayerStructureManager.CleanupPlayerStructures(player)
	BarnSlotManager.ReleaseSlot(player)
	TowerSlotManager.ReleaseSlot(player)
	
	-- Future: Clean up Hub buildings
	-- HubSlotManager.ReleaseSlot(player)
end

-- Get all structure info for a player
function PlayerStructureManager.GetPlayerStructures(player)
	return {
		barnSlot = BarnSlotManager.GetPlayerSlot(player),
		towerSlot = TowerSlotManager.GetPlayerSlot(player),
		towerModel = TowerSlotManager.GetTowerModel(player)
	}
end

-- Helpers to create default areas
local function ensureModelWithBase(name, size, position, color, includeSpawn)
	local halfSize = Vector3.new(size.X * 0.5, size.Y * 0.5, size.Z * 0.5)
	local centerPosition = position + Vector3.new(0, halfSize.Y, 0)

	local model = workspace:FindFirstChild(name)
	if not model then
		model = Instance.new("Model")
		model.Name = name
		model.Parent = workspace
	end
	
	local base = model:FindFirstChild("Base")
	if not base then
		base = Instance.new("Part")
		base.Name = "Base"
		base.Size = size
		base.Anchored = true
		base.CanCollide = true
		base.Color = color.Color
		base.Material = Enum.Material.Concrete
		base.CFrame = CFrame.new(centerPosition)
		base.Parent = model
	end
	
	if includeSpawn then
		local spawn = model:FindFirstChild("Spawn")
		if not spawn then
			spawn = Instance.new("Part")
			spawn.Name = "Spawn"
			spawn.Size = Vector3.new(6, 1, 6)
			spawn.Anchored = true
			spawn.Transparency = 1
			spawn.CanCollide = false
			spawn.CFrame = CFrame.new(centerPosition + Vector3.new(0, 5, 0))
			spawn.Parent = model
		end
	end
	
	return model
end

-- Initialize area structures on server start
function PlayerStructureManager.InitializeAreas()
	BarnSlotManager.InitializeBarnArea()
	TowerSlotManager.InitializeTowerArea()
	
	ensureModelWithBase("Hub", Vector3.new(1000, 1, 500), Vector3.new(0, 0, 0), BrickColor.new("Medium stone grey"), true)
	ensureModelWithBase("Arena", Vector3.new(200, 1, 200), Vector3.new(0, 0, 1000), BrickColor.new("Dark red"), true)
end

return PlayerStructureManager

