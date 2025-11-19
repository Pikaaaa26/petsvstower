-- PetData.lua
-- Defines pet types, base stats, and rarity information

local PetData = {}

-- Pet rarity tiers
PetData.Rarity = {
	COMMON = "Common",
	RARE = "Rare",
	EPIC = "Epic",
	LEGENDARY = "Legendary"
}

-- Skill effect types
PetData.EffectType = {
	DAMAGE = "Damage",
	HEAL = "Heal",
	BUFF = "Buff",
	DEBUFF = "Debuff",
	STATUS = "Status"
}

-- Status effect types
PetData.StatusEffect = {
	BURN = "Burn",
	STUN = "Stun",
	SLOW = "Slow",
	POISON = "Poison",
	FREEZE = "Freeze"
}

-- Attack types
PetData.AttackType = {
	MELEE = "Melee",
	RANGED = "Ranged"
}

-- Attack patterns
PetData.AttackPattern = {
	SINGLE = "Single",  -- Single target
	AOE = "AOE"         -- Area of effect (all enemies in front)
}

-- Skills library
PetData.Skills = {
    {
        name = "Scratch",
        description = "A basic attack that deals damage to the target",
		multiplier = {1, 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7, 1.8, 1.9, 2.0},
		multiplierBasis = "ATK", -- Damage is based on ATK stat
		baseEffect = 1.0, -- Base multiplier before level scaling
        castTime = 0.5,
        range = 5,
		target = "enemy",
		effectType = PetData.EffectType.DAMAGE,
		effects = {}, -- No additional status effects
		additionalEffects = {}, -- No cross-referenced skills
		visualEffectId = nil -- Will be set when visual effect is created
    },
    {
        name = "Peck",
        description = "A basic attack that deals damage to the target",
		multiplier = {1, 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.7, 1.8, 1.9, 2.0},
		multiplierBasis = "ATK",
		baseEffect = 1.0,
        castTime = 0.5,
        range = 5,
		target = "enemy",
		effectType = PetData.EffectType.DAMAGE,
		effects = {},
		additionalEffects = {},
		visualEffectId = nil
    },
    {
        name = "Howl",
        description = "Boosts the pet's speed",
		multiplier = {0.8, 0.9, 1.0, 1.2, 1.4, 1.5, 1.5, 1.6, 1.7, 1.8, 1.9},
		multiplierBasis = "SPD", -- Speed boost is based on SPD stat
		baseEffect = 0.1, -- Base speed boost percentage
        castTime = 0.5,
        range = 0,
		target = "self",
		effectType = PetData.EffectType.BUFF,
		effects = {
			{type = "SPD_BOOST", duration = 5.0} -- 5 second speed boost
		},
		additionalEffects = {},
		visualEffectId = nil
    },
    {
        name = "Heal",
        description = "Restores a small amount of health to the pet",
		multiplier = {0.1, 0.12, 0.14, 0.16, 0.18, 0.2, 0.22, 0.24, 0.26, 0.28, 0.3},
		multiplierBasis = "HP", -- Heal is based on max HP
		baseEffect = 0.1, -- Base heal percentage of max HP
        castTime = 0.5,
		-- Non‑zero range so healers can target nearby allies instead of only themselves
		range = 25,
		target = "ally",
		effectType = PetData.EffectType.HEAL,
		effects = {},
		additionalEffects = {},
		visualEffectId = nil
	},
	{
		name = "Fire Claw",
		description = "A fiery attack that deals damage and burns the enemy",
		multiplier = {1.2, 1.3, 1.4, 1.5, 1.6, 1.7, 1.8, 1.9, 2.0, 2.1, 2.2},
		multiplierBasis = "ATK",
		baseEffect = 1.2,
		castTime = 0.8,
		range = 5,
		target = "enemy",
		effectType = PetData.EffectType.DAMAGE,
		effects = {},
		additionalEffects = {"Burn"}, -- Cross-references the Burn skill
		visualEffectId = nil
	},
	{
		name = "Burn",
		description = "Applies a burning status effect that deals damage over time",
		multiplier = {0.05, 0.06, 0.07, 0.08, 0.09, 0.1, 0.11, 0.12, 0.13, 0.14, 0.15},
		multiplierBasis = "ATK", -- DoT damage based on ATK
		baseEffect = 0.05,
		castTime = 0,
		range = 0,
		target = "enemy",
		effectType = PetData.EffectType.STATUS,
		effects = {
			{type = PetData.StatusEffect.BURN, duration = 5.0, tickRate = 1.0} -- 5 seconds, 1 tick per second
		},
		additionalEffects = {},
		visualEffectId = nil
	},
	{
		name = "Stun",
		description = "Stuns the target, preventing actions",
		multiplier = {1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0},
		multiplierBasis = "NONE", -- No stat basis for stun duration
		baseEffect = 1.0,
		castTime = 0,
		range = 0,
		target = "enemy",
		effectType = PetData.EffectType.STATUS,
		effects = {
			{type = PetData.StatusEffect.STUN, duration = 2.0} -- 2 second stun
		},
		additionalEffects = {},
		visualEffectId = nil
	}
}
-- Base pet definitions
PetData.Pets = {
	-- Common Pets
	{
		name = "Basic Cat",
		rarity = PetData.Rarity.COMMON,
		baseStats = {
			HP = 100,
			DEF = 10,
			SPD = 15,
			WIS = 5,
			ATK = 12
		},
		baseAttackCooldown = 1.2, -- seconds between attacks (before buffs)
		energyPerHit = 25,        -- constant energy gained per basic hit
		skill = "Scratch", -- Default skill name
		attackType = PetData.AttackType.MELEE,
		attackPattern = PetData.AttackPattern.SINGLE,
		attackRange = 5, -- Melee range
		modelId = nil, -- Will be set when model is created
		description = "A basic cat companion"
	},
	{
		name = "Basic Dog",
		rarity = PetData.Rarity.COMMON,
		baseStats = {
			HP = 120,
			DEF = 12,
			SPD = 12,
			WIS = 4,
			ATK = 15
		},
		baseAttackCooldown = 1.3,
		energyPerHit = 25,
		skill = "Scratch",
		attackType = PetData.AttackType.MELEE,
		attackPattern = PetData.AttackPattern.SINGLE,
		attackRange = 5, -- Melee range
		modelId = nil,
		description = "A loyal dog companion"
	},
    {
		name = "Chicken",
		rarity = PetData.Rarity.COMMON,
		baseStats = {
			HP = 90,
			DEF = 10,
			SPD = 25,
			WIS = 8,
			ATK = 25
		},
		baseAttackCooldown = 0.9,
		energyPerHit = 20,
		skill = "Peck",
		attackType = PetData.AttackType.RANGED,
		attackPattern = PetData.AttackPattern.SINGLE,
		attackRange = 20, -- Ranged range
		modelId = nil,
		description = "A loyal dog companion"
	},
	-- Rare Pets
	{
		name = "Swift Rabbit",
		rarity = PetData.Rarity.RARE,
		baseStats = {
			HP = 90,
			DEF = 8,
			SPD = 25,
			WIS = 16,
			ATK = 10
		},
		baseAttackCooldown = 1.0,
		energyPerHit = 20,
		skill = "Howl",
		attackType = PetData.AttackType.MELEE, -- Default to melee
		attackPattern = PetData.AttackPattern.SINGLE,
		attackRange = 5,
		modelId = nil,
		description = "A fast and agile rabbit"
	},
	-- Epic Pets
	{
		name = "Mighty Bear",
		rarity = PetData.Rarity.EPIC,
		baseStats = {
			HP = 200,
			DEF = 25,
			SPD = 8,
			WIS = 6,
			ATK = 30
		},
		baseAttackCooldown = 1.6,
		energyPerHit = 30,
		skill = "Scratch",
		attackType = PetData.AttackType.MELEE,
		attackPattern = PetData.AttackPattern.AOE,
		attackRange = 8, -- Melee AOE range (hits all enemies in front)
		modelId = nil,
		description = "A powerful bear warrior"
	},
	-- Legendary Pets
	{
		name = "Dragon Hatchling",
		rarity = PetData.Rarity.LEGENDARY,
		baseStats = {
			HP = 250,
			DEF = 30,
			SPD = 18,
			WIS = 15,
			ATK = 40
		},
		baseAttackCooldown = 1.1,
		energyPerHit = 18,
		skill = "Fire Claw",
		attackType = PetData.AttackType.RANGED,
		attackPattern = PetData.AttackPattern.AOE,
		attackRange = 25, -- Ranged AOE range (hits all enemies in front)
		modelId = nil,
		description = "A legendary dragon companion"
	},
	-- Epic Support: Dainty Butterfly (flying healer)
	{
		name = "Dainty Butterfly",
		rarity = PetData.Rarity.EPIC,
		baseStats = {
			HP = 140,
			DEF = 12,
			SPD = 20,
			WIS = 30,
			ATK = 8
		},
		baseAttackCooldown = 1.3,
		energyPerHit = 20,
		skill = "Heal", -- uses existing Heal skill
		attackType = PetData.AttackType.RANGED,
		attackPattern = PetData.AttackPattern.SINGLE,
		attackRange = 18,
		modelId = nil,
		description = "An elegant butterfly that heals allies while gracefully hovering midair."
	}
}

-- Rarity pull rates (percentages)
PetData.PullRates = {
	[PetData.Rarity.COMMON] = 70,   -- 70%
	[PetData.Rarity.RARE] = 24,     -- 24%
	[PetData.Rarity.EPIC] = 5,      -- 5%
	[PetData.Rarity.LEGENDARY] = 1  -- 1%
}

-- Get pets by rarity
function PetData.GetPetsByRarity(rarity)
	local pets = {}
	for _, pet in ipairs(PetData.Pets) do
		if pet.rarity == rarity then
			table.insert(pets, pet)
		end
	end
	return pets
end

-- Get random pet based on pull rates
function PetData.GetRandomPet()
	local random = math.random(1, 100)
	local cumulative = 0
	
	for rarity, rate in pairs(PetData.PullRates) do
		cumulative = cumulative + rate
		if random <= cumulative then
			local pets = PetData.GetPetsByRarity(rarity)
			if #pets > 0 then
				return pets[math.random(1, #pets)]
			end
		end
	end
	
	-- Fallback to common
	local commonPets = PetData.GetPetsByRarity(PetData.Rarity.COMMON)
	return commonPets[math.random(1, #commonPets)]
end

-- Get pet by name
function PetData.GetPetByName(name)
	for _, pet in ipairs(PetData.Pets) do
		if pet.name == name then
			return pet
		end
	end
	return nil
end

-- Get all pets (for debug UI)
function PetData.GetAllPets()
	return PetData.Pets
end

-- Get skill by name
function PetData.GetSkillByName(name)
	for _, skill in ipairs(PetData.Skills) do
		if skill.name == name then
			return skill
		end
	end
	return nil
end

-- Get skill multiplier at a specific level (1-11)
function PetData.GetSkillMultiplier(skillName, level)
	local skill = PetData.GetSkillByName(skillName)
	if not skill then
		return 1.0
	end
	
	-- Clamp level between 1 and 11
	level = math.max(1, math.min(11, level or 1))
	return skill.multiplier[level] or skill.multiplier[1]
end

-- Get additional effect skills (cross-referenced skills)
-- Returns array of skill data with the same level as the main skill
function PetData.GetAdditionalEffectSkills(mainSkillName, mainSkillLevel)
	local mainSkill = PetData.GetSkillByName(mainSkillName)
	if not mainSkill or not mainSkill.additionalEffects then
		return {}
	end
	
	local additionalSkills = {}
	for _, effectSkillName in ipairs(mainSkill.additionalEffects) do
		local effectSkill = PetData.GetSkillByName(effectSkillName)
		if effectSkill then
			-- Create a copy with the same level as main skill
			local skillCopy = {}
			for k, v in pairs(effectSkill) do
				skillCopy[k] = v
			end
			-- The multiplier will use the same level as main skill
			skillCopy.currentLevel = mainSkillLevel
			table.insert(additionalSkills, skillCopy)
		end
	end
	
	return additionalSkills
end

-- Calculate skill effect value based on multiplierBasis and stats
function PetData.CalculateSkillEffect(skillName, level, petStats)
	local skill = PetData.GetSkillByName(skillName)
	if not skill then
		return 0
	end
	
	local multiplier = PetData.GetSkillMultiplier(skillName, level)
	local basisValue = 0
	
	-- Get the stat value that the skill is based on
	if skill.multiplierBasis == "ATK" then
		basisValue = petStats.ATK or 0
	elseif skill.multiplierBasis == "HP" then
		basisValue = petStats.HP or 0
	elseif skill.multiplierBasis == "DEF" then
		basisValue = petStats.DEF or 0
	elseif skill.multiplierBasis == "SPD" then
		basisValue = petStats.SPD or 0
	elseif skill.multiplierBasis == "WIS" then
		basisValue = petStats.WIS or 0
	elseif skill.multiplierBasis == "NONE" then
		basisValue = 1
	end
	
	-- Calculate final effect: baseEffect * basisValue * multiplier
	return skill.baseEffect * basisValue * multiplier
end





return PetData

