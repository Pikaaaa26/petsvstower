-- DiggingSystem.lua
-- Handles equipment digging system

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")

-- Cache module references
local Modules = ReplicatedStorage:WaitForChild("Modules")
local DataManager = require(Modules:WaitForChild("DataManager"))
local EquipmentSystem = require(ServerScriptService:WaitForChild("EquipmentSystem"))
local NotificationSystem = require(ServerScriptService:WaitForChild("NotificationSystem"))

local DiggingSystem = {}

-- Equipment rarity tiers
DiggingSystem.EquipmentRarity = {
	COMMON = "Common",
	RARE = "Rare",
	EPIC = "Epic",
	LEGENDARY = "Legendary"
}

-- Equipment base stats
local EQUIPMENT_BASE_STATS = {
	HP = 20,
	ATK = 10,
	DEF = 10,
	WIS = 5,
	SPD = 5
}

-- Equipment templates
-- Each template defines a primary stat (the main stat it boosts)
DiggingSystem.EquipmentTemplates = {
	{
		name = "Basic Collar",
		rarity = DiggingSystem.EquipmentRarity.COMMON,
		primaryStat = "ATK" -- Primary stat for this equipment
	},
	{
		name = "Leather Armor",
		rarity = DiggingSystem.EquipmentRarity.COMMON,
		primaryStat = "DEF"
	},
	{
		name = "Speed Boots",
		rarity = DiggingSystem.EquipmentRarity.COMMON,
		primaryStat = "SPD"
	},
	{
		name = "Wisdom Amulet",
		rarity = DiggingSystem.EquipmentRarity.COMMON,
		primaryStat = "WIS"
	},
	{
		name = "Health Charm",
		rarity = DiggingSystem.EquipmentRarity.COMMON,
		primaryStat = "HP"
	},
	{
		name = "Rare Collar",
		rarity = DiggingSystem.EquipmentRarity.RARE,
		primaryStat = "ATK"
	},
	{
		name = "Rare Armor",
		rarity = DiggingSystem.EquipmentRarity.RARE,
		primaryStat = "DEF"
	},
	{
		name = "Epic Blade",
		rarity = DiggingSystem.EquipmentRarity.EPIC,
		primaryStat = "ATK"
	},
	{
		name = "Epic Shield",
		rarity = DiggingSystem.EquipmentRarity.EPIC,
		primaryStat = "DEF"
	},
	{
		name = "Legendary Weapon",
		rarity = DiggingSystem.EquipmentRarity.LEGENDARY,
		primaryStat = "ATK"
	},
	{
		name = "Legendary Armor",
		rarity = DiggingSystem.EquipmentRarity.LEGENDARY,
		primaryStat = "DEF"
	}
}

-- Get random equipment based on pet stats
function DiggingSystem.GetRandomEquipment(petStats)
	-- Calculate rarity chance based on stats
	-- Higher WIS = better rarity chance
	local wisBonus = (petStats.WIS or 5) / 100
	local rarityRoll = math.random()
	
	local rarity = DiggingSystem.EquipmentRarity.COMMON
	if rarityRoll < (0.02 + wisBonus * 0.1) then -- Legendary
		rarity = DiggingSystem.EquipmentRarity.LEGENDARY
	elseif rarityRoll < (0.1 + wisBonus * 0.2) then -- Epic
		rarity = DiggingSystem.EquipmentRarity.EPIC
	elseif rarityRoll < (0.3 + wisBonus * 0.3) then -- Rare
		rarity = DiggingSystem.EquipmentRarity.RARE
	end
	
	-- Get equipment of that rarity
	local availableEquipment = {}
	for _, equip in ipairs(DiggingSystem.EquipmentTemplates) do
		if equip.rarity == rarity then
			table.insert(availableEquipment, equip)
		end
	end
	
	-- Fallback to common if none found
	if #availableEquipment == 0 then
		for _, equip in ipairs(DiggingSystem.EquipmentTemplates) do
			if equip.rarity == DiggingSystem.EquipmentRarity.COMMON then
				table.insert(availableEquipment, equip)
			end
		end
	end
	
	if #availableEquipment > 0 then
		local selected = availableEquipment[math.random(1, #availableEquipment)]
		
		-- Calculate rarity tier (0 = Common, 1 = Rare, 2 = Epic, 3 = Legendary)
		local rarityTier = 0
		if selected.rarity == DiggingSystem.EquipmentRarity.RARE then
			rarityTier = 1
		elseif selected.rarity == DiggingSystem.EquipmentRarity.EPIC then
			rarityTier = 2
		elseif selected.rarity == DiggingSystem.EquipmentRarity.LEGENDARY then
			rarityTier = 3
		end
		
		-- Get primary stat
		local primaryStat = selected.primaryStat or "ATK"
		
		-- Calculate base bonuses with rarity scaling
		-- For each rarity tier above common, randomly choose:
		--   Option 1: Multiply base primary stat by 1.75
		--   Option 2: Add another secondary statline
		local baseBonuses = {}
		local primaryBaseValue = EQUIPMENT_BASE_STATS[primaryStat] or 10
		
		-- Track how many multipliers and how many statlines we add
		local primaryMultiplierCount = 0
		local secondaryStatlineCount = 0
		
		-- For each rarity tier, randomly decide: multiply primary or add statline
		for tier = 1, rarityTier do
			if math.random() < 0.5 then
				-- 50% chance: multiply primary stat by 1.75
				primaryMultiplierCount = primaryMultiplierCount + 1
			else
				-- 50% chance: add a secondary statline
				secondaryStatlineCount = secondaryStatlineCount + 1
			end
		end
		
		-- Calculate primary stat value with multipliers
		local primaryValue = math.floor(primaryBaseValue * math.pow(1.75, primaryMultiplierCount))
		baseBonuses[primaryStat] = primaryValue
		
		-- Add secondary stats based on statline count
		local secondaryStats = {"HP", "ATK", "DEF", "WIS", "SPD"}
		-- Remove primary stat from secondary list
		for i = #secondaryStats, 1, -1 do
			if secondaryStats[i] == primaryStat then
				table.remove(secondaryStats, i)
			end
		end
		
		-- Add secondary statlines
		for i = 1, secondaryStatlineCount do
			if #secondaryStats > 0 then
				local randomIndex = math.random(1, #secondaryStats)
				local secondaryStat = secondaryStats[randomIndex]
				table.remove(secondaryStats, randomIndex)
				-- Secondary stats use base value (no rarity multiplier)
				baseBonuses[secondaryStat] = (baseBonuses[secondaryStat] or 0) + EQUIPMENT_BASE_STATS[secondaryStat]
			end
		end
		
		-- Store original bonuses (base stats before any ascension)
		local originalBonuses = {}
		for stat, value in pairs(baseBonuses) do
			originalBonuses[stat] = value
		end
		
		-- Calculate bonuses for level 1 with rarity-based ascension multiplier
		-- Primary stats: base_stat * (1.09 + 0.015*rarityTier)^1
		-- Secondary stats: base_stat * (1.08^1)
		local primaryMultiplier = 1.09 + (0.015 * rarityTier)
		local secondaryMultiplier = 1.08
		
		local level1Bonuses = {}
		for stat, value in pairs(originalBonuses) do
			if stat == primaryStat then
				-- Primary stat uses rarity-adjusted multiplier
				level1Bonuses[stat] = math.floor(value * math.pow(primaryMultiplier, 1))
			else
				-- Secondary stats use 1.08 multiplier
				level1Bonuses[stat] = math.floor(value * math.pow(secondaryMultiplier, 1))
			end
		end
		
		return {
			id = HttpService:GenerateGUID(false),
			name = selected.name,
			rarity = selected.rarity,
			bonuses = level1Bonuses,
			ascensionLevel = 1, -- Start at level 1
			originalBonuses = originalBonuses, -- Store base bonuses
			primaryStat = primaryStat -- Store which stat is primary
		}
	end
	
	return nil
end

-- Handle dig event from pet
local function onPetDig(petModel, petData)
	-- Defer outcome until after the digging animation has played
	task.spawn(function()
		-- This delay should roughly match AIController.controller.diggingDuration
		task.wait(4.0)
	local player = nil
	local playerDataModule = nil
	local data = nil
	
	-- Find pet owner
	for _, plr in ipairs(Players:GetPlayers()) do
		local playerData = plr:FindFirstChild("PlayerData")
		if playerData then
			local dataModule = require(playerData)
			local tempData = dataModule.GetData()
			for _, pet in ipairs(tempData.pets) do
				if pet.id == petData.id then
					player = plr
					playerDataModule = dataModule
					data = tempData
					break
				end
			end
			if player then break end
		end
	end
	
		if not player or not data then
			return
		end
	
	-- Get pet stats
		local stats = petData.stats or {}
	
	-- Check if this is a Chaos dig (guaranteed success with better rewards)
	local isChaosDig = false
	local PetManager = require(ServerScriptService:WaitForChild("PetManager"))
	for _, pets in pairs(PetManager.PlayerPets) do
		for _, petInfo in ipairs(pets) do
			if petInfo.data and petInfo.data.id == petData.id and petInfo.controller then
				isChaosDig = petInfo.controller.chaosDigActive == true
				break
			end
		end
		if isChaosDig then break end
	end
	
	-- Calculate dig success chance based on WIS (higher WIS = better success rate)
		local wis = stats.WIS or 5
	-- Chance to get "something" at all
	local baseAnyChance = 0.2 -- 20% base
	local anyBonus = wis / 200 -- up to +50% at WIS=100
		local anyChance = math.clamp(baseAnyChance + anyBonus, 0.1, 0.9)
		
		-- Chaos dig: guaranteed success
		if isChaosDig then
			anyChance = 1.0
			wis = wis * 3 -- Triple WIS for better rewards
		end
		
		local roll = math.random()
		if roll > anyChance then
			-- Total failure: found nothing (especially common at low WIS)
			NotificationSystem.Info(player, petData.name .. " couldn't find anything...")
			-- Show floating feedback over the pet
			if petModel and petModel.PrimaryPart then
				local billboard = Instance.new("BillboardGui")
				billboard.Size = UDim2.new(0, 120, 0, 30)
				billboard.StudsOffset = Vector3.new(0, 4, 0)
				billboard.AlwaysOnTop = true
				billboard.Parent = petModel.PrimaryPart

				local label = Instance.new("TextLabel")
				label.Size = UDim2.new(1, 0, 1, 0)
				label.BackgroundTransparency = 1
				label.Text = "No luck..."
				label.TextColor3 = Color3.new(1, 1, 1)
				label.TextStrokeTransparency = 0.5
				label.TextStrokeColor3 = Color3.new(0, 0, 0)
				label.Font = Enum.Font.GothamBold
				label.TextSize = 12
				label.Parent = billboard

				game:GetService("Debris"):AddItem(billboard, 1.2)
			end
			return
		end
	
	-- Very small chance to get Pet Permit (0.5% base, slightly higher with WIS)
		local permitChance = 0.005 + (wis / 20000) -- 0.5% base, up to ~1% at WIS=100
		if math.random() < permitChance then
			-- Give Pet Permit
			data.petPermits = (data.petPermits or 0) + 1
			playerDataModule.UpdateData(data)
			DataManager.RequestSave(player)
			DataManager.PushPetPermitUpdate(player, data.petPermits or 0)
			
			NotificationSystem.Success(player, petData.name .. " found a Pet Permit!")
			
			-- Show floating feedback
			if petModel and petModel.PrimaryPart then
				local billboard = Instance.new("BillboardGui")
				billboard.Size = UDim2.new(0, 150, 0, 40)
				billboard.StudsOffset = Vector3.new(0, 4, 0)
				billboard.AlwaysOnTop = true
				billboard.Parent = petModel.PrimaryPart

				local label = Instance.new("TextLabel")
				label.Size = UDim2.new(1, 0, 1, 0)
				label.BackgroundTransparency = 1
				label.Text = "Pet Permit!"
				label.TextColor3 = Color3.new(0.2, 0.8, 1)
				label.TextStrokeTransparency = 0.5
				label.TextStrokeColor3 = Color3.new(0, 0, 0)
				label.Font = Enum.Font.GothamBold
				label.TextSize = 14
				label.Parent = billboard

				game:GetService("Debris"):AddItem(billboard, 1.5)
			end
			return
		end
	
	-- We get "something": split between coins vs equipment, biased by WIS
		local coinChance = math.clamp(0.7 - (wis / 300), 0.2, 0.9) -- more WIS => more gear, less coins
		local coinRoll = math.random()
		
		if coinRoll <= coinChance then
		-- Coins reward
			local barnLevel = data.barnLevel or 1
			local rebirthLevel = data.rebirthLevel or 0
			local coinReward = math.ceil((0.25 + math.random() * 0.25) * barnLevel * math.pow(2, rebirthLevel))
			
			data.currency = (data.currency or 0) + coinReward
			playerDataModule.UpdateData(data)
			DataManager.RequestSave(player)
			
			NotificationSystem.Info(player, petData.name .. " dug up " .. coinReward .. " coins!")

			-- Floating coin emote + celebratory hop with slight "thought bubble" teeter
			if petModel and petModel.PrimaryPart then
				local root = petModel.PrimaryPart

				-- Emote above head
				local billboard = Instance.new("BillboardGui")
				billboard.Size = UDim2.new(0, 100, 0, 40)
				billboard.StudsOffset = Vector3.new(0, 4, 0)
				billboard.AlwaysOnTop = true
				billboard.Parent = root

				local label = Instance.new("TextLabel")
				label.Size = UDim2.new(1, 0, 1, 0)
				label.BackgroundTransparency = 1
				label.Text = "💰"
				label.TextColor3 = Color3.new(1, 1, 1)
				label.TextStrokeTransparency = 0.3
				label.TextStrokeColor3 = Color3.new(0, 0, 0)
				label.Font = Enum.Font.GothamBold
				label.TextSize = 32
				label.Parent = billboard

				local TweenService = game:GetService("TweenService")

				-- Teetering thought-bubble effect on the emote
				task.spawn(function()
					for i = 1, 4 do
						local angle = (i % 2 == 0) and -10 or 10
						local tween = TweenService:Create(label, TweenInfo.new(0.08, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
							Rotation = angle
						})
						tween:Play()
						tween.Completed:Wait()
					end
					local reset = TweenService:Create(label, TweenInfo.new(0.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
						Rotation = 0
					})
					reset:Play()
				end)

				-- Bigger hop
				local originalCFrame = root.CFrame
				local hopUp = TweenService:Create(root, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CFrame = originalCFrame * CFrame.new(0, 1.8, 0)
				})
				local hopDown = TweenService:Create(root, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					CFrame = originalCFrame
				})

				hopUp:Play()
				hopUp.Completed:Connect(function()
					hopDown:Play()
				end)

				-- More noticeable fireworks
				local firework = Instance.new("ParticleEmitter")
				firework.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				firework.Rate = 100
				firework.Lifetime = NumberRange.new(0.4, 0.8)
				firework.Speed = NumberRange.new(8, 12)
				firework.SpreadAngle = Vector2.new(180, 180)
				firework.Color = ColorSequence.new(Color3.fromRGB(255, 230, 80))
				firework.Size = NumberSequence.new(0.35)
				firework.Transparency = NumberSequence.new(0.2, 1)
				firework.LightEmission = 0.5
				firework.Parent = root

				firework:Emit(60)

				game:GetService("Debris"):AddItem(billboard, 1.2)
				game:GetService("Debris"):AddItem(firework, 1.2)
			end
			return
		end
	
	-- Successful dig - generate equipment
		local equipment = DiggingSystem.GetRandomEquipment(stats)
		if not equipment then
			NotificationSystem.Info(player, petData.name .. " found something, but it crumbled away...")
			return
		end
	
	-- Store original bonuses for ascension
		equipment.originalBonuses = {}
		for stat, value in pairs(equipment.bonuses or {}) do
			equipment.originalBonuses[stat] = value
		end
		
		-- Add directly to player inventory (no pickup needed)
		local success = EquipmentSystem.AddToInventory(player, equipment)
		if success then
			-- Show notification
			NotificationSystem.Success(player, "Found " .. equipment.name .. " (" .. equipment.rarity .. ")! Added to inventory.")

			-- Floating equipment emote + celebratory hop with teeter
			if petModel and petModel.PrimaryPart then
				local root = petModel.PrimaryPart

				local billboard = Instance.new("BillboardGui")
				billboard.Size = UDim2.new(0, 100, 0, 40)
				billboard.StudsOffset = Vector3.new(0, 4, 0)
				billboard.AlwaysOnTop = true
				billboard.Parent = root

				local label = Instance.new("TextLabel")
				label.Size = UDim2.new(1, 0, 1, 0)
				label.BackgroundTransparency = 1
				label.Text = "✨"
				label.TextColor3 = Color3.new(1, 1, 1)
				label.TextStrokeTransparency = 0.3
				label.TextStrokeColor3 = Color3.new(0, 0, 0)
				label.Font = Enum.Font.GothamBold
				label.TextSize = 32
				label.Parent = billboard

				local TweenService = game:GetService("TweenService")

				-- Teetering effect on emote
				task.spawn(function()
					for i = 1, 4 do
						local angle = (i % 2 == 0) and -10 or 10
						local tween = TweenService:Create(label, TweenInfo.new(0.08, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
							Rotation = angle
						})
						tween:Play()
						tween.Completed:Wait()
					end
					local reset = TweenService:Create(label, TweenInfo.new(0.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
						Rotation = 0
					})
					reset:Play()
				end)

				-- Bigger hop
				local originalCFrame = root.CFrame
				local hopUp = TweenService:Create(root, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					CFrame = originalCFrame * CFrame.new(0, 1.8, 0)
				})
				local hopDown = TweenService:Create(root, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					CFrame = originalCFrame
				})

				hopUp:Play()
				hopUp.Completed:Connect(function()
					hopDown:Play()
				end)

				local firework = Instance.new("ParticleEmitter")
				firework.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				firework.Rate = 120
				firework.Lifetime = NumberRange.new(0.4, 0.8)
				firework.Speed = NumberRange.new(9, 13)
				firework.SpreadAngle = Vector2.new(180, 180)
				firework.Color = ColorSequence.new(Color3.fromRGB(120, 220, 255))
				firework.Size = NumberSequence.new(0.4)
				firework.Transparency = NumberSequence.new(0.2, 1)
				firework.LightEmission = 0.5
				firework.Parent = root

				firework:Emit(70)

				game:GetService("Debris"):AddItem(billboard, 1.2)
				game:GetService("Debris"):AddItem(firework, 1.2)
			end
		else
		-- Inventory full - create pickup model as fallback
		local equipModel = Instance.new("Part")
		equipModel.Name = equipment.name
		equipModel.Size = Vector3.new(1, 1, 1)
		equipModel.BrickColor = BrickColor.new("Bright yellow")
		equipModel.Material = Enum.Material.Neon
		equipModel.Anchored = true
		equipModel.CanCollide = false
		equipModel.Position = petModel.PrimaryPart.Position + Vector3.new(0, 2, 0)
		equipModel.Parent = workspace
		
		-- Add equipment data
		local equipData = Instance.new("StringValue")
		equipData.Name = "EquipmentData"
		equipData.Value = HttpService:JSONEncode(equipment)
		equipData.Parent = equipModel
		
		-- Add ProximityPrompt for pickup
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "PickupEquipment"
		prompt.ActionText = "Pick up " .. equipment.name .. " (Inventory Full!)"
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.Parent = equipModel
		
		-- Handle pickup (will fail if still full)
		prompt.Triggered:Connect(function(triggerPlayer)
			if triggerPlayer == player then
				local success = EquipmentSystem.AddToInventory(player, equipment)
				if success then
					equipModel:Destroy()
				end
			end
		end)
		
		-- Auto-remove after 60 seconds if not picked up
		game:GetService("Debris"):AddItem(equipModel, 60)
	end
end)
end-- Connect to pet dig events
workspace.DescendantAdded:Connect(function(descendant)
	if descendant.Name == "DigEvent" and descendant:IsA("BindableEvent") then
		descendant.Event:Connect(function()
			local petModel = descendant.Parent -- DigEvent is parented to the pet model
			if not petModel then
				return
			end
			
			local petDataValue = petModel:FindFirstChild("PetData")
			if petDataValue then
				local success, petData = pcall(function()
					return HttpService:JSONDecode(petDataValue.Value)
				end)
				
				if success and petData then
					onPetDig(petModel, petData)
				else
					warn("DiggingSystem: Failed to decode PetData")
				end
			end
		end)
	end
end)

return DiggingSystem


