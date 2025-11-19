-- DecorationSystem.lua
-- Handles barn decoration placement and buffs

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")
local Workspace = game:GetService("Workspace")

-- Cache module references
local Modules = ReplicatedStorage:WaitForChild("Modules")
local StatCalculator = require(Modules:WaitForChild("StatCalculator"))
local DataManager = require(Modules:WaitForChild("DataManager"))
local BarnSlotManager = require(Modules:WaitForChild("BarnSlotManager"))
local PetManager = require(ServerScriptService:WaitForChild("PetManager"))

local DecorationSystem = {}

-- Get decoration models from ReplicatedStorage
local DecorationAssets = ReplicatedStorage:FindFirstChild("Assets")
local DecorationModelsFolder = DecorationAssets and DecorationAssets:FindFirstChild("Decorations")

-- Helper: find all DecorationPad* parts for a given slot
local function getDecorationPads(slotNumber)
	local barnArea = Workspace:FindFirstChild("BarnArea")
	if not barnArea then
		return {}
	end

	local slotModel = nil
	for _, descendant in ipairs(barnArea:GetDescendants()) do
		if descendant:IsA("Model") and descendant.Name == ("BarnSlot_" .. slotNumber) then
			slotModel = descendant
			break
		end
	end

	if not slotModel then
		return {}
	end

	local pads = {}
	for _, part in ipairs(slotModel:GetDescendants()) do
		if part:IsA("BasePart") and string.sub(part.Name, 1, 13) == "DecorationPad" then
			table.insert(pads, part)
		end
	end

	table.sort(pads, function(a, b)
		return a.Name < b.Name
	end)

	return pads, slotModel
end

-- Decoration templates
DecorationSystem.Decorations = {
	{
		name = "Training Dummy",
		buffs = { ATK = 0.1 }, -- 10% ATK boost
		cost = 500
	},
	{
		name = "Armor Stand",
		buffs = { DEF = 0.1 }, -- 10% DEF boost
		cost = 500
	},
	{
		name = "Speed Track",
		buffs = { SPD = 0.1 }, -- 10% SPD boost
		cost = 500
	},
	{
		name = "Wisdom Shrine",
		buffs = { WIS = 0.15 }, -- 15% WIS boost
		cost = 1000
	},
	{
		name = "Health Fountain",
		buffs = { HP = 0.2 }, -- 20% HP boost
		cost = 1500
	},
	{
		name = "Master Statue",
		buffs = { ATK = 0.15, DEF = 0.15, SPD = 0.15 }, -- 15% to all
		cost = 5000
	}
}

-- RemoteEvents
local placeDecorationEvent = Instance.new("RemoteEvent")
placeDecorationEvent.Name = "PlaceDecoration"
placeDecorationEvent.Parent = ReplicatedStorage

local removeDecorationEvent = Instance.new("RemoteEvent")
removeDecorationEvent.Name = "RemoveDecoration"
removeDecorationEvent.Parent = ReplicatedStorage

-- Place decoration
placeDecorationEvent.OnServerEvent:Connect(function(player, decorationName, position)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	-- Find decoration template
	local template = nil
	for _, dec in ipairs(DecorationSystem.Decorations) do
		if dec.name == decorationName then
			template = dec
			break
		end
	end
	
	if not template then
		return
	end

	-- Determine placement position
	local slotNumber = BarnSlotManager.GetPlayerSlot(player)
	if not slotNumber then
		warn("Player has no assigned barn slot")
		return
	end

	local placePosition
	if position then
		-- Use provided position (validate inside slot)
		local positionVector = Vector3.new(position.X, position.Y, position.Z)
		if not BarnSlotManager.IsPositionInSlot(positionVector, slotNumber) then
			warn("Decoration position is outside player's assigned slot")
			return
		end
		placePosition = positionVector
	else
		-- Auto-place on one of the DecorationPad parts if available, otherwise slot center.
		-- Ensure only one decoration occupies a given pad (like equipment slots).
		local pads = getDecorationPads(slotNumber)
		local chosenPad = nil

		if #pads > 0 then
			-- Build a set of occupied pads based on existing decorations' positions
			local dataModule = require(playerData)
			local data = dataModule.GetData()
			local existing = data.decorations or {}

			local function padIsOccupied(pad)
				for _, dec in ipairs(existing) do
					if dec.position then
						local pos = Vector3.new(dec.position[1], dec.position[2], dec.position[3])
						if (pos - pad.Position).Magnitude < 2 then
							return true
						end
					end
				end
				return false
			end

			for _, pad in ipairs(pads) do
				if not padIsOccupied(pad) then
					chosenPad = pad
					break
				end
			end
		end

		if chosenPad then
			placePosition = chosenPad.Position + Vector3.new(0, 1, 0)
		else
			-- All pads filled (or none exist) - fallback: position at slot center
			local slotPos = BarnSlotManager.GetSlotPosition(slotNumber)
			if not slotPos then
				return
			end
			placePosition = slotPos + Vector3.new(0, 2, 0)
		end
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Check if player has enough currency
	if data.currency < template.cost then
		return
	end
	
	-- Deduct currency
	data.currency = data.currency - template.cost
	
	-- Create decoration instance
	local decoration = {
		id = HttpService:GenerateGUID(false),
		name = template.name,
		buffs = template.buffs,
		position = {placePosition.X, placePosition.Y, placePosition.Z},
		rotation = {0, 0, 0} -- Can be expanded
	}
	
	-- Add to player's decorations
	table.insert(data.decorations, decoration)
	
	-- Save data
	dataModule.UpdateData(data)
	DataManager.SaveData(player, data)
	
	-- Spawn decoration model
	DecorationSystem.SpawnDecoration(player, decoration)
	
	-- Update pet stats in-place (without respawning)
	PetManager.UpdatePetStats(player)
end)

-- Remove decoration
removeDecorationEvent.OnServerEvent:Connect(function(player, decorationId)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Find and remove decoration
	for i, dec in ipairs(data.decorations) do
		if dec.id == decorationId then
			table.remove(data.decorations, i)
			break
		end
	end
	
	-- Save data
	dataModule.UpdateData(data)
	DataManager.SaveData(player, data)
	
	-- Remove decoration model
	local decorationModel = workspace:FindFirstChild(decorationId, true)
	if decorationModel then
		decorationModel:Destroy()
	end
	
	-- Update pet stats in-place (without respawning)
	PetManager.UpdatePetStats(player)
end)

-- Spawn decoration model
function DecorationSystem.SpawnDecoration(player, decorationData)
	-- Find the decoration model in ReplicatedStorage
	local decorationModel = nil
	
	if not DecorationAssets then
		warn("[DecorationSystem] ReplicatedStorage/Assets not found!")
		return
	end
	
	if not DecorationModelsFolder then
		warn("[DecorationSystem] ReplicatedStorage/Assets/Decorations not found!")
		return
	end
	
	-- Try to find model by exact name match
	decorationModel = DecorationModelsFolder:FindFirstChild(decorationData.name)
	
	-- If not found, try alternative name formats
	if not decorationModel then
		local nameNoSpaces = decorationData.name:gsub(" ", "")
		decorationModel = DecorationModelsFolder:FindFirstChild(nameNoSpaces)
	end
	
	if not decorationModel then
		local nameUnderscore = decorationData.name:gsub(" ", "_")
		decorationModel = DecorationModelsFolder:FindFirstChild(nameUnderscore)
	end
	
	if decorationModel then
		decorationModel = decorationModel:Clone()
	else
		warn("[DecorationSystem] Decoration model not found for: " .. tostring(decorationData.name))
		return
	end
	
	-- Set the decoration ID as the model name
	decorationModel.Name = decorationData.id
	
	-- Position in player's barn slot
	local slotNumber = BarnSlotManager.GetPlayerSlot(player)
	
	local targetPosition = nil
	local parentInstance = workspace
	
	if not slotNumber then
		slotNumber = BarnSlotManager.AssignSlot(player)
	end
	
	if slotNumber then
		local pads, slotModel = getDecorationPads(slotNumber)
		
		-- Priority 1: If we have a saved position, try to find the closest pad to it
		if decorationData.position and #pads > 0 then
			local savedPos = Vector3.new(
				decorationData.position[1],
				decorationData.position[2],
				decorationData.position[3]
			)
			
			if savedPos.Magnitude >= 1 then
				local closestPad = nil
				local closestDist = math.huge
				
				for _, pad in ipairs(pads) do
					local dist = (pad.Position - savedPos).Magnitude
					if dist < closestDist then
						closestDist = dist
						closestPad = pad
					end
				end
				
				if closestPad and closestDist < 10 then
					targetPosition = closestPad.Position + Vector3.new(0, 0.5, 0)
					
					local decorationBox = nil
					local parentModel = closestPad.Parent
					if parentModel then
						for _, child in ipairs(parentModel:GetChildren()) do
							if child:IsA("Model") and string.find(child.Name, "DecorationBox") then
								decorationBox = child
								break
							end
						end
					end
					
					if decorationBox then
						parentInstance = decorationBox
					else
						parentInstance = closestPad
					end
				else
					if closestDist >= 10 then
						warn("[DecorationSystem] Saved position far from pad, using saved position")
					end
					targetPosition = savedPos
					if slotModel then
						parentInstance = slotModel
					end
				end
			else
				decorationData.position = nil
			end
		end
		
		-- Priority 2: If no valid saved position, use first available pad
		if not targetPosition and #pads > 0 then
			targetPosition = pads[1].Position + Vector3.new(0, 0.5, 0)
			parentInstance = pads[1]
		end
		
		-- Priority 3: If no pads, use slot center
		if not targetPosition then
			local slotPos = BarnSlotManager.GetSlotPosition(slotNumber)
			if slotPos then
				targetPosition = slotPos + Vector3.new(0, 2, 0)
			end
			if slotModel then
				parentInstance = slotModel
			end
		end
	end

	if not targetPosition then
		if slotNumber then
			local slotPos = BarnSlotManager.GetSlotPosition(slotNumber)
			if slotPos then
				targetPosition = slotPos + Vector3.new(0, 2, 0)
			end
		end
		
		if not targetPosition then
			targetPosition = Vector3.new(0, 2, 0)
			warn("[DecorationSystem] No target position found, using origin fallback")
		end
	end

	-- Position the model using PrimaryPart
	if decorationModel.PrimaryPart then
		decorationModel:PivotTo(CFrame.new(targetPosition))
	else
		decorationModel:MoveTo(targetPosition)
	end

	decorationModel.Parent = parentInstance
	
	-- Add label
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.new(0, 200, 0, 50)
	billboard.StudsOffset = Vector3.new(0, 6, 0) -- Higher offset for taller statues
	billboard.AlwaysOnTop = true
	billboard.Parent = decorationModel.PrimaryPart or decorationModel:FindFirstChildOfClass("BasePart")
	
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Text = decorationData.name
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Parent = billboard
end

-- Load decorations for player
function DecorationSystem.LoadPlayerDecorations(player)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Spawn all decorations
	for _, decoration in ipairs(data.decorations) do
		DecorationSystem.SpawnDecoration(player, decoration)
	end
end

return DecorationSystem


