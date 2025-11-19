-- CombatVFX.lua
-- Lightweight combat VFX helpers for projectiles, AoE bursts, heals, and buffs

local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local CombatVFX = {}

local function safePrimaryPart(model)
	if not model or not model.Parent then return nil end
	return model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
end

-- Simple neon projectile that flies from caster → target and then pops
function CombatVFX.PlayProjectile(casterModel, targetModel, color)
	local origin = safePrimaryPart(casterModel)
	local target = safePrimaryPart(targetModel)
	if not origin or not target then return end

	local projectile = Instance.new("Part")
	projectile.Name = "CombatProjectile"
	projectile.Size = Vector3.new(0.4, 0.4, 0.4)
	projectile.Shape = Enum.PartType.Ball
	projectile.Material = Enum.Material.Neon
	projectile.Color = color or Color3.fromRGB(255, 230, 120)
	projectile.Anchored = true
	projectile.CanCollide = false
	projectile.CFrame = origin.CFrame + Vector3.new(0, 1, 0)
	projectile.Parent = workspace

	local distance = (target.Position - origin.Position).Magnitude
	local travelTime = math.clamp(distance / 40, 0.12, 0.4)

	local tween = TweenService:Create(
		projectile,
		TweenInfo.new(travelTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{CFrame = CFrame.new(target.Position + Vector3.new(0, 1, 0))}
	)
	tween:Play()
	tween.Completed:Connect(function()
		-- Small pop
		if projectile.Parent then
			local pop = Instance.new("Part")
			pop.Size = Vector3.new(1, 1, 1)
			pop.Shape = Enum.PartType.Ball
			pop.Material = Enum.Material.Neon
			pop.Color = projectile.Color
			pop.Anchored = true
			pop.CanCollide = false
			pop.CFrame = projectile.CFrame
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
		projectile:Destroy()
	end)
end

-- Soft AoE ring burst at a position
function CombatVFX.PlayAOEBurst(position, radius, color)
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

-- Gentle heal sparkle around a target
function CombatVFX.PlayHeal(targetModel)
	local target = safePrimaryPart(targetModel)
	if not target then return end

	local part = Instance.new("Part")
	part.Name = "CombatHeal"
	part.Anchored = true
	part.CanCollide = false
	part.Transparency = 1
	-- Offset above target in world space (use multiplication, not CFrame addition)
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
	emitter.Texture = "rbxassetid://301192146" -- small sparkle
	emitter.Parent = part

	emitter.Enabled = true
	task.delay(0.25, function()
		if emitter.Parent then emitter.Enabled = false end
		Debris:AddItem(part, 0.5)
	end)
end

-- Simple self-buff aura around a caster
function CombatVFX.PlayBuff(casterModel, color)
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

return CombatVFX


