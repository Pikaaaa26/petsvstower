-- DecorationModelGenerator.lua
-- Generates sparkly statue models for decorations with particle effects
-- Model pivot is at the base to prevent burial

local DecorationModelGenerator = {}

-- Helper function to create a base part with proper pivot
local function createBasePart(name, size, position, color, material)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.BrickColor = BrickColor.new(color)
	part.Material = material or Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = true
	part.CastShadow = false
	return part
end

-- Helper function to create sparkle particles
local function createSparkleParticles(parent, color, rate, size)
	local particles = Instance.new("ParticleEmitter")
	particles.Name = "SparkleParticles"
	particles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	particles.Parent = parent
	particles.Color = ColorSequence.new(color)
	particles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, size * 0.5),
		NumberSequenceKeypoint.new(0.5, size),
		NumberSequenceKeypoint.new(1, size * 0.3)
	})
	particles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.5, 0.1),
		NumberSequenceKeypoint.new(1, 1)
	})
	particles.Lifetime = NumberRange.new(1.5, 2.5)
	particles.Rate = rate
	particles.Speed = NumberRange.new(2, 5)
	particles.SpreadAngle = Vector2.new(45, 45)
	particles.LightEmission = 0.8
	particles.Rotation = NumberRange.new(0, 360)
	particles.RotSpeed = NumberRange.new(-180, 180)
	particles.Acceleration = Vector3.new(0, 2, 0)
	return particles
end

-- Helper function to create glow effect
local function createGlow(parent, color, size)
	local glow = Instance.new("PointLight")
	glow.Name = "Glow"
	glow.Color = color
	glow.Brightness = 1.5
	glow.Range = size * 2
	glow.Parent = parent
	return glow
end

-- Create Training Dummy (ATK boost - Red/Orange theme)
function DecorationModelGenerator.CreateTrainingDummy()
	local model = Instance.new("Model")
	model.Name = "TrainingDummy"
	
	-- Base pedestal (wooden base)
	local base = createBasePart("Base", Vector3.new(2.5, 0.4, 2.5), Vector3.new(0, 0.2, 0), "Brown", Enum.Material.Wood)
	base.Parent = model
	
	-- Main post (wooden pole)
	local post = createBasePart("Post", Vector3.new(0.8, 4, 0.8), Vector3.new(0, 2.4, 0), "Brown", Enum.Material.Wood)
	post.Parent = model
	
	-- Target zone 1 (head area - red)
	local target1 = createBasePart("Target1", Vector3.new(1.2, 0.6, 1.2), Vector3.new(0, 4.5, 0), "Bright red", Enum.Material.Neon)
	target1.Shape = Enum.PartType.Cylinder
	target1.Parent = model
	
	-- Target zone 2 (chest area - orange)
	local target2 = createBasePart("Target2", Vector3.new(1.4, 0.8, 1.4), Vector3.new(0, 3.2, 0), "Bright orange", Enum.Material.Neon)
	target2.Shape = Enum.PartType.Cylinder
	target2.Parent = model
	
	-- Target zone 3 (stomach area - yellow)
	local target3 = createBasePart("Target3", Vector3.new(1.2, 0.6, 1.2), Vector3.new(0, 1.8, 0), "Bright yellow", Enum.Material.Neon)
	target3.Shape = Enum.PartType.Cylinder
	target3.Parent = model
	
	-- Sparkle particles (red/orange)
	createSparkleParticles(target1, Color3.fromRGB(255, 100, 50), 25, 0.3)
	createSparkleParticles(target2, Color3.fromRGB(255, 150, 0), 30, 0.4)
	createSparkleParticles(target3, Color3.fromRGB(255, 200, 100), 20, 0.3)
	
	-- Glow
	createGlow(target2, Color3.fromRGB(255, 100, 50), 5)
	
	-- Set PrimaryPart and pivot at base
	model.PrimaryPart = base
	
	return model
end

-- Create Armor Stand (DEF boost - Blue/Silver theme)
function DecorationModelGenerator.CreateArmorStand()
	local model = Instance.new("Model")
	model.Name = "ArmorStand"
	
	-- Base pedestal
	local base = createBasePart("Base", Vector3.new(3, 0.5, 3), Vector3.new(0, 0.25, 0), "Bright blue", Enum.Material.Neon)
	base.Parent = model
	
	-- Stand pole
	local pole = createBasePart("Pole", Vector3.new(0.4, 3.5, 0.4), Vector3.new(0, 2.5, 0), "Bright blue", Enum.Material.Neon)
	pole.Parent = model
	
	-- Armor chest piece
	local chest = createBasePart("Chest", Vector3.new(2, 1.5, 0.8), Vector3.new(0, 3.5, 0), "Bright blue", Enum.Material.Neon)
	chest.Parent = model
	
	-- Helmet
	local helmet = createBasePart("Helmet", Vector3.new(1.2, 1, 1.2), Vector3.new(0, 4.8, 0), "Bright blue", Enum.Material.Neon)
	helmet.Shape = Enum.PartType.Ball
	helmet.Parent = model
	
	-- Shield on side
	local shield = createBasePart("Shield", Vector3.new(1.5, 2, 0.3), Vector3.new(1.5, 3.5, 0), "Bright blue", Enum.Material.Neon)
	shield.Parent = model
	
	-- Sparkle particles (blue/silver)
	createSparkleParticles(chest, Color3.fromRGB(100, 150, 255), 25, 0.4)
	createSparkleParticles(helmet, Color3.fromRGB(200, 200, 255), 20, 0.3)
	
	-- Glow
	createGlow(chest, Color3.fromRGB(100, 150, 255), 5)
	
	-- Set PrimaryPart and pivot at base
	model.PrimaryPart = base
	
	return model
end

-- Create Speed Track (SPD boost - Yellow/Green theme)
function DecorationModelGenerator.CreateSpeedTrack()
	local model = Instance.new("Model")
	model.Name = "SpeedTrack"
	
	-- Base pedestal
	local base = createBasePart("Base", Vector3.new(4, 0.5, 2), Vector3.new(0, 0.25, 0), "Bright yellow", Enum.Material.Neon)
	base.Parent = model
	
	-- Track segments (wind effect)
	for i = 1, 3 do
		local segment = createBasePart("Segment" .. i, Vector3.new(0.3, 0.3, 1.5), 
			Vector3.new((i - 2) * 1.2, 1.5, 0), "Bright yellow", Enum.Material.Neon)
		segment.Parent = model
		
		-- Sparkle particles on each segment
		createSparkleParticles(segment, Color3.fromRGB(255, 255, 100), 15, 0.3)
	end
	
	-- Wind effect particles (green/yellow)
	local windParticles = Instance.new("ParticleEmitter")
	windParticles.Name = "WindParticles"
	windParticles.Texture = "rbxasset://textures/particles/smoke_main.dds"
	windParticles.Parent = base
	windParticles.Color = ColorSequence.new(Color3.fromRGB(200, 255, 100))
	windParticles.Size = NumberSequence.new(0.5)
	windParticles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 1)
	})
	windParticles.Lifetime = NumberRange.new(1, 2)
	windParticles.Rate = 40
	windParticles.Speed = NumberRange.new(3, 8)
	windParticles.SpreadAngle = Vector2.new(30, 30)
	windParticles.LightEmission = 0.5
	windParticles.Acceleration = Vector3.new(0, -2, 0)
	
	-- Glow
	createGlow(base, Color3.fromRGB(255, 255, 100), 5)
	
	-- Set PrimaryPart and pivot at base
	model.PrimaryPart = base
	
	return model
end

-- Create Wisdom Shrine (WIS boost - Purple/Magical theme)
function DecorationModelGenerator.CreateWisdomShrine()
	local model = Instance.new("Model")
	model.Name = "WisdomShrine"
	
	-- Base pedestal
	local base = createBasePart("Base", Vector3.new(3.5, 0.5, 3.5), Vector3.new(0, 0.25, 0), "Bright violet", Enum.Material.Neon)
	base.Parent = model
	
	-- Shrine body (tiered)
	local tier1 = createBasePart("Tier1", Vector3.new(2.5, 0.8, 2.5), Vector3.new(0, 1.1, 0), "Bright violet", Enum.Material.Neon)
	tier1.Parent = model
	
	local tier2 = createBasePart("Tier2", Vector3.new(2, 0.8, 2), Vector3.new(0, 2.1, 0), "Bright violet", Enum.Material.Neon)
	tier2.Parent = model
	
	-- Crystal orb on top
	local orb = createBasePart("Orb", Vector3.new(1.5, 1.5, 1.5), Vector3.new(0, 3.5, 0), "Bright violet", Enum.Material.Neon)
	orb.Shape = Enum.PartType.Ball
	orb.Parent = model
	
	-- Magical sparkles (purple)
	createSparkleParticles(orb, Color3.fromRGB(200, 100, 255), 40, 0.5)
	createSparkleParticles(tier2, Color3.fromRGB(150, 50, 255), 30, 0.4)
	
	-- Magical aura particles
	local auraParticles = Instance.new("ParticleEmitter")
	auraParticles.Name = "AuraParticles"
	auraParticles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	auraParticles.Parent = orb
	auraParticles.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(200, 100, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(100, 50, 255))
	})
	auraParticles.Size = NumberSequence.new(0.6)
	auraParticles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1)
	})
	auraParticles.Lifetime = NumberRange.new(2, 3)
	auraParticles.Rate = 25
	auraParticles.Speed = NumberRange.new(1, 3)
	auraParticles.SpreadAngle = Vector2.new(180, 180)
	auraParticles.LightEmission = 1.0
	auraParticles.Acceleration = Vector3.new(0, 1, 0)
	
	-- Glow
	createGlow(orb, Color3.fromRGB(200, 100, 255), 6)
	
	-- Set PrimaryPart and pivot at base
	model.PrimaryPart = base
	
	return model
end

-- Create Health Fountain (HP boost - Green/Healing theme)
function DecorationModelGenerator.CreateHealthFountain()
	local model = Instance.new("Model")
	model.Name = "HealthFountain"
	
	-- Base pedestal
	local base = createBasePart("Base", Vector3.new(4, 0.5, 4), Vector3.new(0, 0.25, 0), "Bright green", Enum.Material.Neon)
	base.Parent = model
	
	-- Fountain base
	local fountainBase = createBasePart("FountainBase", Vector3.new(3, 1, 3), Vector3.new(0, 1.5, 0), "Bright green", Enum.Material.Neon)
	fountainBase.Shape = Enum.PartType.Cylinder
	fountainBase.Parent = model
	
	-- Fountain center column
	local column = createBasePart("Column", Vector3.new(1, 2, 1), Vector3.new(0, 3, 0), "Bright green", Enum.Material.Neon)
	column.Shape = Enum.PartType.Cylinder
	column.Parent = model
	
	-- Water effect particles (green/blue)
	local waterParticles = Instance.new("ParticleEmitter")
	waterParticles.Name = "WaterParticles"
	waterParticles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	waterParticles.Parent = column
	waterParticles.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(100, 255, 150)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 255, 200))
	})
	waterParticles.Size = NumberSequence.new(0.4)
	waterParticles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(1, 1)
	})
	waterParticles.Lifetime = NumberRange.new(1.5, 2.5)
	waterParticles.Rate = 50
	waterParticles.Speed = NumberRange.new(2, 6)
	waterParticles.SpreadAngle = Vector2.new(60, 60)
	waterParticles.LightEmission = 0.7
	waterParticles.Acceleration = Vector3.new(0, -5, 0)
	waterParticles.EmissionDirection = Enum.NormalId.Top
	
	-- Healing sparkles
	createSparkleParticles(fountainBase, Color3.fromRGB(100, 255, 150), 35, 0.4)
	createSparkleParticles(column, Color3.fromRGB(150, 255, 200), 25, 0.3)
	
	-- Glow
	createGlow(column, Color3.fromRGB(100, 255, 150), 6)
	
	-- Set PrimaryPart and pivot at base
	model.PrimaryPart = base
	
	return model
end

-- Create Master Statue (ATK, DEF, SPD boost - Gold/Premium theme)
function DecorationModelGenerator.CreateMasterStatue()
	local model = Instance.new("Model")
	model.Name = "MasterStatue"
	
	-- Base pedestal (larger for premium)
	local base = createBasePart("Base", Vector3.new(4.5, 0.5, 4.5), Vector3.new(0, 0.25, 0), "Bright yellow", Enum.Material.Neon)
	base.Parent = model
	
	-- Main statue body (tiered)
	local tier1 = createBasePart("Tier1", Vector3.new(3.5, 1, 3.5), Vector3.new(0, 1.5, 0), "Bright yellow", Enum.Material.Neon)
	tier1.Parent = model
	
	local tier2 = createBasePart("Tier2", Vector3.new(3, 1, 3), Vector3.new(0, 2.75, 0), "Bright yellow", Enum.Material.Neon)
	tier2.Parent = model
	
	-- Statue figure (simplified humanoid shape)
	local torso = createBasePart("Torso", Vector3.new(1.5, 2, 1), Vector3.new(0, 4.5, 0), "Bright yellow", Enum.Material.Neon)
	torso.Parent = model
	
	local head = createBasePart("Head", Vector3.new(1, 1, 1), Vector3.new(0, 6, 0), "Bright yellow", Enum.Material.Neon)
	head.Shape = Enum.PartType.Ball
	head.Parent = model
	
	-- Arms (outstretched)
	local arm1 = createBasePart("Arm1", Vector3.new(2.5, 0.5, 0.5), Vector3.new(-1.5, 5, 0), "Bright yellow", Enum.Material.Neon)
	arm1.Parent = model
	
	local arm2 = createBasePart("Arm2", Vector3.new(2.5, 0.5, 0.5), Vector3.new(1.5, 5, 0), "Bright yellow", Enum.Material.Neon)
	arm2.Parent = model
	
	-- Premium gold sparkles (intense)
	createSparkleParticles(tier1, Color3.fromRGB(255, 215, 0), 50, 0.5)
	createSparkleParticles(tier2, Color3.fromRGB(255, 200, 0), 40, 0.4)
	createSparkleParticles(torso, Color3.fromRGB(255, 255, 150), 45, 0.5)
	createSparkleParticles(head, Color3.fromRGB(255, 255, 200), 35, 0.4)
	
	-- Premium aura effect
	local premiumAura = Instance.new("ParticleEmitter")
	premiumAura.Name = "PremiumAura"
	premiumAura.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	premiumAura.Parent = head
	premiumAura.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 200)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 215, 0)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 180, 0))
	})
	premiumAura.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(0.5, 0.8),
		NumberSequenceKeypoint.new(1, 0.2)
	})
	premiumAura.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1)
	})
	premiumAura.Lifetime = NumberRange.new(2, 3.5)
	premiumAura.Rate = 60
	premiumAura.Speed = NumberRange.new(1, 4)
	premiumAura.SpreadAngle = Vector2.new(180, 180)
	premiumAura.LightEmission = 1.2
	premiumAura.Rotation = NumberRange.new(0, 360)
	premiumAura.RotSpeed = NumberRange.new(-200, 200)
	premiumAura.Acceleration = Vector3.new(0, 1.5, 0)
	
	-- Multiple glows for premium effect
	createGlow(head, Color3.fromRGB(255, 255, 200), 8)
	createGlow(torso, Color3.fromRGB(255, 215, 0), 6)
	
	-- Set PrimaryPart and pivot at base
	model.PrimaryPart = base
	
	return model
end

-- Main function to create decoration model by name
function DecorationModelGenerator.CreateDecorationModel(decorationName)
	if decorationName == "Training Dummy" then
		return DecorationModelGenerator.CreateTrainingDummy()
	elseif decorationName == "Armor Stand" then
		return DecorationModelGenerator.CreateArmorStand()
	elseif decorationName == "Speed Track" then
		return DecorationModelGenerator.CreateSpeedTrack()
	elseif decorationName == "Wisdom Shrine" then
		return DecorationModelGenerator.CreateWisdomShrine()
	elseif decorationName == "Health Fountain" then
		return DecorationModelGenerator.CreateHealthFountain()
	elseif decorationName == "Master Statue" then
		return DecorationModelGenerator.CreateMasterStatue()
	else
		warn("Unknown decoration name: " .. tostring(decorationName))
		return nil
	end
end

return DecorationModelGenerator

