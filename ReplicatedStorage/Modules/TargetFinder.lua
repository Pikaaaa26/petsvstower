-- TargetFinder.lua
-- Consolidated target finding logic for pets
-- Includes pathfinding using roguePathfinding

local TargetFinder = {}

-- Initialize pathfinding system
local roguePathfinding = nil
local pathfinderInstance = nil

local function getPathfinder()
	if pathfinderInstance then
		return pathfinderInstance
	end
	
	if not roguePathfinding then
		local success, result = pcall(function()
			return require(script.Parent:WaitForChild("roguePathfinding"))
		end)
		if success then
			roguePathfinding = result
		else
			warn("Failed to load roguePathfinding: " .. tostring(result))
			return nil
		end
	end
	
	-- Initialize pathfinder with world bounds (can be customized per area)
	-- For now, use default bounds that cover the game world
	pathfinderInstance = roguePathfinding.new({
		WORLD_BOUNDS_MIN = Vector3.new(-2000, -100, -2000),
		WORLD_BOUNDS_MAX = Vector3.new(2000, 500, 2000),
		MAX_OCTREE_DEPTH = 8,
		MIN_VOXEL_SIZE = 4,
		AGENT_RADIUS = 2,
		TIME_HORIZON = 2,
		MAX_SPEED = 64, -- Match max walkspeed
	})
	
	return pathfinderInstance
end

local PetManager = nil
local function getPetManager()
	if PetManager then
		return PetManager
	end
	local success, result = pcall(function()
		return require(game:GetService("ServerScriptService"):WaitForChild("PetManager"))
	end)
	if success then
		PetManager = result
	end
	return PetManager
end

function TargetFinder.GetPetOwner(petModel)
	local petManager = getPetManager()
	if not petManager or not petManager.PlayerPets then
		return nil
	end
	
	for player, pets in pairs(petManager.PlayerPets) do
		for _, pet in ipairs(pets) do
			if pet.model == petModel then
				return player
			end
		end
	end
	return nil
end

function TargetFinder.IsEnemy(petModel, target)
	if not petModel or not target then
		return false
	end
	
	local petOwner = TargetFinder.GetPetOwner(petModel)
	
	local petManager = getPetManager()
	if petManager and petManager.PlayerPets then
		for player, pets in pairs(petManager.PlayerPets) do
			if player ~= petOwner then
				for _, pet in ipairs(pets) do
					if pet.model == target then
						return true
					end
				end
			end
		end
	end
	
	local targetData = target:FindFirstChild("PetData")
	if not targetData then
		local isEnemyMarker = target:FindFirstChild("IsEnemy")
		return isEnemyMarker ~= nil
	end
	
	return false
end

function TargetFinder.FindNearestEnemy(petModel, range, isTowerCombat, towerFloorCenter, towerFloorSize)
	if not petModel or not petModel.PrimaryPart then
		return nil
	end
	
	local petPosition = petModel.PrimaryPart.Position
	local searchRange = range or math.huge
	local nearestEnemy = nil
	local nearestDistance = searchRange
	
	local isThisEnemy = petModel:FindFirstChild("IsEnemy") ~= nil
	
	if isTowerCombat then
		local overlapParams = OverlapParams.new()
		overlapParams.FilterType = Enum.RaycastFilterType.Exclude
		overlapParams.FilterDescendantsInstances = {petModel}
		
		local parts = workspace:GetPartBoundsInRadius(petPosition, searchRange, overlapParams)
		local seen = {}
		
		for _, part in ipairs(parts) do
			local model = part:FindFirstAncestorOfClass("Model")
			if model and model ~= petModel and model.PrimaryPart and not seen[model] then
				seen[model] = true
				
				local humanoid = model:FindFirstChildOfClass("Humanoid")
				if humanoid and humanoid.Health > 0 then
					local isEnemy = false
					
					if isThisEnemy then
						local hasPetData = model:FindFirstChild("PetData")
						local hasIsEnemy = model:FindFirstChild("IsEnemy")
						isEnemy = hasPetData ~= nil and hasIsEnemy == nil
					else
						isEnemy = model:FindFirstChild("IsEnemy") ~= nil
					end
					
					if isEnemy then
						local enemyPos = model.PrimaryPart.Position
						local isWithinBounds = true
						
						if towerFloorCenter then
							local floorCenter = towerFloorCenter
							local toEnemy = enemyPos - floorCenter
							local horizontalDistance = Vector3.new(toEnemy.X, 0, toEnemy.Z).Magnitude
							local halfFloorSize = (towerFloorSize or 100) / 2
							if horizontalDistance > halfFloorSize + 10 then
								isWithinBounds = false
							end
						end
						
						if isWithinBounds then
							local distance = (petPosition - enemyPos).Magnitude
							if distance < nearestDistance then
								nearestDistance = distance
								nearestEnemy = model
							end
						end
					end
				end
			end
		end
	else
		for _, obj in ipairs(workspace:GetChildren()) do
			if obj:IsA("Model") and obj ~= petModel then
				local humanoid = obj:FindFirstChildOfClass("Humanoid")
				if humanoid and humanoid.Health > 0 then
					if TargetFinder.IsEnemy(petModel, obj) then
						local enemyPos = obj.PrimaryPart and obj.PrimaryPart.Position
						if enemyPos then
							local distance = (petPosition - enemyPos).Magnitude
							if distance < nearestDistance then
								nearestDistance = distance
								nearestEnemy = obj
							end
						end
					end
				end
			end
		end
	end
	
	return nearestEnemy
end

function TargetFinder.FindNearestAlly(petModel, range)
	if not petModel or not petModel.PrimaryPart then
		return nil
	end
	
	local petPosition = petModel.PrimaryPart.Position
	local nearestAlly = nil
	local nearestDistance = range or math.huge
	
	local petOwner = TargetFinder.GetPetOwner(petModel)
	local petManager = getPetManager()
	
	if petOwner and petManager and petManager.PlayerPets and petManager.PlayerPets[petOwner] then
		for _, pet in ipairs(petManager.PlayerPets[petOwner]) do
			if pet.model ~= petModel and pet.model and pet.model.Parent then
				local humanoid = pet.model:FindFirstChildOfClass("Humanoid")
				if humanoid and humanoid.Health > 0 then
					local distance = (petPosition - pet.model.PrimaryPart.Position).Magnitude
					if distance < nearestDistance then
						nearestDistance = distance
						nearestAlly = pet.model
					end
				end
			end
		end
	end
	
	return nearestAlly or petModel
end

function TargetFinder.FindLowestHPAlly(petModel, range)
	if not petModel or not petModel.PrimaryPart then
		return nil
	end
	
	local petPosition = petModel.PrimaryPart.Position
	local lowestAlly = nil
	local lowestHP = math.huge
	local maxDistance = range or math.huge
	
	local overlapParams = OverlapParams.new()
	overlapParams.FilterType = Enum.RaycastFilterType.Exclude
	overlapParams.FilterDescendantsInstances = {petModel}
	
	local parts = workspace:GetPartBoundsInRadius(petPosition, maxDistance, overlapParams)
	local seenModels = {}
	
	for _, part in ipairs(parts) do
		local model = part:FindFirstAncestorOfClass("Model")
		if model and model ~= petModel and not seenModels[model] then
			seenModels[model] = true
			local humanoid = model:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 and not TargetFinder.IsEnemy(petModel, model) then
				if humanoid.Health < lowestHP then
					lowestHP = humanoid.Health
					lowestAlly = model
				end
			end
		end
	end
	
	return lowestAlly
end

function TargetFinder.FindEnemiesInFront(petModel, maxRange, angle, isTowerCombat, towerFloorCenter, towerFloorSize)
	if not petModel or not petModel.PrimaryPart then
		return {}
	end
	
	local petPosition = petModel.PrimaryPart.Position
	local petCFrame = petModel.PrimaryPart.CFrame
	local forwardVector = petCFrame.LookVector
	
	local enemies = {}
	local searchRange = maxRange or 20
	local searchAngle = angle or 60
	
	local isThisEnemy = petModel:FindFirstChild("IsEnemy") ~= nil
	
	if isTowerCombat then
		local overlapParams = OverlapParams.new()
		overlapParams.FilterType = Enum.RaycastFilterType.Exclude
		overlapParams.FilterDescendantsInstances = {petModel}
		
		local parts = workspace:GetPartBoundsInRadius(petPosition, searchRange, overlapParams)
		local seen = {}
		
		for _, part in ipairs(parts) do
			local model = part:FindFirstAncestorOfClass("Model")
			if model and model ~= petModel and model.PrimaryPart and not seen[model] then
				seen[model] = true
				
				local humanoid = model:FindFirstChildOfClass("Humanoid")
				if humanoid and humanoid.Health > 0 then
					local isEnemy = false
					
					if isThisEnemy then
						local hasPetData = model:FindFirstChild("PetData")
						local hasIsEnemy = model:FindFirstChild("IsEnemy")
						isEnemy = hasPetData ~= nil and hasIsEnemy == nil
					else
						isEnemy = model:FindFirstChild("IsEnemy") ~= nil
					end
					
					if isEnemy then
						local enemyPos = model.PrimaryPart.Position
						local isWithinBounds = true
						
						if towerFloorCenter then
							local floorCenter = towerFloorCenter
							local toEnemy = enemyPos - floorCenter
							local horizontalDistance = Vector3.new(toEnemy.X, 0, toEnemy.Z).Magnitude
							local halfFloorSize = (towerFloorSize or 100) / 2
							if horizontalDistance > halfFloorSize + 10 then
								isWithinBounds = false
							end
						end
						
						if isWithinBounds then
							local toEnemy = (enemyPos - petPosition)
							local distance = toEnemy.Magnitude
							
							if distance <= searchRange then
								local direction = toEnemy.Unit
								local dot = forwardVector:Dot(direction)
								local angleRad = math.acos(math.clamp(dot, -1, 1))
								local angleDeg = math.deg(angleRad)
								
								if angleDeg <= searchAngle / 2 then
									table.insert(enemies, model)
								end
							end
						end
					end
				end
			end
		end
	else
		for _, obj in ipairs(workspace:GetChildren()) do
			if obj:IsA("Model") and obj ~= petModel then
				local humanoid = obj:FindFirstChildOfClass("Humanoid")
				if humanoid and humanoid.Health > 0 then
					if TargetFinder.IsEnemy(petModel, obj) then
						local enemyPos = obj.PrimaryPart and obj.PrimaryPart.Position
						if enemyPos then
							local toEnemy = (enemyPos - petPosition)
							local distance = toEnemy.Magnitude
							
							if distance <= searchRange then
								local direction = toEnemy.Unit
								local dot = forwardVector:Dot(direction)
								local angleRad = math.acos(math.clamp(dot, -1, 1))
								local angleDeg = math.deg(angleRad)
								
								if angleDeg <= searchAngle / 2 then
									table.insert(enemies, obj)
								end
							end
						end
					end
				end
			end
		end
	end
	
	return enemies
end

-- ============================================================================
-- PATHFINDING FUNCTIONS (using roguePathfinding)
-- ============================================================================

-- Compute a path from start to end position
-- Returns array of Vector3 waypoints, or nil if no path found
function TargetFinder.ComputePath(startPos, endPos)
	local pathfinder = getPathfinder()
	if not pathfinder then
		-- Fallback: return direct path if pathfinding unavailable
		return {startPos, endPos}
	end
	
	local path = pathfinder:ComputePath(startPos, endPos)
	if path and #path > 0 then
		return path
	end
	
	-- Fallback: return direct path
	return {startPos, endPos}
end

-- Get steering velocity for collision avoidance
-- currentPos: Vector3 - Current position
-- currentVel: Vector3 - Current velocity
-- targetPos: Vector3 - Target waypoint position
-- obstacles: table - Array of {Pos: Vector3, Vel: Vector3, Radius: number}
-- Returns: Vector3 - Safe velocity vector
function TargetFinder.GetSteeringVelocity(currentPos, currentVel, targetPos, obstacles)
	local pathfinder = getPathfinder()
	if not pathfinder then
		-- Fallback: direct movement
		return (targetPos - currentPos).Unit * 16
	end
	
	obstacles = obstacles or {}
	return pathfinder:GetSteeringVelocity(currentPos, currentVel, targetPos, obstacles)
end

-- Compute path and return waypoints for movement
-- This is the main function to use for pet movement
function TargetFinder.GetPathWaypoints(startPos, endPos, maxWaypoints)
	maxWaypoints = maxWaypoints or 50 -- Limit waypoints to prevent excessive path complexity
	
	local path = TargetFinder.ComputePath(startPos, endPos)
	if not path or #path == 0 then
		return {endPos} -- Fallback to direct target
	end
	
	-- Simplify path if too many waypoints
	if #path > maxWaypoints then
		local simplified = {}
		local step = math.ceil(#path / maxWaypoints)
		for i = 1, #path, step do
			table.insert(simplified, path[i])
		end
		-- Always include the final waypoint
		if simplified[#simplified] ~= path[#path] then
			table.insert(simplified, path[#path])
		end
		return simplified
	end
	
	return path
end

return TargetFinder

