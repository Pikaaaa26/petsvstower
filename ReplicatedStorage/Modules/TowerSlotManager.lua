-- TowerSlotManager.lua
-- Manages tower slot assignment for players in the shared tower area

local Workspace = game.Workspace

local TowerSlotManager = {}

local SLOT_SIZE = 200
local MAX_SLOTS = 10
local FLOOR_HEIGHT = 40
local FLOOR_SIZE = 100

local FALLBACK_POSITIONS = {
	Vector3.new(-400, 0, -500), Vector3.new(-200, 0, -500), Vector3.new(0, 0, -500),
	Vector3.new(200, 0, -500), Vector3.new(400, 0, -500),
	Vector3.new(-400, 0, -700), Vector3.new(-200, 0, -700), Vector3.new(0, 0, -700),
	Vector3.new(200, 0, -700), Vector3.new(400, 0, -700),
}

local slotAssignments = {}
local slotOwners = {}
local slotModels = {}
local towerModels = {}
local initialized = false

local function findSlotModel(area, name)
	local direct = area:FindFirstChild(name)
	if direct then
		return direct
	end
	for _, descendant in ipairs(area:GetDescendants()) do
		if descendant:IsA("Model") and descendant.Name == name then
			return descendant
		end
	end
	return nil
end

local function recordSlot(slotNumber, model)
	local info = {
		model = model,
		parts = {},
		original = {},
		prompts = {},
		fallbackPosition = FALLBACK_POSITIONS[slotNumber],
	}

	if model then
		for _, object in ipairs(model:GetDescendants()) do
			if object:IsA("BasePart") then
				info.parts[object] = true
				info.original[object] = {
					Transparency = object.Transparency,
					CanCollide = object.CanCollide,
				}
				if not info.floorPart and (object.Name == "Floor" or object.Name == "Floor1") then
					info.floorPart = object
				end
				if object.Name == "ReturnToHub" then
					info.returnPad = object
				end
			elseif object:IsA("ProximityPrompt") then
				table.insert(info.prompts, object)
			end
		end
	end

	local basePos = info.fallbackPosition
	if info.floorPart then
		local floor = info.floorPart
		basePos = floor.Position + Vector3.new(0, floor.Size.Y * 0.5 + 2, 0)
	end
	info.spawnCFrame = CFrame.new(basePos)

	info.generatedFolder = Instance.new("Folder")
	info.generatedFolder.Name = "GeneratedFloors"
	info.generatedFolder.Parent = info.model or Workspace

	return info
end

local function createDefaultSlots()
	local towerArea = Workspace:FindFirstChild("TowerArea")
	if not towerArea then
		towerArea = Instance.new("Model")
		towerArea.Name = "TowerArea"
		towerArea.Parent = Workspace
	end

	for slotNumber = 1, MAX_SLOTS do
		local slotModel = Instance.new("Model")
		slotModel.Name = "TowerSlot_" .. slotNumber
		slotModel.Parent = towerArea

		local floor = Instance.new("Part")
		floor.Name = "Floor"
		floor.Size = Vector3.new(120, 1, 120)
		floor.Position = FALLBACK_POSITIONS[slotNumber] + Vector3.new(0, 0.5, 0)
		floor.Anchored = true
		floor.BrickColor = BrickColor.new("Medium stone grey")
		floor.Parent = slotModel
	end
end

local function discoverSlots()
	slotModels = {}
	local towerArea = Workspace:FindFirstChild("TowerArea")
	if not towerArea then
		return false
	end

	for slotNumber = 1, MAX_SLOTS do
		local model = findSlotModel(towerArea, "TowerSlot_" .. slotNumber)
		if model then
			slotModels[slotNumber] = recordSlot(slotNumber, model)
		else
			slotModels[slotNumber] = recordSlot(slotNumber, nil)
		end
	end

	return true
end

local function setSlotActive(slotNumber, active)
	local info = slotModels[slotNumber]
	if not info then
		return
	end

	for part in pairs(info.parts) do
		local original = info.original[part]
		if active then
			if original then
				part.Transparency = original.Transparency
				part.CanCollide = original.CanCollide
			else
				part.Transparency = 0
				part.CanCollide = true
			end
		else
			part.Transparency = 1
			part.CanCollide = false
		end
	end

	for _, prompt in ipairs(info.prompts) do
		prompt.Enabled = active
	end

	info.active = active
end

local function ensureInitialized()
	if initialized then
		return
	end

	if not discoverSlots() then
		createDefaultSlots()
		discoverSlots()
	end

	for slotNumber = 1, MAX_SLOTS do
		setSlotActive(slotNumber, false)
	end

	initialized = true
end

function TowerSlotManager.AssignSlot(player)
	ensureInitialized()

	if slotAssignments[player] then
		return slotAssignments[player]
	end

	for slotNumber = 1, MAX_SLOTS do
		if not slotOwners[slotNumber] then
			slotAssignments[player] = slotNumber
			slotOwners[slotNumber] = player
			setSlotActive(slotNumber, true)
			return slotNumber
		end
	end

	warn("All tower slots are taken! Player: " .. player.Name)
	return nil
end

function TowerSlotManager.ReleaseSlot(player)
	ensureInitialized()

	local slotNumber = slotAssignments[player]
	if slotNumber then
		slotAssignments[player] = nil
		slotOwners[slotNumber] = nil
		setSlotActive(slotNumber, false)
		local info = slotModels[slotNumber]
		if info and info.generatedFolder then
			info.generatedFolder:ClearAllChildren()
		end
	end

	towerModels[player] = nil
end

function TowerSlotManager.GetPlayerSlot(player)
	return slotAssignments[player]
end

local function getSlotInfo(slotNumber)
	ensureInitialized()
	return slotModels[slotNumber]
end

function TowerSlotManager.GetSlotPosition(slotNumber)
	local info = getSlotInfo(slotNumber)
	if info and info.spawnCFrame then
		return info.spawnCFrame.Position
	end
	return FALLBACK_POSITIONS[slotNumber]
end

function TowerSlotManager.GetFloorPosition(slotNumber, floorNumber)
	local base = TowerSlotManager.GetSlotPosition(slotNumber)
	if not base then
		return nil
	end
	return base + Vector3.new(0, (floorNumber - 1) * FLOOR_HEIGHT, 0)
end

function TowerSlotManager.GetOrCreateTower(player)
	ensureInitialized()
	if towerModels[player] and towerModels[player].Parent then
		return towerModels[player]
	end

	local slotNumber = TowerSlotManager.GetPlayerSlot(player)
	if not slotNumber then
		return nil
	end

	local info = slotModels[slotNumber]
	if info and info.model then
		towerModels[player] = info.model
		return info.model
	end

	return nil
end

function TowerSlotManager.AddFloor(player, floorNumber)
	ensureInitialized()
	local slotNumber = TowerSlotManager.GetPlayerSlot(player)
	if not slotNumber then
		return nil
	end

	local info = slotModels[slotNumber]
	if not info then
		return nil
	end

	if floorNumber == 1 and info.floorPart then
		return info.floorPart
	end

	local floorName = "Floor" .. floorNumber
	local existing = info.generatedFolder:FindFirstChild(floorName)
	if existing then
		return existing
	end

	local floor = Instance.new("Part")
	floor.Name = floorName
	floor.Size = Vector3.new(FLOOR_SIZE, 1, FLOOR_SIZE)
	floor.Anchored = true
	floor.CanCollide = false
	floor.Transparency = 1
	floor.CFrame = info.spawnCFrame + Vector3.new(0, (floorNumber - 1) * FLOOR_HEIGHT, 0)
	floor.Parent = info.generatedFolder

	-- Visual tower block for progress preview (120x40x120 stacked per floor)
	-- Use the slot center as the base for stacking visuals
	local basePos = info.spawnCFrame.Position
	local visual = Instance.new("Part")
	visual.Name = "VisualFloor" .. floorNumber
	visual.Size = Vector3.new(120, 40, 120)
	visual.Anchored = true
	visual.CanCollide = true
	visual.Material = Enum.Material.Concrete
	visual.Color = BrickColor.new("Dark stone grey").Color
	visual.CFrame = CFrame.new(basePos + Vector3.new(0, 20 + (floorNumber - 1) * 40, 0))
	visual.Parent = info.generatedFolder

	return floor
end

function TowerSlotManager.GetTowerModel(player)
	return towerModels[player]
end

function TowerSlotManager.GetFloor(player, floorNumber)
	local slotNumber = TowerSlotManager.GetPlayerSlot(player)
	if not slotNumber then
		return nil
	end

	local info = slotModels[slotNumber]
	if not info then
		return nil
	end

	if floorNumber == 1 and info.floorPart then
		return info.floorPart
	end

	return info.generatedFolder:FindFirstChild("Floor" .. floorNumber)
end

function TowerSlotManager.GetHighestFloor(player)
	local slotNumber = TowerSlotManager.GetPlayerSlot(player)
	if not slotNumber then
		return 0
	end

	local info = slotModels[slotNumber]
	if not info then
		return 0
	end

	local highest = info.floorPart and 1 or 0
	for _, child in ipairs(info.generatedFolder:GetChildren()) do
		local num = tonumber(child.Name:match("%d+"))
		if num and num > highest then
			highest = num
		end
	end
	return highest
end

function TowerSlotManager.IsPositionInSlot(position, slotNumber)
	local center = TowerSlotManager.GetSlotPosition(slotNumber)
	if not center then
		return false
	end

	local halfSize = SLOT_SIZE / 2
	return position.X >= center.X - halfSize and position.X <= center.X + halfSize
	   and position.Z >= center.Z - halfSize and position.Z <= center.Z + halfSize
end

function TowerSlotManager.GetSlotBoundaries(slotNumber)
	local center = TowerSlotManager.GetSlotPosition(slotNumber)
	local halfSize = SLOT_SIZE / 2
	return {
		minX = center.X - halfSize,
		maxX = center.X + halfSize,
		minZ = center.Z - halfSize,
		maxZ = center.Z + halfSize,
		center = center
	}
end

function TowerSlotManager.InitializeTowerArea()
	ensureInitialized()
end

local Players = game:GetService("Players")
Players.PlayerRemoving:Connect(function(player)
	TowerSlotManager.ReleaseSlot(player)
end)

return TowerSlotManager
