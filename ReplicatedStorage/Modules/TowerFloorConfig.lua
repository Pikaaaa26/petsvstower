-- TowerFloorConfig.lua
-- Defines enemy configurations for each tower floor

local TowerFloorConfig = {}

-- Floor configuration structure:
-- {
--   enemies = {
--     {name = "Basic Cat", count = 2},  -- Enemy type and count for this floor
--   },
--   enemyLevel = 1,  -- Base enemy level for this floor
--   statMultiplier = 1.0, -- Stat scaling multiplier
-- }

-- Floor configurations (floors 1-50)
TowerFloorConfig.Floors = {
	-- Floor 1: Starting easy - 2 cats
	[1] = {
		enemies = {
			{name = "Basic Cat", count = 2}
		},
		enemyLevel = 1,
		statMultiplier = 1.0
	},
	
	-- Floor 2: Add a dog
	[2] = {
		enemies = {
			{name = "Basic Cat", count = 2},
			{name = "Basic Dog", count = 1}
		},
		enemyLevel = 1,
		-- 1.0 + (1.1 - 1.0) / 4 = 1.025
		statMultiplier = 1.025
	},
	
	-- Floor 3: More common pets
	[3] = {
		enemies = {
			{name = "Basic Cat", count = 2},
			{name = "Basic Dog", count = 2}
		},
		enemyLevel = 2,
		-- 1.0 + (1.2 - 1.0) / 4 = 1.05
		statMultiplier = 1.05
	},
	
	-- Floor 4: Introduce chicken
	[4] = {
		enemies = {
			{name = "Basic Cat", count = 2},
			{name = "Chicken", count = 1}
		},
		enemyLevel = 2,
		-- 1.0 + (1.3 - 1.0) / 4 = 1.075
		statMultiplier = 1.075
	},
	
	-- Floor 5: Mix of all common pets
	[5] = {
		enemies = {
			{name = "Basic Cat", count = 2},
			{name = "Basic Dog", count = 1},
			{name = "Chicken", count = 1}
		},
		enemyLevel = 3,
		-- 1.0 + (1.4 - 1.0) / 4 = 1.1
		statMultiplier = 1.1
	},
	
	-- Floor 6: More chickens, introduce rare
	[6] = {
		enemies = {
			{name = "Basic Cat", count = 2},
			{name = "Chicken", count = 2},
			{name = "Swift Rabbit", count = 1}
		},
		enemyLevel = 3,
		-- 1.0 + (1.5 - 1.0) / 4 = 1.125
		statMultiplier = 1.125
	},
	
	-- Floor 7: Increasing difficulty
	[7] = {
		enemies = {
			{name = "Basic Dog", count = 2},
			{name = "Chicken", count = 2},
			{name = "Swift Rabbit", count = 1}
		},
		enemyLevel = 4,
		-- 1.0 + (1.6 - 1.0) / 4 = 1.15
		statMultiplier = 1.15
	},
	
	-- Floor 8: More rare pets
	[8] = {
		enemies = {
			{name = "Basic Cat", count = 2},
			{name = "Chicken", count = 2},
			{name = "Swift Rabbit", count = 2}
		},
		enemyLevel = 4,
		-- 1.0 + (1.7 - 1.0) / 4 = 1.175
		statMultiplier = 1.175
	},
	
	-- Floor 9: Mix common and rare
	[9] = {
		enemies = {
			{name = "Basic Dog", count = 3},
			{name = "Swift Rabbit", count = 2}
		},
		enemyLevel = 5,
		-- 1.0 + (1.8 - 1.0) / 4 = 1.2
		statMultiplier = 1.2
	},
	
	-- Floor 10: Milestone - introduce epic
	[10] = {
		enemies = {
			{name = "Basic Cat", count = 2},
			{name = "Chicken", count = 2},
			{name = "Mighty Bear", count = 1}
		},
		enemyLevel = 5,
		-- 1.0 + (2.0 - 1.0) / 4 = 1.25
		statMultiplier = 1.25
	},
	
	-- Floor 11: Epic pets start appearing more
	[11] = {
		enemies = {
			{name = "Swift Rabbit", count = 2},
			{name = "Mighty Bear", count = 1}
		},
		enemyLevel = 6,
		-- 1.0 + (2.2 - 1.0) / 4 = 1.3
		statMultiplier = 1.3
	},
	
	-- Floor 12: More epic pets
	[12] = {
		enemies = {
			{name = "Basic Dog", count = 2},
			{name = "Chicken", count = 2},
			{name = "Mighty Bear", count = 1}
		},
		enemyLevel = 6,
		-- 1.0 + (2.4 - 1.0) / 4 = 1.35
		statMultiplier = 1.35
	},
	
	-- Floor 13: Increasing epic presence
	[13] = {
		enemies = {
			{name = "Swift Rabbit", count = 2},
			{name = "Mighty Bear", count = 2}
		},
		enemyLevel = 7,
		-- 1.0 + (2.6 - 1.0) / 4 = 1.4
		statMultiplier = 1.4
	},
	
	-- Floor 14: Mix rare and epic
	[14] = {
		enemies = {
			{name = "Basic Cat", count = 2},
			{name = "Swift Rabbit", count = 2},
			{name = "Mighty Bear", count = 1}
		},
		enemyLevel = 7,
		-- 1.0 + (2.8 - 1.0) / 4 = 1.45
		statMultiplier = 1.45
	},
	
	-- Floor 15: Introduce legendary
	[15] = {
		enemies = {
			{name = "Mighty Bear", count = 2},
			{name = "Dragon Hatchling", count = 1}
		},
		enemyLevel = 8,
		-- 1.0 + (3.0 - 1.0) / 4 = 1.5
		statMultiplier = 1.5
	},
	
	-- Floor 16: More legendary presence
	[16] = {
		enemies = {
			{name = "Swift Rabbit", count = 1},
			{name = "Mighty Bear", count = 2},
			{name = "Dragon Hatchling", count = 1}
		},
		enemyLevel = 8,
		-- 1.0 + (3.2 - 1.0) / 4 = 1.55
		statMultiplier = 1.55
	},
	
	-- Floor 17: High difficulty
	[17] = {
		enemies = {
			{name = "Chicken", count = 2},
			{name = "Mighty Bear", count = 2},
			{name = "Dragon Hatchling", count = 1}
		},
		enemyLevel = 9,
		-- 1.0 + (3.4 - 1.0) / 4 = 1.6
		statMultiplier = 1.6
	},
	
	-- Floor 18: Epic and legendary focus
	[18] = {
		enemies = {
			{name = "Mighty Bear", count = 3},
			{name = "Dragon Hatchling", count = 1}
		},
		enemyLevel = 9,
		-- 1.0 + (3.6 - 1.0) / 4 = 1.65
		statMultiplier = 1.65
	},
	
	-- Floor 19: Very high difficulty
	[19] = {
		enemies = {
			{name = "Swift Rabbit", count = 2},
			{name = "Mighty Bear", count = 2},
			{name = "Dragon Hatchling", count = 2}
		},
		enemyLevel = 10,
		-- 1.0 + (3.8 - 1.0) / 4 = 1.7
		statMultiplier = 1.7
	},
	
	-- Floor 20: Maximum difficulty - boss fight feeling
	[20] = {
		enemies = {
			{name = "Mighty Bear", count = 2},
			{name = "Dragon Hatchling", count = 3}
		},
		enemyLevel = 10,
		-- 1.0 + (4.0 - 1.0) / 4 = 1.75
		statMultiplier = 1.75
	},

	-- Floors 21-30: gentle scaling up
	[21] = {
		enemies = {
			{name = "Mighty Bear", count = 2},
			{name = "Dragon Hatchling", count = 3}
		},
		enemyLevel = 11,
		statMultiplier = 1.05
	},
	[22] = {
		enemies = {
			{name = "Mighty Bear", count = 2},
			{name = "Dragon Hatchling", count = 3}
		},
		enemyLevel = 11,
		statMultiplier = 1.1
	},
	[23] = {
		enemies = {
			{name = "Mighty Bear", count = 3},
			{name = "Dragon Hatchling", count = 3}
		},
		enemyLevel = 12,
		statMultiplier = 1.15
	},
	[24] = {
		enemies = {
			{name = "Mighty Bear", count = 3},
			{name = "Dragon Hatchling", count = 3}
		},
		enemyLevel = 12,
		statMultiplier = 1.2
	},
	[25] = {
		enemies = {
			{name = "Mighty Bear", count = 3},
			{name = "Dragon Hatchling", count = 4}
		},
		enemyLevel = 13,
		statMultiplier = 1.25
	},
	[26] = {
		enemies = {
			{name = "Mighty Bear", count = 3},
			{name = "Dragon Hatchling", count = 4}
		},
		enemyLevel = 13,
		statMultiplier = 1.3
	},
	[27] = {
		enemies = {
			{name = "Mighty Bear", count = 4},
			{name = "Dragon Hatchling", count = 4}
		},
		enemyLevel = 14,
		statMultiplier = 1.35
	},
	[28] = {
		enemies = {
			{name = "Mighty Bear", count = 4},
			{name = "Dragon Hatchling", count = 4}
		},
		enemyLevel = 14,
		statMultiplier = 1.4
	},
	[29] = {
		enemies = {
			{name = "Mighty Bear", count = 4},
			{name = "Dragon Hatchling", count = 5}
		},
		enemyLevel = 15,
		statMultiplier = 1.45
	},
	[30] = {
		enemies = {
			{name = "Mighty Bear", count = 4},
			{name = "Dragon Hatchling", count = 5}
		},
		enemyLevel = 15,
		statMultiplier = 1.5
	},

	-- Floors 31-40: higher difficulty
	[31] = {
		enemies = {
			{name = "Swift Rabbit", count = 2},
			{name = "Mighty Bear", count = 4},
			{name = "Dragon Hatchling", count = 5}
		},
		enemyLevel = 16,
		statMultiplier = 1.6
	},
	[32] = {
		enemies = {
			{name = "Swift Rabbit", count = 2},
			{name = "Mighty Bear", count = 4},
			{name = "Dragon Hatchling", count = 5}
		},
		enemyLevel = 16,
		statMultiplier = 1.7
	},
	[33] = {
		enemies = {
			{name = "Swift Rabbit", count = 2},
			{name = "Mighty Bear", count = 4},
			{name = "Dragon Hatchling", count = 6}
		},
		enemyLevel = 17,
		statMultiplier = 1.8
	},
	[34] = {
		enemies = {
			{name = "Swift Rabbit", count = 2},
			{name = "Mighty Bear", count = 4},
			{name = "Dragon Hatchling", count = 6}
		},
		enemyLevel = 17,
		statMultiplier = 1.9
	},
	[35] = {
		enemies = {
			{name = "Swift Rabbit", count = 3},
			{name = "Mighty Bear", count = 4},
			{name = "Dragon Hatchling", count = 6}
		},
		enemyLevel = 18,
		statMultiplier = 2.0
	},
	[36] = {
		enemies = {
			{name = "Swift Rabbit", count = 3},
			{name = "Mighty Bear", count = 4},
			{name = "Dragon Hatchling", count = 6}
		},
		enemyLevel = 18,
		statMultiplier = 2.1
	},
	[37] = {
		enemies = {
			{name = "Swift Rabbit", count = 3},
			{name = "Mighty Bear", count = 5},
			{name = "Dragon Hatchling", count = 6}
		},
		enemyLevel = 19,
		statMultiplier = 2.2
	},
	[38] = {
		enemies = {
			{name = "Swift Rabbit", count = 3},
			{name = "Mighty Bear", count = 5},
			{name = "Dragon Hatchling", count = 6}
		},
		enemyLevel = 19,
		statMultiplier = 2.3
	},
	[39] = {
		enemies = {
			{name = "Swift Rabbit", count = 3},
			{name = "Mighty Bear", count = 5},
			{name = "Dragon Hatchling", count = 7}
		},
		enemyLevel = 20,
		statMultiplier = 2.4
	},
	[40] = {
		enemies = {
			{name = "Swift Rabbit", count = 3},
			{name = "Mighty Bear", count = 5},
			{name = "Dragon Hatchling", count = 7}
		},
		enemyLevel = 20,
		statMultiplier = 2.5
	},

	-- Floors 41-50: endgame
	[41] = {
		enemies = {
			{name = "Swift Rabbit", count = 4},
			{name = "Mighty Bear", count = 5},
			{name = "Dragon Hatchling", count = 7}
		},
		enemyLevel = 21,
		statMultiplier = 2.7
	},
	[42] = {
		enemies = {
			{name = "Swift Rabbit", count = 4},
			{name = "Mighty Bear", count = 5},
			{name = "Dragon Hatchling", count = 7}
		},
		enemyLevel = 21,
		statMultiplier = 2.9
	},
	[43] = {
		enemies = {
			{name = "Swift Rabbit", count = 4},
			{name = "Mighty Bear", count = 6},
			{name = "Dragon Hatchling", count = 7}
		},
		enemyLevel = 22,
		statMultiplier = 3.1
	},
	[44] = {
		enemies = {
			{name = "Swift Rabbit", count = 4},
			{name = "Mighty Bear", count = 6},
			{name = "Dragon Hatchling", count = 7}
		},
		enemyLevel = 22,
		statMultiplier = 3.3
	},
	[45] = {
		enemies = {
			{name = "Swift Rabbit", count = 4},
			{name = "Mighty Bear", count = 6},
			{name = "Dragon Hatchling", count = 8}
		},
		enemyLevel = 23,
		statMultiplier = 3.5
	},
	[46] = {
		enemies = {
			{name = "Swift Rabbit", count = 4},
			{name = "Mighty Bear", count = 6},
			{name = "Dragon Hatchling", count = 8}
		},
		enemyLevel = 23,
		statMultiplier = 3.7
	},
	[47] = {
		enemies = {
			{name = "Swift Rabbit", count = 4},
			{name = "Mighty Bear", count = 7},
			{name = "Dragon Hatchling", count = 8}
		},
		enemyLevel = 24,
		statMultiplier = 3.9
	},
	[48] = {
		enemies = {
			{name = "Swift Rabbit", count = 4},
			{name = "Mighty Bear", count = 7},
			{name = "Dragon Hatchling", count = 8}
		},
		enemyLevel = 24,
		statMultiplier = 4.1
	},
	[49] = {
		enemies = {
			{name = "Swift Rabbit", count = 4},
			{name = "Mighty Bear", count = 7},
			{name = "Dragon Hatchling", count = 9}
		},
		enemyLevel = 25,
		statMultiplier = 4.3
	},
	[50] = {
		enemies = {
			{name = "Swift Rabbit", count = 4},
			{name = "Mighty Bear", count = 8},
			{name = "Dragon Hatchling", count = 10}
		},
		enemyLevel = 25,
		statMultiplier = 4.5
	},
}

TowerFloorConfig.MAX_FLOOR = 50

-- Get floor configuration
function TowerFloorConfig.GetFloorConfig(floorNumber)
	floorNumber = math.max(1, math.min(TowerFloorConfig.MAX_FLOOR, floorNumber or 1))
	return TowerFloorConfig.Floors[floorNumber]
end

-- Get enemies for a floor
function TowerFloorConfig.GetFloorEnemies(floorNumber)
	local config = TowerFloorConfig.GetFloorConfig(floorNumber)
	if not config then
		-- Fallback to floor 1 if floor doesn't exist
		config = TowerFloorConfig.Floors[1]
	end
	return config.enemies or {}
end

-- Get enemy level for a floor
function TowerFloorConfig.GetFloorEnemyLevel(floorNumber)
	local config = TowerFloorConfig.GetFloorConfig(floorNumber)
	if not config then
		return 1
	end
	return config.enemyLevel or 1
end

-- Get stat multiplier for a floor
function TowerFloorConfig.GetFloorStatMultiplier(floorNumber)
	local config = TowerFloorConfig.GetFloorConfig(floorNumber)
	if not config then
		return 1.0
	end
	return config.statMultiplier or 1.0
end

return TowerFloorConfig
