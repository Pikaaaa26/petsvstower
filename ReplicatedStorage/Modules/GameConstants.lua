-- GameConstants.lua
-- Centralized game constants to eliminate magic numbers

local GameConstants = {}

-- Speed constants
GameConstants.DEFAULT_WALKSPEED = 16
GameConstants.MIN_WALKSPEED = 4
GameConstants.MAX_WALKSPEED = 64

-- Energy constants
GameConstants.MAX_ENERGY = 100
GameConstants.ENERGY_PER_HIT_BASE = 20

-- Inventory constants
GameConstants.MAX_EQUIPMENT_INVENTORY = 100
GameConstants.MAX_PET_INVENTORY = 50
GameConstants.MAX_EQUIPPED_PER_PET = 2

-- Skill constants
GameConstants.BARN_SKILL_ACTIVATION_CHANCE = 0.08
GameConstants.BARN_SKILL_COOLDOWN = 600

-- Time constants
GameConstants.MINUTE_IN_SECONDS = 60
GameConstants.HOUR_IN_SECONDS = 3600

-- Speed multiplier defaults (for future use)
GameConstants.DEFAULT_SPEED_MULTIPLIER = 1.0
GameConstants.TOWER_SPEED_MULTIPLIER = 1.0
GameConstants.BARN_SPEED_MULTIPLIER = 1.0

return GameConstants

