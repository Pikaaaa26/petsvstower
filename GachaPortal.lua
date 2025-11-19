-- Gacha Portal System Script
-- Place this in StarterPlayer > StarterPlayerScripts

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local character = player.Character or player.CharacterAdded:Wait()
local camera = workspace.CurrentCamera

-- --- Configuration ---

local PULL_COUNT = 10 -- Number of portals to spawn per click
local SPAWN_DELAY = 0.5 -- Time delay between each portal spawn (in seconds, increased for spacing)
local ARCH_RADIUS = 40 -- Distance in front of the player
local ARCH_SPAN = 120 -- Arc angle in degrees (120 degrees total span)

-- --- Special Summon Configuration ---
local DIVINE_RARITY_LEVEL = 6 -- Dram level of Divine
local DEMONIC_RARITY_LEVEL = 7 -- Dram level of Demonic
local SLOW_MOTION_FACTOR = 2 -- Slows animation down by this factor (50% speed = factor of 2)
local CAMERA_ZOOM_DISTANCE = 15 -- Distance for camera to zoom in on the portal

-- --- Pity System Configuration ---
local PITY_THRESHOLDS = {
	Rare = 10,
	Epic = 30,
	Legendary = 50,
	Mythic = 100,
	Divine = 300,
	Demonic = 1000,
}

local SessionPity = {
	Rare = 0,
	Epic = 0,
	Legendary = 0,
	Mythic = 0,
	Divine = 0,
	Demonic = 0,
}

-- --- Portal Rarity Configuration (UPDATED) ---
local RARITIES = {
	{name = "Common", weight = 60, color1 = Color3.fromRGB(255, 255, 255), color2 = Color3.fromRGB(180, 180, 180), dramLevel = 1}, -- White/gray combination
	{name = "Rare", weight = 25, color1 = Color3.fromRGB(0, 150, 255), color2 = Color3.fromRGB(100, 200, 255), dramLevel = 2},
	{name = "Epic", weight = 10, color1 = Color3.fromRGB(150, 0, 255), color2 = Color3.fromRGB(200, 100, 255), dramLevel = 3},
	{name = "Legendary", weight = 3.5, color1 = Color3.fromRGB(255, 0, 150), color2 = Color3.fromRGB(255, 100, 200), dramLevel = 4}, -- NEW TIER
	{name = "Mythic", weight = 1.0, color1 = Color3.fromRGB(255, 100, 0), color2 = Color3.fromRGB(255, 200, 0), dramLevel = 5},
	{name = "Divine", weight = 0.45, color1 = Color3.fromRGB(255, 215, 0), color2 = Color3.fromRGB(255, 255, 200), dramLevel = 6},
	{name = "Demonic", weight = 0.05, color1 = Color3.fromRGB(20, 0, 0), color2 = Color3.fromRGB(150, 0, 0), dramLevel = 7}
}

-- Sort rarities by dramLevel (descending) so we check highest pity first
table.sort(RARITIES, function(a, b)
	return a.dramLevel > b.dramLevel
end)

-- --- Utility Functions ---

local function rollRarity()
	-- 1. Check Pity System (Highest to Lowest Pity)
	for _, rarityData in ipairs(RARITIES) do
		local pityName = rarityData.name
		local pityLevel = SessionPity[pityName] or 0
		local threshold = PITY_THRESHOLDS[pityName]

		if threshold and pityLevel >= threshold then
			-- Pity reached! Force this rarity and reset pity.
			SessionPity[pityName] = 0
			-- print("Pity Hit! Rolled a **" .. rarityData.name .. "**.") -- Kept print inside createPortal for timing

			-- Reset pity for all *lower* tiers
			for _, lowerRarity in ipairs(RARITIES) do
				if lowerRarity.dramLevel < rarityData.dramLevel then
					SessionPity[lowerRarity.name] = 0
				end
			end
			return rarityData
		end
	end

	-- 2. Normal Weighted Roll
	local totalWeight = 0
	for _, rarity in ipairs(RARITIES) do
		totalWeight = totalWeight + rarity.weight
	end

	local roll = math.random() * totalWeight
	local currentWeight = 0
	local rolledRarity = RARITIES[1]

	for _, rarity in ipairs(RARITIES) do
		currentWeight = currentWeight + rarity.weight
		if roll <= currentWeight then
			rolledRarity = rarity
			break
		end
	end

	-- 3. Update Pity Counts
	for _, rarityData in ipairs(RARITIES) do
		local rarityName = rarityData.name

		if rarityName == rolledRarity.name then
			-- Reset pity for the rolled tier and all lower tiers
			SessionPity[rarityName] = 0
			for _, lowerRarity in ipairs(RARITIES) do
				if lowerRarity.dramLevel < rolledRarity.dramLevel then
					SessionPity[lowerRarity.name] = 0
				end
			end
		else
			-- Increment pity for the un-rolled tier
			SessionPity[rarityName] = (SessionPity[rarityName] or 0) + 1
		end
	end

	return rolledRarity
end

local function createPortal(position, rarity, isSpecialMoment, initialCameraCFrame)

	-- --- Modified Timings for Divine/Demonic ---
	local slowFactor = (rarity.dramLevel >= DIVINE_RARITY_LEVEL) and SLOW_MOTION_FACTOR or 1

	local portalRadius = 8
	local portalHeight = 0.5
	local openDuration = 1 * slowFactor
	local stayDuration = 2 * slowFactor
	local closeDuration = 1 * slowFactor
	local REWARD_DELAY = 0.5 * slowFactor

	local dramLevel = rarity.dramLevel

	-- Create portal model
	local portalModel = Instance.new("Model")
	portalModel.Name = rarity.name .. "Portal"
	portalModel.Parent = workspace

	-- Create rings, light, particles, etc. (Code omitted for brevity, but remains identical to the previous version)

	-- *** START: Portal Creation (Same as previous script) ***

	-- Create rings based on drama level
	local rings = {}
	local numRings = dramLevel

	for i = 1, numRings do
		local ring = Instance.new("Part")
		ring.Name = "Ring" .. i
		ring.Size = Vector3.new(portalHeight * (0.5 - i * 0.05), 0.1, 0.1)
		ring.Position = position
		ring.Anchored = true
		ring.CanCollide = false
		ring.Material = Enum.Material.Neon
		ring.CastShadow = false

		-- Interpolate color between color1 and color2
		local t = (i - 1) / math.max(1, numRings - 1)
		ring.Color = rarity.color1:Lerp(rarity.color2, t)
		ring.Transparency = 0.2 + (i * 0.1)
		ring.Shape = Enum.PartType.Cylinder
		ring.Orientation = Vector3.new(0, 0, 90)
		ring.Parent = portalModel

		table.insert(rings, ring)
	end

	-- Add PointLight with intensity based on rarity
	local portalLight = Instance.new("PointLight")
	portalLight.Color = rarity.color1
	portalLight.Brightness = 0
	portalLight.Range = 5 + (dramLevel * 2)
	portalLight.Parent = rings[1]

	-- Create tweens
	local openInfo = TweenInfo.new(openDuration, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local closeInfo = TweenInfo.new(closeDuration, Enum.EasingStyle.Back, Enum.EasingDirection.In)

	local openTweens = {}
	local closeTweens = {}

	for i, ring in ipairs(rings) do
		local scale = 0.6 + (i * 0.15)
		local openGoal = {Size = Vector3.new(portalHeight * (0.5 - i * 0.05), portalRadius * scale, portalRadius * scale)}
		local closeGoal = {Size = Vector3.new(portalHeight * (0.5 - i * 0.05), 0.1, 0.1), Transparency = 1}

		table.insert(openTweens, TweenService:Create(ring, openInfo, openGoal))
		table.insert(closeTweens, TweenService:Create(ring, closeInfo, closeGoal))
	end

	local lightTween = TweenService:Create(portalLight, openInfo, {Brightness = dramLevel * 2})
	local closeLightTween = TweenService:Create(portalLight, closeInfo, {Brightness = 0})

	-- Add particles based on drama level (All previous particle code included here)
	if dramLevel >= 1 then
		local sparkles = Instance.new("ParticleEmitter")
		sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkles.Rate = 20 * dramLevel
		sparkles.Lifetime = NumberRange.new(1, 2)
		sparkles.Speed = NumberRange.new(2, 5)
		sparkles.SpreadAngle = Vector2.new(180, 180)
		sparkles.Color = ColorSequence.new(rarity.color1)
		sparkles.Size = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.3),NumberSequenceKeypoint.new(1, 0.1)}
		sparkles.Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.5),NumberSequenceKeypoint.new(1, 1)}
		sparkles.LightEmission = 0.1
		sparkles.Parent = rings[1]

		-- Glimmer effect for Common rarity
		if dramLevel == 1 then
			local glimmer = Instance.new("ParticleEmitter")
			glimmer.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			glimmer.Rate = 30
			glimmer.Lifetime = NumberRange.new(0.8, 1.5)
			glimmer.Speed = NumberRange.new(3, 6)
			glimmer.SpreadAngle = Vector2.new(45, 45)
			glimmer.Color = ColorSequence.new{
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(220, 220, 220)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(180, 180, 180))
			}
			glimmer.Size = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.4),NumberSequenceKeypoint.new(0.5, 0.6),NumberSequenceKeypoint.new(1, 0.2)}
			glimmer.Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.3),NumberSequenceKeypoint.new(0.5, 0.2),NumberSequenceKeypoint.new(1, 1)}
			glimmer.LightEmission = 0.3
			glimmer.Parent = rings[1]
		end
	end
	if dramLevel >= 2 then
		local smoke = Instance.new("ParticleEmitter")
		smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smoke.Rate = 15 * dramLevel
		smoke.Lifetime = NumberRange.new(1.5, 2.5)
		smoke.Speed = NumberRange.new(1, 4)
		smoke.SpreadAngle = Vector2.new(20, 20)
		smoke.Color = ColorSequence.new(rarity.color1)
		smoke.Size = NumberSequence.new{NumberSequenceKeypoint.new(0, 1),NumberSequenceKeypoint.new(1, 0.5)}
		smoke.Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.7),NumberSequenceKeypoint.new(1, 1)}
		smoke.LightEmission = 0.1
		smoke.Rotation = NumberRange.new(0, 360)
		smoke.RotSpeed = NumberRange.new(-50, 50)
		smoke.Parent = rings[math.min(2, #rings)]
	end
	if dramLevel >= 3 then
		local beams = Instance.new("ParticleEmitter")
		beams.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		beams.Rate = 30 * dramLevel
		beams.Lifetime = NumberRange.new(1, 1.5)
		beams.Speed = NumberRange.new(6, 12)
		beams.SpreadAngle = Vector2.new(10, 10)
		beams.Color = ColorSequence.new{ColorSequenceKeypoint.new(0, rarity.color2),ColorSequenceKeypoint.new(1, rarity.color1)}
		beams.Size = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.3),NumberSequenceKeypoint.new(1, 0.01)}
		beams.Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 0),NumberSequenceKeypoint.new(1, 1)}
		beams.LightEmission = 0.2
		beams.Parent = rings[math.min(3, #rings)]
	end
	if dramLevel >= 4 then
		local spirals = Instance.new("ParticleEmitter")
		spirals.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		spirals.Rate = 50 * dramLevel
		spirals.Lifetime = NumberRange.new(1.5, 2.5)
		spirals.Speed = NumberRange.new(4, 8)
		spirals.SpreadAngle = Vector2.new(5, 5)
		spirals.Color = ColorSequence.new{ColorSequenceKeypoint.new(0, rarity.color2),ColorSequenceKeypoint.new(0.5, rarity.color1),ColorSequenceKeypoint.new(1, rarity.color2)}
		spirals.Size = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.8),NumberSequenceKeypoint.new(0.5, 1.2),NumberSequenceKeypoint.new(1, 0)}
		spirals.Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.2),NumberSequenceKeypoint.new(1, 1)}
		spirals.LightEmission = 0.2
		spirals.Rotation = NumberRange.new(0, 360)
		spirals.RotSpeed = NumberRange.new(-200, 200)
		spirals.Parent = rings[math.min(4, #rings)]
	end
	if dramLevel >= 5 then
		local spirals = Instance.new("ParticleEmitter")
		spirals.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		spirals.Rate = 50 * dramLevel
		spirals.Lifetime = NumberRange.new(1.5, 2.5)
		spirals.Speed = NumberRange.new(4, 8)
		spirals.SpreadAngle = Vector2.new(5, 5)
		spirals.Color = ColorSequence.new{ColorSequenceKeypoint.new(0, rarity.color2),ColorSequenceKeypoint.new(0.5, rarity.color1),ColorSequenceKeypoint.new(1, rarity.color2)}
		spirals.Size = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.8),NumberSequenceKeypoint.new(0.5, 1.2),NumberSequenceKeypoint.new(1, 0)}
		spirals.Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.2),NumberSequenceKeypoint.new(1, 1)}
		spirals.LightEmission = 0.2
		spirals.Rotation = NumberRange.new(0, 360)
		spirals.RotSpeed = NumberRange.new(-200, 200)
		spirals.Parent = rings[math.min(5, #rings)]
	end
	if dramLevel >= 6 then
		local explosion = Instance.new("ParticleEmitter")
		explosion.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		explosion.Rate = 60 -- Reduced from 100
		explosion.Lifetime = NumberRange.new(2, 3)
		explosion.Speed = NumberRange.new(8, 16)
		explosion.SpreadAngle = Vector2.new(180, 180) -- Already full sphere
		explosion.Color = ColorSequence.new{ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),ColorSequenceKeypoint.new(0.3, rarity.color2),ColorSequenceKeypoint.new(0.6, rarity.color1),ColorSequenceKeypoint.new(1, rarity.color2)}
		explosion.Size = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.1),NumberSequenceKeypoint.new(0.5, 1.5),NumberSequenceKeypoint.new(1, 0)}
		explosion.Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 0),NumberSequenceKeypoint.new(1, 1)}
		explosion.LightEmission = 0.2
		explosion.Rotation = NumberRange.new(0, 360) -- Random rotation
		explosion.RotSpeed = NumberRange.new(-300, 300) -- Random rotation speed for swirling
		explosion.Acceleration = Vector3.new(0, 0, 0) -- No fixed acceleration, let SpreadAngle handle direction
		explosion.Parent = rings[#rings]

		-- Additional upward particles for Divine
		local upwardParticles = Instance.new("ParticleEmitter")
		upwardParticles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		upwardParticles.Rate = 30 -- Reduced particle count
		upwardParticles.Lifetime = NumberRange.new(2, 3)
		upwardParticles.Speed = NumberRange.new(10, 20)
		upwardParticles.SpreadAngle = Vector2.new(45, 45) -- Upward cone
		upwardParticles.Color = ColorSequence.new{ColorSequenceKeypoint.new(0, rarity.color2),ColorSequenceKeypoint.new(1, rarity.color1)}
		upwardParticles.Size = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.2),NumberSequenceKeypoint.new(0.5, 0.8),NumberSequenceKeypoint.new(1, 0)}
		upwardParticles.Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.2),NumberSequenceKeypoint.new(1, 1)}
		upwardParticles.LightEmission = 0.3
		upwardParticles.Rotation = NumberRange.new(0, 360)
		upwardParticles.RotSpeed = NumberRange.new(-200, 200)
		upwardParticles.Acceleration = Vector3.new(0, 15, 0) -- Strong upward acceleration
		upwardParticles.Parent = rings[#rings]
	end
	if dramLevel >= 7 then
		local demonicSwirl = Instance.new("ParticleEmitter")
		demonicSwirl.Texture = "rbxasset://textures/particles/smoke_main.dds"
		demonicSwirl.Rate = 80 -- Reduced from 150
		demonicSwirl.Lifetime = NumberRange.new(2, 4)
		demonicSwirl.Speed = NumberRange.new(3, 8) -- Increased max speed
		demonicSwirl.SpreadAngle = Vector2.new(180, 180) -- Changed from 15,15 to full sphere
		demonicSwirl.Color = ColorSequence.new{ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 0, 0)),ColorSequenceKeypoint.new(0.5, Color3.fromRGB(50, 0, 0)),ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 0, 0))}
		demonicSwirl.Size = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.5),NumberSequenceKeypoint.new(0.5, 2),NumberSequenceKeypoint.new(1, 0.3)}
		demonicSwirl.Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.3),NumberSequenceKeypoint.new(0.5, 0.5),NumberSequenceKeypoint.new(1, 1)}
		demonicSwirl.LightEmission = 0.2
		demonicSwirl.Rotation = NumberRange.new(0, 360)
		demonicSwirl.RotSpeed = NumberRange.new(-400, 400) -- Increased range for more random swirling
		demonicSwirl.Acceleration = Vector3.new(0, 0, 0) -- No fixed acceleration, let SpreadAngle handle direction
		demonicSwirl.Parent = rings[#rings]

		local redSparks = Instance.new("ParticleEmitter")
		redSparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		redSparks.Rate = 70 -- Reduced from 120
		redSparks.Lifetime = NumberRange.new(1.5, 2.5)
		redSparks.Speed = NumberRange.new(5, 12) -- Increased max speed
		redSparks.SpreadAngle = Vector2.new(180, 180) -- Changed from 10,10 to full sphere
		redSparks.Color = ColorSequence.new{ColorSequenceKeypoint.new(0, Color3.fromRGB(200, 0, 0)),ColorSequenceKeypoint.new(1, Color3.fromRGB(80, 0, 0))}
		redSparks.Size = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.4),NumberSequenceKeypoint.new(1, 0.1)}
		redSparks.Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 0),NumberSequenceKeypoint.new(1, 1)}
		redSparks.LightEmission = 0.2
		redSparks.Rotation = NumberRange.new(0, 360) -- Random rotation
		redSparks.RotSpeed = NumberRange.new(-250, 250) -- Random rotation speed for swirling
		redSparks.Acceleration = Vector3.new(0, 0, 0) -- No fixed acceleration, let SpreadAngle handle direction
		redSparks.Parent = rings[math.min(5, #rings)]

		-- Additional upward particles for Demonic
		local upwardDemonic = Instance.new("ParticleEmitter")
		upwardDemonic.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		upwardDemonic.Rate = 25 -- Reduced particle count
		upwardDemonic.Lifetime = NumberRange.new(1.5, 2.5)
		upwardDemonic.Speed = NumberRange.new(8, 15)
		upwardDemonic.SpreadAngle = Vector2.new(50, 50) -- Upward cone
		upwardDemonic.Color = ColorSequence.new{ColorSequenceKeypoint.new(0, Color3.fromRGB(200, 0, 0)),ColorSequenceKeypoint.new(1, Color3.fromRGB(100, 0, 0))}
		upwardDemonic.Size = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.3),NumberSequenceKeypoint.new(0.5, 0.6),NumberSequenceKeypoint.new(1, 0.1)}
		upwardDemonic.Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.1),NumberSequenceKeypoint.new(1, 1)}
		upwardDemonic.LightEmission = 0.3
		upwardDemonic.Rotation = NumberRange.new(0, 360)
		upwardDemonic.RotSpeed = NumberRange.new(-300, 300)
		upwardDemonic.Acceleration = Vector3.new(0, 12, 0) -- Strong upward acceleration
		upwardDemonic.Parent = rings[math.min(5, #rings)]
	end

	local rotationConnection
	rotationConnection = RunService.Heartbeat:Connect(function(dt)
		if rings[1] and rings[1].Parent then
			for i, ring in ipairs(rings) do
				local speed = (dramLevel * 0.5) + (i % 2 == 0 and 1 or -1) * (3 - i * 0.3)
				ring.CFrame = ring.CFrame * CFrame.Angles(math.rad(speed * dt / (1/60) / slowFactor), 0, 0)
			end

			if dramLevel >= 3 then
				local pulse = math.sin(tick() * (dramLevel * 2) / slowFactor) * (0.05 * dramLevel) + 1
				local baseScale = 0.8
				rings[1].Size = Vector3.new(portalHeight * 0.5, portalRadius * baseScale * pulse, portalRadius * baseScale * pulse)
			end
		else
			rotationConnection:Disconnect()
		end
	end)

	local billboardGui = Instance.new("BillboardGui")
	billboardGui.Size = UDim2.new(0,100, 0,20)
	billboardGui.StudsOffset = Vector3.new(0, portalRadius +0.5, 0)
	billboardGui.AlwaysOnTop = true
	billboardGui.Parent = rings[1]

	local textLabel = Instance.new("TextLabel")
	textLabel.Size = UDim2.new(1, 0, 1, 0)
	textLabel.BackgroundTransparency = 1
	textLabel.Text = rarity.name .. "!"
	textLabel.TextColor3 = rarity.color2
	textLabel.TextStrokeTransparency = 0
	textLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
	textLabel.Font = Enum.Font.GothamBold
	textLabel.TextSize = 24 + (dramLevel * 4)
	textLabel.TextScaled = true
	textLabel.Parent = billboardGui

	local textTween = TweenService:Create(textLabel, TweenInfo.new(0.5 * slowFactor, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), {TextSize = textLabel.TextSize})

	-- *** END: Portal Creation (Same as previous script) ***


	-- Execute animation sequence
	task.spawn(function()
		-- Create lingering beam particle effect
		local lingeringBeam = Instance.new("Part")
		lingeringBeam.Name = "LingeringBeam"
		lingeringBeam.Size = Vector3.new(0.5, 0.5, 0.5)
		lingeringBeam.Position = position
		lingeringBeam.Anchored = true
		lingeringBeam.CanCollide = false
		lingeringBeam.Transparency = 1
		lingeringBeam.CastShadow = false
		lingeringBeam.Parent = workspace
		Debris:AddItem(lingeringBeam, 10)

		local lingeringParticles = Instance.new("ParticleEmitter")
		lingeringParticles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		lingeringParticles.Rate = 15
		lingeringParticles.Lifetime = NumberRange.new(1, 2)
		lingeringParticles.Speed = NumberRange.new(1, 3)
		lingeringParticles.SpreadAngle = Vector2.new(10, 10)
		lingeringParticles.Color = ColorSequence.new{ColorSequenceKeypoint.new(0, rarity.color1),ColorSequenceKeypoint.new(1, rarity.color2)}
		lingeringParticles.Size = NumberSequence.new(0.2)
		lingeringParticles.Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.6),NumberSequenceKeypoint.new(1, 1)}
		lingeringParticles.LightEmission = 0.15
		lingeringParticles.Acceleration = Vector3.new(0, 2, 0)
		lingeringParticles.Parent = lingeringBeam

		-- Camera reset will happen AFTER portal closes (see below)
		-- We don't reset here for special moments to allow the effects to play

		-- Legendary Pre-animation Effects (dramLevel 4/5)
		if dramLevel >= 4 and dramLevel < DIVINE_RARITY_LEVEL then
			local flashPart = Instance.new("Part")
			flashPart.Name = "LegendaryFlash"
			flashPart.Size = Vector3.new(portalRadius * 3, 0.1, portalRadius * 3)
			flashPart.Position = position
			flashPart.Anchored = true
			flashPart.CanCollide = false
			flashPart.Material = Enum.Material.Neon
			flashPart.Color = rarity.color1
			flashPart.Transparency = 1
			flashPart.Shape = Enum.PartType.Cylinder
			flashPart.Orientation = Vector3.new(0, 0, 90)
			flashPart.CastShadow = false
			flashPart.Parent = portalModel
			Debris:AddItem(flashPart, 0.4)

			local flashTween = TweenService:Create(flashPart, TweenInfo.new(0.1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 1, true), {Transparency = 0.1})
			flashTween:Play()

			task.wait(0.2)
		end


		-- Divine pre-animation effects (dramLevel 6)
		if dramLevel == DIVINE_RARITY_LEVEL then
			-- Create holy camera filter effect
			local holyGui = Instance.new("ScreenGui")
			holyGui.Name = "DivineHolyFilter"
			holyGui.Parent = player.PlayerGui

			local holyFrame = Instance.new("Frame")
			holyFrame.Size = UDim2.new(1, 0, 1, 0)
			holyFrame.BackgroundColor3 = Color3.fromRGB(255, 255, 200)
			holyFrame.BackgroundTransparency = 1
			holyFrame.BorderSizePixel = 0
			holyFrame.Parent = holyGui

			local holyTween = TweenService:Create(holyFrame, TweenInfo.new(0.3 * slowFactor, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 0.85})
			holyTween:Play()

			-- Multiple light pillars from sky
			local pillars = {}
			for i = 1, 3 do
				local angle = (i - 2) * math.rad(30)
				local offsetX = math.sin(angle) * (portalRadius * 1.5)
				local offsetZ = math.cos(angle) * (portalRadius * 1.5)

				local pillar = Instance.new("Part")
				pillar.Name = "LightPillar" .. i
				pillar.Size = Vector3.new(portalRadius * 1.5, 200, portalRadius * 1.5)
				pillar.Position = position + Vector3.new(offsetX, 100, offsetZ)
				pillar.Anchored = true
				pillar.CanCollide = false
				pillar.Material = Enum.Material.Neon
				pillar.Color = Color3.fromRGB(255, 255, 200)
				pillar.Transparency = 1
				pillar.Shape = Enum.PartType.Cylinder
				pillar.Orientation = Vector3.new(0, 0, 90)
				pillar.CastShadow = false
				pillar.Parent = portalModel

				local pillarParticles = Instance.new("ParticleEmitter")
				pillarParticles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
				pillarParticles.Rate = 250 -- Reduced from 400
				pillarParticles.Lifetime = NumberRange.new(1, 2)
				pillarParticles.Speed = NumberRange.new(12, 25) -- Increased max speed
				pillarParticles.SpreadAngle = Vector2.new(180, 180) -- Changed from 8,8 to full sphere
				pillarParticles.Color = ColorSequence.new{
					ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
					ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 255, 150)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 215, 0))
				}
				pillarParticles.Size = NumberSequence.new(0.4)
				pillarParticles.Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.2),NumberSequenceKeypoint.new(1, 1)}
				pillarParticles.LightEmission = 0.3
				pillarParticles.Rotation = NumberRange.new(0, 360) -- Random rotation
				pillarParticles.RotSpeed = NumberRange.new(-200, 200) -- Random rotation speed for swirling
				pillarParticles.Acceleration = Vector3.new(0, -20, 0) -- Keep downward for pillars but allow upward spread
				pillarParticles.Parent = pillar

				table.insert(pillars, pillar)
			end

			-- Main central sky beam
			local skyBeam = Instance.new("Part")
			skyBeam.Name = "SkyBeam"
			skyBeam.Size = Vector3.new(portalRadius * 3, 200, portalRadius * 3)
			skyBeam.Position = position + Vector3.new(0, 100, 0)
			skyBeam.Anchored = true
			skyBeam.CanCollide = false
			skyBeam.Material = Enum.Material.Neon
			skyBeam.Color = Color3.fromRGB(255, 255, 200)
			skyBeam.Transparency = 1
			skyBeam.Shape = Enum.PartType.Cylinder
			skyBeam.Orientation = Vector3.new(0, 0, 90)
			skyBeam.CastShadow = false
			skyBeam.Parent = portalModel

			local beamParticles = Instance.new("ParticleEmitter")
			beamParticles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			beamParticles.Rate = 300 -- Reduced from 500
			beamParticles.Lifetime = NumberRange.new(1, 2)
			beamParticles.Speed = NumberRange.new(15, 30) -- Increased max speed
			beamParticles.SpreadAngle = Vector2.new(180, 180) -- Changed from 10,10 to full sphere
			beamParticles.Color = ColorSequence.new{ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 215, 0))}
			beamParticles.Size = NumberSequence.new(0.5)
			beamParticles.Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.3),NumberSequenceKeypoint.new(1, 1)}
			beamParticles.LightEmission = 0.2
			beamParticles.Rotation = NumberRange.new(0, 360) -- Random rotation
			beamParticles.RotSpeed = NumberRange.new(-250, 250) -- Random rotation speed for swirling
			beamParticles.Acceleration = Vector3.new(0, -25, 0) -- Keep downward for main beam but allow upward spread
			beamParticles.Parent = skyBeam

			-- Create golden rings around the portal
			local goldenRings = {}
			for i = 1, 2 do
				local goldenRing = Instance.new("Part")
				goldenRing.Name = "GoldenRing" .. i
				goldenRing.Size = Vector3.new(0.2, portalRadius * (1.2 + i * 0.3), portalRadius * (1.2 + i * 0.3))
				goldenRing.Position = position + Vector3.new(0, i * 2, 0)
				goldenRing.Anchored = true
				goldenRing.CanCollide = false
				goldenRing.Material = Enum.Material.Neon
				goldenRing.Color = Color3.fromRGB(255, 215, 0)
				goldenRing.Transparency = 0.3
				goldenRing.Shape = Enum.PartType.Cylinder
				goldenRing.Orientation = Vector3.new(0, 0, 90)
				goldenRing.CastShadow = false
				goldenRing.Parent = portalModel
				table.insert(goldenRings, goldenRing)
			end

			local beamFlash = TweenService:Create(skyBeam, TweenInfo.new(0.2 * slowFactor, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Transparency = 0.5})
			beamFlash:Play()

			-- Flash all pillars
			for _, pillar in ipairs(pillars) do
				local pillarFlash = TweenService:Create(pillar, TweenInfo.new(0.2 * slowFactor, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Transparency = 0.6})
				pillarFlash:Play()
			end

			local shakeIntensity = 0.5
			local shakeDuration = 0.4 * slowFactor
			local shakeStart = tick()
			local shakeConnection
			shakeConnection = RunService.RenderStepped:Connect(function()
				local elapsed = tick() - shakeStart
				if elapsed < shakeDuration then
					local fade = 1 - (elapsed / shakeDuration)
					local offsetX = (math.random() - 0.5) * shakeIntensity * fade
					local offsetY = (math.random() - 0.5) * shakeIntensity * fade
					local offsetZ = (math.random() - 0.5) * shakeIntensity * fade
					camera.CFrame = camera.CFrame * CFrame.new(offsetX, offsetY, offsetZ)
				else
					shakeConnection:Disconnect()
				end
			end)

			local impactPart = Instance.new("Part")
			impactPart.Name = "ImpactFrame"
			impactPart.Size = Vector3.new(portalRadius * 4, 1, portalRadius * 4)
			impactPart.Position = position
			impactPart.Anchored = true
			impactPart.CanCollide = false
			impactPart.Material = Enum.Material.Neon
			impactPart.Color = Color3.fromRGB(255, 255, 255)
			impactPart.Transparency = 0.3
			impactPart.Shape = Enum.PartType.Cylinder
			impactPart.Orientation = Vector3.new(0, 0, 90)
			impactPart.CastShadow = false
			impactPart.Parent = portalModel
			Debris:AddItem(impactPart, 1)

			local shockwave = Instance.new("Part")
			shockwave.Name = "Shockwave"
			shockwave.Size = Vector3.new(0.2, 0.1, 0.1)
			shockwave.Position = position
			shockwave.Anchored = true
			shockwave.CanCollide = false
			shockwave.Material = Enum.Material.Neon
			shockwave.Color = Color3.fromRGB(255, 215, 0)
			shockwave.Transparency = 0.4
			shockwave.Shape = Enum.PartType.Cylinder
			shockwave.Orientation = Vector3.new(0, 0, 90)
			shockwave.CastShadow = false
			shockwave.Parent = portalModel
			Debris:AddItem(shockwave, 1)

			local shockwaveTween = TweenService:Create(shockwave, TweenInfo.new(0.4 * slowFactor, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(0.2, portalRadius * 6, portalRadius * 6), Transparency = 1
			})
			shockwaveTween:Play()

			local impactFade = TweenService:Create(impactPart, TweenInfo.new(0.1 * slowFactor), {Transparency = 1})
			impactFade:Play()

			-- Portal rings start opening immediately when ray hits (no wait)
			-- Continue effects in background while portal opens
			task.spawn(function()
				-- Fade out effects in background
				task.wait(0.3 * slowFactor)
				for _, pillar in ipairs(pillars) do
					local pillarFade = TweenService:Create(pillar, TweenInfo.new(0.2 * slowFactor), {Transparency = 1})
					pillarFade:Play()
				end
				local beamFadeOut = TweenService:Create(skyBeam, TweenInfo.new(0.2 * slowFactor), {Transparency = 1})
				beamFadeOut:Play()
				for _, ring in ipairs(goldenRings) do
					local ringFade = TweenService:Create(ring, TweenInfo.new(0.3 * slowFactor), {Transparency = 1})
					ringFade:Play()
				end
				task.wait(0.2 * slowFactor)
				local holyFadeOut = TweenService:Create(holyFrame, TweenInfo.new(0.5 * slowFactor), {BackgroundTransparency = 1})
				holyFadeOut:Play()
				holyFadeOut.Completed:Wait()
				holyGui:Destroy()
				task.wait(0.2 * slowFactor)
				skyBeam:Destroy()
				for _, pillar in ipairs(pillars) do
					pillar:Destroy()
				end
			end)
		end

		-- Demonic pre-animation effects (dramLevel 7)
		if dramLevel == DEMONIC_RARITY_LEVEL then
			-- Create demonic camera filter effects (vignette, desaturation, flashing)
			local demonicGui = Instance.new("ScreenGui")
			demonicGui.Name = "DemonicFilter"
			demonicGui.Parent = player.PlayerGui

			-- Vignette effect (dark edges)
			local vignette = Instance.new("Frame")
			vignette.Name = "Vignette"
			vignette.Size = UDim2.new(1, 0, 1, 0)
			vignette.BackgroundColor3 = Color3.new(0, 0, 0)
			vignette.BackgroundTransparency = 1
			vignette.BorderSizePixel = 0
			vignette.Parent = demonicGui

			-- Desaturation/Red tint overlay
			local redOverlay = Instance.new("Frame")
			redOverlay.Name = "RedOverlay"
			redOverlay.Size = UDim2.new(1, 0, 1, 0)
			redOverlay.BackgroundColor3 = Color3.fromRGB(150, 0, 0)
			redOverlay.BackgroundTransparency = 1
			redOverlay.BorderSizePixel = 0
			redOverlay.Parent = demonicGui

			-- Flash effect
			local flashFrame = Instance.new("Frame")
			flashFrame.Name = "Flash"
			flashFrame.Size = UDim2.new(1, 0, 1, 0)
			flashFrame.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
			flashFrame.BackgroundTransparency = 1
			flashFrame.BorderSizePixel = 0
			flashFrame.Parent = demonicGui

			-- Sky Beam
			local skyBeam = Instance.new("Part")
			skyBeam.Name = "DemonicSkyBeam"
			skyBeam.Size = Vector3.new(portalRadius * 4, 250, portalRadius * 4)
			skyBeam.Position = position + Vector3.new(0, 125, 0)
			skyBeam.Anchored = true
			skyBeam.CanCollide = false
			skyBeam.Material = Enum.Material.Neon
			skyBeam.Color = Color3.fromRGB(100, 0, 0)
			skyBeam.Transparency = 1
			skyBeam.Shape = Enum.PartType.Cylinder
			skyBeam.Orientation = Vector3.new(0, 0, 90)
			skyBeam.CastShadow = false
			skyBeam.Parent = portalModel

			local beamParticles = Instance.new("ParticleEmitter")
			beamParticles.Texture = "rbxasset://textures/particles/smoke_main.dds"
			beamParticles.Rate = 400 -- Reduced from 700
			beamParticles.Lifetime = NumberRange.new(1.5, 2.5)
			beamParticles.Speed = NumberRange.new(20, 40) -- Increased max speed
			beamParticles.SpreadAngle = Vector2.new(180, 180) -- Changed from 15,15 to full sphere
			beamParticles.Color = ColorSequence.new{ColorSequenceKeypoint.new(0, Color3.fromRGB(150, 0, 0)),ColorSequenceKeypoint.new(0.5, Color3.fromRGB(80, 0, 0)),ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 0, 0))}
			beamParticles.Size = NumberSequence.new(0.7)
			beamParticles.Transparency = NumberSequence.new{NumberSequenceKeypoint.new(0, 0.4),NumberSequenceKeypoint.new(1, 1)}
			beamParticles.LightEmission = 0.5
			beamParticles.Rotation = NumberRange.new(0, 360)
			beamParticles.RotSpeed = NumberRange.new(-350, 350) -- Increased range for more random swirling
			beamParticles.Acceleration = Vector3.new(0, -30, 0) -- Keep downward for beam but allow upward spread
			beamParticles.Parent = skyBeam

			local beamFlash = TweenService:Create(skyBeam, TweenInfo.new(0.25 * slowFactor, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Transparency = 0.3})
			beamFlash:Play()

			-- Enhanced jittering camera shake with inverted effects (reduced intensity)
			local shakeIntensity = 0.4 -- Reduced from 1.2 to prevent camera misalignment
			local shakeDuration = 0.6 * slowFactor -- Reduced duration
			local shakeStart = tick()
			local shakeConnection
			local baseCameraCFrame = camera.CFrame -- Store base position to prevent drift

			shakeConnection = RunService.RenderStepped:Connect(function()
				local elapsed = tick() - shakeStart
				if elapsed < shakeDuration then
					local fade = 1 - (elapsed / shakeDuration)

					-- Jittering effect with inverted color flashes
					if math.random() < 0.15 then
						-- Inverted flash effect
						flashFrame.BackgroundTransparency = 0.3
						local flashTween = TweenService:Create(flashFrame, TweenInfo.new(0.05, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 1})
						flashTween:Play()
					end

					-- Jittering camera movement (reduced and relative to base position)
					local offsetX = (math.random() - 0.5) * shakeIntensity * fade
					local offsetY = (math.random() - 0.5) * shakeIntensity * fade
					local offsetZ = (math.random() - 0.5) * shakeIntensity * fade

					-- Apply small rotation occasionally (much reduced)
					if math.random() < 0.05 then
						camera.CFrame = baseCameraCFrame * CFrame.new(offsetX, offsetY, offsetZ) * CFrame.Angles(math.rad(offsetX * 0.3), math.rad(offsetY * 0.3), math.rad(offsetZ * 0.3))
					else
						camera.CFrame = baseCameraCFrame * CFrame.new(offsetX, offsetY, offsetZ)
					end

					-- Vignette pulsing
					local vignetteIntensity = 0.7 + math.sin(elapsed * 10) * 0.2
					vignette.BackgroundTransparency = vignetteIntensity

					-- Red overlay pulsing
					local redIntensity = 0.85 + math.sin(elapsed * 8) * 0.1
					redOverlay.BackgroundTransparency = redIntensity
				else
					shakeConnection:Disconnect()
				end
			end)

			-- Multiple impact frames for eerie effect
			local impactFrames = {}
			for i = 1, 3 do
				local impactPart = Instance.new("Part")
				impactPart.Name = "DemonicImpactFrame" .. i
				impactPart.Size = Vector3.new(portalRadius * (5 + i * 0.5), 0.5, portalRadius * (5 + i * 0.5))
				impactPart.Position = position + Vector3.new(0, i * 0.3, 0)
				impactPart.Anchored = true
				impactPart.CanCollide = false
				impactPart.Material = Enum.Material.Neon
				impactPart.Color = Color3.fromRGB(200 - i * 30, 0, 0)
				impactPart.Transparency = 0.3 - i * 0.1
				impactPart.Shape = Enum.PartType.Cylinder
				impactPart.Orientation = Vector3.new(0, 0, 90)
				impactPart.CastShadow = false
				impactPart.Parent = portalModel
				Debris:AddItem(impactPart, 1.5)
				table.insert(impactFrames, impactPart)
			end

			local shockwave1 = Instance.new("Part")
			shockwave1.Name = "Shockwave1"
			shockwave1.Size = Vector3.new(0.3, 0.1, 0.1)
			shockwave1.Position = position
			shockwave1.Anchored = true
			shockwave1.CanCollide = false
			shockwave1.Material = Enum.Material.Neon
			shockwave1.Color = Color3.fromRGB(150, 0, 0)
			shockwave1.Transparency = 0.3
			shockwave1.Shape = Enum.PartType.Cylinder
			shockwave1.Orientation = Vector3.new(0, 0, 90)
			shockwave1.CastShadow = false
			shockwave1.Parent = portalModel
			Debris:AddItem(shockwave1, 1.5)

			local shockwave2 = Instance.new("Part")
			shockwave2.Name = "Shockwave2"
			shockwave2.Size = Vector3.new(0.3, 0.1, 0.1)
			shockwave2.Position = position
			shockwave2.Anchored = true
			shockwave2.CanCollide = false
			shockwave2.Material = Enum.Material.Neon
			shockwave2.Color = Color3.fromRGB(80, 0, 0)
			shockwave2.Transparency = 0.3
			shockwave2.Shape = Enum.PartType.Cylinder
			shockwave2.Orientation = Vector3.new(0, 0, 90)
			shockwave2.CastShadow = false
			shockwave2.Parent = portalModel
			Debris:AddItem(shockwave2, 1.5)

			local shockwave1Tween = TweenService:Create(shockwave1, TweenInfo.new(0.5 * slowFactor, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(0.3, portalRadius * 8, portalRadius * 8), Transparency = 1
			})
			local shockwave2Tween = TweenService:Create(shockwave2, TweenInfo.new(0.6 * slowFactor, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(0.3, portalRadius * 7, portalRadius * 7), Transparency = 1
			})
			shockwave1Tween:Play()
			task.wait(0.1 * slowFactor)
			shockwave2Tween:Play()

			-- Fade out impact frames
			for i, impactPart in ipairs(impactFrames) do
				task.wait(0.05 * slowFactor)
				local impactFade = TweenService:Create(impactPart, TweenInfo.new(0.15 * slowFactor), {Transparency = 1})
				impactFade:Play()
			end

			-- Portal rings start opening immediately when ray hits (no wait)
			-- Continue effects in background while portal opens
			task.spawn(function()
				task.wait(0.3 * slowFactor)
				local beamFadeOut = TweenService:Create(skyBeam, TweenInfo.new(0.25 * slowFactor), {Transparency = 1})
				beamFadeOut:Play()
				task.wait(0.2 * slowFactor)
				local fadeOutVignette = TweenService:Create(vignette, TweenInfo.new(0.4 * slowFactor), {BackgroundTransparency = 1})
				local fadeOutRed = TweenService:Create(redOverlay, TweenInfo.new(0.4 * slowFactor), {BackgroundTransparency = 1})
				fadeOutVignette:Play()
				fadeOutRed:Play()
				fadeOutVignette.Completed:Wait()
				demonicGui:Destroy()
				task.wait(0.25 * slowFactor)
				skyBeam:Destroy()
			end)
		end


		-- Open
		for _, tween in ipairs(openTweens) do
			tween:Play()
		end
		lightTween:Play()
		textTween:Play() -- Play the text animation when the portal opens

		task.wait(openDuration)

		-- Spawn the reward cube (Cube spawning code here)
		task.delay(REWARD_DELAY, function()
			local cube = Instance.new("Part")
			cube.Name = rarity.name .. "Cube"
			cube.Size = Vector3.new(2, 2, 2)
			cube.CFrame = CFrame.new(position)
			cube.Color = rarity.color1
			cube.Material = Enum.Material.Neon
			cube.Anchored = false
			cube.CanCollide = true
			cube.CustomPhysicalProperties = PhysicalProperties.new(0.0001, 0, 0, 0, 0)
			cube.Parent = workspace
			Debris:AddItem(cube, 10)

			local UPWARD_VELOCITY = 20
			local FORWARD_VELOCITY = 5 * math.random(1, 2) * (math.random() > 0.5 and 1 or -1)
			cube:ApplyImpulse(Vector3.new(FORWARD_VELOCITY, UPWARD_VELOCITY, FORWARD_VELOCITY) * cube:GetMass())

			local cubeSparkles = Instance.new("ParticleEmitter")
			cubeSparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			cubeSparkles.Rate = 50; cubeSparkles.Lifetime = NumberRange.new(0.5, 1); cubeSparkles.Speed = NumberRange.new(0, 1)
			cubeSparkles.Color = ColorSequence.new(rarity.color2); cubeSparkles.Size = NumberSequence.new(0.2, 0)
			cubeSparkles.Transparency = NumberSequence.new(0, 1); cubeSparkles.LightEmission = 0.5
			cubeSparkles.Parent = cube
		end)

		-- Stay open
		task.wait(stayDuration - REWARD_DELAY)

		-- Close
		for _, tween in ipairs(closeTweens) do
			tween:Play()
		end
		closeLightTween:Play()

		-- Fade out text
		local fadeText = TweenService:Create(textLabel, TweenInfo.new(closeDuration), {TextTransparency = 1, TextStrokeTransparency = 1})
		fadeText:Play()

		task.wait(closeDuration)

		-- Clean up
		portalModel:Destroy()

		-- Return camera AFTER portal finishes (only for special moments)
		if isSpecialMoment then
			-- Wait a moment after portal closes before returning camera
			task.wait(0.3 * slowFactor)

			-- Return camera to original position
			local resetTween = TweenService:Create(camera, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {CFrame = initialCameraCFrame})
			resetTween:Play()
			resetTween.Completed:Wait()
			camera.CameraType = Enum.CameraType.Custom
		end
	end)

	-- Print to console
	print("Summoned a " .. rarity.name .. " portal! Current Pity: Rare=" .. (SessionPity.Rare or 0) .. ", Epic=" .. (SessionPity.Epic or 0) .. ", Legendary=" .. (SessionPity.Legendary or 0) .. ", Mythic=" .. (SessionPity.Mythic or 0) .. ", Divine=" .. (SessionPity.Divine or 0) .. ", Demonic=" .. (SessionPity.Demonic or 0) .. ".")
end

-- --- Special Moment Logic ---

local function playOhMoment(portalPosition, initialCFrame)

	-- 1. Create black screen GUI
	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "SpecialPullGUI"
	screenGui.Parent = player.PlayerGui

	-- Black Frame (Covers screen)
	local blackFrame = Instance.new("Frame")
	blackFrame.Size = UDim2.new(1, 0, 1, 0)
	blackFrame.BackgroundColor3 = Color3.new(0, 0, 0)
	blackFrame.Transparency = 1
	blackFrame.Parent = screenGui

	-- "Oh?" Text (No gray background - fully transparent, parent directly to ScreenGui)
	local ohText = Instance.new("TextLabel")
	ohText.Size = UDim2.new(0.5, 0, 0.2, 0)
	ohText.Position = UDim2.new(0.25, 0, 0.4, 0)
	ohText.BackgroundColor3 = Color3.new(0, 0, 0) -- Explicit black (will be transparent)
	ohText.BackgroundTransparency = 1 -- Fully transparent background
	ohText.BorderSizePixel = 0 -- Remove any border
	ohText.Text = "Oh?"
	ohText.TextColor3 = Color3.new(1, 1, 1)
	ohText.Font = Enum.Font.GothamBlack
	ohText.TextScaled = true
	ohText.TextStrokeTransparency = 0
	ohText.TextStrokeColor3 = Color3.new(0, 0, 0)
	ohText.Transparency = 1
	ohText.ZIndex = 10 -- Ensure it's above the black frame
	ohText.Parent = screenGui -- Parent directly to ScreenGui, not blackFrame

	-- Black screen flash-in
	TweenService:Create(blackFrame, TweenInfo.new(0.2), {Transparency = 0}):Play()
	task.wait(0.2)

	-- Pop-out "Oh?"
	ohText.TextSize = 100 
	TweenService:Create(ohText, TweenInfo.new(0.2, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), {Transparency = 0, TextSize = 60}):Play()

	task.wait(1)

	-- Fade out "Oh?" and black screen
	TweenService:Create(ohText, TweenInfo.new(0.3), {Transparency = 1}):Play()
	TweenService:Create(blackFrame, TweenInfo.new(0.5), {Transparency = 1}):Play()

	-- 2. Camera Zoom (Starts while GUI fades)
	camera.CameraType = Enum.CameraType.Scriptable

	-- Calculate camera position: CFrame looking at the portal from a slight angle
	local cameraLookVector = (initialCFrame.Position - portalPosition).Unit
	local targetCFrame = CFrame.lookAt(portalPosition + cameraLookVector * CAMERA_ZOOM_DISTANCE, portalPosition)

	local zoomTween = TweenService:Create(camera, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {CFrame = targetCFrame})
	zoomTween:Play()

	task.wait(0.5) -- Wait for the GUI to fully fade and zoom to progress

	screenGui:Destroy()

	-- Wait for the zoom to finish or nearly finish
	task.wait(0.3) 
end

-- --- Multi-Pull Logic ---

local isPulling = false

-- Mouse click handler
mouse.Button1Down:Connect(function()
	if isPulling then return end 
	isPulling = true

	local character = player.Character
	local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")

	if not humanoidRootPart then isPulling = false return end

	local playerCFrame = humanoidRootPart.CFrame
	local playerPosition = playerCFrame.Position
	local initialCameraCFrame = camera.CFrame

	-- Prepare the list of rolls
	local rollsToExecute = {}

	-- Define the limits of the arc
	local minAngle = -ARCH_SPAN / 2
	local maxAngle = ARCH_SPAN / 2

	-- Pre-roll all the rarities and calculate positions
	for i = 1, PULL_COUNT do

		-- Calculate spawn position (logic remains the same)
		local t = (i - 1) / math.max(1, PULL_COUNT - 1)
		local angle = maxAngle + (minAngle - maxAngle) * t
		local angleRad = math.rad(angle)
		local offsetCFrame = CFrame.new(playerPosition) * CFrame.Angles(0, angleRad, 0) * CFrame.new(0, 0, -ARCH_RADIUS)

		local raycastParams = RaycastParams.new()
		raycastParams.FilterDescendantsInstances = {character}
		raycastParams.FilterType = Enum.RaycastFilterType.Exclude

		local rayOrigin = offsetCFrame.Position + Vector3.new(0, 50, 0)
		local rayDirection = Vector3.new(0, -100, 0)
		local raycastResult = workspace:Raycast(rayOrigin, rayDirection, raycastParams)

		local spawnPosition
		if raycastResult then
			spawnPosition = raycastResult.Position + Vector3.new(0, 0.1, 0)
		else
			spawnPosition = offsetCFrame.Position + Vector3.new(0, 0.1, 0)
		end

		-- Roll for rarity
		local rarity = rollRarity()

		-- Store the data
		table.insert(rollsToExecute, {
			position = spawnPosition,
			rarity = rarity
		})
	end

	-- --- Portal Spawning Execution (Sequential) ---
	for i, pullData in ipairs(rollsToExecute) do
		local rarity = pullData.rarity
		local spawnPosition = pullData.position

		local isSpecial = (rarity.dramLevel >= DIVINE_RARITY_LEVEL)

		if isSpecial then
			-- PAUSE: Execute the cinematic moment 
			playOhMoment(spawnPosition, initialCameraCFrame)

			-- Now spawn the special portal (which handles the camera reset inside its task.spawn)
			createPortal(spawnPosition, rarity, true, initialCameraCFrame)

			-- Wait for the special portal's full animation sequence to finish
			-- Total time: pre-animation + openDuration + stayDuration + closeDuration + camera return
			local preAnimationTime = 0.6 * SLOW_MOTION_FACTOR -- Approximate pre-animation time
			local totalPortalTime = preAnimationTime + (1 * SLOW_MOTION_FACTOR) + (2 * SLOW_MOTION_FACTOR) + (1 * SLOW_MOTION_FACTOR) + 0.3 * SLOW_MOTION_FACTOR
			local cameraReturnTime = 0.8
			task.wait(totalPortalTime + cameraReturnTime + 0.2) -- Wait for portal AND camera return

		else
			-- Normal summon logic
			createPortal(spawnPosition, rarity, false, initialCameraCFrame)
			task.wait(SPAWN_DELAY)
		end
	end

	-- Ensure the camera is reset if needed (for normal pulls that might have changed camera)
	-- Only reset if camera is still scriptable and we're not waiting on a special portal
	task.wait(0.1) -- Brief delay to ensure any portal animations have started
	if camera.CameraType == Enum.CameraType.Scriptable then
		-- Check if there are any special portals still animating
		local hasSpecialPortal = false
		for _, pullData in ipairs(rollsToExecute) do
			if pullData.rarity.dramLevel >= DIVINE_RARITY_LEVEL then
				hasSpecialPortal = true
				break
			end
		end

		-- Only reset if no special portals were found (all normal pulls)
		if not hasSpecialPortal then
			local resetTween = TweenService:Create(camera, TweenInfo.new(0.5), {CFrame = initialCameraCFrame})
			resetTween:Play()
			resetTween.Completed:Wait()
			camera.CameraType = Enum.CameraType.Custom
		end
	end

	isPulling = false
end)


print("Gacha Portal System loaded! Click on any surface to summon a 10x arc of random portals (Right-to-Left).")