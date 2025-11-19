-- VFXManager.lua
-- Comprehensive VFX library for all visual effects in the game
-- Consolidated from CombatVFX and PullEffectManager with model/object support
-- Supports both procedural generation and model/object-based effects

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VFXManager = {}

-- ============================================================================
-- UTILITY FUNCTIONS
-- ============================================================================

local function safePrimaryPart(model)
	if not model or not model.Parent then return nil end
	return model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
end

-- Helper to load model from path (string) or use provided instance
local function loadModelOrInstance(modelInput, defaultName)
	if not modelInput then return nil end
	
	if typeof(modelInput) == "Instance" then
		if modelInput:IsA("Model") or modelInput:IsA("BasePart") then
			return modelInput:Clone()
		end
	elseif typeof(modelInput) == "string" then
		local modelPath = ReplicatedStorage:FindFirstChild(modelInput, true)
		if modelPath and (modelPath:IsA("Model") or modelPath:IsA("BasePart")) then
			return modelPath:Clone()
		end
	end
	
	return nil
end

-- ============================================================================
-- COMBAT VFX (from CombatVFX.lua)
-- ============================================================================

-- Play projectile effect with optional model support
-- projectileModel: Optional Model/Part/string path to use as projectile
function VFXManager.PlayProjectile(casterModel, targetModel, color, projectileModel)
	local origin = safePrimaryPart(casterModel)
	local target = safePrimaryPart(targetModel)
	if not origin or not target then return end

	local projectile = loadModelOrInstance(projectileModel)
	local isCustomModel = projectile ~= nil
	
	-- Create procedural projectile if no model provided
	if not projectile then
		projectile = Instance.new("Part")
		projectile.Name = "CombatProjectile"
		projectile.Size = Vector3.new(0.4, 0.4, 0.4)
		projectile.Shape = Enum.PartType.Ball
		projectile.Material = Enum.Material.Neon
		projectile.Color = color or Color3.fromRGB(255, 230, 120)
		projectile.Anchored = true
		projectile.CanCollide = false
	else
		-- Ensure custom model is properly configured
		if projectile:IsA("Model") then
			local primaryPart = projectile.PrimaryPart or projectile:FindFirstChildWhichIsA("BasePart")
			if primaryPart then
				primaryPart.Anchored = true
				primaryPart.CanCollide = false
			end
		elseif projectile:IsA("BasePart") then
			projectile.Anchored = true
			projectile.CanCollide = false
		end
	end
	
	-- Position projectile
	if projectile:IsA("Model") then
		projectile:PivotTo(origin.CFrame + Vector3.new(0, 1, 0))
	else
		projectile.CFrame = origin.CFrame + Vector3.new(0, 1, 0)
	end
	projectile.Parent = workspace

	local distance = (target.Position - origin.Position).Magnitude
	local travelTime = math.clamp(distance / 40, 0.12, 0.4)

	local targetCFrame = CFrame.new(target.Position + Vector3.new(0, 1, 0))
	local tween = TweenService:Create(
		projectile:IsA("Model") and (projectile.PrimaryPart or projectile:FindFirstChildWhichIsA("BasePart")) or projectile,
		TweenInfo.new(travelTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{CFrame = targetCFrame}
	)
	tween:Play()
	tween.Completed:Connect(function()
		if projectile.Parent then
			-- Create impact effect
			local pop = Instance.new("Part")
			pop.Size = Vector3.new(1, 1, 1)
			pop.Shape = Enum.PartType.Ball
			pop.Material = Enum.Material.Neon
			local projectileColor = Color3.fromRGB(255, 230, 120)
			if isCustomModel then
				if projectile:IsA("Model") then
					local part = projectile:FindFirstChildOfClass("BasePart")
					if part then projectileColor = part.Color end
				else
					projectileColor = projectile.Color
				end
			else
				projectileColor = projectile.Color
			end
			pop.Color = projectileColor
			pop.Anchored = true
			pop.CanCollide = false
			pop.CFrame = projectile:IsA("Model") and (projectile.PrimaryPart and projectile.PrimaryPart.CFrame or CFrame.new(target.Position)) or projectile.CFrame
			pop.Transparency = 0.3
			pop.Parent = workspace

			local t2 = TweenService:Create(
				pop,
				TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{Transparency = 1, Size = Vector3.new(0.1, 0.1, 0.1)}
			)
			t2:Play()
			Debris:AddItem(pop, 0.25)
		end
		if isCustomModel then
			Debris:AddItem(projectile, 0.1)
		else
			projectile:Destroy()
		end
	end)
end

function VFXManager.PlayAOEBurst(position, radius, color)
	if not position or not radius or radius <= 0 then return end

	local ring = Instance.new("Part")
	ring.Name = "CombatAOE"
	ring.Anchored = true
	ring.CanCollide = false
	ring.Transparency = 0.4
	ring.Color = color or Color3.fromRGB(255, 200, 80)
	ring.Material = Enum.Material.Neon
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.1, radius * 2, radius * 2)
	ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = workspace

	local tween = TweenService:Create(
		ring,
		TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{
			Size = Vector3.new(0.1, radius * 3, radius * 3),
			Transparency = 1
		}
	)
	tween:Play()
	Debris:AddItem(ring, 0.3)
end

function VFXManager.PlayHeal(targetModel)
	local target = safePrimaryPart(targetModel)
	if not target then return end

	local part = Instance.new("Part")
	part.Name = "CombatHeal"
	part.Anchored = true
	part.CanCollide = false
	part.Transparency = 1
	part.CFrame = target.CFrame * CFrame.new(0, 2.5, 0)
	part.Parent = workspace

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(Color3.fromRGB(150, 255, 200), Color3.fromRGB(200, 255, 255))
	emitter.LightEmission = 0.7
	emitter.Size = NumberSequence.new(0.3, 0.1)
	emitter.Lifetime = NumberRange.new(0.4, 0.7)
	emitter.Rate = 40
	emitter.Speed = NumberRange.new(1, 3)
	emitter.SpreadAngle = Vector2.new(45, 45)
	emitter.Texture = "rbxassetid://301192146"
	emitter.Parent = part

	emitter.Enabled = true
	task.delay(0.25, function()
		if emitter.Parent then emitter.Enabled = false end
		Debris:AddItem(part, 0.5)
	end)
end

function VFXManager.PlayBuff(casterModel, color)
	local root = safePrimaryPart(casterModel)
	if not root then return end

	local aura = Instance.new("Part")
	aura.Name = "CombatBuff"
	aura.Anchored = true
	aura.CanCollide = false
	aura.Transparency = 0.5
	aura.Color = color or Color3.fromRGB(120, 200, 255)
	aura.Material = Enum.Material.Neon
	aura.Shape = Enum.PartType.Cylinder
	aura.Size = Vector3.new(0.2, 4, 4)
	aura.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, 0, math.rad(90))
	aura.Parent = workspace

	local tween = TweenService:Create(
		aura,
		TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{Transparency = 1, Size = Vector3.new(0.2, 6, 6)}
	)
	tween:Play()
	Debris:AddItem(aura, 0.45)
end

-- ============================================================================
-- PORTAL/PULL EFFECTS (from PullEffectManager.lua)
-- ============================================================================

-- Configuration constants
local DIVINE_RARITY_LEVEL = 6
local DEMONIC_RARITY_LEVEL = 7
local SLOW_MOTION_FACTOR = 2
local CAMERA_ZOOM_DISTANCE = 15

-- Load full PullEffectManager implementation
-- For now, we'll require it and wrap it, but add model support
local PullEffectManager = require(script.Parent:WaitForChild("PullEffectManager"))

-- Create portal with optional model support
-- portalModel: Optional Model/string path to use as portal base
function VFXManager.createPortal(rarity, position, player, isSpecialMoment, initialCameraCFrame, portalModel)
	-- If custom portal model provided, use it; otherwise use procedural
	if portalModel then
		local customPortal = loadModelOrInstance(portalModel)
		if customPortal and customPortal:IsA("Model") then
			-- Use custom model as base, add effects to it
			customPortal:PivotTo(CFrame.new(position))
			customPortal.Name = rarity.name .. "Portal"
			customPortal.Parent = workspace
			
			-- Add portal effects (particles, lights, etc.) to the custom model
			-- The custom model can have its own visual effects (trails, particles) built in
			-- We'll still add the standard portal effects on top
			VFXManager._addPortalEffectsToModel(customPortal, rarity, position, player, isSpecialMoment, initialCameraCFrame)
			return
		end
	end
	
	-- Use standard procedural portal from PullEffectManager
	PullEffectManager.createPortal(rarity, position, player, isSpecialMoment, initialCameraCFrame)
end

-- Internal: Add portal effects to a custom model
function VFXManager._addPortalEffectsToModel(portalModel, rarity, position, player, isSpecialMoment, initialCameraCFrame)
	local slowFactor = (rarity.dramLevel >= DIVINE_RARITY_LEVEL) and SLOW_MOTION_FACTOR or 1
	local dramLevel = rarity.dramLevel
	local portalRadius = 8
	
	-- Add PointLight to custom model
	local primaryPart = portalModel.PrimaryPart or portalModel:FindFirstChildWhichIsA("BasePart")
	if primaryPart then
		local portalLight = Instance.new("PointLight")
		portalLight.Color = rarity.color1
		portalLight.Brightness = 0
		portalLight.Range = 5 + (dramLevel * 2)
		portalLight.Parent = primaryPart
		
		-- Tween light
		local openInfo = TweenInfo.new(1 * slowFactor, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		local closeInfo = TweenInfo.new(1 * slowFactor, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		local lightTween = TweenService:Create(portalLight, openInfo, {Brightness = dramLevel * 2})
		local closeLightTween = TweenService:Create(portalLight, closeInfo, {Brightness = 0})
		
		-- Add particles based on drama level (attach to custom model)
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
			sparkles.Parent = primaryPart
		end
		
		-- Billboard label
		local billboardGui = Instance.new("BillboardGui")
		billboardGui.Size = UDim2.new(0, 100, 0, 20)
		billboardGui.StudsOffset = Vector3.new(0, portalRadius + 0.5, 0)
		billboardGui.AlwaysOnTop = true
		billboardGui.Parent = primaryPart
		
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
		
		-- Animation sequence
		task.spawn(function()
			lightTween:Play()
			task.wait(1 * slowFactor)
			task.wait(2 * slowFactor - 0.5 * slowFactor)
			
			closeLightTween:Play()
			local fadeText = TweenService:Create(textLabel, TweenInfo.new(1 * slowFactor), {TextTransparency = 1, TextStrokeTransparency = 1})
			fadeText:Play()
			
			task.wait(1 * slowFactor)
			portalModel:Destroy()
			
			if isSpecialMoment then
				task.wait(0.3 * slowFactor)
				local camera = workspace.CurrentCamera
				local resetTween = TweenService:Create(camera, TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {CFrame = initialCameraCFrame})
				resetTween:Play()
				resetTween.Completed:Wait()
				camera.CameraType = Enum.CameraType.Custom
			end
		end)
	end
end

-- Re-export PullEffectManager functions for backward compatibility
VFXManager.playOhMoment = PullEffectManager.playOhMoment

-- ============================================================================
-- SKILL VFX
-- ============================================================================

-- Skill-specific visual effects can be added here

-- ============================================================================
-- WORLD EFFECTS
-- ============================================================================

-- World-based particle effects can be added here

return VFXManager
