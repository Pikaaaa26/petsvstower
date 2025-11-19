-- LevelConfig.lua
-- Centralized configuration for level caps and upgrade costs

local LevelConfig = {}

-- Global caps
LevelConfig.MAX_PET_LEVEL = 50
LevelConfig.MAX_BARN_LEVEL = 10
LevelConfig.PET_LEVELS_PER_BARN_LEVEL = 5 -- Each barn level grants +5 pet levels of cap

-- Get max pet level allowed for a given barn level
function LevelConfig.GetPetMaxLevelForBarn(barnLevel)
	barnLevel = math.max(1, math.min(LevelConfig.MAX_BARN_LEVEL, barnLevel or 1))
	local capFromBarn = barnLevel * LevelConfig.PET_LEVELS_PER_BARN_LEVEL
	return math.min(LevelConfig.MAX_PET_LEVEL, capFromBarn)
end

-- Pet level up cost (per level)
-- Formula: CEILING(100 * (1.05^((50*rebirth_level)+level-1)), 10)
function LevelConfig.GetPetLevelUpCost(currentLevel, rebirthLevel)
	currentLevel = currentLevel or 1
	rebirthLevel = rebirthLevel or 0
	
	local exponent = (50 * rebirthLevel) + currentLevel - 1
	local cost = 100 * math.pow(1.05, exponent)
	-- CEILING to nearest 10
	return math.ceil(cost / 10) * 10
end

-- Barn level up cost
function LevelConfig.GetBarnLevelUpCost(currentLevel)
	currentLevel = currentLevel or 1
	if currentLevel >= LevelConfig.MAX_BARN_LEVEL then
		return math.huge
	end
	return math.floor(1000 * (currentLevel ^ 1.5))
end

-- Get ascension cost (10x the level up cost at level 50)
function LevelConfig.GetAscensionCost(rebirthLevel)
	rebirthLevel = rebirthLevel or 0
	local level50Cost = LevelConfig.GetPetLevelUpCost(50, rebirthLevel)
	return level50Cost * 10
end

return LevelConfig


