-- PetManager.lua
-- Manages pet spawning and lifecycle

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")

-- Cache module references
local Modules = ReplicatedStorage:WaitForChild("Modules")
local PetData = require(Modules:WaitForChild("PetData"))
local StatCalculator = require(Modules:WaitForChild("StatCalculator"))
local AIController = require(Modules:WaitForChild("AIController"))
local DataManager = require(Modules:WaitForChild("DataManager"))
local BarnSlotManager = require(Modules:WaitForChild("BarnSlotManager"))
local VFXManager = require(Modules:WaitForChild("VFXManager"))
local PetAnimationController = require(Modules:WaitForChild("PetAnimationController"))
local EquipmentSystem = require(ServerScriptService:WaitForChild("EquipmentSystem"))

local PetManager = {}

-- RemoteEvent for spawn pull effects (used by clients with PullEffectManager)
local spawnPullEffectEvent = ReplicatedStorage:FindFirstChild("SpawnPullEffect")
if not spawnPullEffectEvent then
	spawnPullEffectEvent = Instance.new("RemoteEvent")
	spawnPullEffectEvent.Name = "SpawnPullEffect"
	spawnPullEffectEvent.Parent = ReplicatedStorage
end

-- Store active pets per player
PetManager.PlayerPets = {}

-- Note: Using HumanoidRootPart (PrimaryPart) directly for positioning
-- HumanoidRootPart is scaled to cover the whole body and has collision enabled

-- Create HP and Energy bar billboard for a pet
function PetManager.CreateHealthBar(petModel, maxHP)
	if not petModel or not petModel.PrimaryPart then
		return
	end
	
	-- Remove existing health bar if present
	local existingBar = petModel:FindFirstChild("HealthBar")
	if existingBar then
		existingBar:Destroy()
	end
	
	-- Create BillboardGui
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "HealthBar"
	-- Slightly smaller, more compact bar
	billboard.Size = UDim2.new(0, 140, 0, 40)
	billboard.StudsOffset = Vector3.new(0, 3, 0)
	billboard.AlwaysOnTop = true
	-- Limit visibility so barn/tower billboards don't bleed across areas
	billboard.MaxDistance = 200
	billboard.ResetOnSpawn = false
	billboard.Parent = petModel.PrimaryPart
	
	-- HP Bar background (thinner)
	local hpBg = Instance.new("Frame")
	hpBg.Name = "HPBackground"
	hpBg.Size = UDim2.new(1, 0, 0, 8)
	hpBg.Position = UDim2.new(0, 0, 0, 0)
	hpBg.BackgroundColor3 = Color3.new(0.2, 0.2, 0.2)
	hpBg.BorderSizePixel = 1
	hpBg.BorderColor3 = Color3.new(0, 0, 0)
	hpBg.Parent = billboard
	
	-- HP Bar fill
	local hpBar = Instance.new("Frame")
	hpBar.Name = "HPBar"
	hpBar.Size = UDim2.new(1, 0, 1, 0)
	hpBar.Position = UDim2.new(0, 0, 0, 0)
	hpBar.BackgroundColor3 = Color3.new(0, 1, 0) -- Green
	hpBar.BorderSizePixel = 0
	hpBar.Parent = hpBg
	
	-- Energy Bar background (positioned below HP bar with spacing)
	local energyBg = Instance.new("Frame")
	energyBg.Name = "EnergyBackground"
	energyBg.Size = UDim2.new(1, 0, 0, 4)
	energyBg.Position = UDim2.new(0, 0, 0, 10) -- 8 (HP) + 2 (spacing)
	energyBg.BackgroundColor3 = Color3.new(0.1, 0.1, 0.1)
	energyBg.BorderSizePixel = 1
	energyBg.BorderColor3 = Color3.new(0, 0, 0)
	energyBg.Parent = billboard
	
	-- Energy Bar fill
	local energyBar = Instance.new("Frame")
	energyBar.Name = "EnergyBar"
	energyBar.Size = UDim2.new(0, 0, 1, 0) -- Start at 0 (empty)
	energyBar.Position = UDim2.new(0, 0, 0, 0)
	energyBar.BackgroundColor3 = Color3.new(1, 0.8, 0) -- Yellow/Orange
	energyBar.BorderSizePixel = 0
	energyBar.ZIndex = 2 -- Ensure it's above the background
	energyBar.Parent = energyBg

	-- Numeric HP text
	local hpText = Instance.new("TextLabel")
	hpText.Name = "HPText"
	hpText.Size = UDim2.new(1, -4, 0, 10)
	hpText.Position = UDim2.new(0, 2, 0, -12)
	hpText.BackgroundTransparency = 1
	hpText.TextColor3 = Color3.new(1, 1, 1)
	hpText.TextStrokeTransparency = 0.5
	hpText.TextStrokeColor3 = Color3.new(0, 0, 0)
	hpText.Font = Enum.Font.Gotham
	hpText.TextSize = 10
	hpText.Text = ""
	hpText.ZIndex = 3
	hpText.Parent = billboard

	-- Numeric Energy text (for debugging regen/skills)
	local energyText = Instance.new("TextLabel")
	energyText.Name = "EnergyText"
	energyText.Size = UDim2.new(1, -4, 0, 10)
	energyText.Position = UDim2.new(0, 2, 0, 22)
	energyText.BackgroundTransparency = 1
	energyText.TextColor3 = Color3.new(1, 1, 1)
	energyText.TextStrokeTransparency = 0.5
	energyText.TextStrokeColor3 = Color3.new(0, 0, 0)
	energyText.Font = Enum.Font.Gotham
	energyText.TextSize = 10
	energyText.Text = "EN: 0"
	energyText.ZIndex = 3
	energyText.Parent = billboard
	
	-- Update function (will be called by AI controller or other systems)
	local function updateHealthBar(currentHP, maxHP)
		if hpBar and hpBar.Parent then
			local healthPercent = math.clamp(currentHP / maxHP, 0, 1)
			hpBar.Size = UDim2.new(healthPercent, 0, 1, 0)
			
			-- Change color based on health
			if healthPercent > 0.6 then
				hpBar.BackgroundColor3 = Color3.new(0, 1, 0) -- Green
			elseif healthPercent > 0.3 then
				hpBar.BackgroundColor3 = Color3.new(1, 1, 0) -- Yellow
			else
				hpBar.BackgroundColor3 = Color3.new(1, 0, 0) -- Red
			end

			if hpText then
				hpText.Text = string.format("%d / %d", math.floor(currentHP + 0.5), math.floor(maxHP + 0.5))
			end
		end
	end
	
	-- Store update function in billboard for easy access
	billboard:SetAttribute("UpdateHP", true)
	
	-- State indicator (small text label showing current AI state) - positioned below energy bar
	local stateLabel = Instance.new("TextLabel")
	stateLabel.Name = "StateLabel"
	stateLabel.Size = UDim2.new(1, 0, 0, 10)
	stateLabel.Position = UDim2.new(0, 0, 0, 16) -- 8 (HP) + 2 + 4 (Energy) + 2
	stateLabel.BackgroundTransparency = 1
	stateLabel.Text = "IDLE"
	stateLabel.TextColor3 = Color3.new(1, 1, 1)
	stateLabel.TextSize = 10
	stateLabel.Font = Enum.Font.GothamBold
	stateLabel.TextStrokeTransparency = 0
	stateLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
	stateLabel.ZIndex = 3 -- Ensure it's above everything
	stateLabel.Parent = billboard
	
	-- Store reference to state label for updates
	billboard:SetAttribute("StateLabel", true)
	
	-- Connect to humanoid health changes
	local humanoid = petModel:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.HealthChanged:Connect(function(currentHP)
			updateHealthBar(currentHP, humanoid.MaxHealth)
		end)
		-- On death: disable collisions and disintegrate model instead of letting it fall
		humanoid.Died:Connect(function()
			for _, part in ipairs(petModel:GetDescendants()) do
				if part:IsA("BasePart") then
					part.CanCollide = false
				end
			end

			-- Simple disintegration effect (fade out parts)
			task.spawn(function()
				local steps = 10
				for i = 1, steps do
					local alpha = i / steps
					for _, part in ipairs(petModel:GetDescendants()) do
						if part:IsA("BasePart") then
							part.Transparency = math.clamp(part.Transparency + (1 - part.Transparency) * (alpha / steps), 0, 1)
						end
					end
					task.wait(0.05)
				end

				if petModel and petModel.Parent then
					petModel:Destroy()
				end
			end)
		end)
		-- Set initial health
		updateHealthBar(humanoid.Health, humanoid.MaxHealth)
	end

	-- Energy debug: update numeric display from an "Energy" attribute if present
	petModel:GetAttributeChangedSignal("Energy"):Connect(function()
		if energyText then
			local energy = petModel:GetAttribute("Energy") or 0
			energyText.Text = string.format("EN: %d", math.floor(energy + 0.5))
		end
	end)
end

-- Update state indicator on pet
function PetManager.UpdateStateIndicator(petModel, state)
	if not petModel or not petModel.PrimaryPart then
		return
	end
	
	local healthBar = petModel.PrimaryPart:FindFirstChild("HealthBar")
	if healthBar then
		local stateLabel = healthBar:FindFirstChild("StateLabel")
		if stateLabel then
			stateLabel.Text = state or "IDLE"
			
			-- Color code states
			local stateColors = {
				IDLE = Color3.new(0.7, 0.7, 0.7),
				ROAMING = Color3.new(0.5, 0.8, 1),
				CHASING = Color3.new(1, 0.8, 0),
				ATTACKING = Color3.new(1, 0, 0),
				STUNNED = Color3.new(0.5, 0, 0.5),
				DIGGING = Color3.new(0.6, 0.4, 0.2),
				DEAD = Color3.new(0.3, 0.3, 0.3)
			}
			stateLabel.TextColor3 = stateColors[state] or Color3.new(1, 1, 1)
		end
	end
end

-- Spawn a pet for a player
-- petInstanceData: { name, level, rarity, baseStats, id }
-- spawnPosition: Optional Vector3/CFrame to spawn at specific location (or nil for Barn random position)
-- environmentData: Optional table with environment-specific settings:
--   { isTowerCombat, towerFloorCenter, towerFloorSize, boundaries, spawnCFrame }
function PetManager.SpawnPet(player, petInstanceData, spawnPosition, environmentData)
	environmentData = environmentData or {}
	
	local petTemplate = PetData.GetPetByName(petInstanceData.name)
	if not petTemplate then
		warn("Pet template not found: " .. petInstanceData.name)
		return nil
	end
	
	-- Try to find pet model in ReplicatedStorage/PetModels
	local petModelsFolder = ReplicatedStorage:FindFirstChild("PetModels")
	local petModel = nil
	
	if petModelsFolder then
		local modelTemplate = petModelsFolder:FindFirstChild(petInstanceData.name)
		if modelTemplate then
			petModel = modelTemplate:Clone()
			-- Ensure all parts are properly welded after cloning
			-- Check if model has welds, if not, create them
			local hasWelds = false
			for _, descendant in ipairs(petModel:GetDescendants()) do
				if descendant:IsA("WeldConstraint") or descendant:IsA("Weld") then
					hasWelds = true
					break
				end
			end
			
			-- If no welds found, create basic welds for common parts
			if not hasWelds then
				local torso = petModel:FindFirstChild("Torso")
				local head = petModel:FindFirstChild("Head")
				local humanoidRootPart = petModel:FindFirstChild("HumanoidRootPart")
				
				if torso then
					-- Weld head to torso if both exist
					if head and not head:FindFirstChildOfClass("WeldConstraint") then
						local weld = Instance.new("WeldConstraint")
						weld.Part0 = torso
						weld.Part1 = head
						weld.Parent = torso
					end
					
					-- Weld HumanoidRootPart to torso if both exist
					if humanoidRootPart and not humanoidRootPart:FindFirstChildOfClass("WeldConstraint") then
						local weld = Instance.new("WeldConstraint")
						weld.Part0 = torso
						weld.Part1 = humanoidRootPart
						weld.Parent = torso
					end
					
					-- Weld all other parts to torso
					for _, part in ipairs(petModel:GetChildren()) do
						if part:IsA("BasePart") and part ~= torso and part ~= humanoidRootPart then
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
	if not petModel then
		petModel = Instance.new("Model")
		petModel.Name = petInstanceData.name
		
		-- Create basic parts
		local head = Instance.new("Part")
		head.Name = "Head"
		head.Size = Vector3.new(2, 1, 1)
		head.BrickColor = BrickColor.new("Bright blue")
		head.Parent = petModel
		
		local torso = Instance.new("Part")
		torso.Name = "Torso"
		torso.Size = Vector3.new(2, 2, 1)
		torso.BrickColor = BrickColor.new("Bright blue")
		torso.Position = head.Position - Vector3.new(0, 1.5, 0)
		torso.Parent = petModel
		
		-- Add Humanoid
		local humanoid = Instance.new("Humanoid")
		humanoid.Parent = petModel
		
		-- Set PrimaryPart
		petModel.PrimaryPart = torso
		
		-- Weld parts
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = torso
		weld.Parent = head
	end
	
	-- Set display name (name + level, not ID)
	petModel.Name = petInstanceData.name .. " Lv" .. (petInstanceData.level or 1)
	
	-- Ensure PrimaryPart is set after cloning
	if not petModel.PrimaryPart then
		-- Try to find Torso or HumanoidRootPart
		local torso = petModel:FindFirstChild("Torso") or petModel:FindFirstChild("HumanoidRootPart")
		if torso and torso:IsA("BasePart") then
			petModel.PrimaryPart = torso
		else
			-- If no standard part found, use the first BasePart
			for _, child in ipairs(petModel:GetDescendants()) do
				if child:IsA("BasePart") then
					petModel.PrimaryPart = child
					break
				end
			end
		end
	end
	
	-- Verify we have a PrimaryPart before continuing
	if not petModel.PrimaryPart then
		warn("PetManager: Failed to set PrimaryPart for pet " .. petInstanceData.name)
		petModel:Destroy()
		return nil
	end
	
	petModel.Parent = workspace
	
	-- Position pet (PivotTo at logical spawn; fine-tuning is done via HipHeight/animation)
	local primaryPart = petModel.PrimaryPart
	if not primaryPart then
		warn("No PrimaryPart (HumanoidRootPart) found for pet: " .. petModel.Name)
		petModel:PivotTo(CFrame.new(0, 5, 0))
	else
		-- Use spawnCFrame if provided (for Tower with specific positioning)
		if environmentData.spawnCFrame then
			petModel:PivotTo(environmentData.spawnCFrame)
		elseif spawnPosition then
			-- Use provided spawn position (for respawning in same spot or tower positioning)
			if typeof(spawnPosition) == "CFrame" then
				petModel:PivotTo(spawnPosition)
			else
				-- Vector3 provided - position so bottom touches floor
				local halfHeight = primaryPart.Size.Y / 2
				local targetY = spawnPosition.Y + halfHeight
				local targetPos = Vector3.new(spawnPosition.X, targetY, spawnPosition.Z)
				petModel:PivotTo(CFrame.new(targetPos))
			end
		else
			-- Default: Get player's assigned barn slot (for Barn spawning)
			local slotNumber = BarnSlotManager.GetPlayerSlot(player)
			if not slotNumber then
				-- Assign a slot if player doesn't have one
				slotNumber = BarnSlotManager.AssignSlot(player)
			end
			
			if slotNumber then
				local slotSpawnArea = BarnSlotManager.GetSlotSpawnArea(slotNumber)
				if slotSpawnArea then
					-- Random horizontal position within the 200x200 slot (leave some margin)
					local horizontalOffset = Vector3.new(
						math.random(-80, 80),
						0,
						math.random(-80, 80)
					)
					
					-- Get the slot floor position (Y coordinate of the floor)
					local slotPos = slotSpawnArea.Position
					local slotFloorY = slotPos.Y
					
					-- Position HumanoidRootPart center at floor level
					-- Since HumanoidRootPart is scaled to cover the body, position it so bottom touches floor
					local halfHeight = primaryPart.Size.Y / 2
					local targetY = slotFloorY + halfHeight
					
					local targetPos = Vector3.new(
						slotPos.X + horizontalOffset.X,
						targetY,
						slotPos.Z + horizontalOffset.Z
					)
					petModel:PivotTo(CFrame.new(targetPos))
				else
					-- Fallback if no slot spawn area
					petModel:PivotTo(CFrame.new(0, 5, 0))
				end
			else
				-- Fallback if no slot available
				petModel:PivotTo(CFrame.new(0, 5, 0))
			end
		end
	end
	
	-- Calculate stats
	local playerData = player:FindFirstChild("PlayerData")
	local decorationBuffs = {}
	local equipmentBonuses = {}
	if playerData then
		local dataModule = require(playerData)
		local data = dataModule.GetData()
		decorationBuffs = StatCalculator.CalculateDecorationBuffs(data.decorations)
		
		-- Get equipment bonuses from equipped items
		equipmentBonuses = EquipmentSystem.GetPetEquipmentBonuses(petInstanceData, data.equipmentInventory or {})
	end
	
	-- Get pet template for attack data
	local petTemplate = PetData.GetPetByName(petInstanceData.name)
	local attackData = nil
	if petTemplate then
		attackData = {
			attackType = petTemplate.attackType or PetData.AttackType.MELEE,
			attackPattern = petTemplate.attackPattern or PetData.AttackPattern.SINGLE,
			attackRange = petTemplate.attackRange or 5,
			baseAttackCooldown = petTemplate.baseAttackCooldown or 1.5
		}
		
		-- Merge tower-specific attack data from environmentData
		if environmentData.isTowerCombat then
			attackData.isTowerCombat = true
			attackData.towerFloorCenter = environmentData.towerFloorCenter
			attackData.towerFloorSize = environmentData.towerFloorSize
		end
	end
	
	-- Create AI controller with boundaries and attack data (stats will be calculated after)
	-- Use boundaries from environmentData if provided, otherwise get from Barn slot
	local boundaries = environmentData.boundaries
	if not boundaries and not environmentData.isTowerCombat then
		local slotNumber = BarnSlotManager.GetPlayerSlot(player)
		if slotNumber then
			boundaries = BarnSlotManager.GetSlotBoundaries(slotNumber)
		end
	end
	local aiController = AIController.Create(petModel, {}, boundaries, attackData, petInstanceData)
	
	-- Check for flower buff (20% stat boost) - must check after controller is created
	local flowerBuffMultiplier = 1.0
	if aiController and aiController.flowerBuffActive then
		flowerBuffMultiplier = aiController.flowerBuffMultiplier or 1.2
	end
	
	-- Convert equipment bonuses to equipment array format for StatCalculator
	local equipmentArray = EquipmentSystem.GetEquipmentArray(equipmentBonuses)
	
	local stats = StatCalculator.CalculateStats({
		baseStats = petInstanceData.baseStats,
		level = petInstanceData.level,
		equipment = equipmentArray,
		decorationBuffs = decorationBuffs,
		rarity = petInstanceData.rarity or "Common",
		flowerBuffMultiplier = flowerBuffMultiplier
	})
	
	-- Update controller stats
	aiController.stats = stats
	
	-- Set up pet data
	local petData = Instance.new("StringValue")
	petData.Name = "PetData"
	petData.Value = HttpService:JSONEncode({
		id = petInstanceData.id,
		name = petInstanceData.name,
		level = petInstanceData.level,
		rarity = petInstanceData.rarity,
		stats = stats
	})
	petData.Parent = petModel
	
	-- Create DigEvent for equipment digging
	local digEvent = Instance.new("BindableEvent")
	digEvent.Name = "DigEvent"
	digEvent.Parent = petModel
	-- Create lightweight animation controller to bring pets to life
	PetAnimationController.Create(petModel, aiController)
	
	-- Create HP/Energy bar
	PetManager.CreateHealthBar(petModel, stats.HP or 100)
	-- Initialize Energy attribute for this pet (0–100)
	petModel:SetAttribute("Energy", 0)
	
	-- Initialize state indicator (use controller's method if available)
	if aiController and aiController.UpdateStateIndicator then
		aiController:UpdateStateIndicator(AIController.State.IDLE)
	else
		-- Fallback for enemies or pets without controllers
		PetManager.UpdateStateIndicator(petModel, AIController.State.IDLE)
	end
	
	-- Store pet
	if not PetManager.PlayerPets[player] then
		PetManager.PlayerPets[player] = {}
	end
	table.insert(PetManager.PlayerPets[player], {
		model = petModel,
		controller = aiController,
		data = petInstanceData
	})

	-- Trigger visual pull effect on client using rarity
	if petTemplate and petTemplate.rarity and petModel.PrimaryPart then
		local root = petModel.PrimaryPart
		local footPos = root.Position
		if root:IsA("BasePart") then
			-- Try to place portal near the mob's feet rather than at its pivot
			footPos = root.Position - Vector3.new(0, root.Size.Y * 0.5, 0)
		end
		spawnPullEffectEvent:FireClient(player, petTemplate.rarity, footPos)
	end
	
	return petModel
end

-- Pet interaction is now handled by PetInventoryUI.lua
-- Removed redundant ProximityPrompt interaction system

-- Cast a skill from a pet
-- petModel: The pet model casting the skill
-- skillName: Name of the skill to cast
-- skillLevel: Level of the skill (1-11)
-- target: Optional target (Model or nil for auto-targeting)
function PetManager.CastSkill(petModel, skillName, skillLevel, target)
	local skill = PetData.GetSkillByName(skillName)
	if not skill then
		warn("Skill not found: " .. skillName)
		return false
	end
	
	-- Get pet stats
	local petDataValue = petModel:FindFirstChild("PetData")
	if not petDataValue then
		warn("PetData not found on pet model")
		return false
	end
	
	local petData = HttpService:JSONDecode(petDataValue.Value)
	local petStats = petData.stats
	
	-- Handle targeting based on skill target type
	local actualTarget = target
	if skill.target == "enemy" then
		-- Ensure we have an enemy target
		if not actualTarget then
			actualTarget = PetManager.FindNearestEnemy(petModel, skill.range)
		end
		
		if not actualTarget then
			warn("No enemy target found for skill: " .. skillName)
			return false
		end
		
		-- Verify it's actually an enemy
		if not PetManager.IsEnemy(petModel, actualTarget) then
			warn("Target is not an enemy for skill: " .. skillName)
			return false
		end
	elseif skill.target == "ally" then
		-- Ensure we only ever heal living allies that are not enemies
		if actualTarget then
			local h = actualTarget:FindFirstChildOfClass("Humanoid")
			if not h or h.Health <= 0 or PetManager.IsEnemy(petModel, actualTarget) then
				actualTarget = nil
			end
		end

		-- Prefer the ally with the lowest current HP within skill range
		if not actualTarget and PetManager.FindLowestHPAlly then
			actualTarget = PetManager.FindLowestHPAlly(petModel, skill.range)
		end

		-- Final fallback: nearest living ally (including self)
		if not actualTarget then
			actualTarget = PetManager.FindNearestAlly(petModel, skill.range)
		end
	elseif skill.target == "self" then
		actualTarget = petModel
	end
	
	-- Calculate skill effect
	local effectValue = PetData.CalculateSkillEffect(skillName, skillLevel, petStats)
	
	-- Apply main skill effect + trigger appropriate VFX
	if skill.effectType == PetData.EffectType.DAMAGE then
		PetManager.ApplyDamage(actualTarget, effectValue, petStats)
		-- Impact VFX for damaging skills
		if actualTarget and actualTarget.PrimaryPart then
			VFXManager.PlayAOEBurst(actualTarget.PrimaryPart.Position, skill.range or 5, Color3.fromRGB(255, 180, 80))
		end
	elseif skill.effectType == PetData.EffectType.HEAL then
		PetManager.ApplyHeal(actualTarget, effectValue)
		VFXManager.PlayHeal(actualTarget)
	elseif skill.effectType == PetData.EffectType.BUFF then
		PetManager.ApplyBuff(actualTarget, skill.effects, effectValue)
		VFXManager.PlayBuff(actualTarget, Color3.fromRGB(120, 200, 255))
	elseif skill.effectType == PetData.EffectType.DEBUFF then
		PetManager.ApplyDebuff(actualTarget, skill.effects, effectValue)
		-- Light debuff pop
		if actualTarget and actualTarget.PrimaryPart then
			VFXManager.PlayAOEBurst(actualTarget.PrimaryPart.Position, 4, Color3.fromRGB(180, 80, 255))
		end
	elseif skill.effectType == PetData.EffectType.STATUS then
		PetManager.ApplyStatusEffect(actualTarget, skill.effects, skillLevel)
		if actualTarget and actualTarget.PrimaryPart then
			VFXManager.PlayAOEBurst(actualTarget.PrimaryPart.Position, 4, Color3.fromRGB(100, 200, 255))
		end
	end
	
	-- Apply additional effects (cross-referenced skills)
	local additionalSkills = PetData.GetAdditionalEffectSkills(skillName, skillLevel)
	for _, additionalSkill in ipairs(additionalSkills) do
		if additionalSkill.target == "enemy" then
			-- Additional effects that target enemies should use the same target
			if actualTarget and PetManager.IsEnemy(petModel, actualTarget) then
				PetManager.ApplyStatusEffect(actualTarget, additionalSkill.effects, skillLevel)
			end
		elseif additionalSkill.target == "ally" or additionalSkill.target == "self" then
			PetManager.ApplyStatusEffect(actualTarget, additionalSkill.effects, skillLevel)
		end
	end
	
	-- Play visual effect if available
	if skill.visualEffectId then
		PetManager.PlayVisualEffect(petModel, actualTarget, skill.visualEffectId)
	end
	
	return true
end

-- Find nearest enemy within range
function PetManager.FindNearestEnemy(petModel, range)
	local petPosition = petModel.PrimaryPart.Position
	local nearestEnemy = nil
	local nearestDistance = range or math.huge
	
	-- Find pet's owner
	local petOwner = nil
	for player, pets in pairs(PetManager.PlayerPets) do
		for _, pet in ipairs(pets) do
			if pet.model == petModel then
				petOwner = player
				break
			end
		end
		if petOwner then break end
	end
	
	-- Search for enemies (could be other players' pets in arena, tower enemies, etc.)
	-- This is a simplified version - you may need to adjust based on your game structure
	for _, obj in ipairs(workspace:GetChildren()) do
		if obj:IsA("Model") and obj ~= petModel then
			local humanoid = obj:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 then
				-- Check if it's an enemy (not owned by the same player)
				if PetManager.IsEnemy(petModel, obj) then
					local distance = (petPosition - obj.PrimaryPart.Position).Magnitude
					if distance < nearestDistance then
						nearestDistance = distance
						nearestEnemy = obj
					end
				end
			end
		end
	end
	
	return nearestEnemy
end

-- Find nearest ally within range
function PetManager.FindNearestAlly(petModel, range)
	local petPosition = petModel.PrimaryPart.Position
	local nearestAlly = nil
	local nearestDistance = range or math.huge
	
	-- Find pet's owner
	local petOwner = nil
	for player, pets in pairs(PetManager.PlayerPets) do
		for _, pet in ipairs(pets) do
			if pet.model == petModel then
				petOwner = player
				break
			end
		end
		if petOwner then break end
	end
	
	-- Search for allies (pets owned by the same player)
	if petOwner and PetManager.PlayerPets[petOwner] then
		for _, pet in ipairs(PetManager.PlayerPets[petOwner]) do
			if pet.model ~= petModel and pet.model.Parent then
				local humanoid = pet.model:FindFirstChildOfClass("Humanoid")
				if humanoid and humanoid.Health > 0 then
					local distance = (petPosition - pet.model.PrimaryPart.Position).Magnitude
					if distance < nearestDistance then
						nearestDistance = distance
						nearestAlly = pet.model
					end
				end
			end
		end
	end
	
	-- If no ally found, return self
	return nearestAlly or petModel
end

-- Find ally with lowest current HP (optionally within range)
function PetManager.FindLowestHPAlly(petModel, range)
	if not petModel or not petModel.PrimaryPart then
		return nil
	end

	local petPosition = petModel.PrimaryPart.Position
	local lowestAlly = nil
	local lowestHP = math.huge
	local maxDistance = range or math.huge

	-- Use physics to discover nearby characters within the tower/area
	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude
	overlapParams.FilterDescendantsInstances = {petModel}

	local parts = workspace:GetPartBoundsInRadius(petPosition, maxDistance, overlapParams)
	local seenModels = {}

	for _, part in ipairs(parts) do
		local model = part:FindFirstAncestorOfClass("Model")
		if model and model ~= petModel and not seenModels[model] then
			seenModels[model] = true
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 and not PetManager.IsEnemy(petModel, model) then
				if humanoid.Health < lowestHP then
					lowestHP = humanoid.Health
					lowestAlly = model
				end
			end
		end
	end

	return lowestAlly
end

-- Check if a target is an enemy
function PetManager.IsEnemy(petModel, target)
	-- Find pet's owner
	local petOwner = nil
	for player, pets in pairs(PetManager.PlayerPets) do
		for _, pet in ipairs(pets) do
			if pet.model == petModel then
				petOwner = player
				break
			end
		end
		if petOwner then break end
	end
	
	-- Check if target belongs to a different player
	for player, pets in pairs(PetManager.PlayerPets) do
		if player ~= petOwner then
			for _, pet in ipairs(pets) do
				if pet.model == target then
					return true -- Different player's pet = enemy
				end
			end
		end
	end
	
	-- Check if target is a tower enemy or other non-player entity
	-- You may need to add more logic here based on your game structure
	local targetData = target:FindFirstChild("PetData")
	if not targetData then
		-- If it doesn't have PetData, it might be an enemy (tower enemy, etc.)
		-- This is a simplified check - adjust as needed
		return true
	end
	
	return false
end

	-- Perform basic attack (not skill-based)
	function PetManager.PerformBasicAttack(petModel, target, attackerStats)
	if not petModel or not target or not target.Parent then return end

	-- If Energy is full and the pet has a skill, use the skill instead of a basic attack
	local currentEnergy = petModel:GetAttribute("Energy") or 0
	if currentEnergy >= 100 then
		-- Look up the pet's template by name (from PetData on the model)
		local petDataValue = petModel:FindFirstChild("PetData")
		if petDataValue then
			local okDecode, decoded = pcall(function()
				return HttpService:JSONDecode(petDataValue.Value)
			end)
			if okDecode and decoded and decoded.name then
				local template = PetData.GetPetByName(decoded.name)
				if template and template.skill then
					local skillName = template.skill
					local skillLevel = 1
					-- Try to read per‑pet skill level from PlayerPets table if present
					for _, pets in pairs(PetManager.PlayerPets) do
						for _, pet in ipairs(pets) do
							if pet.model == petModel and pet.data and pet.data.skillLevel then
								skillLevel = pet.data.skillLevel
								break
							end
						end
					end

					-- Dainty Butterfly: let CastSkill pick the correct ally (lowest HP) instead of using attack target
					local explicitTarget = target
					if decoded.name == "Dainty Butterfly" and skillName == "Heal" then
						-- Pass nil so the ally targeting logic in CastSkill can choose a proper ally
						explicitTarget = nil
					end

					-- Use chosen target (enemy for most pets, ally auto-picked for Dainty Butterfly)
					local okCast = PetManager.CastSkill(petModel, skillName, skillLevel, explicitTarget)
					if okCast then
						petModel:SetAttribute("Energy", math.max(0, currentEnergy - 100))
						return
					end
				end
			end
		end
	end

	local humanoid = target:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	
	-- Get attacker's ATK stat and build raw damage (ATK * multiplier)
	local atkStat = attackerStats.ATK or 10
	local basicMultiplier = 1 -- basic attacks use 1x multiplier for now
	local damage = atkStat * basicMultiplier
	
	-- Get target's defense & SPD if available
	local targetData = target:FindFirstChild("PetData")
	local targetStats = {DEF = 10, SPD = 0} -- Defaults
	if targetData then
		local success, data = pcall(function()
			return HttpService:JSONDecode(targetData.Value)
		end)
		if success and data and data.stats then
			targetStats = data.stats
		end
	end
	
	-- Calculate final damage with defense
	local finalDamage = StatCalculator.CalculateDamage(damage, targetStats.DEF or 10)

	-- Critical hit check: WIS (caster) vs SPD (target)
	local casterWIS = attackerStats.WIS or 0
	local targetSPDStat = targetStats.SPD or 0
	local critChance = 0
	if casterWIS > 0 or targetSPDStat > 0 then
		critChance = casterWIS / (casterWIS + targetSPDStat)
	end
	critChance = math.clamp(critChance, 0, 1)
	local isCrit = (math.random() < critChance)
	if isCrit then
		finalDamage = math.floor(finalDamage * 1.5) -- 50% more damage on crit
	end

	if finalDamage > 0 then
		humanoid.Health = math.max(0, humanoid.Health - finalDamage)
	end

	-- Energy regeneration: constant per species, not scaling with WIS
	if petModel and petModel.PrimaryPart then
		local currentEnergy = petModel:GetAttribute("Energy") or 0

		-- Derive energyPerHit from PetData template by species instead of relying on an attribute.
		local energyPerHit = 20
		local petDataValue = petModel:FindFirstChild("PetData")
		if petDataValue then
			local okDecode, decoded = pcall(function()
				return HttpService:JSONDecode(petDataValue.Value)
			end)
			if okDecode and decoded and decoded.name then
				-- Use PetData template when available
				local template = PetData.GetPetByName(decoded.name)
				if template and template.energyPerHit then
					energyPerHit = template.energyPerHit
				end
			end
		end

		local newEnergy = math.clamp(currentEnergy + energyPerHit, 0, 100)
		petModel:SetAttribute("Energy", newEnergy)
	end

	-- Floating action indicator (debug)
	if petModel.PrimaryPart then
		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.new(0, 80, 0, 20)
		billboard.StudsOffset = Vector3.new(0, 4, 0)
		billboard.AlwaysOnTop = true
		billboard.Parent = petModel.PrimaryPart

		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.Text = "Basic Attack"
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextStrokeTransparency = 0.5
		label.TextStrokeColor3 = Color3.new(0, 0, 0)
		label.Font = Enum.Font.GothamBold
		label.TextSize = 12
		label.Parent = billboard

		task.spawn(function()
			task.wait(0.4)
			if billboard.Parent then
				billboard:Destroy()
			end
		end)
	end
	
	-- Visual feedback: make target flash red briefly
	if target.PrimaryPart then
		local originalColor = target.PrimaryPart.Color
		local TweenService = game:GetService("TweenService")
		target.PrimaryPart.Color = Color3.new(1, 0, 0) -- Red
		local tween = TweenService:Create(
			target.PrimaryPart,
			TweenInfo.new(0.2),
			{Color = originalColor}
		)
		tween:Play()
	end
	
	-- False projectile for ranged attacks; melee just uses hit flash
	if petModel and petModel.PrimaryPart and target.PrimaryPart then
		local attackerRoot = petModel.PrimaryPart
		local targetRoot = target.PrimaryPart
		local isRanged = false

		-- Detect attack type from PetData if possible
		local petDataValue = petModel:FindFirstChild("PetData")
		if petDataValue then
			local ok, decoded = pcall(function()
				return HttpService:JSONDecode(petDataValue.Value)
			end)
			if ok and decoded and decoded.name then
				local template = PetData.GetPetByName(decoded.name)
				if template and template.attackType == PetData.AttackType.RANGED then
					isRanged = true
				end
			end
		end

		if isRanged then
			-- Use shared projectile VFX helper
			VFXManager.PlayProjectile(petModel, target)
		end
	end
	
	-- Create damage number effect (optional - can be enhanced later)
	-- For now, just a simple visual flash
end

-- Apply damage to a target
function PetManager.ApplyDamage(target, damage, attackerStats)
	if not target or not target.Parent then return end
	
	local humanoid = target:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	
	-- Get target's defense & SPD if available
	local targetData = target:FindFirstChild("PetData")
	local targetStats = {DEF = 10, SPD = 0} -- Default defense & SPD
	if targetData then
		local success, data = pcall(function()
			return HttpService:JSONDecode(targetData.Value)
		end)
		if success and data and data.stats then
			targetStats = data.stats
		end
	end
	
	-- Calculate final damage with defense
	local finalDamage = StatCalculator.CalculateDamage(damage, targetStats.DEF or 10)

	-- Critical hit check using WIS (caster) vs SPD (target)
	if attackerStats then
		local casterWIS = attackerStats.WIS or 0
		local targetSPDStat = targetStats.SPD or 0
		local critChance = 0
		if casterWIS > 0 or targetSPDStat > 0 then
			critChance = casterWIS / (casterWIS + targetSPDStat)
		end
		critChance = math.clamp(critChance, 0, 1)
		if math.random() < critChance then
			finalDamage = math.floor(finalDamage * 1.5)
		end
	end

	humanoid.Health = math.max(0, humanoid.Health - finalDamage)
end

-- Apply heal to a target
function PetManager.ApplyHeal(target, healAmount)
	if not target or not target.Parent then return end
	
	local humanoid = target:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	
	humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + healAmount)
end

-- Apply buff to a target
function PetManager.ApplyBuff(target, effects, effectValue)
	if not target or not target.Parent then return end
	
	-- Store buff data on target
	local buffData = target:FindFirstChild("Buffs") or Instance.new("Folder")
	buffData.Name = "Buffs"
	buffData.Parent = target
	
	for _, effect in ipairs(effects or {}) do
		if effect.type == "SPD_BOOST" then
			local humanoid = target:FindFirstChildOfClass("Humanoid")
			if humanoid then
				-- Apply speed boost in a non-blocking way so AI can continue acting
				local originalSpeed = humanoid:GetAttribute("OriginalWalkSpeed") or humanoid.WalkSpeed
				humanoid:SetAttribute("OriginalWalkSpeed", originalSpeed)

				-- Also boost the AIController stats.SPD so attack speed is affected, not just walk speed
				local controller = nil
				local originalSPD = nil
				for _, pets in pairs(PetManager.PlayerPets) do
					for _, pet in ipairs(pets) do
						if pet.model == target and pet.controller and pet.controller.stats then
							controller = pet.controller
							originalSPD = pet.controller.stats.SPD
							break
						end
					end
					if controller then break end
				end

				local duration = effect.duration or 5.0
				local boostedSpeed = originalSpeed * (1 + effectValue)
				local boostedSPD = originalSPD and (originalSPD * (1 + effectValue)) or nil

				task.spawn(function()
					-- Apply buff
					if humanoid and humanoid.Parent then
						humanoid.WalkSpeed = boostedSpeed
					end
					if controller and controller.stats and boostedSPD then
						controller.stats.SPD = boostedSPD
					end

					-- Wait for buff duration
					task.wait(duration)

					-- Restore original speed if humanoid still exists
					if humanoid and humanoid.Parent then
						humanoid.WalkSpeed = originalSpeed
					end
					if controller and controller.stats and originalSPD then
						controller.stats.SPD = originalSPD
					end
				end)
			end
		end
	end
end

-- Apply debuff to a target
function PetManager.ApplyDebuff(target, effects, effectValue)
	-- Similar to ApplyBuff but for negative effects
	-- Implementation depends on your debuff system
end

-- Apply status effect to a target
function PetManager.ApplyStatusEffect(target, effects, skillLevel)
	if not target or not target.Parent then return end
	
	-- Store status effects on target
	local statusData = target:FindFirstChild("StatusEffects") or Instance.new("Folder")
	statusData.Name = "StatusEffects"
	statusData.Parent = target
	
	for _, effect in ipairs(effects or {}) do
		-- Create status effect instance
		local statusEffect = Instance.new("StringValue")
		statusEffect.Name = effect.type
		statusEffect.Value = tostring(skillLevel) -- Store skill level for scaling
		statusEffect.Parent = statusData
		
		-- Handle different status effect types
		if effect.type == PetData.StatusEffect.BURN then
			-- Start burn DoT
			PetManager.StartBurnDoT(target, effect, skillLevel)
		elseif effect.type == PetData.StatusEffect.STUN then
			-- Apply stun
			PetManager.ApplyStun(target, effect.duration or 2.0)
		end
		
		-- Remove status effect after duration
		game:GetService("Debris"):AddItem(statusEffect, effect.duration or 5.0)
	end
end

-- Start burn damage over time
function PetManager.StartBurnDoT(target, effect, skillLevel)
	local tickRate = effect.tickRate or 1.0
	local duration = effect.duration or 5.0
	local ticks = math.floor(duration / tickRate)
	
	spawn(function()
		for i = 1, ticks do
			task.wait(tickRate)
			if target and target.Parent then
				local targetData = target:FindFirstChild("PetData")
				local targetStats = {DEF = 10}
				if targetData then
					local data = HttpService:JSONDecode(targetData.Value)
					if data.stats then
						targetStats = data.stats
					end
				end
				
				-- Calculate burn damage based on skill level
				local burnDamage = PetData.CalculateSkillEffect("Burn", skillLevel, {ATK = 10}) -- Use base ATK for DoT
				PetManager.ApplyDamage(target, burnDamage, {ATK = 10})
			else
				break
			end
		end
	end)
end

-- Apply stun effect
function PetManager.ApplyStun(target, duration)
	local humanoid = target:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end
	
	-- Disable movement
	humanoid:SetAttribute("Stunned", true)
	
	-- Re-enable after duration
	spawn(function()
		task.wait(duration)
		if humanoid and humanoid.Parent then
			humanoid:SetAttribute("Stunned", false)
		end
	end)
end

-- Play visual effect
function PetManager.PlayVisualEffect(caster, target, effectId)
	-- This would load and play a visual effect
	-- Implementation depends on your visual effect system
	-- For now, this is a placeholder
	if effectId then
		-- Load effect from asset ID or create particle effect
		-- Example: game:GetService("InsertService"):LoadAsset(effectId)
	end
end

-- Load all pets for a player (only deployed pets)
function PetManager.LoadPlayerPets(player)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		warn("PetManager.LoadPlayerPets: No PlayerData for " .. player.Name)
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Clear existing pets
	PetManager.RemovePlayerPets(player)
	
	-- Spawn only deployed pets
	local deployedPets = data.deployedPets or {}
	print("PetManager.LoadPlayerPets: Found " .. #deployedPets .. " deployed pets for " .. player.Name)
	
	for _, petId in ipairs(deployedPets) do
		-- Find pet data
	for _, petData in ipairs(data.pets) do
			if petData.id == petId then
				print("PetManager.LoadPlayerPets: Spawning " .. petData.name .. " for " .. player.Name)
				local success, result = pcall(function()
					return PetManager.SpawnPet(player, petData)
				end)
				
				if not success then
					warn("PetManager.LoadPlayerPets: Failed to spawn " .. petData.name .. ": " .. tostring(result))
				end
				break
			end
		end
	end
	
	print("PetManager.LoadPlayerPets: Finished loading pets for " .. player.Name)
end

-- Update pet stats in-place (without respawning) - used when decorations change
function PetManager.UpdatePetStats(player)
	if not PetManager.PlayerPets[player] then
		return
	end
	
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Calculate new decoration buffs
	local decorationBuffs = StatCalculator.CalculateDecorationBuffs(data.decorations or {})
	
	-- Update each pet's stats
	for _, petInfo in ipairs(PetManager.PlayerPets[player]) do
		if petInfo.model and petInfo.model.Parent and petInfo.controller and petInfo.data then
			-- Get equipment bonuses
			local equipmentBonuses = EquipmentSystem.GetPetEquipmentBonuses(petInfo.data, data.equipmentInventory or {})
			
			-- Convert equipment bonuses to equipment array format
			local equipmentArray = EquipmentSystem.GetEquipmentArray(equipmentBonuses)
			
			-- Check for flower buff
			local flowerBuffMultiplier = 1.0
			if petInfo.controller.flowerBuffActive then
				flowerBuffMultiplier = petInfo.controller.flowerBuffMultiplier or 1.2
			end
			
			-- Recalculate stats with new decoration buffs
			local newStats = StatCalculator.CalculateStats({
				baseStats = petInfo.data.baseStats,
				level = petInfo.data.level or 1,
				equipment = equipmentArray,
				decorationBuffs = decorationBuffs,
				rarity = petInfo.data.rarity or "Common",
				flowerBuffMultiplier = flowerBuffMultiplier
			})
			
			-- Update controller stats
			petInfo.controller.stats = newStats
			
			-- Update PetData StringValue
			local petDataValue = petInfo.model:FindFirstChild("PetData")
			if petDataValue then
				petDataValue.Value = HttpService:JSONEncode({
					id = petInfo.data.id,
					name = petInfo.data.name,
					level = petInfo.data.level,
					rarity = petInfo.data.rarity,
					stats = newStats
				})
			end
			
			-- Update Humanoid MaxHealth (preserve current health percentage)
			local humanoid = petInfo.model:FindFirstChildOfClass("Humanoid")
			if humanoid then
				local healthPercent = humanoid.Health / math.max(1, humanoid.MaxHealth)
				humanoid.MaxHealth = newStats.HP or 100
				humanoid.Health = math.min(humanoid.MaxHealth, humanoid.MaxHealth * healthPercent)
			end
			
			-- Update health bar max HP
			local healthBar = petInfo.model.PrimaryPart and petInfo.model.PrimaryPart:FindFirstChild("HealthBar")
			if healthBar then
				local hpBg = healthBar:FindFirstChild("HPBackground")
				if hpBg then
					-- Health bar will update automatically when health changes
					-- Just ensure it reflects the new max HP
					local currentHP = humanoid and humanoid.Health or (newStats.HP or 100)
					local maxHP = newStats.HP or 100
					local hpBar = hpBg:FindFirstChild("HPBar")
					if hpBar then
						local healthPercent = math.clamp(currentHP / maxHP, 0, 1)
						hpBar.Size = UDim2.new(healthPercent, 0, 1, 0)
					end
				end
			end
			
			-- Update walk speed if SPD changed
			if humanoid and newStats.SPD then
				-- Calculate walk speed using logarithmic formula
				local baseSpeed = AIController.CalculateWalkSpeed(newStats.SPD)
				humanoid.WalkSpeed = baseSpeed
			end
		end
	end
end

-- Remove all pets for a player
function PetManager.RemovePlayerPets(player)
	if PetManager.PlayerPets[player] then
		for _, petInfo in ipairs(PetManager.PlayerPets[player]) do
			if petInfo.model and petInfo.model.Parent then
				petInfo.model:Destroy()
			end
		end
		PetManager.PlayerPets[player] = {}
	end
end

-- Note: Pet loading is now handled by GameInitializer to ensure proper initialization order
-- This prevents race conditions between data, structures, and pet spawning

function PetManager.GetPetOwner(petModel)
	if not petModel then return nil end
	
	for player, pets in pairs(PetManager.PlayerPets) do
		for _, pet in ipairs(pets) do
			if pet.model == petModel then
				return player
			end
		end
	end
	return nil
end

function PetManager.GetPetDataFromModel(petModel)
	if not petModel then return nil end
	
	local petDataValue = petModel:FindFirstChild("PetData")
	if not petDataValue then return nil end
	
	local HttpService = game:GetService("HttpService")
	local success, data = pcall(function()
		return HttpService:JSONDecode(petDataValue.Value)
	end)
	
	return success and data or nil
end

function PetManager.SetPetDataOnModel(petModel, petData)
	if not petModel or not petData then return false end
	
	local HttpService = game:GetService("HttpService")
	local petDataValue = petModel:FindFirstChild("PetData")
	
	if not petDataValue then
		petDataValue = Instance.new("StringValue")
		petDataValue.Name = "PetData"
		petDataValue.Parent = petModel
	end
	
	local success, encoded = pcall(function()
		return HttpService:JSONEncode(petData)
	end)
	
	if success then
		petDataValue.Value = encoded
		return true
	end
	
	return false
end

-- Clean up when player leaves
Players.PlayerRemoving:Connect(function(player)
	PetManager.RemovePlayerPets(player)
end)

return PetManager

