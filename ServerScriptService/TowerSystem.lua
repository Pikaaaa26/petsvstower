-- TowerSystem.lua
-- Handles Tower climbing system

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

-- Cache module references
local Modules = ReplicatedStorage:WaitForChild("Modules")
local StatCalculator = require(Modules:WaitForChild("StatCalculator"))
local DataManager = require(Modules:WaitForChild("DataManager"))
local TowerSlotManager = require(Modules:WaitForChild("TowerSlotManager"))
local EquipmentSystem = require(ServerScriptService:WaitForChild("EquipmentSystem"))
local DiggingSystem = require(ServerScriptService:WaitForChild("DiggingSystem"))
local PetManager = require(ServerScriptService:WaitForChild("PetManager"))
local PetData = require(Modules:WaitForChild("PetData"))
local AIController = require(Modules:WaitForChild("AIController"))
local TowerFloorConfig = require(Modules:WaitForChild("TowerFloorConfig"))
local NotificationSystem = require(ServerScriptService:WaitForChild("NotificationSystem"))
local TeleportSystem = require(ServerScriptService:WaitForChild("TeleportSystem"))
local PetAnimationController = require(Modules:WaitForChild("PetAnimationController"))

local TowerSystem = {}

-- Active tower runs
TowerSystem.ActiveRuns = {}

-- RemoteEvents
local startTowerEvent = Instance.new("RemoteEvent")
startTowerEvent.Name = "StartTower"
startTowerEvent.Parent = ReplicatedStorage

local towerResultEvent = Instance.new("RemoteEvent")
towerResultEvent.Name = "TowerResult"
towerResultEvent.Parent = ReplicatedStorage

local continueTowerEvent = Instance.new("RemoteEvent")
continueTowerEvent.Name = "ContinueTower"
continueTowerEvent.Parent = ReplicatedStorage

local exitTowerEvent = Instance.new("RemoteEvent")
exitTowerEvent.Name = "ExitTower"
exitTowerEvent.Parent = ReplicatedStorage

local replayFloorEvent = Instance.new("RemoteEvent")
replayFloorEvent.Name = "ReplayFloor"
replayFloorEvent.Parent = ReplicatedStorage

-- Notify client that tower progress / highest floor changed
local towerProgressUpdateEvent = Instance.new("RemoteEvent")
towerProgressUpdateEvent.Name = "TowerProgressUpdate"
towerProgressUpdateEvent.Parent = ReplicatedStorage

-- TowerInfo interaction remotes
local towerOpenInfoEvent = Instance.new("RemoteEvent")
towerOpenInfoEvent.Name = "TowerOpenInfo"
towerOpenInfoEvent.Parent = ReplicatedStorage

local towerAddCommentEvent = Instance.new("RemoteEvent")
towerAddCommentEvent.Name = "TowerAddComment"
towerAddCommentEvent.Parent = ReplicatedStorage

local towerDeleteCommentEvent = Instance.new("RemoteEvent")
towerDeleteCommentEvent.Name = "TowerDeleteComment"
towerDeleteCommentEvent.Parent = ReplicatedStorage

-- Ensure/update the TowerInfo SurfaceGui for a player's tower slot
local function updateTowerInfoGui(player)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end

	local dataModule = require(playerData)
	local data = dataModule.GetData()

	local towerModel = TowerSlotManager.GetTowerModel(player)
	if not towerModel then
		return
	end

	local infoPart = towerModel:FindFirstChild("TowerInfo", true)
	if not infoPart or not infoPart:IsA("BasePart") then
		return
	end

	local gui = infoPart:FindFirstChild("TowerInfoGui")
	if not gui then
		gui = Instance.new("SurfaceGui")
		gui.Name = "TowerInfoGui"
		gui.Adornee = infoPart
		gui.Face = Enum.NormalId.Front
		gui.CanvasSize = Vector2.new(512, 512)
		gui.AlwaysOnTop = true
		gui.Parent = infoPart
	end

	for _, child in ipairs(gui:GetChildren()) do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end

	local function makeLabel(text, y, textSize)
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, -10, 0, 40)
		label.Position = UDim2.new(0, 5, 0, y)
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Font = Enum.Font.GothamBold
		label.TextSize = textSize or 22
		label.TextWrapped = true
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextYAlignment = Enum.TextYAlignment.Center
		label.Text = text
		label.Parent = gui
	end

	local ownerName = player.Name
	local highestFloor = data.highestTowerFloor or 0
	local likes = data.towerLikes or 0
	local comments = data.towerComments or {}
	local maxFloor = TowerFloorConfig.MAX_FLOOR or 20
	local nextFloor = math.min(highestFloor + 1, maxFloor)

	-- Mark TowerInfo part with owner id so other systems can resolve owner
	infoPart:SetAttribute("OwnerUserId", player.UserId)

	makeLabel("Owner: " .. ownerName, 10, 22)
	makeLabel("Cleared: " .. tostring(highestFloor), 60, 24)
	makeLabel("Next: " .. tostring(nextFloor), 100, 24)
	makeLabel("Likes: " .. tostring(likes), 140, 20)

	local startY = 190
	makeLabel("Comments:", startY, 18)
	startY = startY + 35

	local shown = 0
	for _, comment in ipairs(comments) do
		if shown >= 4 then
			break
		end
		local text
		if typeof(comment) == "table" and comment.text then
			local author = comment.authorName or "?"
			text = string.format("%s: %s", author, tostring(comment.text))
		else
			text = "- " .. tostring(comment)
		end
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -10, 0, 30)
		lbl.Position = UDim2.new(0, 5, 0, startY)
		lbl.BackgroundTransparency = 1
		lbl.TextColor3 = Color3.new(0.9, 0.9, 0.95)
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 16
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextYAlignment = Enum.TextYAlignment.Center
		lbl.TextWrapped = true
		lbl.Text = text
		lbl.Parent = gui
		startY = startY + 30
		shown = shown + 1
	end
end
-- Everyone can add comments on a tower; owners can also moderate
towerAddCommentEvent.OnServerEvent:Connect(function(player, ownerUserId, text)
	if typeof(ownerUserId) ~= "number" or typeof(text) ~= "string" then
		return
	end

	text = text:sub(1, 120) -- clamp length
	if text == "" then
		return
	end

	local owner = game:GetService("Players"):GetPlayerByUserId(ownerUserId)
	if not owner then
		return
	end

	local playerData = owner:FindFirstChild("PlayerData")
	if not playerData then
		return
	end

	local dataModule = require(playerData)
	local data = dataModule.GetData()

	data.towerComments = data.towerComments or {}
	table.insert(data.towerComments, {
		id = game:GetService("HttpService"):GenerateGUID(false),
		authorUserId = player.UserId,
		authorName = player.Name,
		text = text
	})

	dataModule.UpdateData(data)
	DataManager.SaveData(owner, data)

	updateTowerInfoGui(owner)

	-- Send updated snapshot back to the viewer
	local snapshot = {
		ownerUserId = owner.UserId,
		ownerName = owner.Name,
		highestFloor = data.highestTowerFloor or 0,
		likes = data.towerLikes or 0,
		comments = data.towerComments or {}
	}
	towerOpenInfoEvent:FireClient(player, snapshot)
end)

towerDeleteCommentEvent.OnServerEvent:Connect(function(player, ownerUserId, commentId)
	if typeof(ownerUserId) ~= "number" or typeof(commentId) ~= "string" then
		return
	end

	local owner = game:GetService("Players"):GetPlayerByUserId(ownerUserId)
	if not owner then
		return
	end

	local playerData = owner:FindFirstChild("PlayerData")
	if not playerData then
		return
	end

	local dataModule = require(playerData)
	local data = dataModule.GetData()
	data.towerComments = data.towerComments or {}

	for i = #data.towerComments, 1, -1 do
		local c = data.towerComments[i]
		if typeof(c) == "table" and c.id == commentId then
			-- Allow author or owner to delete
			if c.authorUserId == player.UserId or owner.UserId == player.UserId then
				table.remove(data.towerComments, i)
			end
			break
		end
	end

	dataModule.UpdateData(data)
	DataManager.SaveData(owner, data)

	updateTowerInfoGui(owner)

	local snapshot = {
		ownerUserId = owner.UserId,
		ownerName = owner.Name,
		highestFloor = data.highestTowerFloor or 0,
		likes = data.towerLikes or 0,
		comments = data.towerComments or {}
	}
	towerOpenInfoEvent:FireClient(player, snapshot)
end)

-- Helper: check if a player is already in an active tower run
function TowerSystem.IsPlayerInRun(player)
	for _, run in ipairs(TowerSystem.ActiveRuns) do
		if run.player == player then
			return true, run
		end
	end
	return false, nil
end



-- Attach a ProximityPrompt to the owner's TowerInfo so anyone can view/comment
function TowerSystem.SetupTowerInfoForPlayer(player)
	local towerModel = TowerSlotManager.GetTowerModel(player)
	if not towerModel then
		return
	end

	local infoPart = towerModel:FindFirstChild("TowerInfo", true)
	if not infoPart or not infoPart:IsA("BasePart") then
		return
	end

	local prompt = infoPart:FindFirstChildOfClass("ProximityPrompt")
	if not prompt then
		prompt = Instance.new("ProximityPrompt")
		prompt.Name = "TowerInfoPrompt"
		prompt.ActionText = "View Tower Info"
		prompt.ObjectText = "Tower"
		prompt.KeyboardKeyCode = Enum.KeyCode.F
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 12
		prompt.Parent = infoPart
	end

	if prompt:GetAttribute("Bound") then
		return
	end
	prompt:SetAttribute("Bound", true)

	-- Ensure the SurfaceGui is populated immediately on setup (player entry)
	updateTowerInfoGui(player)

	prompt.Triggered:Connect(function(viewer)
		local playerData = player:FindFirstChild("PlayerData")
		if not playerData then
			return
		end
		local dataModule = require(playerData)
		local data = dataModule.GetData()

		local snapshot = {
			ownerUserId = player.UserId,
			ownerName = player.Name,
			highestFloor = data.highestTowerFloor or 0,
			likes = data.towerLikes or 0,
			comments = data.towerComments or {}
		}

		towerOpenInfoEvent:FireClient(viewer, snapshot)
	end)
end

-- Start tower run (called from client after confirming floor entry outside the tower)
startTowerEvent.OnServerEvent:Connect(function(player, requestedFloor)
	-- Prevent multiple concurrent runs
	local inRun = TowerSystem.IsPlayerInRun(player)
	if inRun then
		return
	end

	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()

	-- Determine allowed starting floor (next floor after highest cleared, clamped to MAX_FLOOR)
	local maxFloor = TowerFloorConfig.MAX_FLOOR or 20
	local highestCleared = data.highestTowerFloor or 0
	local defaultStart = math.min(highestCleared + 1, maxFloor)

	local startFloor = tonumber(requestedFloor) or defaultStart
	startFloor = math.clamp(startFloor, 1, maxFloor)
	-- Do not allow skipping ahead beyond next floor
	if startFloor > defaultStart then
		startFloor = defaultStart
	end

	-- Get (or create) player's tower model
	local tower = TowerSlotManager.GetTowerModel(player)
	if not tower then
		tower = TowerSlotManager.GetOrCreateTower(player)
		if not tower then
			warn("Could not create tower for player: " .. player.Name)
			return
		end
	end

	-- Teleport player to InsideTowerSpawn for their slot
	local insideSpawn = nil
	for _, descendant in ipairs(tower:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant.Name == "InsideTowerSpawn" then
			insideSpawn = descendant
			break
		end
	end

	if player.Character and insideSpawn then
		local root = player.Character:FindFirstChild("HumanoidRootPart")
		-- Stand slightly in front of and above the inside spawn pad
		local yOffset = (insideSpawn.Size.Y * 0.5) + 3
		local forwardOffset = -4
		local targetCFrame = insideSpawn.CFrame * CFrame.new(0, yOffset, forwardOffset)
		if root then
			root.CFrame = targetCFrame
		else
			player.Character:PivotTo(targetCFrame)
		end
	end

	-- Start tower run at the resolved floor
	TowerSystem.StartRun(player, startFloor)

	-- Update TowerInfo UI to reflect any changes (e.g., first-time entry)
	updateTowerInfoGui(player)
end)

-- Start a tower run
-- startFloor: floor number to start at
-- isReplay: if true, allows replaying cleared floors without rewards
function TowerSystem.StartRun(player, startFloor, isReplay)
	isReplay = isReplay or false
	
	-- Check if player already has an active run
	for _, run in ipairs(TowerSystem.ActiveRuns) do
		if run.player == player then
			-- Already has an active run, don't start a new one
			return
		end
	end
	
	-- Get player pets from tower team
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()

	-- Determine starting floor:
	-- If replay: allow any cleared floor (1 to highestCleared)
	-- If not replay: always one floor above the highest cleared floor, up to MAX_FLOOR
	local maxFloor = TowerFloorConfig.MAX_FLOOR or 20
	local highestCleared = data.highestTowerFloor or 0
	
	if isReplay then
		-- Replay mode: allow any cleared floor (1 to highestCleared)
		startFloor = math.clamp(startFloor or 1, 1, highestCleared)
		if startFloor > highestCleared then
			NotificationSystem.Error(player, "You can only replay floors you've already cleared!")
			return
		end
	else
		-- Normal mode: always one floor above the highest cleared floor
		local desiredFloor = math.min(highestCleared + 1, maxFloor)
		startFloor = desiredFloor
	end

	-- Prevent entering tower if equipment inventory is full
	local equipmentInventory = data.equipmentInventory or {}
	local maxEquip = EquipmentSystem.MAX_INVENTORY_SIZE or 100
	if #equipmentInventory >= maxEquip then
		NotificationSystem.Error(player, "Your equipment inventory is full. Sell or manage items before entering the tower.")
		return
	end
	
	-- Use tower team (max 3 pets)
	local towerTeam = data.towerTeam or {}
	local pets = {}
	
	for _, petId in ipairs(towerTeam) do
		-- Find pet data
		for _, petData in ipairs(data.pets) do
			if petData.id == petId then
				table.insert(pets, petData)
				break
			end
		end
		
		-- Limit to 3 pets
		if #pets >= 3 then
			break
		end
	end
	
	if #pets == 0 then
		-- No pets in team, can't start
		NotificationSystem.Error(player, "You need at least 1 pet in your tower team to enter the tower!")
		return
	end
	
	-- Create run
	local run = {
		player = player,
		currentFloor = startFloor,
		pets = pets,
		spawnedPets = {},
		enemies = {},
		startTime = tick(),
		isReplay = isReplay -- Mark if this is a replay (no rewards)
	}
	
	table.insert(TowerSystem.ActiveRuns, run)
	-- Refresh TowerInfo display when a run starts (in case floors/likes changed elsewhere)
	updateTowerInfoGui(player)
	
	-- Spawn pets
	TowerSystem.SpawnPetsInTower(run)
	
	-- Spawn enemies for current floor
	TowerSystem.SpawnEnemies(run)
	
	-- Start floor loop
	TowerSystem.FloorLoop(run)
end

-- Spawn pets in tower
function TowerSystem.SpawnPetsInTower(run)
	local tower = TowerSlotManager.GetTowerModel(run.player)
	if not tower then
		return
	end
	
	-- Use dedicated spawn markers if present
	local petSpawn = tower:FindFirstChild("PetSpawn", true)
	local enemySpawn = tower:FindFirstChild("EnemySpawn", true)
	
	-- Always use the first (combat) floor for positioning; higher floors are visual only
	local floorArea = TowerSlotManager.GetFloor(run.player, 1)
	if not floorArea then
		-- Create floor 1 if it doesn't exist
		floorArea = TowerSlotManager.AddFloor(run.player, 1)
		if not floorArea then
			return
		end
	end

	-- Calculate floor center and size for tower combat
	local floorTop = floorArea.Position.Y + (floorArea.Size.Y / 2)
	local floorCenter = floorArea.Position
	local floorSize = floorArea.Size.X -- Assume square floor
	
	-- Calculate spawn layout
	local spacing = 8
	local spawnBasePos
	local rightDir = Vector3.new(1, 0, 0)
	local forwardDir = Vector3.new(0, 0, 1)
	
	if petSpawn and petSpawn:IsA("BasePart") then
		spawnBasePos = Vector3.new(petSpawn.Position.X, floorTop, petSpawn.Position.Z)
		rightDir = petSpawn.CFrame.RightVector
		-- Face from pets toward enemies (use EnemySpawn if present)
		if enemySpawn and enemySpawn:IsA("BasePart") then
			forwardDir = (Vector3.new(enemySpawn.Position.X, floorTop, enemySpawn.Position.Z) - spawnBasePos).Unit
		else
			forwardDir = petSpawn.CFrame.LookVector
		end
	else
		-- Fallback: use floor center and +Z as forward
		spawnBasePos = Vector3.new(floorArea.Position.X, floorTop, floorArea.Position.Z - 10)
	end
	
	-- Get player data for decorations and equipment (shared across all pets)
	local playerData = run.player:FindFirstChild("PlayerData")
	local decorationBuffs = {}
	local equipmentInventory = {}
	if playerData then
		local dataModule = require(playerData)
		local data = dataModule.GetData()
		decorationBuffs = StatCalculator.CalculateDecorationBuffs(data.decorations or {})
		equipmentInventory = data.equipmentInventory or {}
	end
	
	for i, petData in ipairs(run.pets) do
		-- Calculate pet-specific spawn position with layout
		local horizontalOffset = (i - 2) * spacing * rightDir
		local targetPos = spawnBasePos + horizontalOffset
		local lookAt = targetPos + forwardDir
		
		-- Position so bottom of HumanoidRootPart touches floor
		-- (PetManager.SpawnPet will adjust Y based on part size)
		local spawnCFrame = CFrame.lookAt(targetPos, lookAt)
		
		-- Prepare environment data for tower combat
		local environmentData = {
			isTowerCombat = true,
			towerFloorCenter = floorCenter,
			towerFloorSize = floorSize,
			boundaries = nil, -- Tower combat has no boundaries (pets move freely on floor)
			spawnCFrame = spawnCFrame
		}
		
		-- Use PetManager.SpawnPet to handle all spawning logic (eliminates duplication)
		local petModel = PetManager.SpawnPet(run.player, petData, nil, environmentData)
		
		if petModel then
			-- Get the controller that PetManager created
			local aiController = nil
			if PetManager.PlayerPets[run.player] then
				for _, petInfo in ipairs(PetManager.PlayerPets[run.player]) do
					if petInfo.model == petModel then
						aiController = petInfo.controller
						break
					end
				end
			end
			
			-- Store in run.spawnedPets for tracking
			-- Get stats from the controller (PetManager already calculated them)
			local stats = aiController and aiController.stats or {}

			-- Safeguard for missing stats, provide defaults to prevent AI errors
			if not stats.HP then stats.HP = 100 end
			if not stats.ATK then stats.ATK = 10 end
			if not stats.DEF then stats.DEF = 10 end
			if not stats.SPD then stats.SPD = 8 end
			if not stats.WIS then stats.WIS = 5 end

			table.insert(run.spawnedPets, {
				model = petModel,
				data = petData,
				stats = stats,
				controller = aiController
			})
		end
	end
end

-- Spawn enemies for floor
function TowerSystem.SpawnEnemies(run)
	-- Always use the first (combat) floor for positioning; higher floors are visual only
	local floorArea = TowerSlotManager.GetFloor(run.player, 1)
	if not floorArea then
		return
	end

	local tower = TowerSlotManager.GetTowerModel(run.player)
	local petSpawn = tower and tower:FindFirstChild("PetSpawn", true) or nil
	local enemySpawn = tower and tower:FindFirstChild("EnemySpawn", true) or nil
	
	-- Get floor configuration from TowerFloorConfig
	local floorConfig = TowerFloorConfig.GetFloorConfig(run.currentFloor)
	if not floorConfig then
		warn("TowerSystem: No configuration found for floor " .. run.currentFloor)
		return
	end
	
	local enemyConfigs = floorConfig.enemies or {}
	local enemyLevel = TowerFloorConfig.GetFloorEnemyLevel(run.currentFloor)
	local statMultiplier = TowerFloorConfig.GetFloorStatMultiplier(run.currentFloor)
	
	-- Track enemy index for positioning
	local enemyIndex = 0
	
	-- Spawn each enemy type according to config
	for _, enemyConfig in ipairs(enemyConfigs) do
		local enemyTypeName = enemyConfig.name
		local enemyCount = enemyConfig.count or 1
		
		-- Spawn multiple copies if count > 1
		for copyIndex = 1, enemyCount do
			enemyIndex = enemyIndex + 1
			
			-- Get enemy pet template
			local enemyTemplate = PetData.GetPetByName(enemyTypeName)
			if not enemyTemplate then
				warn("TowerSystem: Enemy template not found: " .. enemyTypeName)
				-- Skip this enemy type
			else
				-- Create enemy pet data with scaled stats
				local enemyData = {
					id = game:GetService("HttpService"):GenerateGUID(false),
					name = enemyTemplate.name,
					rarity = enemyTemplate.rarity,
					level = enemyLevel, -- Use configured level for floor
					baseStats = {},
					equipment = {},
					ascensionLevel = 0,
					skillLevel = 1
				}
				
				-- Scale base stats with configured multiplier
				for stat, value in pairs(enemyTemplate.baseStats) do
					enemyData.baseStats[stat] = math.floor(value * statMultiplier)
				end
			
				-- Calculate stats
				local stats = StatCalculator.CalculateStats({
					baseStats = enemyData.baseStats,
					level = enemyData.level,
					equipment = {},
					decorationBuffs = {},
					rarity = enemyData.rarity or "Common"
				})
				
				-- Get attack data
				-- Get floor center for boundary checking
				local floorCenter = floorArea.Position
				local floorSize = floorArea.Size.X -- Assume square floor
				
				local attackData = {
					attackType = enemyTemplate.attackType or PetData.AttackType.MELEE,
					attackPattern = enemyTemplate.attackPattern or PetData.AttackPattern.SINGLE,
					attackRange = enemyTemplate.attackRange or 5,
					isTowerCombat = true, -- Mark as tower combat mode
					towerFloorCenter = floorCenter, -- Floor center for boundary checking
					towerFloorSize = floorSize -- Floor size for boundary checking
				}
				
				-- Try to find pet model in ReplicatedStorage/PetModels
				local petModelsFolder = ReplicatedStorage:FindFirstChild("PetModels")
				local enemyModel = nil
				
				if petModelsFolder then
					local modelTemplate = petModelsFolder:FindFirstChild(enemyTemplate.name)
					if modelTemplate then
						enemyModel = modelTemplate:Clone()
						-- Ensure all parts are properly welded after cloning
						local hasWelds = false
						for _, descendant in ipairs(enemyModel:GetDescendants()) do
							if descendant:IsA("WeldConstraint") or descendant:IsA("Weld") then
								hasWelds = true
								break
							end
						end
						
						-- If no welds found, create basic welds
						if not hasWelds then
							local torso = enemyModel:FindFirstChild("Torso")
							if torso then
								for _, part in ipairs(enemyModel:GetChildren()) do
									if part:IsA("BasePart") and part ~= torso then
										local existingWeld = part:FindFirstChildOfClass("WeldConstraint")
										if not existingWeld then
											local weld = Instance.new("WeldConstraint")
											weld.Part0 = torso
											weld.Part1 = part
											weld.Parent = torso
										end
									end
								end
							end
						end
					end
				end
				
				-- Fallback to basic placeholder if no model found
				if not enemyModel then
					enemyModel = Instance.new("Model")
					enemyModel.Name = "Enemy " .. enemyTemplate.name
					
					local part = Instance.new("Part")
					part.Name = "Torso"
					part.Size = Vector3.new(2, 2, 1)
					part.BrickColor = BrickColor.new("Bright red") -- Red to indicate enemy
					part.Parent = enemyModel
					
					local humanoid = Instance.new("Humanoid")
					humanoid.MaxHealth = stats.HP or 100
					humanoid.Health = humanoid.MaxHealth
					humanoid.Parent = enemyModel
					
					enemyModel.PrimaryPart = part
				else
					-- Update name and ensure PrimaryPart
					enemyModel.Name = "Enemy " .. enemyTemplate.name
					if not enemyModel.PrimaryPart then
						local torso = enemyModel:FindFirstChild("Torso") or enemyModel:FindFirstChild("HumanoidRootPart")
						if torso and torso:IsA("BasePart") then
							enemyModel.PrimaryPart = torso
						else
							for _, child in ipairs(enemyModel:GetDescendants()) do
								if child:IsA("BasePart") then
									enemyModel.PrimaryPart = child
									break
								end
							end
						end
					end
					
					-- Note: No collision setup here - match Barn behavior (models keep their original collision settings)
					
					-- Make enemy red to distinguish from player pets
					if enemyModel.PrimaryPart then
						enemyModel.PrimaryPart.BrickColor = BrickColor.new("Bright red")
					end
					
					-- Update humanoid stats
					local humanoid = enemyModel:FindFirstChildOfClass("Humanoid")
					if humanoid then
						humanoid.MaxHealth = stats.HP or 100
						humanoid.Health = humanoid.MaxHealth
						-- Use logarithmic speed calculation (AI controller will also set this, but set it here too for consistency)
						local spd = stats.SPD or 8
						humanoid.WalkSpeed = AIController.CalculateWalkSpeed(spd)
					end
				end
				
				enemyModel.Parent = workspace
				
				-- Position enemy on the floor using HumanoidRootPart (PrimaryPart) directly
				-- HumanoidRootPart is scaled to cover the whole body and has collision enabled
				local primaryPart = enemyModel.PrimaryPart
				if primaryPart then
					-- Calculate floor surface position (top of floor part)
					local floorTop = floorArea.Position.Y + (floorArea.Size.Y / 2)

					-- Layout along EnemySpawn's local X with spacing
					local totalEnemies = 0
					for _, config in ipairs(enemyConfigs) do
						totalEnemies = totalEnemies + (config.count or 1)
					end
					local spacing = math.max(5, math.min(10, 50 / totalEnemies))

					local spawnBasePos
					local rightDir = Vector3.new(1, 0, 0)
					local forwardDir = Vector3.new(0, 0, -1)
				
					if enemySpawn and enemySpawn:IsA("BasePart") then
						spawnBasePos = Vector3.new(enemySpawn.Position.X, floorTop, enemySpawn.Position.Z)
						rightDir = enemySpawn.CFrame.RightVector
						-- Face toward player pets (PetSpawn) if available
						if petSpawn and petSpawn:IsA("BasePart") then
							forwardDir = (Vector3.new(petSpawn.Position.X, floorTop, petSpawn.Position.Z) - spawnBasePos).Unit
						else
							forwardDir = enemySpawn.CFrame.LookVector
						end
					else
						-- Fallback: opposite side of floor, facing -Z
						spawnBasePos = Vector3.new(floorArea.Position.X, floorTop, floorArea.Position.Z + 10)
					end

					local startOffset = -(totalEnemies - 1) * spacing / 2
					local horizontalOffset = (startOffset + (enemyIndex - 1) * spacing) * rightDir
					local targetPos = spawnBasePos + horizontalOffset
					local lookAt = targetPos + forwardDir
					
					-- Position HumanoidRootPart center so bottom touches floor
					-- Since HumanoidRootPart is scaled to cover the body, position it so bottom touches floor
					local halfHeight = primaryPart.Size.Y / 2
					local targetY = floorTop + halfHeight
					targetPos = Vector3.new(targetPos.X, targetY, targetPos.Z)
					
					enemyModel:PivotTo(CFrame.lookAt(targetPos, lookAt))
				else
					warn("No PrimaryPart (HumanoidRootPart) found for enemy: " .. enemyModel.Name)
				end
			
				-- Store enemy data on model (but mark as enemy - no PetData means it's an enemy)
				-- We'll use a different marker to identify it as an enemy
				local enemyMarker = Instance.new("StringValue")
				enemyMarker.Name = "IsEnemy"
				enemyMarker.Value = "true"
				enemyMarker.Parent = enemyModel
				
				-- Create AI controller for enemy (no boundaries, can move freely)
				-- Enemies will target player pets
				local aiController = AIController.Create(enemyModel, stats, nil, attackData)
				
				-- Initialize Energy and create HP/Energy bar for enemy
				enemyModel:SetAttribute("Energy", 0)
				PetManager.CreateHealthBar(enemyModel, stats.HP or 100)
				
				-- Initialize state indicator
				PetManager.UpdateStateIndicator(enemyModel, AIController.State.IDLE)
				
				table.insert(run.enemies, {
					model = enemyModel,
					data = enemyData,
					stats = stats,
					controller = aiController
				})

				-- Trigger visual pull effect for enemy spawn, if RemoteEvent exists
				if enemyTemplate.rarity and enemyModel.PrimaryPart then
					local ev = ReplicatedStorage:FindFirstChild("SpawnPullEffect")
					if ev then
						ev:FireClient(run.player, enemyTemplate.rarity, enemyModel.PrimaryPart.Position)
					end
				end
			end -- Close else block
		end -- Close copyIndex loop
	end -- Close enemyConfig loop
end

-- Floor combat loop
-- Note: Combat is now handled by AI controllers, this loop just checks win/lose conditions
function TowerSystem.FloorLoop(run)
	local connection
	connection = game:GetService("RunService").Heartbeat:Connect(function()
		-- Check if all enemies defeated
		local enemiesAlive = 0
		for _, enemy in ipairs(run.enemies) do
			if enemy.model and enemy.model.Parent then
				local humanoid = enemy.model:FindFirstChildOfClass("Humanoid")
				if humanoid and humanoid.Health > 0 then
					enemiesAlive = enemiesAlive + 1
				end
			end
		end
		
		-- Check if all pets defeated
		local petsAlive = 0
		for _, pet in ipairs(run.spawnedPets) do
			if pet.model and pet.model.Parent then
				local humanoid = pet.model:FindFirstChildOfClass("Humanoid")
				if humanoid and humanoid.Health > 0 then
					petsAlive = petsAlive + 1
				end
			end
		end
		
		-- Check win/lose conditions
		if enemiesAlive == 0 then
			-- Floor cleared - don't destroy yet, show popup
			connection:Disconnect()
			TowerSystem.FloorCleared(run)
		elseif petsAlive == 0 then
			-- Defeated - don't destroy yet, show popup
			connection:Disconnect()
			TowerSystem.RunFailed(run)
		end
	end)
end

-- Restore health for all pets in a run
function TowerSystem.RestorePetHealth(run)
	for _, pet in ipairs(run.spawnedPets) do
		if pet.model and pet.model.Parent then
			local humanoid = pet.model:FindFirstChildOfClass("Humanoid")
			if humanoid and pet.stats then
				local maxHP = pet.stats.HP or 100
				humanoid.MaxHealth = maxHP
				humanoid.Health = maxHP
				
				-- Update health bar if it exists
				local healthBar = pet.model.PrimaryPart and pet.model.PrimaryPart:FindFirstChild("HealthBar")
				if healthBar then
					local hpBar = healthBar:FindFirstChild("HPBackground") and healthBar.HPBackground:FindFirstChild("HPBar")
					if hpBar then
						hpBar.Size = UDim2.new(1, 0, 1, 0)
						hpBar.BackgroundColor3 = Color3.new(0, 1, 0) -- Green (full health)
					end
				end
			end
		end
	end
end

-- Floor cleared
function TowerSystem.FloorCleared(run)
	-- Calculate rewards BEFORE showing popup (only if not a replay)
	local reward = 0
	local equipmentReward = nil
	
	if not run.isReplay then
		-- Normal run: calculate rewards
		reward = run.currentFloor * 50
		
		local playerData = run.player:FindFirstChild("PlayerData")
		if playerData then
			local dataModule = require(playerData)
			local data = dataModule.GetData()
			
			-- Update highest cleared floor immediately on clear
			local previousHighest = data.highestTowerFloor or 0
			if run.currentFloor > previousHighest then
				data.highestTowerFloor = run.currentFloor
			end

			local maxFloor = TowerFloorConfig.MAX_FLOOR or 20
			local nextFloor = math.min((data.highestTowerFloor or 0) + 1, maxFloor)

			-- Give equipment reward (chance based on floor level)
			local equipmentChance = math.min(0.5, 0.1 + (run.currentFloor * 0.02)) -- 10% base + 2% per floor, max 50%
			if math.random() < equipmentChance then
				-- Generate equipment (higher floors = better rarity chance)
				local fakeStats = {WIS = math.min(50, run.currentFloor * 2)} -- Simulate higher WIS for better drops
				-- GetRandomEquipment now handles originalBonuses and primaryStat internally
				equipmentReward = DiggingSystem.GetRandomEquipment(fakeStats)
			end
			
			-- Store equipment reward in run for later
			run.equipmentReward = equipmentReward

			-- Persist updated tower progress immediately
			dataModule.UpdateData(data)
			DataManager.SaveData(run.player, data)

			-- Refresh TowerInfo surface GUI and notify client button label
			updateTowerInfoGui(run.player)
			if towerProgressUpdateEvent then
				towerProgressUpdateEvent:FireClient(run.player, data.highestTowerFloor or 0, maxFloor)
			end
		end
	else
		-- Replay mode: no rewards, no progress updates
		run.equipmentReward = nil
	end
	
	-- Show popup with rewards and continue/exit options
	-- Don't destroy pets/enemies yet - wait for player decision
	towerResultEvent:FireClient(run.player, "FloorCleared", run.currentFloor, reward, equipmentReward)
	
	-- Mark run as waiting for player decision
	run.waitingForDecision = true
end

-- Handle continue tower (called when player clicks Continue)
continueTowerEvent.OnServerEvent:Connect(function(player)
	-- Find the run for this player
	local run = nil
	for _, r in ipairs(TowerSystem.ActiveRuns) do
		if r.player == player and r.waitingForDecision then
			run = r
			break
		end
	end
	
	if not run then
		return
	end
	
	-- Apply rewards (only if not a replay)
	if not run.isReplay then
		local reward = run.currentFloor * 50
		local playerData = player:FindFirstChild("PlayerData")
		if playerData then
			local dataModule = require(playerData)
			local data = dataModule.GetData()
			data.currency = data.currency + reward
			
			-- Give Pet Permits: 5 per 10 levels cleared
			-- Floor 10 = 5 permits, Floor 20 = 10 permits, etc.
			-- Only give permits when clearing floors that are multiples of 10
			if run.currentFloor % 10 == 0 then
				local permitsToGive = 5
				data.petPermits = (data.petPermits or 0) + permitsToGive
				NotificationSystem.Success(player, "Earned " .. permitsToGive .. " Pet Permit(s) for clearing Floor " .. run.currentFloor .. "! (Total: " .. (data.petPermits or 0) .. ")")
				DataManager.PushPetPermitUpdate(player, data.petPermits or 0)
			end
			
			-- Equipment reward was already calculated in FloorCleared, add it now
			-- (We'll need to store it in the run)
			if run.equipmentReward then
				EquipmentSystem.AddToInventory(player, run.equipmentReward)
			end
			
			dataModule.UpdateData(data)
			DataManager.SaveData(player, data)
		end
	end
	
	-- Ensure currentFloor is valid
	if not run.currentFloor then
		run.currentFloor = 1
	end
	
	-- Check if player has reached max floor (only in normal mode, not replay)
	if not run.isReplay then
		local maxFloor = TowerFloorConfig.MAX_FLOOR or 20
		if run.currentFloor >= maxFloor then
			-- Tower complete!
			NotificationSystem.Success(player, "Congratulations! You've cleared all " .. maxFloor .. " floors of the Tower!")
			
			-- Clean up and teleport back to hub
			TowerSystem.CleanupRun(run)
			
			task.wait(3)
			TeleportSystem.TeleportPlayer(player, "Hub")
			return
		end
	end
	
	-- COMPLETELY CLEAR all models and data (do not reuse anything)
	-- Destroy all pet models (controllers will auto-disconnect when models are destroyed)
	for _, pet in ipairs(run.spawnedPets) do
		if pet.model and pet.model.Parent then
			pet.model:Destroy()
		end
	end
	
	-- Destroy all enemy models (controllers will auto-disconnect when models are destroyed)
	for _, enemy in ipairs(run.enemies) do
		if enemy.model and enemy.model.Parent then
			enemy.model:Destroy()
		end
	end
	
	-- Clear arrays completely (this ensures we don't reuse any references)
	run.spawnedPets = {}
	run.enemies = {}
	
	-- Progress to next floor
	run.currentFloor = run.currentFloor + 1
	run.waitingForDecision = false
	
	-- In replay mode, check if we've exceeded the highest cleared floor
	if run.isReplay then
		local playerData = player:FindFirstChild("PlayerData")
		if playerData then
			local dataModule = require(playerData)
			local data = dataModule.GetData()
			local highestCleared = data.highestTowerFloor or 0
			
			if run.currentFloor > highestCleared then
				-- Reached end of cleared floors, exit replay mode
				NotificationSystem.Info(player, "Reached the end of your cleared floors. Exiting replay mode.")
				TowerSystem.CleanupRun(run)
				task.wait(1)
				TeleportSystem.TeleportPlayer(player, "TowerArea")
				return
			end
		end
	end
	
	-- Create next floor if it doesn't exist
	TowerSlotManager.AddFloor(player, run.currentFloor)
	
	-- Wait a moment for cleanup to complete
	task.wait(0.1)
	
	-- SPAWN ALL NEW MODELS (do not reuse any)
	TowerSystem.SpawnPetsInTower(run)
	TowerSystem.SpawnEnemies(run)
	
	-- Restore health for all pets (after spawning new models)
	TowerSystem.RestorePetHealth(run)
	
	-- Start floor loop again
	TowerSystem.FloorLoop(run)
end)

-- Handle exit tower (called when player clicks Exit)
exitTowerEvent.OnServerEvent:Connect(function(player)
	-- Find the run for this player
	local run = nil
	for _, r in ipairs(TowerSystem.ActiveRuns) do
		if r.player == player and r.waitingForDecision then
			run = r
			break
		end
	end
	
	if not run then
		return
	end
	
	-- Apply rewards even on exit (only if floor was cleared, not if defeated, and not a replay)
	if not run.isReplay then
		local reward = run.currentFloor * 50
		local playerData = player:FindFirstChild("PlayerData")
		if playerData then
			local dataModule = require(playerData)
			local data = dataModule.GetData()
			-- Only give rewards if we have equipmentReward (meaning floor was cleared)
			if run.equipmentReward ~= nil then
				data.currency = data.currency + reward
				
				if run.equipmentReward then
					EquipmentSystem.AddToInventory(player, run.equipmentReward)
				end
				
				dataModule.UpdateData(data)
				DataManager.SaveData(player, data)
			end
		end
	end
	
	-- Clean up and teleport back outside the tower
	TowerSystem.CleanupRun(run)
	
	task.wait(1)
	TeleportSystem.TeleportPlayer(player, "TowerArea")
end)

-- Replay a cleared floor (no rewards)
replayFloorEvent.OnServerEvent:Connect(function(player, floorNumber)
	-- Prevent multiple concurrent runs
	local inRun = TowerSystem.IsPlayerInRun(player)
	if inRun then
		return
	end

	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Check if floor is cleared
	local highestCleared = data.highestTowerFloor or 0
	floorNumber = tonumber(floorNumber) or 1
	floorNumber = math.clamp(floorNumber, 1, highestCleared)
	
	if floorNumber > highestCleared then
		NotificationSystem.Error(player, "You can only replay floors you've already cleared!")
		return
	end
	
	-- Get (or create) player's tower model
	local tower = TowerSlotManager.GetTowerModel(player)
	if not tower then
		tower = TowerSlotManager.GetOrCreateTower(player)
		if not tower then
			warn("Could not create tower for player: " .. player.Name)
			return
		end
	end

	-- Teleport player to InsideTowerSpawn for their slot
	local insideSpawn = nil
	for _, descendant in ipairs(tower:GetDescendants()) do
		if descendant:IsA("BasePart") and descendant.Name == "InsideTowerSpawn" then
			insideSpawn = descendant
			break
		end
	end

	if player.Character and insideSpawn then
		local root = player.Character:FindFirstChild("HumanoidRootPart")
		-- Stand slightly in front of and above the inside spawn pad
		local yOffset = (insideSpawn.Size.Y * 0.5) + 3
		local forwardOffset = -4
		local targetCFrame = insideSpawn.CFrame * CFrame.new(0, yOffset, forwardOffset)
		if root then
			root.CFrame = targetCFrame
		else
			player.Character:PivotTo(targetCFrame)
		end
	end

	-- Start tower run in replay mode at the specified floor
	TowerSystem.StartRun(player, floorNumber, true) -- true = isReplay

	-- Update TowerInfo UI
	updateTowerInfoGui(player)
end)

-- Cleanup function for runs
function TowerSystem.CleanupRun(run)
	-- Destroy all pets and enemies
	for _, pet in ipairs(run.spawnedPets) do
		if pet.model then
			pet.model:Destroy()
		end
	end
	for _, enemy in ipairs(run.enemies) do
		if enemy.model then
			enemy.model:Destroy()
		end
	end
	
	-- Remove from active runs
	for i, r in ipairs(TowerSystem.ActiveRuns) do
		if r == run then
			table.remove(TowerSystem.ActiveRuns, i)
			break
		end
	end

	-- Also refresh the owner's TowerInfo slab once the run ends
	if run.player then
		updateTowerInfoGui(run.player)
	end
end

-- Run failed
function TowerSystem.RunFailed(run)
	-- Show defeat popup - don't destroy yet, wait for player decision
	towerResultEvent:FireClient(run.player, "Defeated", run.currentFloor, 0, nil)
	
	-- Mark run as waiting for player decision
	run.waitingForDecision = true
	run.equipmentReward = nil -- No equipment reward on defeat
end

return TowerSystem



