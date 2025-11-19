-- CrystalOrbitAnimationScript.lua
-- Script to animate floating knowledge crystals orbiting around Wisdom Shrine
-- Attach this script to the WisdomShrine model

local RunService = game:GetService("RunService")
local model = script.Parent

-- Wait for model to be fully loaded
local platform = model:WaitForChild("Platform", 5)
if not platform then
	warn("WisdomShrine: Platform not found, crystals will not orbit")
	return
end

-- Find all crystals (they should be named Crystal1, Crystal2, etc. or we'll find them by mesh)
local crystals = {}
for i = 1, 8 do
	local crystal = model:FindFirstChild("Crystal" .. i)
	if crystal then
		local angle = (i / 8) * math.pi * 2
		local initialOffset = crystal.Position - platform.Position
		table.insert(crystals, {
			part = crystal,
			index = i,
			angle = angle,
			initialOffset = initialOffset
		})
	end
end

-- If crystals aren't named, try to find them by their mesh
if #crystals == 0 then
	for _, child in ipairs(model:GetChildren()) do
		if child:IsA("BasePart") and child:FindFirstChildOfClass("SpecialMesh") then
			local mesh = child:FindFirstChildOfClass("SpecialMesh")
			if mesh and mesh.MeshId == "rbxassetid://9756362" and child.Material == Enum.Material.Neon then
				-- This is likely a crystal
				local angle = math.atan2(child.Position.Z - platform.Position.Z, child.Position.X - platform.Position.X)
				local initialOffset = child.Position - platform.Position
				table.insert(crystals, {
					part = child,
					index = #crystals + 1,
					angle = angle,
					initialOffset = initialOffset
				})
			end
		end
	end
end

if #crystals == 0 then
	warn("WisdomShrine: No crystals found, orbit animation will not run")
	return
end

-- Animate crystals orbiting around platform using RunService
local startTime = tick()
RunService.Heartbeat:Connect(function()
	local timeElapsed = tick() - startTime
	local anchorPos = platform.Position
	
	for _, crystalData in ipairs(crystals) do
		local crystal = crystalData.part
		local i = crystalData.index
		local startAngle = crystalData.angle
		
		-- Calculate current angle (full rotation every 8 seconds)
		local currentAngle = startAngle + (timeElapsed / 8) * math.pi * 2
		
		-- Calculate position with vertical wave
		local verticalWave = math.sin(currentAngle * 3) * 0.5
		
		-- Set position relative to platform
		crystal.Position = anchorPos + Vector3.new(
			math.cos(currentAngle) * 5,
			1.9 + verticalWave,
			math.sin(currentAngle) * 5
		)
	end
end)

