-- BarnSkillSystem.lua
-- Handles barn-specific skills for pets

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

-- Cache module references
local Modules = ReplicatedStorage:WaitForChild("Modules")
local PetManager = require(ServerScriptService:WaitForChild("PetManager"))
local DiggingSystem = require(ServerScriptService:WaitForChild("DiggingSystem"))
local NotificationSystem = require(ServerScriptService:WaitForChild("NotificationSystem"))
local DataManager = require(Modules:WaitForChild("DataManager"))
local StatCalculator = require(Modules:WaitForChild("StatCalculator"))

local BarnSkillSystem = {}

-- Skill activation chance (8% after each decision)
BarnSkillSystem.ACTIVATION_CHANCE = 0.08

-- Skill cooldown (10 minutes = 600 seconds)
BarnSkillSystem.SKILL_COOLDOWN = 600

-- Barn skill definitions
BarnSkillSystem.Skills = {
	["Swift Rabbit"] = {
		name = "Hyper!",
		duration = 30, -- 30 seconds
		hibernationDuration = 60, -- 1 minute hibernation after
		onActivate = function(petModel, petData, controller, allPlayerPets, player)
			-- Red aura and glowing red eyes
			BarnSkillSystem.CreateAura(petModel, Color3.fromRGB(255, 0, 0), 30)
			BarnSkillSystem.SetEyeGlow(petModel, Color3.fromRGB(255, 0, 0))
			
			-- Set Hyper state
			controller.barnSkillActive = "Hyper"
			controller.hyperEndTime = tick() + 30
			controller.hyperDecisionMultiplier = 0.5 -- 50% faster decisions
			controller.hyperDigChanceMultiplier = 2.0 -- 2x dig chance
			
			if player then
				NotificationSystem.Info(player, petData.name .. " activated Hyper! Speed and digging doubled!")
			end
		end,
		onUpdate = function(petModel, petData, controller, deltaTime, allPlayerPets, player)
			if controller.barnSkillActive == "Hyper" then
				if tick() >= controller.hyperEndTime then
					-- Hyper ended, enter hibernation
					controller.barnSkillActive = "Hibernating"
					controller.hibernationEndTime = tick() + 60
					BarnSkillSystem.RemoveAura(petModel)
					BarnSkillSystem.RemoveEyeGlow(petModel)
					controller.hyperDecisionMultiplier = nil
					controller.hyperDigChanceMultiplier = nil
					
					-- Stop all movement during hibernation
					if controller.humanoid then
						controller.humanoid.WalkSpeed = 0
					end
					
					if player then
						NotificationSystem.Info(player, petData.name .. " is hibernating after Hyper mode...")
					end
				end
			elseif controller.barnSkillActive == "Hibernating" then
				if tick() >= controller.hibernationEndTime then
					-- Hibernation ended
					controller.barnSkillActive = nil
					controller.hibernationEndTime = nil
					if controller.humanoid then
						-- Use logarithmic speed calculation
						local AIController = require(Modules:WaitForChild("AIController"))
						local spd = controller.stats.SPD or 8
						controller.humanoid.WalkSpeed = AIController.CalculateWalkSpeed(spd)
					end
					if player then
						NotificationSystem.Info(player, petData.name .. " woke up from hibernation!")
					end
				end
			end
		end
	},
	["Chicken"] = {
		name = "Forage!",
		duration = 30, -- 30 seconds
		hibernationDuration = 60, -- 1 minute hibernation after
		onActivate = function(petModel, petData, controller, allPlayerPets, player)
			-- Check if pet model is valid
			if not petModel or not petModel.PrimaryPart then
				return false
			end
			
			-- Yellow aura and glowing white eyes
			BarnSkillSystem.CreateAura(petModel, Color3.fromRGB(255, 255, 0), 30)
			BarnSkillSystem.SetEyeGlow(petModel, Color3.fromRGB(255, 255, 255))
			
			-- Set Forage state
			controller.barnSkillActive = "Forage"
			controller.forageEndTime = tick() + 30
			controller.forageLocation = petModel.PrimaryPart.Position
			controller.forageDigsRemaining = 5
			
			if player then
				NotificationSystem.Info(player, petData.name .. " activated Forage! Will dig 5 times at this location!")
			end
		end,
		onUpdate = function(petModel, petData, controller, deltaTime, allPlayerPets, player)
			if not petModel or not petModel.PrimaryPart then
				return
			end
			
			if controller.barnSkillActive == "Forage" then
				-- Try to dig at forage location
				if controller.forageDigsRemaining > 0 and controller.forageLocation then
					local distance = (petModel.PrimaryPart.Position - controller.forageLocation).Magnitude
					if distance < 5 then
						-- Close enough, attempt dig
						if controller.digCooldown <= 0 then
							controller:AttemptDig()
							controller.forageDigsRemaining = controller.forageDigsRemaining - 1
							controller.digCooldown = 4.0 -- Reset dig cooldown
						end
					else
						-- Move to forage location
						if controller.humanoid then
							controller.humanoid:MoveTo(controller.forageLocation)
						end
					end
				end
				
				-- Check if time expired or digs exhausted
				if tick() >= controller.forageEndTime or controller.forageDigsRemaining <= 0 then
					-- Forage ended, enter hibernation
					controller.barnSkillActive = "Hibernating"
					controller.hibernationEndTime = tick() + 60
					BarnSkillSystem.RemoveAura(petModel)
					BarnSkillSystem.RemoveEyeGlow(petModel)
					controller.forageLocation = nil
					controller.forageDigsRemaining = nil
					
					if controller.humanoid then
						controller.humanoid.WalkSpeed = 0
					end
					
					if player then
						NotificationSystem.Info(player, petData.name .. " is hibernating after Forage...")
					end
				end
			elseif controller.barnSkillActive == "Hibernating" then
				if tick() >= controller.hibernationEndTime then
					controller.barnSkillActive = nil
					controller.hibernationEndTime = nil
					if controller.humanoid then
						-- Use logarithmic speed calculation
						local AIController = require(Modules:WaitForChild("AIController"))
						local spd = controller.stats.SPD or 8
						controller.humanoid.WalkSpeed = AIController.CalculateWalkSpeed(spd)
					end
					if player then
						NotificationSystem.Info(player, petData.name .. " woke up from hibernation!")
					end
				end
			end
		end
	},
	["Basic Dog"] = {
		name = "Pack Hunt!",
		duration = 0, -- Instant effect
		onActivate = function(petModel, petData, controller, allPlayerPets, player)
			-- Check if another dog is already in Pack Hunt
			for _, petInfo in ipairs(allPlayerPets or {}) do
				if petInfo.controller and petInfo.controller.barnSkillActive == "PackHunt" then
					-- Another dog is already in Pack Hunt, cannot activate
					return false
				end
			end
			
			-- Howl at position
			if not petModel or not petModel.PrimaryPart then
				return false
			end
			
			local howlPosition = petModel.PrimaryPart.Position
			BarnSkillSystem.CreateHowlEffect(petModel, howlPosition)
			
			-- Set eye glow for the howling dog
			BarnSkillSystem.SetEyeGlow(petModel, Color3.fromRGB(255, 200, 100)) -- Amber/yellow glow
			
			-- Set Pack Hunt state
			controller.barnSkillActive = "PackHunt"
			controller.packHuntLocation = howlPosition
			controller.packHuntAlertedDogs = {} -- Store alerted dogs for debug lines
			controller.packHuntWaitStart = tick() -- Start 2 second wait timer
			
			-- Caster: Wait 2 seconds, then dig in place
			controller:SetDirectTask("WAIT_AND_DIG", nil, 2.0, function()
				-- Task complete - Pack Hunt ends
				controller.barnSkillActive = nil
				controller.packHuntLocation = nil
				BarnSkillSystem.RemoveEyeGlow(petModel)
				BarnSkillSystem.RemoveDebugLines(petModel)
			end)
			
			-- Use ShapeCast to find all dogs within a large radius (100 studs for howl range)
			local howlRadius = 100
			local alertedCount = 0
			
			-- Create OverlapParams for GetPartBoundsInRadius
			local overlapParams = OverlapParams.new()
			overlapParams.FilterType = Enum.RaycastFilterType.Exclude
			overlapParams.FilterDescendantsInstances = {petModel}
			
			-- Use GetPartBoundsInRadius to find all parts within radius
			local parts = workspace:GetPartBoundsInRadius(howlPosition, howlRadius, overlapParams)
			local foundDogs = {}
			
			-- Group parts by their parent model
			for _, part in ipairs(parts) do
				local model = part:FindFirstAncestorOfClass("Model")
				if model and model ~= petModel and not foundDogs[model] then
					-- Check if it's a pet (has PetData)
					local petDataValue = model:FindFirstChild("PetData")
					if petDataValue then
						-- Parse PetData to check if it's a Basic Dog
						local HttpService = game:GetService("HttpService")
						local success, parsedData = pcall(function()
							return HttpService:JSONDecode(petDataValue.Value)
						end)
						
						if success and parsedData and parsedData.name == "Basic Dog" then
							foundDogs[model] = true
							
							-- Find the petInfo from allPlayerPets
							for _, petInfo in ipairs(allPlayerPets or {}) do
								if petInfo.model == model and petInfo.controller and petInfo.controller ~= controller then
									-- Set eye glow for alerted dogs
									BarnSkillSystem.SetEyeGlow(petInfo.model, Color3.fromRGB(255, 200, 100)) -- Amber/yellow glow
									
									-- Give direct task: Move to position near caster and dig
									-- Add small random offset so dogs don't all dig at exact same spot
									local offset = Vector3.new(
										math.random(-5, 5),
										0,
										math.random(-5, 5)
									)
									local targetPos = howlPosition + offset
									
									-- Store alert info for debug lines
									petInfo.controller.packHuntAlerted = true
									petInfo.controller.packHuntTarget = howlPosition -- Store original howl position for distance check
									
									-- Set direct task with double speed and check distance to original howl position
									petInfo.controller:SetDirectTask("MOVE_TO_AND_DIG", targetPos, nil, function()
										-- Task complete - clear alert
										petInfo.controller.packHuntAlerted = false
										petInfo.controller.packHuntTarget = nil
										BarnSkillSystem.RemoveEyeGlow(petInfo.model)
										BarnSkillSystem.RemoveDebugLine(petInfo.model)
									end, 2.0, howlPosition) -- 2.0 = double speed, checkPosition = original howl position
									
									-- Store for debug lines
									table.insert(controller.packHuntAlertedDogs, petInfo.model)
									
									alertedCount = alertedCount + 1
									break
								end
							end
						end
					end
				end
			end
			
			if player then
				NotificationSystem.Info(player, petData.name .. " howled! " .. alertedCount .. " dog(s) alerted for Pack Hunt!")
			end
			return true
		end,
		onUpdate = function(petModel, petData, controller, deltaTime, allPlayerPets, player)
			if not petModel or not petModel.PrimaryPart then
				return
			end
			
			if controller.barnSkillActive == "PackHunt" then
				-- Caster: Direct task handles wait and dig, just draw debug lines
				if controller.packHuntAlertedDogs then
					BarnSkillSystem.UpdateDebugLines(petModel, controller.packHuntAlertedDogs, Color3.fromRGB(255, 200, 100))
				end
			elseif controller.packHuntAlerted then
				-- Alerted dog: Direct task handles movement and dig, just draw debug line
				if controller.packHuntTarget then
					BarnSkillSystem.UpdateDebugLine(petModel, controller.packHuntTarget, Color3.fromRGB(255, 200, 100))
				end
			end
		end
	},
	["Basic Cat"] = {
		name = "Hypnosis",
		duration = 30, -- 30 seconds
		radius = 30, -- 30 studs radius
		onActivate = function(petModel, petData, controller, allPlayerPets, player)
			if not petModel or not petModel.PrimaryPart then
				return false
			end
			
			-- Purple aura
			BarnSkillSystem.CreateAura(petModel, Color3.fromRGB(128, 0, 128), 30)
			BarnSkillSystem.SetEyeGlow(petModel, Color3.fromRGB(128, 0, 128))
			
			-- Store original HipHeight and increase by 10
			if controller.humanoid then
				controller.originalHipHeight = controller.humanoid.HipHeight
				controller.humanoid.HipHeight = controller.originalHipHeight + 10
			end
			
			-- Make cat float midair
			controller.barnSkillActive = "Hypnosis"
			controller.hypnosisEndTime = tick() + 5.0 -- Wait 5 seconds
			controller.hypnotizedPets = {} -- Store hypnotized pets for debug lines
			
			-- Use ShapeCast to find all pets within radius
			local catPosition = petModel.PrimaryPart.Position
			local radius = 30
			local hypnotizedCount = 0
			
			-- Create OverlapParams for GetPartBoundsInRadius
			local overlapParams = OverlapParams.new()
			overlapParams.FilterType = Enum.RaycastFilterType.Exclude
			overlapParams.FilterDescendantsInstances = {petModel}
			
			-- Use GetPartBoundsInRadius to find all parts within radius
			local parts = workspace:GetPartBoundsInRadius(catPosition, radius, overlapParams)
			local foundPets = {}
			
			-- Group parts by their parent model
			for _, part in ipairs(parts) do
				local model = part:FindFirstAncestorOfClass("Model")
				if model and model ~= petModel and not foundPets[model] then
					-- Check if it's a pet (has PetData)
					local petDataValue = model:FindFirstChild("PetData")
					if petDataValue then
						foundPets[model] = true
						
						-- Find the petInfo from allPlayerPets
						for _, petInfo in ipairs(allPlayerPets or {}) do
							if petInfo.model == model and petInfo.controller and petInfo.controller ~= controller then
								-- Set eye glow for hypnotized pets
								BarnSkillSystem.SetEyeGlow(petInfo.model, Color3.fromRGB(128, 0, 128))
								
								-- Stop whatever they're doing immediately
								petInfo.controller:ChangeState(require(Modules:WaitForChild("AIController")).State.IDLE)
								if petInfo.controller.humanoid then
									petInfo.controller.humanoid:MoveTo(petInfo.model.PrimaryPart.Position)
								end
								
								-- Give direct task: Dig at current position immediately (no movement needed)
								petInfo.controller:SetDirectTask("MOVE_TO_AND_DIG", nil, nil, function()
									-- Task complete - clear hypnotized state
									petInfo.controller.hypnotized = false
									petInfo.controller.hypnotizedDigPending = false
									BarnSkillSystem.RemoveEyeGlow(petInfo.model)
								end)
								
								-- Store for debug lines
								table.insert(controller.hypnotizedPets, petInfo.model)
								
								hypnotizedCount = hypnotizedCount + 1
								break
							end
						end
					end
				end
			end
			
			if player then
				NotificationSystem.Info(player, petData.name .. " activated Hypnosis! " .. hypnotizedCount .. " pet(s) hypnotized!")
			end
			return true
		end,
		onUpdate = function(petModel, petData, controller, deltaTime, allPlayerPets, player)
			if not petModel or not petModel.PrimaryPart then
				return
			end
			
			if controller.barnSkillActive == "Hypnosis" then
				-- Keep HipHeight elevated (already set in onActivate)
				-- No need to modify CFrame, HipHeight handles the floating
				
				-- Draw debug lines to all hypnotized pets
				if controller.hypnotizedPets then
					BarnSkillSystem.UpdateDebugLines(petModel, controller.hypnotizedPets, Color3.fromRGB(128, 0, 128))
				end
				
				if tick() >= controller.hypnosisEndTime then
					-- Hypnosis ended - restore original HipHeight
					if controller.humanoid and controller.originalHipHeight then
						controller.humanoid.HipHeight = controller.originalHipHeight
						controller.originalHipHeight = nil
					end
					
					controller.barnSkillActive = nil
					controller.hypnosisEndTime = nil
					controller.hypnotizedPets = nil
					BarnSkillSystem.RemoveAura(petModel)
					BarnSkillSystem.RemoveEyeGlow(petModel)
					
					-- Remove debug lines
					BarnSkillSystem.RemoveDebugLines(petModel)
				end
			end
		end
	},
	["Mighty Bear"] = {
		name = "Rawr!",
		duration = 0, -- Instant effect
		onActivate = function(petModel, petData, controller, allPlayerPets, player)
			-- Wake up all sleeping pets and reduce their skill cooldown by 50%
			local wokenCount = 0
			
			for _, petInfo in ipairs(allPlayerPets or {}) do
				if petInfo.controller then
					-- Wake up hibernating pets
					if petInfo.controller.barnSkillActive == "Hibernating" then
						petInfo.controller.barnSkillActive = nil
						petInfo.controller.hibernationEndTime = nil
						if petInfo.controller.humanoid then
							local baseSpeed = petInfo.controller.stats.SPD or 10
							petInfo.controller.humanoid.WalkSpeed = baseSpeed
						end
						wokenCount = wokenCount + 1
					end
					
					-- Reduce skill cooldown by 50%
					if petInfo.controller.barnSkillCooldown and petInfo.controller.barnSkillCooldown > 0 then
						petInfo.controller.barnSkillCooldown = petInfo.controller.barnSkillCooldown * 0.5
					end
				end
			end
			
			if player then
				NotificationSystem.Info(player, petData.name .. " roared! Woke up " .. wokenCount .. " pet(s) and reduced all skill cooldowns by 50%!")
			end
			return true
		end
	},
	["Dragon Hatchling"] = {
		name = "Chaos!",
		duration = 0, -- Instant effect (5 digs in a row)
		onActivate = function(petModel, petData, controller, allPlayerPets, player)
			-- Check if pet model is valid
			if not petModel or not petModel.PrimaryPart then
				return false
			end
			
			-- Green glow
			BarnSkillSystem.CreateAura(petModel, Color3.fromRGB(0, 255, 0), 10)
			
			-- Set Chaos state
			controller.barnSkillActive = "Chaos"
			controller.chaosDigsRemaining = 5
			controller.chaosDigLocation = petModel.PrimaryPart.Position
			
			if player then
				NotificationSystem.Info(player, petData.name .. " activated Chaos! 5 guaranteed digs with better rewards!")
			end
			
			-- Start first dig immediately, then continue with remaining digs
			task.spawn(function()
				-- First dig (immediate)
				if controller.chaosDigsRemaining > 0 then
					BarnSkillSystem.PerformChaosDig(petModel, petData, controller)
					controller.chaosDigsRemaining = controller.chaosDigsRemaining - 1
				end
				
				-- Remaining 4 digs (with delay between each)
				for i = 1, 4 do
					task.wait(4.0) -- Wait for dig duration
					if controller.chaosDigsRemaining > 0 then
						-- Perform chaotic dig with bigger dust cloud
						BarnSkillSystem.PerformChaosDig(petModel, petData, controller)
						controller.chaosDigsRemaining = controller.chaosDigsRemaining - 1
					end
				end
				-- Chaos complete
				controller.barnSkillActive = nil
				controller.chaosDigsRemaining = nil
				controller.chaosDigLocation = nil
				BarnSkillSystem.RemoveAura(petModel)
			end)
			
			return true
		end
	},
	["Dainty Butterfly"] = {
		name = "Sprout!",
		duration = 300, -- 5 minutes
		onActivate = function(petModel, petData, controller, allPlayerPets, player)
			-- Check if pet model is valid
			if not petModel or not petModel.PrimaryPart then
				return false
			end
			
			-- Plant magical flower at location
			local flowerPosition = petModel.PrimaryPart.Position
			local flower = BarnSkillSystem.CreateMagicalFlower(flowerPosition, player)
			
			-- Set Sprout state
			controller.barnSkillActive = "Sprout"
			controller.sproutFlower = flower
			controller.sproutEndTime = tick() + 300
			
			-- Apply 20% stat boost to all barn pets
			BarnSkillSystem.ApplyFlowerBuffs(allPlayerPets, true)
			
			if player then
				NotificationSystem.Info(player, petData.name .. " planted a magical flower! All pets gain +20% stats for 5 minutes!")
			end
			
			return true
		end,
		onUpdate = function(petModel, petData, controller, deltaTime, allPlayerPets, player)
			if controller.barnSkillActive == "Sprout" then
				-- Check if flower still exists
				if not controller.sproutFlower or not controller.sproutFlower.Parent then
					-- Flower destroyed, end effect
					controller.barnSkillActive = nil
					controller.sproutFlower = nil
					controller.sproutEndTime = nil
					BarnSkillSystem.ApplyFlowerBuffs(allPlayerPets, false)
					if player then
						NotificationSystem.Info(player, "Magical flower expired! Stat boost removed.")
					end
				elseif tick() >= controller.sproutEndTime then
					-- Time expired
					if controller.sproutFlower then
						controller.sproutFlower:Destroy()
					end
					controller.barnSkillActive = nil
					controller.sproutFlower = nil
					controller.sproutEndTime = nil
					BarnSkillSystem.ApplyFlowerBuffs(allPlayerPets, false)
					if player then
						NotificationSystem.Info(player, "Magical flower expired! Stat boost removed.")
					end
				end
			end
		end
	}
}

-- Create aura effect around pet
function BarnSkillSystem.CreateAura(petModel, color, duration)
	if not petModel or not petModel.PrimaryPart then
		return
	end
	
	-- Remove existing aura
	BarnSkillSystem.RemoveAura(petModel)
	
	-- Get pet position for initial placement
	local petPosition = petModel.PrimaryPart.Position
	
	-- Create aura part
	local aura = Instance.new("Part")
	aura.Name = "BarnSkillAura"
	aura.Size = Vector3.new(8, 8, 8)
	aura.Shape = Enum.PartType.Ball
	aura.Material = Enum.Material.Neon
	aura.Color = color
	aura.Transparency = 0.7
	aura.CanCollide = false
	aura.Anchored = false
	-- Set initial position at pet's position before parenting
	aura.CFrame = CFrame.new(petPosition)
	aura.Parent = petModel
	
	-- Weld to pet (must be done after parenting)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = petModel.PrimaryPart
	weld.Part1 = aura
	weld.Parent = aura
	
	-- Add point light
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = 2
	light.Range = 10
	light.Parent = aura
	
	-- Auto-remove after duration
	if duration then
		Debris:AddItem(aura, duration)
	end
end

-- Remove aura
function BarnSkillSystem.RemoveAura(petModel)
	if not petModel then return end
	local aura = petModel:FindFirstChild("BarnSkillAura")
	if aura then
		aura:Destroy()
	end
end

-- Set eye glow
function BarnSkillSystem.SetEyeGlow(petModel, color)
	if not petModel then return end
	
	local leftEye = petModel:FindFirstChild("LeftEye", true)
	local rightEye = petModel:FindFirstChild("RightEye", true)
	
	if leftEye then
		leftEye:SetAttribute("GlowColor", tostring(color))
		-- Create glow effect
		local glow = leftEye:FindFirstChild("EyeGlow")
		if not glow then
			glow = Instance.new("PointLight")
			glow.Name = "EyeGlow"
			glow.Color = color
			glow.Brightness = 3
			glow.Range = 5
			glow.Parent = leftEye
		else
			glow.Color = color
		end
	end
	
	if rightEye then
		rightEye:SetAttribute("GlowColor", tostring(color))
		local glow = rightEye:FindFirstChild("EyeGlow")
		if not glow then
			glow = Instance.new("PointLight")
			glow.Name = "EyeGlow"
			glow.Color = color
			glow.Brightness = 3
			glow.Range = 5
			glow.Parent = rightEye
		else
			glow.Color = color
		end
	end
end

-- Remove eye glow
function BarnSkillSystem.RemoveEyeGlow(petModel)
	if not petModel then return end
	
	local leftEye = petModel:FindFirstChild("LeftEye", true)
	local rightEye = petModel:FindFirstChild("RightEye", true)
	
	if leftEye then
		local glow = leftEye:FindFirstChild("EyeGlow")
		if glow then
			glow:Destroy()
		end
		leftEye:SetAttribute("GlowColor", nil)
	end
	
	if rightEye then
		local glow = rightEye:FindFirstChild("EyeGlow")
		if glow then
			glow:Destroy()
		end
		rightEye:SetAttribute("GlowColor", nil)
	end
end

-- Create howl effect for Pack Hunt
function BarnSkillSystem.CreateHowlEffect(petModel, position)
	-- Create sound wave visual
	local wave = Instance.new("Part")
	wave.Name = "HowlWave"
	wave.Size = Vector3.new(0.1, 0.1, 0.1)
	wave.Shape = Enum.PartType.Cylinder
	wave.Material = Enum.Material.Neon
	wave.Color = Color3.fromRGB(200, 150, 100)
	wave.Transparency = 0.5
	wave.CanCollide = false
	wave.Anchored = true
	wave.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	wave.Parent = workspace
	
	-- Animate wave expanding
	local tween = TweenService:Create(
		wave,
		TweenInfo.new(1.0, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{
			Size = Vector3.new(0.1, 50, 50),
			Transparency = 1
		}
	)
	tween:Play()
	tween.Completed:Connect(function()
		wave:Destroy()
	end)
end

-- Perform Chaos dig with bigger dust cloud
function BarnSkillSystem.PerformChaosDig(petModel, petData, controller)
	-- Create bigger dust cloud
	local primaryPart = petModel.PrimaryPart
	if not primaryPart then return end
	
	local particles = primaryPart:FindFirstChild("DiggingParticles")
	if particles then
		particles:Destroy()
	end
	
	particles = Instance.new("ParticleEmitter")
	particles.Name = "DiggingParticles"
	particles.Parent = primaryPart
	
	-- Bigger, more visible particles
	particles.Texture = "rbxasset://textures/particles/smoke_main.dds"
	particles.Color = ColorSequence.new(Color3.fromRGB(100, 80, 60))
	particles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.2),
		NumberSequenceKeypoint.new(0.5, 2.5),
		NumberSequenceKeypoint.new(1, 0.5)
	})
	particles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1)
	})
	particles.Lifetime = NumberRange.new(1.5, 2.5)
	particles.Rate = 150 -- More particles
	particles.Speed = NumberRange.new(5, 10)
	particles.SpreadAngle = Vector2.new(80, 80) -- Wider spread
	particles.Acceleration = Vector3.new(0, -10, 0)
	particles.EmissionDirection = Enum.NormalId.Top
	particles.Rotation = NumberRange.new(0, 360)
	particles.RotSpeed = NumberRange.new(-150, 150)
	particles.Enabled = true
	
	-- Trigger dig event (this will be handled by DiggingSystem)
	local digEvent = petModel:FindFirstChild("DigEvent")
	if digEvent then
		-- Mark as chaos dig for improved rewards
		controller.chaosDigActive = true
		digEvent:Fire()
		-- Note: chaosDigActive will be cleared after DiggingSystem processes the dig
		-- We'll clear it after a delay to ensure DiggingSystem can detect it
		task.spawn(function()
			task.wait(0.1) -- Small delay to ensure DiggingSystem processes it
			controller.chaosDigActive = false
		end)
	end
	
	-- Remove particles after dig duration
	task.wait(4.0)
	if particles then
		particles.Enabled = false
		Debris:AddItem(particles, 1)
	end
end

-- Create magical flower
function BarnSkillSystem.CreateMagicalFlower(position, player)
	local flower = Instance.new("Part")
	flower.Name = "MagicalFlower"
	flower.Size = Vector3.new(2, 4, 2)
	flower.Shape = Enum.PartType.Cylinder
	flower.Material = Enum.Material.Neon
	flower.Color = Color3.fromRGB(255, 192, 203) -- Pink
	flower.Transparency = 0.3
	flower.CanCollide = false
	flower.Anchored = true
	flower.CFrame = CFrame.new(position + Vector3.new(0, 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	flower.Parent = workspace
	
	-- Add point light
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 192, 203)
	light.Brightness = 3
	light.Range = 15
	light.Parent = flower
	
	-- Add particles
	local particles = Instance.new("ParticleEmitter")
	particles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	particles.Color = ColorSequence.new(Color3.fromRGB(255, 192, 203))
	particles.Size = NumberSequence.new(0.3)
	particles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.5),
		NumberSequenceKeypoint.new(1, 1)
	})
	particles.Lifetime = NumberRange.new(1, 2)
	particles.Rate = 20
	particles.Speed = NumberRange.new(1, 3)
	particles.SpreadAngle = Vector2.new(45, 45)
	particles.Acceleration = Vector3.new(0, 2, 0)
	particles.Parent = flower
	
	-- Store player reference for cleanup
	flower:SetAttribute("PlayerUserId", player.UserId)
	
	return flower
end

-- Apply/remove flower buffs to all barn pets
function BarnSkillSystem.ApplyFlowerBuffs(allPlayerPets, apply)
	local PetManager = require(ServerScriptService:WaitForChild("PetManager"))
	local StatCalculator = require(Modules:WaitForChild("StatCalculator"))
	local EquipmentSystem = require(ServerScriptService:WaitForChild("EquipmentSystem"))
	local DecorationSystem = require(ServerScriptService:WaitForChild("DecorationSystem"))
	
	for _, petInfo in ipairs(allPlayerPets or {}) do
		if petInfo.controller and petInfo.data and petInfo.model then
			if apply then
				petInfo.controller.flowerBuffActive = true
				petInfo.controller.flowerBuffMultiplier = 1.2 -- 20% boost
			else
				petInfo.controller.flowerBuffActive = false
				petInfo.controller.flowerBuffMultiplier = nil
			end
			
			-- Recalculate stats with new flower buff
			local player = nil
			for plr, pets in pairs(PetManager.PlayerPets) do
				for _, pInfo in ipairs(pets) do
					if pInfo == petInfo then
						player = plr
						break
					end
				end
				if player then break end
			end
			
			if player then
				local playerData = player:FindFirstChild("PlayerData")
				if playerData then
					local dataModule = require(playerData)
					local data = dataModule.GetData()
					
					-- Get equipment and decoration buffs
					local equipmentBonuses = EquipmentSystem.GetPetEquipmentBonuses(petInfo.data, data.equipmentInventory or {})
					local decorationBuffs = StatCalculator.CalculateDecorationBuffs(data.decorations or {})
					
					-- Convert equipment bonuses to equipment array format
					local equipmentArray = EquipmentSystem.GetEquipmentArray(equipmentBonuses)
					
					-- Calculate stats with flower buff
					local flowerBuffMultiplier = apply and 1.2 or 1.0
					local stats = StatCalculator.CalculateStats({
						baseStats = petInfo.data.baseStats,
						level = petInfo.data.level,
						equipment = equipmentArray,
						decorationBuffs = decorationBuffs,
						rarity = petInfo.data.rarity or "Common",
						flowerBuffMultiplier = flowerBuffMultiplier
					})
					
					-- Update controller stats
					petInfo.controller.stats = stats
					
					-- Update humanoid MaxHealth
					if petInfo.model and petInfo.model:FindFirstChildOfClass("Humanoid") then
						local humanoid = petInfo.model:FindFirstChildOfClass("Humanoid")
						local currentHealthPercent = humanoid.Health / humanoid.MaxHealth
						humanoid.MaxHealth = stats.HP or 100
						humanoid.Health = humanoid.MaxHealth * currentHealthPercent
					end
					
					-- Update PetData StringValue
					local petDataValue = petInfo.model:FindFirstChild("PetData")
					if petDataValue then
						local HttpService = game:GetService("HttpService")
						petDataValue.Value = HttpService:JSONEncode({
							id = petInfo.data.id,
							name = petInfo.data.name,
							level = petInfo.data.level,
							rarity = petInfo.data.rarity,
							stats = stats
						})
					end
				end
			end
		end
	end
end

-- Check if pet can activate barn skill
function BarnSkillSystem.CanActivateSkill(petModel, petData, controller)
	if not petModel or not petData then
		return false
	end
	
	-- Only works in barn (not tower combat)
	if controller.isTowerCombat then
		return false
	end
	
	-- Check if skill exists for this pet
	local skill = BarnSkillSystem.Skills[petData.name]
	if not skill then
		return false
	end
	
	-- Check cooldown
	if controller.barnSkillCooldown and controller.barnSkillCooldown > 0 then
		return false
	end
	
	-- Check if already in active skill state (for skills that prevent reactivation)
	if controller.barnSkillActive and controller.barnSkillActive ~= "Hibernating" then
		return false
	end
	
	-- Check if hibernating
	if controller.barnSkillActive == "Hibernating" then
		return false
	end
	
	return true
end

-- Helper function to get player from pet
local function getPlayerFromPet(petData)
	local Players = game:GetService("Players")
	for _, plr in ipairs(Players:GetPlayers()) do
		local playerData = plr:FindFirstChild("PlayerData")
		if playerData then
			local dataModule = require(playerData)
			local data = dataModule.GetData()
			for _, pet in ipairs(data.pets or {}) do
				if pet.id == petData.id then
					return plr
				end
			end
		end
	end
	return nil
end

-- Try to activate barn skill (8% chance after decision)
function BarnSkillSystem.TryActivateSkill(petModel, petData, controller, allPlayerPets, player)
	-- Safety check: ensure pet model and PrimaryPart exist
	if not petModel or not petModel.PrimaryPart or not petModel.Parent then
		return false
	end
	
	if not BarnSkillSystem.CanActivateSkill(petModel, petData, controller) then
		return false
	end
	
	-- 8% chance to activate
	if math.random() > BarnSkillSystem.ACTIVATION_CHANCE then
		return false
	end
	
	local skill = BarnSkillSystem.Skills[petData.name]
	if not skill then
		return false
	end
	
	-- Get player if not provided
	if not player then
		player = getPlayerFromPet(petData)
	end
	
	-- Activate skill
	local success = skill.onActivate(petModel, petData, controller, allPlayerPets, player)
	
	if success ~= false then -- nil or true means success
		-- Set cooldown
		controller.barnSkillCooldown = BarnSkillSystem.SKILL_COOLDOWN
		return true
	end
	
	return false
end

-- Update skill effects (called from AIController)
function BarnSkillSystem.UpdateSkill(petModel, petData, controller, deltaTime, allPlayerPets, player)
	if not petModel or not petData then
		return
	end
	
	local skill = BarnSkillSystem.Skills[petData.name]
	if not skill or not skill.onUpdate then
		return
	end
	
	-- Get player if not provided
	if not player then
		player = getPlayerFromPet(petData)
	end
	
	-- Update skill state
	skill.onUpdate(petModel, petData, controller, deltaTime, allPlayerPets, player)
end

-- Update skill cooldown
function BarnSkillSystem.UpdateCooldown(controller, deltaTime)
	if controller.barnSkillCooldown and controller.barnSkillCooldown > 0 then
		controller.barnSkillCooldown = math.max(0, controller.barnSkillCooldown - deltaTime)
	end
end

-- Debug line functions for visualizing skill connections
function BarnSkillSystem.UpdateDebugLine(petModel, targetPosition, color)
	if not petModel or not petModel.PrimaryPart then
		return
	end
	
	-- Remove existing debug line
	BarnSkillSystem.RemoveDebugLine(petModel)
	
	-- Create debug line part
	local line = Instance.new("Part")
	line.Name = "DebugLine"
	line.Anchored = true
	line.CanCollide = false
	line.Transparency = 0.3
	line.Color = color or Color3.new(1, 0, 0)
	line.Material = Enum.Material.Neon
	line.Parent = petModel
	
	-- Calculate line position and size
	local petPos = petModel.PrimaryPart.Position
	local distance = (petPos - targetPosition).Magnitude
	local midpoint = (petPos + targetPosition) / 2
	
	line.Size = Vector3.new(0.2, 0.2, distance)
	line.CFrame = CFrame.lookAt(midpoint, targetPosition)
end

function BarnSkillSystem.UpdateDebugLines(petModel, targetModels, color)
	if not petModel or not petModel.PrimaryPart then
		return
	end
	
	-- Remove existing debug lines
	BarnSkillSystem.RemoveDebugLines(petModel)
	
	-- Create debug lines to each target
	for i, targetModel in ipairs(targetModels or {}) do
		if targetModel and targetModel.PrimaryPart then
			local line = Instance.new("Part")
			line.Name = "DebugLine_" .. i
			line.Anchored = true
			line.CanCollide = false
			line.Transparency = 0.3
			line.Color = color or Color3.new(1, 0, 0)
			line.Material = Enum.Material.Neon
			line.Parent = petModel
			
			-- Calculate line position and size
			local petPos = petModel.PrimaryPart.Position
			local targetPos = targetModel.PrimaryPart.Position
			local distance = (petPos - targetPos).Magnitude
			local midpoint = (petPos + targetPos) / 2
			
			line.Size = Vector3.new(0.2, 0.2, distance)
			line.CFrame = CFrame.lookAt(midpoint, targetPos)
		end
	end
end

function BarnSkillSystem.RemoveDebugLine(petModel)
	if not petModel then return end
	local line = petModel:FindFirstChild("DebugLine")
	if line then
		line:Destroy()
	end
end

function BarnSkillSystem.RemoveDebugLines(petModel)
	if not petModel then return end
	for _, child in ipairs(petModel:GetChildren()) do
		if child.Name:match("^DebugLine") then
			child:Destroy()
		end
	end
end

return BarnSkillSystem

