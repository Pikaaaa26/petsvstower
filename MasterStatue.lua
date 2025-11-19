-- Master Statue with Epic Particles
local model = Instance.new("Model")
model.Name = "MasterStatue"

-- Grand base
local base = Instance.new("Part")
base.Size = Vector3.new(12, 1, 12)
base.Position = Vector3.new(0, 0.5, 0)
base.Material = Enum.Material.Granite
base.Color = Color3.fromRGB(40, 40, 40)
base.Anchored = true
base.Parent = model

-- Second tier
local tier2 = Instance.new("Part")
tier2.Size = Vector3.new(10, 0.8, 10)
tier2.Position = Vector3.new(0, 1.4, 0)
tier2.Material = Enum.Material.Marble
tier2.Color = Color3.fromRGB(220, 220, 220)
tier2.Anchored = true
tier2.Parent = model

-- Third tier
local tier3 = Instance.new("Part")
tier3.Size = Vector3.new(8, 0.6, 8)
tier3.Position = Vector3.new(0, 2.3, 0)
tier3.Material = Enum.Material.Marble
tier3.Color = Color3.fromRGB(200, 200, 200)
tier3.Anchored = true
tier3.Parent = model

-- Pedestal (Anchor Part)
local pedestal = Instance.new("Part")
pedestal.Name = "Pedestal"
pedestal.Size = Vector3.new(5, 3, 5)
pedestal.Position = Vector3.new(0, 4.1, 0)
pedestal.Material = Enum.Material.Marble
pedestal.Color = Color3.fromRGB(180, 180, 180)
pedestal.Anchored = true
pedestal.Parent = model

-- Master figure body
local body = Instance.new("Part")
body.Size = Vector3.new(2.5, 4, 1.5)
body.Position = Vector3.new(0, 8, 0)
body.Material = Enum.Material.Marble
body.Color = Color3.fromRGB(250, 250, 250)
body.Anchored = true
body.Parent = model

-- Head
local head = Instance.new("Part")
head.Size = Vector3.new(2, 2, 2)
head.Position = Vector3.new(0, 11, 0)
head.Material = Enum.Material.Marble
head.Color = Color3.fromRGB(250, 250, 250)
head.Anchored = true
head.Shape = Enum.PartType.Ball
head.Parent = model

-- Beard detail
local beard = Instance.new("Part")
beard.Size = Vector3.new(2.2, 1.5, 1.5)
beard.Position = Vector3.new(0, 10, 0.3)
beard.Material = Enum.Material.Marble
beard.Color = Color3.fromRGB(220, 220, 220)
beard.Anchored = true
beard.Parent = model

-- Left arm (raised, holding staff)
local leftArm = Instance.new("Part")
leftArm.Size = Vector3.new(1, 4, 1)
leftArm.Position = Vector3.new(-2, 9.5, 0)
leftArm.Material = Enum.Material.Marble
leftArm.Color = Color3.fromRGB(250, 250, 250)
leftArm.Anchored = true
leftArm.Rotation = Vector3.new(0, 0, -45)
leftArm.Parent = model

-- Right arm
local rightArm = Instance.new("Part")
rightArm.Size = Vector3.new(1, 4, 1)
rightArm.Position = Vector3.new(2, 8.5, 0)
rightArm.Material = Enum.Material.Marble
rightArm.Color = Color3.fromRGB(250, 250, 250)
rightArm.Anchored = true
rightArm.Rotation = Vector3.new(20, 0, 30)
rightArm.Parent = model

-- Robe/legs
local robe = Instance.new("Part")
robe.Size = Vector3.new(3, 4, 2)
robe.Position = Vector3.new(0, 5, 0)
robe.Material = Enum.Material.Marble
robe.Color = Color3.fromRGB(240, 240, 240)
robe.Anchored = true
robe.Parent = model

-- Magical staff
local staff = Instance.new("Part")
staff.Size = Vector3.new(0.3, 8, 0.3)
staff.Position = Vector3.new(-3.5, 11, 0)
staff.Material = Enum.Material.Wood
staff.Color = Color3.fromRGB(120, 80, 50)
staff.Anchored = true
staff.Rotation = Vector3.new(0, 0, -20)
staff.Parent = model

-- Staff crystal
local crystal = Instance.new("Part")
crystal.Size = Vector3.new(1.2, 1.5, 1.2)
crystal.Position = Vector3.new(-4.5, 14.5, 0)
crystal.Material = Enum.Material.Neon
crystal.Color = Color3.fromRGB(100, 200, 255)
crystal.Anchored = true
crystal.Transparency = 0.2
crystal.Parent = model

local crystalMesh = Instance.new("SpecialMesh")
crystalMesh.MeshType = Enum.MeshType.FileMesh
crystalMesh.MeshId = "rbxassetid://9756362"
crystalMesh.Scale = Vector3.new(1, 1.5, 1)
crystalMesh.Parent = crystal

-- Floating wisdom orbs around statue
for i = 1, 6 do
    local orb = Instance.new("Part")
    orb.Name = "Orb" .. i
    orb.Size = Vector3.new(0.8, 0.8, 0.8)
    local angle = (i / 6) * math.pi * 2
    
    -- Y offset is relative to the pedestal (8 - 4.1 = 3.9)
    local relativeYOffset = 3.9 + math.sin(i) * 0.5 
    
    -- Calculate initial position relative to the pedestal
    orb.Position = pedestal.Position + Vector3.new(math.cos(angle) * 4, relativeYOffset, math.sin(angle) * 4)
    
    orb.Material = Enum.Material.Neon
    orb.Color = Color3.fromRGB(150, 100, 255)
    orb.Anchored = true
    orb.Shape = Enum.PartType.Ball
    orb.Transparency = 0.3
    orb.CanCollide = false
    orb.Parent = model
    
    -- Orb glow
    local orbLight = Instance.new("PointLight")
    orbLight.Brightness = 2
    orbLight.Color = Color3.fromRGB(150, 100, 255)
    orbLight.Range = 15
    orbLight.Parent = orb
end

-- Create animation script that will run when model is cloned
local animationScript = Instance.new("Script")
animationScript.Name = "OrbAnimationScript"
animationScript.Source = [[
    local RunService = game:GetService("RunService")
    local model = script.Parent
    
    -- Wait for model to be fully loaded
    local pedestal = model:WaitForChild("Pedestal", 5)
    if not pedestal then
        warn("MasterStatue: Pedestal not found, orbs will not animate")
        return
    end
    
    -- Find all orbs
    local orbs = {}
    for i = 1, 6 do
        local orb = model:FindFirstChild("Orb" .. i)
        if orb then
            table.insert(orbs, {
                part = orb,
                index = i,
                initialOffset = orb.Position - pedestal.Position
            })
        end
    end
    
    if #orbs == 0 then
        warn("MasterStatue: No orbs found, animation will not run")
        return
    end
    
    -- Animate orbs using RunService for better performance
    local startTime = tick()
    RunService.Heartbeat:Connect(function()
        local timeElapsed = tick() - startTime
        local currentAnchorPos = pedestal.Position
        
        for _, orbData in ipairs(orbs) do
            local orb = orbData.part
            local i = orbData.index
            local initialOffset = orbData.initialOffset
            
            -- Calculate the offset from the pedestal's center
            local sineMovement = math.sin(timeElapsed * 1.5 + i) * 1 -- Oscillates 1 stud up/down
            
            -- Set the new position: Anchor + initial horizontal offset + vertical wave
            orb.Position = currentAnchorPos + Vector3.new(
                initialOffset.X,
                initialOffset.Y + sineMovement,
                initialOffset.Z
            )
        end
    end)
]]
animationScript.Parent = model

-- Crystal energy particles
local crystalParticles = Instance.new("ParticleEmitter")
crystalParticles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
crystalParticles.Rate = 40
crystalParticles.Lifetime = NumberRange.new(1, 2)
crystalParticles.Speed = NumberRange.new(2, 4)
crystalParticles.SpreadAngle = Vector2.new(360, 360)
crystalParticles.Color = ColorSequence.new{
    ColorSequenceKeypoint.new(0, Color3.fromRGB(100, 200, 255)),
    ColorSequenceKeypoint.new(0.5, Color3.fromRGB(150, 150, 255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 100, 255))
}
crystalParticles.LightEmission = 1
crystalParticles.Size = NumberSequence.new(0.4, 0)
crystalParticles.Transparency = NumberSequence.new(0, 1)
crystalParticles.Parent = crystal

-- Mystical aura from base
local aura = Instance.new("ParticleEmitter")
aura.Texture = "rbxasset://textures/particles/smoke_main.dds"
aura.Rate = 15
aura.Lifetime = NumberRange.new(3, 4)
aura.Speed = NumberRange.new(1, 2)
aura.SpreadAngle = Vector2.new(180, 180)
aura.Color = ColorSequence.new(Color3.fromRGB(180, 150, 255))
aura.LightEmission = 0.6
aura.Size = NumberSequence.new(2, 4)
aura.Transparency = NumberSequence.new(0.5, 1)
aura.Rotation = NumberRange.new(0, 360)
aura.RotSpeed = NumberRange.new(-50, 50)
aura.Acceleration = Vector3.new(0, 1, 0)
aura.Parent = pedestal

-- Divine sparkles from head
local divineSparkles = Instance.new("ParticleEmitter")
divineSparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
divineSparkles.Rate = 20
divineSparkles.Lifetime = NumberRange.new(1.5, 2.5)
divineSparkles.Speed = NumberRange.new(1, 3)
divineSparkles.SpreadAngle = Vector2.new(360, 360)
divineSparkles.Color = ColorSequence.new(Color3.fromRGB(255, 240, 150))
divineSparkles.LightEmission = 1
divineSparkles.Size = NumberSequence.new(0.3, 0.1)
divineSparkles.Transparency = NumberSequence.new(0, 1)
divineSparkles.Parent = head

-- Main point light
local mainLight = Instance.new("PointLight")
mainLight.Brightness = 4
mainLight.Color = Color3.fromRGB(150, 150, 255)
mainLight.Range = 30
mainLight.Parent = crystal

-- Set PrimaryPart for proper positioning (pivot at base)
model.PrimaryPart = base

model.Parent = workspace