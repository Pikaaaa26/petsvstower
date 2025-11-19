-- OrbAnimationScript.lua
-- Script to animate floating orbs around Master Statue
-- Attach this script to the MasterStatue model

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

