-- BarnSlotManager.lua
-- Manages barn slot assignment for players in the shared barn area

local Workspace = game.Workspace

local BarnSlotManager = {}

local SLOT_SIZE = 180
local MAX_SLOTS = 10

local FALLBACK_POSITIONS = {
	Vector3.new(-400, 0, 500), Vector3.new(-200, 0, 500), Vector3.new(0, 0, 500),
	Vector3.new(200, 0, 500), Vector3.new(400, 0, 500),
	Vector3.new(-400, 0, 700), Vector3.new(-200, 0, 700), Vector3.new(0, 0, 700),
	Vector3.new(200, 0, 700), Vector3.new(400, 0, 700),
}

local slotAssignments = {}
local slotOwners = {}
local slotModels = {}
local initialized = false

local function findSlotModel(area, name)
	local model = area:FindFirstChild(name)
	if model then
		return model
	end
	for _, descendant in ipairs(area:GetDescendants()) do
		if descendant:IsA("Model") and descendant.Name == name then
			return descendant
		end
	end
	return nil
end

local function buildSlotInfo(slotNumber, model)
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
				if not info.floorPart and object.Name == "Floor" then
					info.floorPart = object
				end
			elseif object:IsA("ProximityPrompt") then
				table.insert(info.prompts, object)
			end
		end
	end

	local spawnPos = info.fallbackPosition
	if info.floorPart then
		local floor = info.floorPart
		spawnPos = floor.Position + Vector3.new(0, floor.Size.Y * 0.5 + 2, 0)
	end
	info.spawnCFrame = CFrame.new(spawnPos)
	return info
end

local function createDefaultSlots()
	local barnArea = Workspace:FindFirstChild("BarnArea")
	if not barnArea then
		barnArea = Instance.new("Model")
		barnArea.Name = "BarnArea"
		barnArea.Parent = Workspace
	end

	for slotNumber = 1, MAX_SLOTS do
		local slotModel = Instance.new("Model")
		slotModel.Name = "BarnSlot_" .. slotNumber
		slotModel.Parent = barnArea

		local floor = Instance.new("Part")
		floor.Name = "Floor"
		floor.Size = Vector3.new(180, 1, 180)
		floor.Position = FALLBACK_POSITIONS[slotNumber] + Vector3.new(0, 0.5, 0)
		floor.Anchored = true
		floor.BrickColor = BrickColor.new("Earth green")
		floor.Parent = slotModel
	end
end

local function discoverSlots()
	slotModels = {}
	local barnArea = Workspace:FindFirstChild("BarnArea")
	if not barnArea then
		return false
	end

	for slotNumber = 1, MAX_SLOTS do
		local model = findSlotModel(barnArea, "BarnSlot_" .. slotNumber)
		if model then
			slotModels[slotNumber] = buildSlotInfo(slotNumber, model)
		else
			slotModels[slotNumber] = buildSlotInfo(slotNumber, nil)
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

function BarnSlotManager.AssignSlot(player)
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

	warn("All barn slots are taken! Player: " .. player.Name)
	return nil
end

function BarnSlotManager.ReleaseSlot(player)
	ensureInitialized()

	local slotNumber = slotAssignments[player]
	if slotNumber then
		slotAssignments[player] = nil
		slotOwners[slotNumber] = nil
		setSlotActive(slotNumber, false)
	end
end

function BarnSlotManager.GetPlayerSlot(player)
	return slotAssignments[player]
end

function BarnSlotManager.GetSlotPosition(slotNumber)
	ensureInitialized()
	local info = slotModels[slotNumber]
	if info and info.spawnCFrame then
		return info.spawnCFrame.Position
	end
	return FALLBACK_POSITIONS[slotNumber]
end

function BarnSlotManager.GetSlotSpawnArea(slotNumber)
	ensureInitialized()
	local info = slotModels[slotNumber]
	if info and info.spawnCFrame then
		return info.spawnCFrame
	end
	return CFrame.new(BarnSlotManager.GetSlotPosition(slotNumber))
end

function BarnSlotManager.GetSlotDecorationArea(slotNumber)
	return BarnSlotManager.GetSlotSpawnArea(slotNumber)
end

function BarnSlotManager.IsPositionInSlot(position, slotNumber)
	ensureInitialized()
	local info = slotModels[slotNumber]
	local center = info and info.spawnCFrame and info.spawnCFrame.Position or FALLBACK_POSITIONS[slotNumber]
	if not center then
		return false
	end

	local halfSize = SLOT_SIZE / 2
	local minX = center.X - halfSize
	local maxX = center.X + halfSize
	local minZ = center.Z - halfSize
	local maxZ = center.Z + halfSize

	return position.X >= minX and position.X <= maxX and
	       position.Z >= minZ and position.Z <= maxZ
end

function BarnSlotManager.GetSlotBoundaries(slotNumber)
	ensureInitialized()
	local info = slotModels[slotNumber]
	local center = info and info.spawnCFrame and info.spawnCFrame.Position or FALLBACK_POSITIONS[slotNumber]
	local halfSize = SLOT_SIZE / 2
	return {
		minX = center.X - halfSize,
		maxX = center.X + halfSize,
		minZ = center.Z - halfSize,
		maxZ = center.Z + halfSize,
		center = center
	}
end

function BarnSlotManager.InitializeBarnArea()
	ensureInitialized()
end

local Players = game:GetService("Players")
Players.PlayerRemoving:Connect(function(player)
	BarnSlotManager.ReleaseSlot(player)
end)

return BarnSlotManager

