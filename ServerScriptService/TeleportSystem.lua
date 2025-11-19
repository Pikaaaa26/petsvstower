-- TeleportSystem.lua
-- Handles teleportation between Hub, Arena, Barn, and Tower

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Cache module references
local Modules = ReplicatedStorage:WaitForChild("Modules")
local BarnSlotManager = require(Modules:WaitForChild("BarnSlotManager"))
local TowerSlotManager = require(Modules:WaitForChild("TowerSlotManager"))

local TeleportSystem = {}
local initialized = false

-- RemoteEvent used to ask the client to open the tower entry UI
local openTowerUIEvent = ReplicatedStorage:FindFirstChild("OpenTowerUI")
if not openTowerUIEvent then
	openTowerUIEvent = Instance.new("RemoteEvent")
	openTowerUIEvent.Name = "OpenTowerUI"
	openTowerUIEvent.Parent = ReplicatedStorage
end

local function setCharacterCFrame(character, cframe)
	if not (character and character:FindFirstChild("HumanoidRootPart")) then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	end
	local root = character.HumanoidRootPart
	root.CFrame = cframe
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	if humanoid then
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
	return true
end

local function teleportToPad(character, part)
	if not (character and part and part:IsA("BasePart")) then
		return false
	end
	-- Stand slightly in front of and above the pad, based on its orientation
	local yOffset = (part.Size.Y * 0.5) + 3
	local forwardOffset = -4 -- negative Z moves "in front of" the pad's front face
	local targetCFrame = part.CFrame * CFrame.new(0, yOffset, forwardOffset)
	return setCharacterCFrame(character, targetCFrame)
end

local function teleportToCFrame(character, cframe, extraY)
	return setCharacterCFrame(character, cframe + Vector3.new(0, extraY or 6, 0))
end

local function findAreaReturnPad(areaName)
	local area = workspace:FindFirstChild(areaName)
	if not area then
		return nil
	end
	for _, child in ipairs(area:GetChildren()) do
		if child:IsA("BasePart") and child.Name == "ReturnToHub" then
			return child
		end
	end
	return nil
end

local function attachPrompt(part, actionText, callback)
	if not part then
		return
	end
	
	local prompt = part:FindFirstChildOfClass("ProximityPrompt")
	if not prompt then
		prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = actionText
		prompt.ObjectText = part.Name
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 10
		prompt.Parent = part
	end
	
	if prompt:GetAttribute("TeleportBound") then
		return
	end
	prompt:SetAttribute("TeleportBound", true)
	
	prompt.Triggered:Connect(function(player)
		callback(player)
	end)
end

-- Teleport player to location
function TeleportSystem.TeleportPlayer(player, locationName)
	local character = player.Character
	if not character or not character:FindFirstChild("HumanoidRootPart") then
		return false
	end
	
	-- Special handling for Barn - teleport to player's assigned slot
	if locationName == "Barn" or locationName == "BarnArea" then
		local areaPad = findAreaReturnPad("BarnArea")
		if areaPad then
			if teleportToPad(character, areaPad) then
				return true
			end
		end
		
		local slotNumber = BarnSlotManager.GetPlayerSlot(player)
		if not slotNumber then
			slotNumber = BarnSlotManager.AssignSlot(player)
		end
		
		if slotNumber then
			local spawnCFrame = BarnSlotManager.GetSlotSpawnArea(slotNumber)
			if spawnCFrame then
				if teleportToCFrame(character, spawnCFrame, 6) then
					return true
				end
			end
		end
		-- Fallback to default spawn if slot assignment fails
	end
	
	-- Special handling for Tower - teleport to player's assigned tower slot OUTSIDE the tower
	if locationName == "Tower" or locationName == "TowerArea" then
		local slotNumber = TowerSlotManager.GetPlayerSlot(player)
		if not slotNumber then
			slotNumber = TowerSlotManager.AssignSlot(player)
		end

		if slotNumber then
			local towerModel = TowerSlotManager.GetTowerModel(player)
			if towerModel then
				local outsideSpawn = nil
				for _, descendant in ipairs(towerModel:GetDescendants()) do
					if descendant:IsA("BasePart") and descendant.Name == "OutsideTowerSpawn" then
						outsideSpawn = descendant
						break
					end
				end

				if outsideSpawn and teleportToPad(character, outsideSpawn) then
					return true
				end
			end
		end

		-- Fallback to a generic tower area pad if we couldn't find the slot spawn
		local areaPad = findAreaReturnPad("TowerArea")
		if areaPad and teleportToPad(character, areaPad) then
			return true
		end
	end
	
	local location = workspace:FindFirstChild(locationName)
	if not location then
		warn("Location not found: " .. locationName)
		return false
	end
	
	local spawnPoint = location:FindFirstChild("Spawn")
	if not spawnPoint then
		-- Create default spawn if it doesn't exist
		spawnPoint = Instance.new("Part")
		spawnPoint.Name = "Spawn"
		spawnPoint.Size = Vector3.new(4, 1, 4)
		spawnPoint.Anchored = true
		spawnPoint.Transparency = 1
		spawnPoint.CanCollide = false
		spawnPoint.CFrame = location:GetBoundingBox().CFrame + Vector3.new(0, 5, 0)
		spawnPoint.Parent = location
	end
	
	return teleportToPad(character, spawnPoint)
end

-- Setup teleport zones in Hub
function TeleportSystem.SetupHubTeleports()
	local hub = workspace:FindFirstChild("Hub")
	if not hub then
		return
	end
	
	local function hookPad(partName, target)
		local pad = hub:FindFirstChild(partName, true)
		if pad and pad:IsA("BasePart") then
			pad.Anchored = true
			attachPrompt(pad, "Go to " .. target, function(player)
				TeleportSystem.TeleportPlayer(player, target)
			end)
		else
			warn("TeleportSystem: missing hub pad " .. partName)
		end
	end
	
	hookPad("ToBarn", "BarnArea")
	hookPad("ToTower", "TowerArea")
	hookPad("ToArena", "Arena")
end

-- Setup return teleports (from Arena, Barn, Tower back to Hub)
function TeleportSystem.SetupReturnTeleports()
	local locations = {"Arena", "BarnArea", "TowerArea"}
	
	for _, locationName in ipairs(locations) do
		local location = workspace:FindFirstChild(locationName)
		if location then
			local found = false
			for _, descendant in ipairs(location:GetDescendants()) do
				if descendant:IsA("BasePart") and descendant.Name == "ReturnToHub" then
					found = true
					descendant.Anchored = true
					attachPrompt(descendant, "Return to Hub", function(player)
						TeleportSystem.TeleportPlayer(player, "Hub")
					end)
				end
			end
			
			if not found then
				warn("TeleportSystem: missing ReturnToHub pads in " .. locationName)
			end
		end
	end
end

-- Setup tower entry prompts outside each tower slot
function TeleportSystem.SetupTowerEntryPrompts()
	local towerArea = workspace:FindFirstChild("TowerArea")
	if not towerArea then
		return
	end

	for _, descendant in ipairs(towerArea:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant.Name == "OutsideTowerSpawn" then
			descendant.Anchored = true
			attachPrompt(descendant, "Enter Tower", function(player)
				openTowerUIEvent:FireClient(player)
			end)
		end
	end
end

-- Initialize teleport system
function TeleportSystem.Initialize()
	if initialized then
		return
	end
	initialized = true
	
	task.delay(1, function()
		TeleportSystem.SetupHubTeleports()
		TeleportSystem.SetupReturnTeleports()
		TeleportSystem.SetupTowerEntryPrompts()
	end)
end

-- Auto-initialize as fallback (GameInitializer will call again safely)
TeleportSystem.Initialize()

return TeleportSystem

