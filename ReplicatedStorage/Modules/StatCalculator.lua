-- StatCalculator.lua
-- Handles stat calculations including level bonuses, equipment, and decorations

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local LevelConfig = require(Modules:WaitForChild("LevelConfig"))
local PetData = require(Modules:WaitForChild("PetData"))

local StatCalculator = {}

-- Base k values for stat scaling (per stat)
local BASE_K_VALUES = {
	HP = 1.045,
	ATK = 1.048,
	DEF = 1.043,
	WIS = 1.035,
	SPD = 1.032
}

-- Rarity bonus to k values (0.0005 per tier above Common)
local RARITY_K_BONUS = {
	Common = 0,
	Rare = 0.0005,
	Epic = 0.001,
	Legendary = 0.0015
}

-- Get k value for a stat based on rarity
local function getKValue(stat, rarity)
	local baseK = BASE_K_VALUES[stat] or 1.0
	local rarityBonus = RARITY_K_BONUS[rarity] or 0
	return baseK + rarityBonus
end

-- Calculate stats for a pet
-- petData: { baseStats, level, equipment, decorationBuffs, rarity }
-- Returns: totalStats, currentBaseStats (for "base + bonus" display)
function StatCalculator.CalculateStats(petData)
	local baseStats = petData.baseStats
	local level = petData.level or 1
	local equipment = petData.equipment or {}
	local decorationBuffs = petData.decorationBuffs or {}
	local rarity = petData.rarity or "Common"
	
	-- 1. Base stats after level scaling
	-- New formula: base_stats * (k)^(level-1)
	local currentBaseStats = {}
	
	-- Get k values for each stat based on rarity
	local kHP = getKValue("HP", rarity)
	local kATK = getKValue("ATK", rarity)
	local kDEF = getKValue("DEF", rarity)
	local kWIS = getKValue("WIS", rarity)
	local kSPD = getKValue("SPD", rarity)
	
	-- Apply exponential scaling per stat
	currentBaseStats.HP = math.floor((baseStats.HP or 100) * math.pow(kHP, level - 1))
	currentBaseStats.ATK = math.floor((baseStats.ATK or 10) * math.pow(kATK, level - 1))
	currentBaseStats.DEF = math.floor((baseStats.DEF or 10) * math.pow(kDEF, level - 1))
	currentBaseStats.WIS = math.floor((baseStats.WIS or 5) * math.pow(kWIS, level - 1))
	currentBaseStats.SPD = math.floor((baseStats.SPD or 10) * math.pow(kSPD, level - 1))
	
	-- 2. Start with base stats for total
	local totalStats = {}
	for stat, value in pairs(currentBaseStats) do
		totalStats[stat] = value
	end
	
	-- 3. Equipment bonuses (flat additions)
	for _, equip in ipairs(equipment) do
		if equip.bonuses then
			totalStats.HP = totalStats.HP + (equip.bonuses.HP or 0)
			totalStats.DEF = totalStats.DEF + (equip.bonuses.DEF or 0)
			totalStats.SPD = totalStats.SPD + (equip.bonuses.SPD or 0)
			totalStats.WIS = totalStats.WIS + (equip.bonuses.WIS or 0)
			totalStats.ATK = totalStats.ATK + (equip.bonuses.ATK or 0)
		end
	end
	
	-- 4. Decoration buffs (percentage bonuses)
	if decorationBuffs.HP then
		totalStats.HP = math.floor(totalStats.HP * (1 + decorationBuffs.HP))
	end
	if decorationBuffs.DEF then
		totalStats.DEF = math.floor(totalStats.DEF * (1 + decorationBuffs.DEF))
	end
	if decorationBuffs.SPD then
		totalStats.SPD = math.floor(totalStats.SPD * (1 + decorationBuffs.SPD))
	end
	if decorationBuffs.WIS then
		totalStats.WIS = math.floor(totalStats.WIS * (1 + decorationBuffs.WIS))
	end
	if decorationBuffs.ATK then
		totalStats.ATK = math.floor(totalStats.ATK * (1 + decorationBuffs.ATK))
	end
	
	-- 5. Flower buff (temporary 20% stat boost, only in barn)
	local flowerBuffMultiplier = petData.flowerBuffMultiplier or 1.0
	if flowerBuffMultiplier > 1.0 then
		totalStats.HP = math.floor(totalStats.HP * flowerBuffMultiplier)
		totalStats.ATK = math.floor(totalStats.ATK * flowerBuffMultiplier)
		totalStats.DEF = math.floor(totalStats.DEF * flowerBuffMultiplier)
		totalStats.WIS = math.floor(totalStats.WIS * flowerBuffMultiplier)
		totalStats.SPD = math.floor(totalStats.SPD * flowerBuffMultiplier)
	end
	
	-- Ensure minimum values
	for stat, value in pairs(totalStats) do
		totalStats[stat] = math.max(1, value)
	end
	
	return totalStats, currentBaseStats
end

-- Calculate decoration buffs from all decorations
function StatCalculator.CalculateDecorationBuffs(decorations)
	local buffs = {
		HP = 0,
		DEF = 0,
		SPD = 0,
		WIS = 0,
		ATK = 0
	}
	
	for _, decoration in ipairs(decorations) do
		if decoration.buffs then
			buffs.HP = buffs.HP + (decoration.buffs.HP or 0)
			buffs.DEF = buffs.DEF + (decoration.buffs.DEF or 0)
			buffs.SPD = buffs.SPD + (decoration.buffs.SPD or 0)
			buffs.WIS = buffs.WIS + (decoration.buffs.WIS or 0)
			buffs.ATK = buffs.ATK + (decoration.buffs.ATK or 0)
		end
	end
	
	return buffs
end

-- Calculate damage dealt
-- dmg: already includes any multipliers (e.g. ATK * skillMultiplier)
-- defenderDEF: flat defense value
-- Formula: if (DMG - DEF) <= 0 then 0 else (DMG - DEF)
function StatCalculator.CalculateDamage(dmg, defenderDEF)
	dmg = dmg or 0
	defenderDEF = defenderDEF or 0
	local raw = dmg - defenderDEF
	if raw <= 0 then
		return 0
	end
	return math.floor(raw)
end

-- Calculate level up cost
function StatCalculator.GetLevelUpCost(currentLevel, rebirthLevel)
	return LevelConfig.GetPetLevelUpCost(currentLevel, rebirthLevel or 0)
end

-- Calculate ascension cost (10x the upgrade cost at level 50 of previous ascension)
function StatCalculator.GetAscensionCost(ascensionLevel, rebirthLevel)
	-- Cost is 10x the level up cost at level 50 of the previous ascension
	-- For ascension level N, we need the cost at level 50 of ascension N-1
	-- But since we're ascending FROM level 50, we use current ascension level
	local level50Cost = LevelConfig.GetPetLevelUpCost(50, rebirthLevel or 0)
	return level50Cost * 10
end

-- Calculate sell value
function StatCalculator.GetSellValue(petData)
	local baseValue = 50
	local rarityMultiplier = {
		Common = 1,
		Rare = 2,
		Epic = 5,
		Legendary = 10
	}
	local levelMultiplier = 1 + ((petData.level or 1) - 1) * 0.2
	
	local multiplier = rarityMultiplier[petData.rarity] or 1
	return math.floor(baseValue * multiplier * levelMultiplier)
end

return StatCalculator


