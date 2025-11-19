-- EquipmentSystem.lua
-- Handles equipment inventory, equipping, and ascension

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local ServerScriptService = game:GetService("ServerScriptService")

-- Cache module references
local Modules = ReplicatedStorage:WaitForChild("Modules")
local DataManager = require(Modules:WaitForChild("DataManager"))
local NotificationSystem = require(ServerScriptService:WaitForChild("NotificationSystem"))

-- Lazy-load PetManager to avoid recursive requires
local PetManagerModule = nil
local function getPetManager()
	if PetManagerModule then
		return PetManagerModule
	end

	local petManagerScript = ServerScriptService:FindFirstChild("PetManager")
	if not petManagerScript then
		warn("EquipmentSystem: PetManager ModuleScript not found")
		return nil
	end

	local success, result = pcall(function()
		return require(petManagerScript)
	end)

	if success then
		PetManagerModule = result
		return PetManagerModule
	else
		warn("EquipmentSystem: Failed to require PetManager - " .. tostring(result))
		return nil
	end
end

local function refreshPlayerPets(player)
	local petManager = getPetManager()
	if petManager then
		pcall(function()
			petManager.RemovePlayerPets(player)
			petManager.LoadPlayerPets(player)
		end)
	end
end

local EquipmentSystem = {}

-- Equipment configuration
EquipmentSystem.MAX_INVENTORY_SIZE = 100 -- Maximum equipment items in inventory
EquipmentSystem.MAX_EQUIPPED_PER_PET = 2 -- Maximum 2 equipment items per pet

-- RemoteEvents
local equipItemEvent = Instance.new("RemoteEvent")
equipItemEvent.Name = "EquipItem"
equipItemEvent.Parent = ReplicatedStorage

local unequipItemEvent = Instance.new("RemoteEvent")
unequipItemEvent.Name = "UnequipItem"
unequipItemEvent.Parent = ReplicatedStorage

local ascendEquipmentEvent = Instance.new("RemoteEvent")
ascendEquipmentEvent.Name = "AscendEquipment"
ascendEquipmentEvent.Parent = ReplicatedStorage

local sellEquipmentEvent = Instance.new("RemoteEvent")
sellEquipmentEvent.Name = "SellEquipment"
sellEquipmentEvent.Parent = ReplicatedStorage

local setAutoSellEvent = Instance.new("RemoteEvent")
setAutoSellEvent.Name = "SetAutoSellConfig"
setAutoSellEvent.Parent = ReplicatedStorage

-- Equip item to pet
equipItemEvent.OnServerEvent:Connect(function(player, equipmentId, petId)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Initialize inventory if needed
	if not data.equipmentInventory then
		data.equipmentInventory = {}
	end
	
	-- Find equipment in inventory
	local equipment = nil
	local equipmentIndex = nil
	for i, equip in ipairs(data.equipmentInventory) do
		if equip.id == equipmentId then
			equipment = equip
			equipmentIndex = i
			break
		end
	end
	
	if not equipment then
		NotificationSystem.Error(player, "Equipment not found in inventory!")
		return
	end
	
	-- Find pet
	local petData = nil
	for _, pet in ipairs(data.pets) do
		if pet.id == petId then
			petData = pet
			break
		end
	end
	
	if not petData then
		NotificationSystem.Error(player, "Pet not found!")
		return
	end
	
	-- Initialize pet equipment array if needed
	if not petData.equipment then
		petData.equipment = {}
	end
	
	-- Check equipment limit per pet
	if #petData.equipment >= EquipmentSystem.MAX_EQUIPPED_PER_PET then
		NotificationSystem.Error(player, "Pet can only equip " .. EquipmentSystem.MAX_EQUIPPED_PER_PET .. " items! Unequip something first.")
		return
	end
	
	-- Check if this specific equipment is already equipped to THIS pet
	for _, equippedId in ipairs(petData.equipment) do
		if equippedId == equipmentId then
			NotificationSystem.Error(player, "Equipment is already equipped to this pet!")
			return
		end
	end
	
	-- Check if equipment is equipped to ANY other pet
	for _, otherPet in ipairs(data.pets) do
		if otherPet.id ~= petId and otherPet.equipment then
			for _, equippedId in ipairs(otherPet.equipment) do
				if equippedId == equipmentId then
					NotificationSystem.Error(player, "Equipment is already equipped to " .. otherPet.name .. "! Unequip it first.")
					return
				end
			end
		end
	end
	
	-- Equip to pet
	table.insert(petData.equipment, equipmentId)
	
	-- Update data
	dataModule.UpdateData(data)
	DataManager.RequestSave(player)
	
	-- Respawn pet if deployed to update stats
	if table.find(data.deployedPets or {}, petId) then
		refreshPlayerPets(player)
	end
	
	NotificationSystem.Success(player, equipment.name .. " equipped to " .. petData.name .. "!")
end)

-- Unequip item from pet
unequipItemEvent.OnServerEvent:Connect(function(player, equipmentId, petId)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Find pet
	local petData = nil
	for _, pet in ipairs(data.pets) do
		if pet.id == petId then
			petData = pet
			break
		end
	end
	
	if not petData then
		NotificationSystem.Error(player, "Pet not found!")
		return
	end
	
	-- Initialize pet equipment array if needed
	if not petData.equipment then
		petData.equipment = {}
	end
	
	-- Find and remove equipment
	local equipIndex = table.find(petData.equipment, equipmentId)
	if not equipIndex then
		NotificationSystem.Error(player, "Equipment is not equipped to this pet!")
		return
	end
	
	table.remove(petData.equipment, equipIndex)
	
	-- Update data
	dataModule.UpdateData(data)
	DataManager.RequestSave(player)
	
	-- Respawn pet if deployed to update stats
	if table.find(data.deployedPets or {}, petId) then
		refreshPlayerPets(player)
	end
	
	NotificationSystem.Success(player, "Equipment unequipped from " .. petData.name .. "!")
end)

-- Ascend equipment by consuming copies
ascendEquipmentEvent.OnServerEvent:Connect(function(player, equipmentId, materialIds)
	-- materialIds: Array of equipment IDs to consume as materials
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Initialize inventory if needed
	if not data.equipmentInventory then
		data.equipmentInventory = {}
	end
	
	-- Find target equipment
	local targetEquipment = nil
	local targetIndex = nil
	for i, equip in ipairs(data.equipmentInventory) do
		if equip.id == equipmentId then
			targetEquipment = equip
			targetIndex = i
			break
		end
	end
	
	if not targetEquipment then
		NotificationSystem.Error(player, "Equipment not found!")
		return
	end
	
	-- Get current ascension level
	local currentLevel = targetEquipment.ascensionLevel or 1
	local nextLevel = currentLevel + 1
	local requiredCopies = nextLevel - 1 -- Level 2 needs 1 copy, Level 3 needs 2 copies, etc.
	
	-- Validate material count
	if not materialIds or #materialIds < requiredCopies then
		NotificationSystem.Error(player, "Not enough copies! Need " .. requiredCopies .. " copies to ascend to level " .. nextLevel)
		return
	end
	
	-- Validate materials are same equipment type
	for _, materialId in ipairs(materialIds) do
		local materialFound = false
		for i, equip in ipairs(data.equipmentInventory) do
			if equip.id == materialId then
				-- Check if same name and rarity
				if equip.name ~= targetEquipment.name or equip.rarity ~= targetEquipment.rarity then
					NotificationSystem.Error(player, "Materials must be the same equipment type!")
					return
				end
				
				-- Check if material is equipped
				local isEquipped = false
				for _, pet in ipairs(data.pets) do
					if pet.equipment then
						for _, equippedId in ipairs(pet.equipment) do
							if equippedId == materialId then
								isEquipped = true
								break
							end
						end
					end
					if isEquipped then break end
				end
				
				if isEquipped then
					NotificationSystem.Error(player, "Cannot use equipped equipment as material!")
					return
				end
				
				materialFound = true
				break
			end
		end
		
		if not materialFound then
			NotificationSystem.Error(player, "Material equipment not found!")
			return
		end
	end
	
	-- Remove materials from inventory
	for _, materialId in ipairs(materialIds) do
		for i = #data.equipmentInventory, 1, -1 do
			if data.equipmentInventory[i].id == materialId then
				table.remove(data.equipmentInventory, i)
				break
			end
		end
	end
	
	-- Ascend equipment
	targetEquipment.ascensionLevel = nextLevel
	
	-- Get original bonuses (if not stored, use current)
	if not targetEquipment.originalBonuses then
		targetEquipment.originalBonuses = {}
		for stat, value in pairs(targetEquipment.bonuses or {}) do
			targetEquipment.originalBonuses[stat] = value
		end
	end
	
	-- Calculate rarity tier (0 = Common, 1 = Rare, 2 = Epic, 3 = Legendary)
	local rarityTier = 0
	local rarity = targetEquipment.rarity or "Common"
	if rarity == "Rare" then
		rarityTier = 1
	elseif rarity == "Epic" then
		rarityTier = 2
	elseif rarity == "Legendary" then
		rarityTier = 3
	end
	
	-- Get primary stat (stored when equipment was created)
	local primaryStat = targetEquipment.primaryStat
	-- If not stored, try to infer from originalBonuses (highest stat)
	if not primaryStat then
		local maxValue = 0
		for stat, value in pairs(targetEquipment.originalBonuses) do
			if value > maxValue then
				maxValue = value
				primaryStat = stat
			end
		end
		-- If still not found, default to ATK
		primaryStat = primaryStat or "ATK"
		-- Store it for future use
		targetEquipment.primaryStat = primaryStat
	end
	
	-- Ascension multipliers:
	-- Primary stats: base_stat * (1.09 + 0.015*rarityTier)^ascension_level
	-- Secondary stats: base_stat * (1.08^ascension_level)
	local primaryMultiplier = 1.09 + (0.015 * rarityTier)
	local secondaryMultiplier = 1.08
	
	-- Apply ascension multipliers to bonuses
	local newBonuses = {}
	for stat, value in pairs(targetEquipment.originalBonuses) do
		if stat == primaryStat then
			-- Primary stat uses rarity-adjusted multiplier
			newBonuses[stat] = math.floor(value * math.pow(primaryMultiplier, nextLevel))
		else
			-- Secondary stats use 1.08 multiplier
			newBonuses[stat] = math.floor(value * math.pow(secondaryMultiplier, nextLevel))
		end
	end
	targetEquipment.bonuses = newBonuses
	
	-- Update data
	dataModule.UpdateData(data)
	DataManager.RequestSave(player)
	
	-- Respawn all deployed pets to update stats
	refreshPlayerPets(player)
	
	NotificationSystem.Success(player, targetEquipment.name .. " ascended to level " .. nextLevel .. "! Bonuses increased by 10%.")
end)

-- Sell equipment
sellEquipmentEvent.OnServerEvent:Connect(function(player, equipmentId)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Initialize inventory if needed
	if not data.equipmentInventory then
		data.equipmentInventory = {}
	end
	
	-- Find equipment
	local equipment = nil
	local equipmentIndex = nil
	for i, equip in ipairs(data.equipmentInventory) do
		if equip.id == equipmentId then
			equipment = equip
			equipmentIndex = i
			break
		end
	end
	
	if not equipment then
		NotificationSystem.Error(player, "Equipment not found!")
		return
	end
	
	-- Check if equipped
	local isEquipped = false
	for _, pet in ipairs(data.pets) do
		if pet.equipment then
			for _, equippedId in ipairs(pet.equipment) do
				if equippedId == equipmentId then
					isEquipped = true
					break
				end
			end
		end
		if isEquipped then break end
	end
	
	if isEquipped then
		NotificationSystem.Error(player, "Cannot sell equipped equipment! Unequip it first.")
		return
	end
	
	-- Calculate sell value
	local baseValue = 10
	local rarityMultiplier = {
		Common = 1,
		Rare = 2,
		Epic = 5,
		Legendary = 10
	}
	local ascensionMultiplier = 1 + ((equipment.ascensionLevel or 1) - 1) * 0.5
	
	local value = math.floor(baseValue * (rarityMultiplier[equipment.rarity] or 1) * ascensionMultiplier)
	
	-- Remove from inventory
	table.remove(data.equipmentInventory, equipmentIndex)
	
	-- Add currency
	data.currency = (data.currency or 0) + value
	
	-- Update data
	dataModule.UpdateData(data)
	DataManager.RequestSave(player)
	
	NotificationSystem.Success(player, "Sold " .. equipment.name .. " for " .. value .. " coins!")
end)

-- Update auto-sell configuration (by rarity)
setAutoSellEvent.OnServerEvent:Connect(function(player, config)
	if type(config) ~= "table" then
		return
	end

	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end

	local dataModule = require(playerData)
	local data = dataModule.GetData()

	data.autoSellConfig = data.autoSellConfig or {
		Common = false,
		Rare = false,
		Epic = false,
		Legendary = false
	}

	for rarity, value in pairs(config) do
		if data.autoSellConfig[rarity] ~= nil then
			data.autoSellConfig[rarity] = not not value
		end
	end

	dataModule.UpdateData(data)
	DataManager.SaveData(player, data)
end)

-- Add equipment to inventory (called by DiggingSystem and TowerSystem)
function EquipmentSystem.AddToInventory(player, equipment)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return false
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Initialize inventory if needed
	if not data.equipmentInventory then
		data.equipmentInventory = {}
	end

	-- Auto-sell logic based on rarity
	data.autoSellConfig = data.autoSellConfig or {}
	local rarityKey = equipment.rarity
	if typeof(rarityKey) == "string" then
		-- Normalize to title-case keys used in config
		if rarityKey == "Common" or rarityKey == "Rare" or rarityKey == "Epic" or rarityKey == "Legendary" then
			if data.autoSellConfig[rarityKey] then
				-- Auto-sell instead of adding to inventory
				local baseValue = 10
				local rarityMultiplier = {
					Common = 1,
					Rare = 2,
					Epic = 5,
					Legendary = 10
				}
				local ascensionMultiplier = 1 + ((equipment.ascensionLevel or 1) - 1) * 0.5
				local value = math.floor(baseValue * (rarityMultiplier[rarityKey] or 1) * ascensionMultiplier)

				data.currency = (data.currency or 0) + value
				dataModule.UpdateData(data)
				DataManager.RequestSave(player)

				NotificationSystem.Info(player, "Auto-sold " .. equipment.name .. " (" .. rarityKey .. ") for " .. value .. " coins.")
				return true
			end
		end
	end
	
	-- Check inventory limit
	if #data.equipmentInventory >= EquipmentSystem.MAX_INVENTORY_SIZE then
		NotificationSystem.Error(player, "Equipment inventory is full! (" .. EquipmentSystem.MAX_INVENTORY_SIZE .. " items)")
		return false
	end
	
	-- Ensure equipment has required fields
	if not equipment.id then
		equipment.id = HttpService:GenerateGUID(false)
	end
	if not equipment.ascensionLevel then
		equipment.ascensionLevel = 1
	end
	if not equipment.originalBonuses then
		equipment.originalBonuses = {}
		for stat, value in pairs(equipment.bonuses or {}) do
			equipment.originalBonuses[stat] = value
		end
	end
	
	-- Add to inventory
	table.insert(data.equipmentInventory, equipment)
	
	-- Update data
	dataModule.UpdateData(data)
	DataManager.SaveData(player, data)
	
	return true
end

-- Get equipment bonuses for a pet (with ascension applied)
function EquipmentSystem.GetPetEquipmentBonuses(petData, equipmentInventory)
	if not petData.equipment or #petData.equipment == 0 then
		return {}
	end
	
	if not equipmentInventory then
		return {}
	end
	
	local totalBonuses = {
		HP = 0,
		DEF = 0,
		SPD = 0,
		WIS = 0,
		ATK = 0
	}
	
	-- Find each equipped item
	for _, equipmentId in ipairs(petData.equipment) do
		for _, equipment in ipairs(equipmentInventory) do
			if equipment.id == equipmentId then
				-- Add bonuses (already calculated with ascension)
				if equipment.bonuses then
					totalBonuses.HP = totalBonuses.HP + (equipment.bonuses.HP or 0)
					totalBonuses.DEF = totalBonuses.DEF + (equipment.bonuses.DEF or 0)
					totalBonuses.SPD = totalBonuses.SPD + (equipment.bonuses.SPD or 0)
					totalBonuses.WIS = totalBonuses.WIS + (equipment.bonuses.WIS or 0)
					totalBonuses.ATK = totalBonuses.ATK + (equipment.bonuses.ATK or 0)
				end
				break
			end
		end
	end
	
	return totalBonuses
end

function EquipmentSystem.GetEquipmentArray(equipmentBonuses)
	local equipmentArray = {}
	if equipmentBonuses and (
		(equipmentBonuses.HP or 0) > 0 or 
		(equipmentBonuses.DEF or 0) > 0 or 
		(equipmentBonuses.SPD or 0) > 0 or 
		(equipmentBonuses.WIS or 0) > 0 or 
		(equipmentBonuses.ATK or 0) > 0
	) then
		table.insert(equipmentArray, {bonuses = equipmentBonuses})
	end
	return equipmentArray
end

return EquipmentSystem

