-- AIController.lua
-- AI State Machine for pet behaviors

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local TargetFinder = require(Modules:WaitForChild("TargetFinder"))
local StatCalculator = require(Modules:WaitForChild("StatCalculator"))
local PetData = require(Modules:WaitForChild("PetData"))
local VFXManager = require(Modules:WaitForChild("VFXManager"))

-- Lazy-load modules to avoid circular dependencies
local BarnSkillSystem = nil
local PetManager = nil

local function getBarnSkillSystem()
	if not BarnSkillSystem then
		BarnSkillSystem = require(ServerScriptService:WaitForChild("BarnSkillSystem"))
	end
	return BarnSkillSystem
end

local function getPetManager()
	if not PetManager then
		PetManager = require(ServerScriptService:WaitForChild("PetManager"))
	end
	return PetManager
end

local AIController = {}

-- Calculate movement speed from SPD stat using logarithmic scaling
-- Base: 8 at SPD=8, capped at 64 at SPD=999999999999999999999
function AIController.CalculateWalkSpeed(spd)
	spd = spd or 8
	
	-- If SPD is less than base, use linear scaling down to minimum of 4
	if spd < 8 then
		return math.max(4, spd)
	end
	
	-- Logarithmic scaling from 8 to 64
	-- Use a more reasonable maxSPD for the logarithmic curve to make scaling more meaningful
	-- The curve should reach near maxSpeed (64) at a reasonable SPD value, then cap
	local minSPD = 8
	local effectiveMaxSPD = 10000 -- Reasonable max for logarithmic curve (reaches ~64 speed)
	local absoluteMaxSPD = 1e18 -- Absolute cap (using scientific notation to avoid precision warning)
	local minSpeed = 8
	local maxSpeed = 64
	
	-- Clamp SPD to valid range
	spd = math.max(minSPD, math.min(absoluteMaxSPD, spd))
	
	-- Normal logarithmic scaling using effectiveMaxSPD for the curve
	-- This makes the scaling more meaningful - SPD values from 8 to 10000 map to speeds 8 to 64
	local speed = minSpeed + (maxSpeed - minSpeed) * (math.log(spd / minSPD) / math.log(effectiveMaxSPD / minSPD))
	
	-- Clamp result to ensure it's between minSpeed and maxSpeed
	return math.max(minSpeed, math.min(maxSpeed, speed))
end
-- AI States
AIController.State = {
	IDLE = "Idle",
	ROAMING = "Roaming",
	CHASING = "Chasing",
	ATTACKING = "Attacking",
	STUNNED = "Stunned",
	DIGGING = "Digging",
	DEAD = "Dead"
}

-- Create AI controller for a pet
-- attackData: { attackType, attackPattern, attackRange, isTowerCombat } from pet definition
-- petData: pet instance data (optional, for barn skills)
function AIController.Create(petModel, stats, boundaries, attackData, petData)
	local controller = {}

	-- Properties
	controller.pet = petModel
	controller.humanoid = petModel:FindFirstChildOfClass("Humanoid")
	controller.stats = stats or {}
	controller.boundaries = boundaries or nil -- Region3 or table of positions
	controller.currentState = AIController.State.IDLE
	controller.target = nil
	controller.path = nil
	-- Pathfinding is now handled by TargetFinder
	controller.petData = petData -- Store pet data for barn skills

	-- Combat properties
	controller.attackType = attackData and attackData.attackType or "Melee"
	controller.attackPattern = attackData and attackData.attackPattern or "Single"
	controller.attackRange = attackData and attackData.attackRange or 5
	controller.baseAttackCooldown = attackData and attackData.baseAttackCooldown or 1.5 -- seconds between attacks (species constant, modifiable by buffs)
	controller.comfortableRange = controller.attackRange * 0.9 -- Stop moving when within 90% of max range
	controller.isTowerCombat = attackData and attackData.isTowerCombat or false -- Flag for tower combat mode
	controller.towerSearchRange = 70 -- Larger search range for tower combat (covers most of 100x100 floor)
	controller.towerFloorCenter = attackData and attackData.towerFloorCenter or nil -- Floor center position for limiting search
	controller.towerFloorSize = attackData and attackData.towerFloorSize or 100 -- Floor size for boundary checking

	-- State timers
	controller.stateTimer = 0
	controller.attackCooldown = 0
	controller.stunTimer = 0
	controller.attackBackswing = 0 -- Attack backswing timer (prevents movement during attack animation)
	controller.combatReady = 0 -- Countdown timer before combat starts (3 seconds for tower combat)
	
	-- Set combat ready timer for tower combat
	if controller.isTowerCombat then
		controller.combatReady = 3.0 -- 3 second countdown
	end
	
	-- Roaming
	controller.roamTarget = nil
	controller.roamTimer = 0
	controller.isMovingToTarget = false
	controller.lastRoamTime = 0
	controller.roamInterval = math.random(4, 8) -- Randomized seconds between roaming
	controller.lastIdleCheck = 0
	controller.idleCheckInterval = math.random(1, 3) -- Randomized idle check interval when idle
	
	-- Digging (for equipment)
	controller.digTimer = 0
	controller.digCooldown = math.random(8, 14) -- Randomized seconds between dig attempts
	controller.diggingDuration = 4.0 -- Make digging animation attempts longer / more visible
	controller.diggingTimeLeft = 0
	
	-- Barn skills
	controller.barnSkillCooldown = 0 -- Cooldown timer for barn skill
	controller.barnSkillActive = nil -- Active skill state
	controller.lastDecisionTime = 0 -- Track when last decision was made
	
	-- Direct task system (for barn skills to override AI behavior)
	controller.directTask = nil -- {type, targetPosition, onComplete, startTime, duration, speedMultiplier, checkPosition}
	controller.directTaskActive = false
	controller.originalWalkSpeed = nil -- Store original speed for speed multipliers
	
	-- Pathfinding state (simplified approach like reference script)
	controller.isFollowingPath = false
	controller.lastPathUpdate = 0
	controller.pathUpdateInterval = 1.5 -- Update path every 1.5 seconds (like reference)
	controller.lastMoveToUpdate = 0 -- Track when we last called MoveTo (throttle for moving targets)
	controller.moveToUpdateInterval = 0.1 -- Update MoveTo target every 0.1 seconds for moving targets (reduced from 0.3 for better responsiveness)

	-- Initialize
	if controller.humanoid then
		-- Calculate walk speed using logarithmic formula
		local spd = controller.stats.SPD or 8
		local baseSpeed = AIController.CalculateWalkSpeed(spd)
		controller.humanoid.WalkSpeed = baseSpeed
	end

	-- State update function
	function controller:Update(deltaTime)
		if self.currentState == AIController.State.DEAD then
			return
		end

		-- Update timers
		self.stateTimer = self.stateTimer + deltaTime
		self.attackCooldown = math.max(0, self.attackCooldown - deltaTime)
		self.stunTimer = math.max(0, self.stunTimer - deltaTime)
		self.digTimer = self.digTimer + deltaTime
		self.attackBackswing = math.max(0, self.attackBackswing - deltaTime)
		self.combatReady = math.max(0, self.combatReady - deltaTime)
		
		-- Update barn skill cooldown and effects (only in barn, not tower combat)
		if not self.isTowerCombat then
			local barnSkillSystem = getBarnSkillSystem()
			if barnSkillSystem then
				barnSkillSystem.UpdateCooldown(self, deltaTime)
			end
			
			-- Update active skill effects
			if self.petData and self.barnSkillActive then
				-- Get all player pets for skills that affect others
				local allPlayerPets = nil
				local player = nil
				if self.pet then
					-- Find player who owns this pet
					local petManager = getPetManager()
					if petManager then
						for plr, pets in pairs(petManager.PlayerPets) do
							for _, petInfo in ipairs(pets) do
								if petInfo.controller == self then
									player = plr
									allPlayerPets = pets
									break
								end
							end
							if player then break end
						end
					end
				end
				
				local barnSkillSystem = getBarnSkillSystem()
				if barnSkillSystem then
					barnSkillSystem.UpdateSkill(self.pet, self.petData, self, deltaTime, allPlayerPets, player)
				end
			end
		end

		-- In tower combat, continuously enforce movement speed based on current SPD
		-- Always set it to ensure it's correct (in case something else modified it)
		if self.isTowerCombat and self.humanoid then
			-- CRITICAL: Ensure stats exist and have SPD
			if not self.stats or not self.stats.SPD then
				-- Stats not set correctly - this should not happen but handle gracefully
				warn("AIController: Missing stats.SPD for pet in tower combat - pet: " .. (self.pet and self.pet.Name or "unknown"))
				-- Don't set speed if stats are invalid - let the safeguard in TowerSystem handle it
			else
				local spd = self.stats.SPD
				local desiredSpeed = AIController.CalculateWalkSpeed(spd)
				-- Always set speed (don't check threshold) to ensure it's correct
				self.humanoid.WalkSpeed = desiredSpeed
			end
		end

		-- Auto-transition to DEAD when humanoid reaches 0 HP
		if self.humanoid and self.humanoid.Health <= 0 and self.currentState ~= AIController.State.DEAD then
			self:Die()
			return
		end
		
		-- Update state indicator to show countdown if not ready
		if self.isTowerCombat and self.combatReady > 0 then
			self:UpdateStateIndicator("READY: " .. math.ceil(self.combatReady))
		end

		-- Enforce floor boundaries in tower combat (prevent pets from leaving floor)
		-- Only teleport if significantly out of bounds to avoid interfering with movement
		if self.isTowerCombat and self.pet and self.pet.PrimaryPart then
			local currentPos = self.pet.PrimaryPart.Position
			local clampedPos = self:ClampToFloorBounds(currentPos)
			
			-- Only teleport if significantly out of bounds (15+ studs) to prevent clamp spam
			if (currentPos - clampedPos).Magnitude > 15 then
				self.pet.PrimaryPart.CFrame = CFrame.new(clampedPos)
				-- Stop movement to prevent immediate re-exit
				if self.humanoid then
					self.humanoid:MoveTo(clampedPos)
				end
			end
		end
		
		-- Enforce barn boundaries (prevent pets from leaving barn slot or falling below map)
		-- Clamp more aggressively to keep pets within 150x150 area
		if not self.isTowerCombat and self.boundaries and self.pet and self.pet.PrimaryPart then
			local currentPos = self.pet.PrimaryPart.Position
			local clampedPos = self:ClampToBarnBounds(currentPos)
			
			-- Teleport if out of bounds (more aggressive threshold to prevent going past barriers)
			if (currentPos - clampedPos).Magnitude > 0.5 then
				self.pet.PrimaryPart.CFrame = CFrame.new(clampedPos)
				-- Stop movement to prevent immediate re-exit
				if self.humanoid then
					self.humanoid:MoveTo(clampedPos)
				end
			end
		end
		

		-- Check for direct task (overrides normal AI behavior)
		-- However, if pet is digging, we still need to update the digging state
		if self.directTaskActive and self.directTask then
			-- If pet is digging, update digging state first (for animation)
			if self.currentState == AIController.State.DIGGING then
				self:UpdateDigging(deltaTime)
			end
			-- Then update direct task (which will check if digging is complete)
			self:UpdateDirectTask(deltaTime)
		else
			-- State machine
			if self.currentState == AIController.State.IDLE then
				self:UpdateIdle(deltaTime)
			elseif self.currentState == AIController.State.ROAMING then
				self:UpdateRoaming(deltaTime)
			elseif self.currentState == AIController.State.CHASING then
				self:UpdateChasing(deltaTime)
			elseif self.currentState == AIController.State.ATTACKING then
				self:UpdateAttacking(deltaTime)
			elseif self.currentState == AIController.State.STUNNED then
				self:UpdateStunned(deltaTime)
			elseif self.currentState == AIController.State.DIGGING then
				self:UpdateDigging(deltaTime)
			end
		end
	end

	-- Idle state
	function controller:UpdateIdle(deltaTime)
		local now = tick()
		
		-- In tower combat, wait for countdown before searching for targets
		if self.isTowerCombat then
			-- Wait for combat ready countdown
			if self.combatReady > 0 then
				-- Not ready yet - stay idle and don't search for targets
				return
			end

			-- Countdown finished: ensure state label no longer shows READY
			self:UpdateStateIndicator(AIController.State.IDLE)
			
			-- Countdown finished - now search for targets
			local foundTarget = self:FindTarget()
			if foundTarget then
				self.target = foundTarget
				self:ChangeState(AIController.State.CHASING)
				return
			end
			-- If no target found but in tower combat, stay in IDLE but keep searching
			-- Don't transition to ROAMING or DIGGING
			return
		end
		
		-- Normal behavior (barn/outside tower)
		-- Note: Hypnotized pets are now handled by direct task system, so we don't need special handling here
		
		-- Check for targets periodically
		-- Apply Hyper skill decision speed multiplier if active
		local checkInterval = self.idleCheckInterval
		if self.hyperDecisionMultiplier then
			checkInterval = checkInterval * self.hyperDecisionMultiplier
		end
		
		if now - self.lastIdleCheck >= checkInterval then
			self.lastIdleCheck = now
			
			local foundTarget = self:FindTarget()
			if foundTarget then
				self.target = foundTarget
				self:ChangeState(AIController.State.CHASING)
				return
			end
			
			-- Chance to start roaming (every idle check, not every frame)
			if math.random() < 0.3 then -- 30% chance when idle check triggers
				self:ChangeState(AIController.State.ROAMING)
				return
			end
		end
		
		-- Chance to attempt a dig action (based on WIS stat)
		-- Apply Hyper skill dig chance multiplier if active
		if self.digTimer >= self.digCooldown then
			local wis = self.stats.WIS or 5
			-- Higher WIS = more likely to try digging, but always some randomness
			local digChance = math.clamp(wis / 100, 0.05, 0.9)
			
			-- Apply Hyper skill multiplier
			if self.hyperDigChanceMultiplier then
				digChance = math.min(0.95, digChance * self.hyperDigChanceMultiplier)
			end
			
			if math.random() < digChance then
				self:AttemptDig()
				-- Randomize next dig cooldown window
				self.digCooldown = math.random(8, 14)
				self.digTimer = 0
			else
				-- Skip this window, try again after another randomized cooldown
				self.digCooldown = math.random(8, 14)
				self.digTimer = 0
			end
		end
	end

	-- Roaming state
	function controller:UpdateRoaming(deltaTime)
		-- Direct task system handles overrides (pack hunt, etc.), so normal roaming behavior continues
		
		-- In tower combat, never roam - wait for countdown then search for targets
		if self.isTowerCombat then
			-- Wait for combat ready countdown
			if self.combatReady > 0 then
				-- Not ready yet - go back to idle
				self:ChangeState(AIController.State.IDLE)
				return
			end
			
			-- Countdown finished - now search for targets
			local foundTarget = self:FindTarget()
			if foundTarget then
				self.target = foundTarget
				self:ChangeState(AIController.State.CHASING)
			else
				-- No target but in combat - go back to idle (which will keep searching)
				self:ChangeState(AIController.State.IDLE)
			end
			return
		end
		
		local now = tick()
		
		-- Check for targets periodically
		-- Apply Hyper skill decision speed multiplier if active
		local checkInterval = self.idleCheckInterval
		if self.hyperDecisionMultiplier then
			checkInterval = checkInterval * self.hyperDecisionMultiplier
		end
		
		if now - self.lastIdleCheck >= checkInterval then
			self.lastIdleCheck = now
			local foundTarget = self:FindTarget()
			if foundTarget then
				self.target = foundTarget
				self:ChangeState(AIController.State.CHASING)
				return
			end
		end
		
		-- Set new roam target only if enough time has passed and not already moving
		if not self.isMovingToTarget and (now - self.lastRoamTime >= self.roamInterval) then
			self.lastRoamTime = now
			self:SetRandomRoamTarget()
			
			if self.roamTarget and self.humanoid and self.pet and self.pet.PrimaryPart then
				self.isMovingToTarget = true
				
				-- Use pathfinding for roaming (simplified like reference script)
				if not self.isFollowingPath then
					self:MoveToWithPathfinding(self.roamTarget)
				end
				
				-- Wait for move to finish or timeout
				task.spawn(function()
					local startTime = tick()
					while self.isMovingToTarget and (tick() - startTime < 5) do
						if not self.pet or not self.pet.PrimaryPart then
							break
						end
						local distance = (self.pet.PrimaryPart.Position - self.roamTarget).Magnitude
						if distance < 5 then
							break
						end
						task.wait(0.2)
					end
					self.isMovingToTarget = false
				end)
			end
		end
		
		-- Return to idle after roaming for a while
		if self.stateTimer > 8 then
			self:ChangeState(AIController.State.IDLE)
		end
	end

	-- Chasing state
	function controller:UpdateChasing(deltaTime)
		-- In tower combat, check if combat is ready
		if self.isTowerCombat and self.combatReady > 0 then
			-- Not ready yet - go back to idle
			self.target = nil
			self:ChangeState(AIController.State.IDLE)
			return
		end
		
		if not self.target or not self.target.Parent then
			self.target = nil
			self.isFollowingPath = false -- Clear path when target is lost
			self:ChangeState(AIController.State.IDLE)
			return
		end

		local distance = (self.pet.PrimaryPart.Position - self.target.PrimaryPart.Position).Magnitude
		
		-- Check if in attack range
		if distance <= self.attackRange then
			self.isFollowingPath = false -- Clear path when attacking
			self:ChangeState(AIController.State.ATTACKING)
			return
		end

		-- For ranged pets, stop moving when within comfortable range and transition to attacking
		-- For melee pets, always move closer
		if self.attackType == "Ranged" and distance <= self.comfortableRange then
			-- Ranged pet is in comfortable range, stop moving and attack
			self.isFollowingPath = false -- Clear path
			if self.humanoid then
				self.humanoid:MoveTo(self.pet.PrimaryPart.Position) -- Stop movement
			end
			-- Check if we can attack from this distance
			if distance <= self.attackRange then
				self:ChangeState(AIController.State.ATTACKING)
			end
		else
			-- Move towards target (melee or ranged not yet in range)
			-- Face target while chasing
			if self.pet.PrimaryPart and self.target.PrimaryPart then
				local direction = (self.target.PrimaryPart.Position - self.pet.PrimaryPart.Position)
				direction = Vector3.new(direction.X, 0, direction.Z).Unit -- Ignore Y component
				if direction.Magnitude > 0 then
					self.pet.PrimaryPart.CFrame = CFrame.lookAt(self.pet.PrimaryPart.Position, self.pet.PrimaryPart.Position + direction)
				end
			end
			
			if self.humanoid then
				local targetPosition = nil
				
				-- For ranged, move to comfortable range, not directly to target
				if self.attackType == "Ranged" then
					local direction = (self.target.PrimaryPart.Position - self.pet.PrimaryPart.Position).Unit
					targetPosition = self.target.PrimaryPart.Position - (direction * self.comfortableRange)
				else
					-- Melee: move directly to target
					targetPosition = self.target.PrimaryPart.Position
				end
				
				-- Clamp target position to floor bounds in tower combat
				if self.isTowerCombat then
					targetPosition = self:ClampToFloorBounds(targetPosition)
				end
				
				local now = tick()
				local distance = (self.pet.PrimaryPart.Position - targetPosition).Magnitude
				
				-- For tower combat with moving targets, use direct movement for short distances
				-- and throttle MoveTo updates to avoid constant recalculation
				if self.isTowerCombat and distance < 30 then
					-- Short distance: use direct movement, but throttle updates
					if now - self.lastMoveToUpdate >= self.moveToUpdateInterval then
						self.lastMoveToUpdate = now
						self.humanoid:MoveTo(targetPosition)
						self.isFollowingPath = false -- Clear path when using direct movement
					end
				else
					-- Longer distance: use pathfinding (update path periodically like reference script)
					if not self.isFollowingPath and (now - self.lastPathUpdate >= self.pathUpdateInterval) then
						self.lastPathUpdate = now
						self:MoveToWithPathfinding(targetPosition)
					end
				end
			end
		end
	end

	-- Helper function to clamp position within tower floor bounds
	function controller:ClampToFloorBounds(position)
		if not self.isTowerCombat or not self.towerFloorCenter or not self.towerFloorSize then
			return position -- No bounds in non-tower combat
		end
		
		local floorCenter = self.towerFloorCenter
		local halfSize = (self.towerFloorSize or 100) / 2
		local margin = 1 -- Keep pets 1 stud away from edge (reduced from 5 to allow more movement)
		local maxDistance = halfSize - margin
		
		-- Calculate horizontal distance from center (ignore Y)
		local toPosition = position - floorCenter
		local horizontalOffset = Vector3.new(toPosition.X, 0, toPosition.Z)
		local horizontalDistance = horizontalOffset.Magnitude
		
		-- If outside bounds, clamp to edge
		if horizontalDistance > maxDistance then
			local clampedOffset = horizontalOffset.Unit * maxDistance
			-- Only adjust Y if pet is falling below floor (don't clamp upward movement)
			local clampedY = position.Y
			if position.Y < floorCenter.Y - 5 then
				clampedY = floorCenter.Y
			end
			return Vector3.new(
				floorCenter.X + clampedOffset.X,
				clampedY,
				floorCenter.Z + clampedOffset.Z
			)
		end
		
		-- Within horizontal bounds - only adjust Y if pet is falling below floor
		local clampedY = position.Y
		if position.Y < floorCenter.Y - 5 then
			clampedY = floorCenter.Y
		end
		return Vector3.new(position.X, clampedY, position.Z)
	end
	
	-- Helper function to clamp position within barn slot bounds
	-- Enforces a 150x150 area centered on the floor center
	function controller:ClampToBarnBounds(position)
		if not self.boundaries or not self.boundaries.minX or not self.boundaries.maxX or 
		   not self.boundaries.minZ or not self.boundaries.maxZ then
			-- No boundaries defined, but still prevent falling below map and limit jump height
			if position.Y < -10 then
				return Vector3.new(position.X, 5, position.Z) -- Teleport above ground
			end
			-- Limit Y height to prevent pets from jumping too high (max 10 studs above ground)
			local maxY = 10
			local clampedY = math.max(0.5, math.min(position.Y, maxY))
			return Vector3.new(position.X, clampedY, position.Z)
		end
		
		-- Calculate center of the boundaries
		local centerX = (self.boundaries.minX + self.boundaries.maxX) / 2
		local centerZ = (self.boundaries.minZ + self.boundaries.maxZ) / 2
		local center = Vector3.new(centerX, position.Y, centerZ)
		
		-- Enforce 150x150 area centered on the floor center
		local maxDistance = 75 -- 150 / 2 = 75 studs from center
		
		-- Calculate horizontal offset from center
		local horizontalOffset = Vector3.new(position.X - centerX, 0, position.Z - centerZ)
		local horizontalDistance = horizontalOffset.Magnitude
		
		-- If outside 150x150 bounds, clamp to edge
		if horizontalDistance > maxDistance then
			local clampedOffset = horizontalOffset.Unit * maxDistance
			local clampedX = centerX + clampedOffset.X
			local clampedZ = centerZ + clampedOffset.Z
			
			-- Prevent falling below map and limit jump height
			local maxY = 10 -- Maximum height above ground
			local clampedY = math.max(0.5, math.min(position.Y, maxY))
			
			return Vector3.new(clampedX, clampedY, clampedZ)
		end
		
		-- Within bounds, but still limit Y height
		local maxY = 10 -- Maximum height above ground
		local clampedY = math.max(0.5, math.min(position.Y, maxY))
		
		return Vector3.new(position.X, clampedY, position.Z)
	end

	-- Attacking state
	function controller:UpdateAttacking(deltaTime)
		-- In tower combat, check if combat is ready
		if self.isTowerCombat and self.combatReady > 0 then
			-- Not ready yet - go back to idle
			self.target = nil
			self:ChangeState(AIController.State.IDLE)
			return
		end
		
		-- Validate target existence & health
		if not self.target or not self.target.Parent then
			self.target = nil
			self:ChangeState(AIController.State.IDLE)
			return
		end
		local targetHumanoid = self.target:FindFirstChildOfClass("Humanoid")
		if not targetHumanoid or targetHumanoid.Health <= 0 then
			self.target = nil
			self:ChangeState(AIController.State.IDLE)
			return
		end

		-- Check if still in range
		local distance = (self.pet.PrimaryPart.Position - self.target.PrimaryPart.Position).Magnitude
		if distance > self.attackRange then
			self:ChangeState(AIController.State.CHASING)
			return
		end

		-- Face target
		if self.pet.PrimaryPart and self.target.PrimaryPart then
			local direction = (self.target.PrimaryPart.Position - self.pet.PrimaryPart.Position)
			direction = Vector3.new(direction.X, 0, direction.Z).Unit -- Ignore Y component
			if direction.Magnitude > 0 then
				self.pet.PrimaryPart.CFrame = CFrame.lookAt(self.pet.PrimaryPart.Position, self.pet.PrimaryPart.Position + direction)
			end
		end
		
		-- Movement during attack: stand ground while in range (no kiting)
		if self.humanoid then
			-- Always stop at current position once in range, regardless of attack type
			self.humanoid:MoveTo(self.pet.PrimaryPart.Position)
		end

		-- Attack if cooldown is ready
		if self.attackCooldown <= 0 then
			self:PerformAttack()

			-- Attack speed is now a species constant (baseAttackCooldown), only modified by buffs.
			local base = self.baseAttackCooldown or 1.5
			local cooldown = base

			self.attackCooldown = cooldown
			
			-- Set attack backswing as a fraction of cooldown (e.g., 20% of total time)
			self.attackBackswing = cooldown * 0.2
		end
	end

	-- Stunned state
	function controller:UpdateStunned(deltaTime)
		if self.stunTimer <= 0 then
			self:ChangeState(AIController.State.IDLE)
		end
	end
	
	-- Digging state
	function controller:UpdateDigging(deltaTime)
		self.diggingTimeLeft = self.diggingTimeLeft - deltaTime
		
		if self.diggingTimeLeft > 0 then
			-- Exaggerated digging "animation": bob up/down and jitter slightly
			if self.pet and self.pet.PrimaryPart and self.humanoid then
				local root = self.pet.PrimaryPart
				local t = tick()
				local bobOffsetY = math.sin(t * 7) * 0.45
				local swayX = math.sin(t * 3) * 0.25
				local swayZ = math.cos(t * 3) * 0.25
				local targetPos = root.Position + Vector3.new(swayX, bobOffsetY, swayZ)
				self.humanoid:MoveTo(targetPos)
			end
			return
		end
		
		-- Digging complete, return to idle
		self:ChangeState(AIController.State.IDLE)
		
		-- Remove digging particles if they exist
		if self.pet and self.pet.PrimaryPart then
			local particles = self.pet.PrimaryPart:FindFirstChild("DiggingParticles")
			if particles then
				particles.Enabled = false
				game:GetService("Debris"):AddItem(particles, 1)
			end
		end
	end

	-- Helper function to move to position using roguePathfinding via TargetFinder
	function controller:MoveToWithPathfinding(targetPosition)
		if not self.pet or not self.pet.PrimaryPart or not self.humanoid then
			return
		end
		
		local startPosition = self.pet.PrimaryPart.Position
		local distance = (startPosition - targetPosition).Magnitude
		
		-- For short distances, use direct movement (pathfinding not needed)
		-- Increased threshold to 30 studs to avoid unnecessary pathfinding for short moves
		if distance < 30 then
			self.humanoid:MoveTo(targetPosition)
			return
		end
		
		-- Use TargetFinder to compute path using roguePathfinding
		local waypoints = TargetFinder.GetPathWaypoints(startPosition, targetPosition, 10) -- Reduced max waypoints for smoother movement
		
		-- If pathfinding failed or returned only start/end, use direct movement
		if not waypoints or #waypoints <= 2 then
			-- Check if it's just start and end (pathfinding likely failed)
			if waypoints and #waypoints == 2 then
				local wp1 = waypoints[1]
				local wp2 = waypoints[2]
				local dist1 = (startPosition - wp1).Magnitude
				local dist2 = (targetPosition - wp2).Magnitude
				-- If waypoints match start/end closely, pathfinding probably failed
				if dist1 < 1 and dist2 < 1 then
					self.humanoid:MoveTo(targetPosition)
					self.isFollowingPath = false
					return
				end
			else
				-- No waypoints or only one - use direct movement
				self.humanoid:MoveTo(targetPosition)
				self.isFollowingPath = false
				return
			end
		end
		
		-- Follow path asynchronously with improved waypoint following
		self.isFollowingPath = true
		task.spawn(function()
			local lastPosition = startPosition
			for i, waypointPos in ipairs(waypoints) do
				if not self.pet or not self.pet.Parent or not self.humanoid then
					break
				end
				
				-- Skip waypoints that are too close to current position
				local currentPos = self.pet.PrimaryPart.Position
				local distanceToWaypoint = (currentPos - waypointPos).Magnitude
				if distanceToWaypoint < 3 then
					-- Already at or past this waypoint, skip to next
					continue
				end
				
				-- Move to waypoint
				self.humanoid:MoveTo(waypointPos)
				
				-- Wait for arrival with improved logic - don't wait too long
				local arrived = false
				local startTime = tick()
				local lastDistance = distanceToWaypoint
				local stuckCount = 0
				
				while tick() - startTime < 2 do -- Reduced timeout to 2 seconds
					task.wait(0.1)
					if not self.pet or not self.pet.PrimaryPart then
						break
					end
					
					currentPos = self.pet.PrimaryPart.Position
					distanceToWaypoint = (currentPos - waypointPos).Magnitude
					
					-- Check if arrived
					if distanceToWaypoint < 8 then -- Increased arrival threshold for smoother movement
						arrived = true
						break
					end
					
					-- Check if we're making progress (not stuck)
					if distanceToWaypoint >= lastDistance - 0.5 then
						stuckCount = stuckCount + 1
						if stuckCount > 5 then -- Stuck for 0.5 seconds
							-- Skip this waypoint and move to next
							break
						end
					else
						stuckCount = 0
					end
					
					lastDistance = distanceToWaypoint
					
					-- If we're past the waypoint (overshot), consider it arrived
					if i < #waypoints then
						local nextWaypoint = waypoints[i + 1]
						local toNext = (nextWaypoint - currentPos)
						local toWaypoint = (waypointPos - currentPos)
						if toNext.Magnitude < toWaypoint.Magnitude then
							-- We're closer to next waypoint, skip this one
							arrived = true
							break
						end
					end
				end
				
				-- Always continue to next waypoint (don't stop if we didn't arrive)
				-- The pathfinding will guide us close enough
			end
			self.isFollowingPath = false
		end)
	end
	
	-- Update state indicator UI (moved from PetManager)
	function controller:UpdateStateIndicator(state)
		if not self.pet or not self.pet.PrimaryPart then
			return
		end
		
		local healthBar = self.pet.PrimaryPart:FindFirstChild("HealthBar")
		if healthBar then
			local stateLabel = healthBar:FindFirstChild("StateLabel")
			if stateLabel then
				stateLabel.Text = state or "IDLE"
				
				-- Color code states
				local stateColors = {
					IDLE = Color3.new(0.7, 0.7, 0.7),
					ROAMING = Color3.new(0.5, 0.8, 1),
					CHASING = Color3.new(1, 0.8, 0),
					ATTACKING = Color3.new(1, 0, 0),
					STUNNED = Color3.new(0.5, 0, 0.5),
					DIGGING = Color3.new(0.6, 0.4, 0.2),
					DEAD = Color3.new(0.3, 0.3, 0.3)
				}
				stateLabel.TextColor3 = stateColors[state] or Color3.new(1, 1, 1)
			end
		end
	end
	
	-- Helper function to check if target is an enemy (moved from PetManager)
	function controller:IsEnemy(target)
		if not target or not target.Parent then
			return false
		end
		
		-- Check if target has IsEnemy marker (tower enemies)
		if target:FindFirstChild("IsEnemy") then
			-- This pet is a player pet, so IsEnemy-marked models are enemies
			if not self.pet:FindFirstChild("IsEnemy") then
				return true
			end
		end
		
		-- Check if this pet is an enemy (has IsEnemy marker)
		local isThisEnemy = self.pet:FindFirstChild("IsEnemy") ~= nil
		
		if isThisEnemy then
			-- This pet is an enemy, so target player pets (have PetData but no IsEnemy)
			local hasPetData = target:FindFirstChild("PetData")
			local hasIsEnemy = target:FindFirstChild("IsEnemy")
			return hasPetData ~= nil and hasIsEnemy == nil
		else
			-- This pet is a player pet, so target enemies (have IsEnemy marker)
			return target:FindFirstChild("IsEnemy") ~= nil
		end
	end
	
	-- Helper functions
	function controller:ChangeState(newState)
		local oldState = self.currentState
		self.currentState = newState
		self.stateTimer = 0
		self.isMovingToTarget = false
		
		-- Clear pathfinding on state change
		self.isFollowingPath = false
		
		-- Stop movement on state change
		if self.humanoid and self.pet and self.pet.PrimaryPart then
			self.humanoid:MoveTo(self.pet.PrimaryPart.Position)
		end
		
		-- Update state indicator (now handled internally)
		self:UpdateStateIndicator(newState)
		
		-- Try to activate barn skill after decision making (8% chance)
		-- Only trigger on actual state changes (not same state) and only in barn
		if not self.isTowerCombat and oldState ~= newState and newState ~= AIController.State.DEAD then
			-- Check if enough time has passed since last decision (prevent spam)
			local now = tick()
			if now - self.lastDecisionTime > 1.0 then -- At least 1 second between decision checks
				self.lastDecisionTime = now
				
				-- Try to activate barn skill
				if self.petData then
					local barnSkillSystem = getBarnSkillSystem()
					local petManager = getPetManager()
					
					if barnSkillSystem and petManager then
						-- Get all player pets for skills that affect others
						local allPlayerPets = nil
						local player = nil
						if self.pet then
							for plr, pets in pairs(petManager.PlayerPets) do
								for _, petInfo in ipairs(pets) do
									if petInfo.controller == self then
										player = plr
										allPlayerPets = pets
										break
									end
								end
								if player then break end
							end
						end
						
						barnSkillSystem.TryActivateSkill(self.pet, self.petData, self, allPlayerPets, player)
					end
				end
			end
		end
	end

	function controller:FindTarget()
		-- Find nearest enemy within attack range
		if not self.pet or not self.pet.PrimaryPart then
			return nil
		end
		
		local petPosition = self.pet.PrimaryPart.Position
		
		-- Use larger search range in tower combat, otherwise use normal range
		local searchRange = self.attackRange * 1.5 -- Search slightly beyond attack range
		if self.isTowerCombat then
			-- In tower combat, allow searching essentially the whole floor.
			-- Use floor size if available; otherwise fall back to a generous radius.
			local floorSize = self.towerFloorSize or 100
			searchRange = floorSize * 2 -- cover entire floor plus some margin
		end
		
		-- Check if this pet is an enemy (has IsEnemy marker)
		local isThisEnemy = self.pet:FindFirstChild("IsEnemy") ~= nil
		
		local nearestEnemy = nil
		local nearestDistance = searchRange
		
		-- In tower combat, use GetPartBoundsInRadius for efficient spatial search
		-- This finds all parts within radius regardless of nesting depth
		if self.isTowerCombat then
			local overlapParams = OverlapParams.new()
			overlapParams.FilterType = Enum.RaycastFilterType.Exclude
			overlapParams.FilterDescendantsInstances = {self.pet}
			
			local parts = workspace:GetPartBoundsInRadius(petPosition, searchRange, overlapParams)
			local seen = {}
			
			for _, part in ipairs(parts) do
				local model = part:FindFirstAncestorOfClass("Model")
				-- Ensure model is valid, not the pet itself, has PrimaryPart, and we haven't seen it yet
				if model and model ~= self.pet and model.PrimaryPart and not seen[model] then
					seen[model] = true
					
					local humanoid = model:FindFirstChildOfClass("Humanoid")
					if humanoid and humanoid.Health > 0 then
						-- Check if it's an enemy
						local isEnemy = false
						
						if isThisEnemy then
							-- This pet is an enemy, so target player pets (have PetData but no IsEnemy)
							local hasPetData = model:FindFirstChild("PetData")
							local hasIsEnemy = model:FindFirstChild("IsEnemy")
							isEnemy = hasPetData ~= nil and hasIsEnemy == nil
						else
							-- This pet is a player pet, so target enemies (have IsEnemy marker)
							isEnemy = model:FindFirstChild("IsEnemy") ~= nil
						end
						
						if isEnemy and self:IsEnemy(model) then
							local enemyPos = model.PrimaryPart.Position
							-- Check if enemy is within floor bounds
							local isWithinBounds = true
							if self.towerFloorCenter then
								-- Calculate distance from floor center (ignore Y)
								local floorCenter = self.towerFloorCenter
								local toEnemy = enemyPos - floorCenter
								local horizontalDistance = Vector3.new(toEnemy.X, 0, toEnemy.Z).Magnitude
								
								-- Check if enemy is within floor bounds (floor is typically 100x100)
								local halfFloorSize = (self.towerFloorSize or 100) / 2
								if horizontalDistance > halfFloorSize + 10 then
									-- Enemy is outside floor bounds, skip it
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
			-- For non-tower combat (barn), use simple workspace iteration
			for _, obj in ipairs(workspace:GetChildren()) do
				if obj:IsA("Model") and obj ~= self.pet then
					local humanoid = obj:FindFirstChildOfClass("Humanoid")
					if humanoid and humanoid.Health > 0 then
						-- Check if it's an enemy
						local isEnemy = false
						
						if isThisEnemy then
							-- This pet is an enemy, so target player pets (have PetData but no IsEnemy)
							local hasPetData = obj:FindFirstChild("PetData")
							local hasIsEnemy = obj:FindFirstChild("IsEnemy")
							isEnemy = hasPetData ~= nil and hasIsEnemy == nil
						else
							-- This pet is a player pet, so target enemies (have IsEnemy marker)
							isEnemy = obj:FindFirstChild("IsEnemy") ~= nil
						end
						
						if isEnemy and self:IsEnemy(obj) then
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

	function controller:SetRandomRoamTarget()
		if not self.pet or not self.pet.PrimaryPart then
			-- Silently return - this is normal when pet is being destroyed
			self.roamTarget = nil
			return
		end
		
		local basePos = self.pet.PrimaryPart.Position
		
		if self.boundaries and self.boundaries.minX and self.boundaries.maxX and 
		   self.boundaries.minZ and self.boundaries.maxZ then
			-- Use boundaries if provided
			local centerX = (self.boundaries.minX + self.boundaries.maxX) / 2
			local centerZ = (self.boundaries.minZ + self.boundaries.maxZ) / 2
			local maxOffsetX = (self.boundaries.maxX - self.boundaries.minX) / 2 - 20
			local maxOffsetZ = (self.boundaries.maxZ - self.boundaries.minZ) / 2 - 20
			
			-- Generate random target within boundaries
			local targetX = centerX + math.random(-maxOffsetX, maxOffsetX)
			local targetZ = centerZ + math.random(-maxOffsetZ, maxOffsetZ)
			
			self.roamTarget = Vector3.new(targetX, basePos.Y, targetZ)
		else
			-- Default roam area around current position
			local offset = Vector3.new(
				math.random(-25, 25),
				0,
				math.random(-25, 25)
			)
			self.roamTarget = basePos + offset
		end
	end

	-- Find enemies in front (for AOE attacks)
	function controller:FindEnemiesInFront(maxRange, angle)
		if not self.pet or not self.pet.PrimaryPart or not self.target then
			return {}
		end
		
		local petPosition = self.pet.PrimaryPart.Position
		local petCFrame = self.pet.PrimaryPart.CFrame
		local forwardVector = petCFrame.LookVector
		
		local enemies = {}
		local searchRange = maxRange or self.attackRange
		-- Use larger search range in tower combat for AOE attacks
		if self.isTowerCombat and not maxRange then
			searchRange = self.towerSearchRange or 70
		end
		local searchAngle = angle or 60 -- 60 degree cone in front
		
		-- Check if this pet is an enemy (has IsEnemy marker)
		local isThisEnemy = self.pet:FindFirstChild("IsEnemy") ~= nil
		
		-- In tower combat, use GetPartBoundsInRadius for efficient spatial search
		if self.isTowerCombat then
			local overlapParams = OverlapParams.new()
			overlapParams.FilterType = Enum.RaycastFilterType.Exclude
			overlapParams.FilterDescendantsInstances = {self.pet}
			
			local parts = workspace:GetPartBoundsInRadius(petPosition, searchRange, overlapParams)
			local seen = {}
			
			for _, part in ipairs(parts) do
				local model = part:FindFirstAncestorOfClass("Model")
				-- Ensure model is valid, not the pet itself, has PrimaryPart, and we haven't seen it yet
				if model and model ~= self.pet and model.PrimaryPart and not seen[model] then
					seen[model] = true
					
					local humanoid = model:FindFirstChildOfClass("Humanoid")
					if humanoid and humanoid.Health > 0 then
						-- Check if it's an enemy
						local isEnemy = false
						
						if isThisEnemy then
							-- This pet is an enemy, so target player pets (have PetData but no IsEnemy)
							local hasPetData = model:FindFirstChild("PetData")
							local hasIsEnemy = model:FindFirstChild("IsEnemy")
							isEnemy = hasPetData ~= nil and hasIsEnemy == nil
						else
							-- This pet is a player pet, so target enemies (have IsEnemy marker)
							isEnemy = model:FindFirstChild("IsEnemy") ~= nil
						end
						
						if isEnemy and self:IsEnemy(model) then
							local enemyPos = model.PrimaryPart.Position
							-- Check if enemy is within floor bounds
							local isWithinBounds = true
							if self.towerFloorCenter then
								local floorCenter = self.towerFloorCenter
								local toEnemy = enemyPos - floorCenter
								local horizontalDistance = Vector3.new(toEnemy.X, 0, toEnemy.Z).Magnitude
								
								local halfFloorSize = (self.towerFloorSize or 100) / 2
								if horizontalDistance > halfFloorSize + 10 then
									-- Enemy is outside floor bounds, skip it
									isWithinBounds = false
								end
							end
							
							if isWithinBounds then
								local toEnemy = (enemyPos - petPosition)
								local distance = toEnemy.Magnitude
								
								if distance <= searchRange then
									-- Check if enemy is within angle cone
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
			-- For non-tower combat (barn), use simple workspace iteration
			for _, obj in ipairs(workspace:GetChildren()) do
				if obj:IsA("Model") and obj ~= self.pet then
					local humanoid = obj:FindFirstChildOfClass("Humanoid")
					if humanoid and humanoid.Health > 0 then
						-- Check if it's an enemy
						local isEnemy = false
						
						if isThisEnemy then
							-- This pet is an enemy, so target player pets (have PetData but no IsEnemy)
							local hasPetData = obj:FindFirstChild("PetData")
							local hasIsEnemy = obj:FindFirstChild("IsEnemy")
							isEnemy = hasPetData ~= nil and hasIsEnemy == nil
						else
							-- This pet is a player pet, so target enemies (have IsEnemy marker)
							isEnemy = obj:FindFirstChild("IsEnemy") ~= nil
						end
						
						if isEnemy and self:IsEnemy(obj) then
							local enemyPos = obj.PrimaryPart and obj.PrimaryPart.Position
							if enemyPos then
								local toEnemy = (enemyPos - petPosition)
								local distance = toEnemy.Magnitude
								
								if distance <= searchRange then
									-- Check if enemy is within angle cone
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

	-- Perform basic attack (moved from PetManager)
	function controller:PerformBasicAttack(target)
		if not self.pet or not target or not target.Parent then 
			return 
		end

		-- If Energy is full and the pet has a skill, use the skill instead of a basic attack
		local currentEnergy = self.pet:GetAttribute("Energy") or 0
		if currentEnergy >= 100 then
			-- Look up the pet's template by name (from PetData on the model)
			local petDataValue = self.pet:FindFirstChild("PetData")
			if petDataValue then
				local okDecode, decoded = pcall(function()
					return HttpService:JSONDecode(petDataValue.Value)
				end)
				if okDecode and decoded and decoded.name then
					local template = PetData.GetPetByName(decoded.name)
					if template and template.skill then
						local skillName = template.skill
						local skillLevel = 1
						-- Try to read per-pet skill level from petData
						if self.petData and self.petData.skillLevel then
							skillLevel = self.petData.skillLevel
						end

						-- Dainty Butterfly: let CastSkill pick the correct ally (lowest HP) instead of using attack target
						local explicitTarget = target
						if decoded.name == "Dainty Butterfly" and skillName == "Heal" then
							-- Pass nil so the ally targeting logic in CastSkill can choose a proper ally
							explicitTarget = nil
						end

						-- Use CastSkill from PetManager (still needs PlayerPets access for ally finding)
						local petManager = getPetManager()
						if petManager then
							local okCast = petManager.CastSkill(self.pet, skillName, skillLevel, explicitTarget)
							if okCast then
								self.pet:SetAttribute("Energy", math.max(0, currentEnergy - 100))
								return
							end
						end
					end
				end
			end
		end

		local humanoid = target:FindFirstChildOfClass("Humanoid")
		if not humanoid then 
			return 
		end
		
		-- Get attacker's ATK stat and build raw damage (ATK * multiplier)
		local atkStat = self.stats.ATK or 10
		local basicMultiplier = 1 -- basic attacks use 1x multiplier for now
		local damage = atkStat * basicMultiplier
		
		-- Get target's defense & SPD if available
		local targetData = target:FindFirstChild("PetData")
		local targetStats = {DEF = 10, SPD = 0} -- Defaults
		if targetData then
			local success, data = pcall(function()
				return HttpService:JSONDecode(targetData.Value)
			end)
			if success and data and data.stats then
				targetStats = data.stats
			end
		end
		
		-- Calculate final damage with defense
		local finalDamage = StatCalculator.CalculateDamage(damage, targetStats.DEF or 10)

		-- Critical hit check: WIS (caster) vs SPD (target)
		local casterWIS = self.stats.WIS or 0
		local targetSPDStat = targetStats.SPD or 0
		local critChance = 0
		if casterWIS > 0 or targetSPDStat > 0 then
			critChance = casterWIS / (casterWIS + targetSPDStat)
		end
		critChance = math.clamp(critChance, 0, 1)
		local isCrit = (math.random() < critChance)
		if isCrit then
			finalDamage = math.floor(finalDamage * 1.5) -- 50% more damage on crit
		end

		if finalDamage > 0 then
			humanoid.Health = math.max(0, humanoid.Health - finalDamage)
		end

		-- Energy regeneration: constant per species, not scaling with WIS
		if self.pet and self.pet.PrimaryPart then
			local currentEnergy = self.pet:GetAttribute("Energy") or 0
			-- Derive energyPerHit from PetData template by species
			local energyPerHit = 20
			local petDataValue = self.pet:FindFirstChild("PetData")
			if petDataValue then
				local okDecode, decoded = pcall(function()
					return HttpService:JSONDecode(petDataValue.Value)
				end)
				if okDecode and decoded and decoded.name then
					local template = PetData.GetPetByName(decoded.name)
					if template and template.energyPerHit then
						energyPerHit = template.energyPerHit
					end
				end
			end
			local newEnergy = math.clamp(currentEnergy + energyPerHit, 0, 100)
			self.pet:SetAttribute("Energy", newEnergy)
		end

		-- Floating action indicator
		if self.pet.PrimaryPart then
			local billboard = Instance.new("BillboardGui")
			billboard.Size = UDim2.new(0, 80, 0, 20)
			billboard.StudsOffset = Vector3.new(0, 4, 0)
			billboard.AlwaysOnTop = true
			billboard.Parent = self.pet.PrimaryPart

			local label = Instance.new("TextLabel")
			label.Size = UDim2.new(1, 0, 1, 0)
			label.BackgroundTransparency = 1
			label.Text = "Basic Attack"
			label.TextColor3 = Color3.new(1, 1, 1)
			label.TextStrokeTransparency = 0.5
			label.TextStrokeColor3 = Color3.new(0, 0, 0)
			label.Font = Enum.Font.GothamBold
			label.TextSize = 12
			label.Parent = billboard

			task.spawn(function()
				task.wait(0.4)
				if billboard.Parent then
					billboard:Destroy()
				end
			end)
		end
		
		-- Visual feedback: make target flash red briefly
		if target.PrimaryPart then
			local originalColor = target.PrimaryPart.Color
			target.PrimaryPart.Color = Color3.new(1, 0, 0) -- Red
			local tween = TweenService:Create(
				target.PrimaryPart,
				TweenInfo.new(0.2),
				{Color = originalColor}
			)
			tween:Play()
		end
		
		-- False projectile for ranged attacks; melee just uses hit flash
		if self.pet and self.pet.PrimaryPart and target.PrimaryPart then
			local isRanged = false
			-- Detect attack type from petData
			local petDataValue = self.pet:FindFirstChild("PetData")
			if petDataValue then
				local ok, decoded = pcall(function()
					return HttpService:JSONDecode(petDataValue.Value)
				end)
				if ok and decoded and decoded.name then
					local template = PetData.GetPetByName(decoded.name)
					if template and template.attackType == PetData.AttackType.RANGED then
						isRanged = true
					end
				end
			end
			-- Also check attackType from controller
			if self.attackType == "Ranged" then
				isRanged = true
			end

			if isRanged then
				-- Use shared projectile VFX helper
				VFXManager.PlayProjectile(self.pet, target)
			end
		end
	end

	function controller:PerformAttack()
		-- Play attack animation if available
		local animator = self.humanoid:FindFirstChildOfClass("Animator")
		if animator then
			-- Animation would be loaded here
		end
		
		if self.attackPattern == "AOE" then
			-- AOE attack: choose a primary target, then splash to nearby *enemy* mobs around that target
			if self.target and self.target.Parent then
				-- Always hit the primary target
				self:PerformBasicAttack(self.target)

				-- Then hit other enemies within a radius around the target using a physics‑based area query.
				local targetRoot = self.target.PrimaryPart
				if targetRoot then
					local origin = targetRoot.Position
					local radius = self.attackRange or 8

					local overlapParams = OverlapParams.new()
					overlapParams.FilterType = Enum.RaycastFilterType.Exclude
					overlapParams.FilterDescendantsInstances = {self.pet}

					local parts = workspace:GetPartBoundsInRadius(origin, radius, overlapParams)
					local seen = {}
					for _, part in ipairs(parts) do
						local model = part:FindFirstAncestorOfClass("Model")
						if model and model ~= self.pet and model ~= self.target and not seen[model] then
							seen[model] = true
							local humanoid = model:FindFirstChildOfClass("Humanoid")
							if humanoid and humanoid.Health > 0 then
								-- Only treat as valid AOE target if it's an enemy
								local hasPetData = model:FindFirstChild("PetData")
								local isExplicitEnemy = model:FindFirstChild("IsEnemy")
								if (hasPetData or isExplicitEnemy) and self:IsEnemy(model) then
									self:PerformBasicAttack(model)
								end
							end
						end
					end
				end
			end
		else
			-- Single target attack
			if self.target and self.target.Parent then
				self:PerformBasicAttack(self.target)
			end
		end
	end

	function controller:Stun(duration)
		self.stunTimer = duration or 2
		self:ChangeState(AIController.State.STUNNED)
	end

	function controller:AttemptDig()
		-- Never dig in tower combat
		if self.isTowerCombat then
			return
		end

		-- Do not allow digging while airborne for flying species (e.g., dragon, butterfly).
		-- PetAnimationController will set an "IsAirborne" attribute when the pet is visually in the air.
		if self.pet and self.pet:GetAttribute("IsAirborne") then
			return
		end
		
		if not self.pet or not self.pet.PrimaryPart then
			return
		end
		
		-- Start digging state (stops movement)
		self:ChangeState(AIController.State.DIGGING)
		self.diggingTimeLeft = self.diggingDuration
		
		-- Create dust particle effect
		local primaryPart = self.pet.PrimaryPart
		local particles = primaryPart:FindFirstChild("DiggingParticles")
		
		if not particles then
			particles = Instance.new("ParticleEmitter")
			particles.Name = "DiggingParticles"
			particles.Parent = primaryPart
			
			-- Configure particle to look like dust/dirt (more visible)
			particles.Texture = "rbxasset://textures/particles/smoke_main.dds"
			particles.Color = ColorSequence.new(Color3.fromRGB(139, 90, 43)) -- Brown/dirt color
			particles.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.6),
				NumberSequenceKeypoint.new(0.5, 1.3),
				NumberSequenceKeypoint.new(1, 0.3)
			})
			particles.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.1),
				NumberSequenceKeypoint.new(1, 1)
			})
			particles.Lifetime = NumberRange.new(0.8, 1.6)
			particles.Rate = 80
			particles.Speed = NumberRange.new(3, 7)
			particles.SpreadAngle = Vector2.new(60, 60)
			particles.Acceleration = Vector3.new(0, -10, 0)
			particles.EmissionDirection = Enum.NormalId.Top
			particles.Rotation = NumberRange.new(0, 360)
			particles.RotSpeed = NumberRange.new(-120, 120)
		end
		
		particles.Enabled = true
		
		-- Trigger digging event (this will be handled by DiggingSystem)
		local digEvent = self.pet:FindFirstChild("DigEvent")
		if digEvent then
			digEvent:Fire()
		end
	end

	function controller:Die()
		self:ChangeState(AIController.State.DEAD)
		if self.humanoid then
			self.humanoid.Health = 0
		end
	end
	
	-- Set a direct task that overrides normal AI behavior
	-- taskType: "MOVE_TO_AND_DIG" or "WAIT_AND_DIG"
	-- targetPosition: Vector3 position to move to (or nil for wait in place)
	-- duration: Optional wait duration in seconds (for WAIT_AND_DIG)
	-- onComplete: Optional callback function when task completes
	-- speedMultiplier: Optional speed multiplier (e.g., 2.0 for double speed)
	-- checkPosition: Optional position to check distance against (for pack hunt - check distance to howl position, not target)
	function controller:SetDirectTask(taskType, targetPosition, duration, onComplete, speedMultiplier, checkPosition)
		-- Store original speed if speed multiplier is provided
		if speedMultiplier and speedMultiplier ~= 1.0 and self.humanoid then
			-- Only store original speed if not already stored (preserve first value)
			if not self.originalWalkSpeed then
				self.originalWalkSpeed = self.humanoid.WalkSpeed
			end
			-- Apply speed multiplier
			self.humanoid.WalkSpeed = self.originalWalkSpeed * speedMultiplier
		end
		
		self.directTask = {
			type = taskType,
			targetPosition = targetPosition,
			duration = duration or 0,
			onComplete = onComplete,
			startTime = tick(),
			hasArrived = false,
			hasDug = false,
			speedMultiplier = speedMultiplier or 1.0,
			checkPosition = checkPosition -- Position to check distance against (for pack hunt)
		}
		self.directTaskActive = true
		
		-- Stop current movement
		if self.humanoid and self.pet and self.pet.PrimaryPart then
			self.humanoid:MoveTo(self.pet.PrimaryPart.Position)
		end
		
		-- Change to appropriate state
		if taskType == "MOVE_TO_AND_DIG" then
			self:ChangeState(AIController.State.ROAMING)
		elseif taskType == "WAIT_AND_DIG" then
			self:ChangeState(AIController.State.IDLE)
		end
	end
	
	-- Clear direct task and resume normal behavior
	function controller:ClearDirectTask()
		-- Restore original speed if it was modified
		if self.originalWalkSpeed and self.humanoid then
			self.humanoid.WalkSpeed = self.originalWalkSpeed
			self.originalWalkSpeed = nil
		end
		
		self.directTask = nil
		self.directTaskActive = false
		
		-- Return to idle to resume normal behavior
		self:ChangeState(AIController.State.IDLE)
	end
	
	-- Update direct task behavior
	function controller:UpdateDirectTask(deltaTime)
		if not self.directTask or not self.pet or not self.pet.PrimaryPart then
			self:ClearDirectTask()
			return
		end
		
		local task = self.directTask
		local currentTime = tick()
		local elapsed = currentTime - task.startTime
		
		if task.type == "MOVE_TO_AND_DIG" then
			-- Move to target position, then dig
			if task.targetPosition then
				-- Check distance to checkPosition if provided (for pack hunt), otherwise use targetPosition
				local checkPos = task.checkPosition or task.targetPosition
				local distance = (self.pet.PrimaryPart.Position - checkPos).Magnitude
				
				-- For pack hunt, use 10 studs threshold; otherwise use 5 studs
				local arrivalThreshold = task.checkPosition and 10 or 5
				
				if distance < arrivalThreshold then
					-- Arrived at target
					if not task.hasArrived then
						task.hasArrived = true
						-- Clear pathfinding
						self.isFollowingPath = false
						-- Stop movement
						if self.humanoid then
							self.humanoid:MoveTo(self.pet.PrimaryPart.Position)
						end
					end
					
					-- Dig at location immediately when arrived
					if not task.hasDug then
						-- Force dig immediately (ignore cooldown for direct tasks)
						self.digCooldown = 0
						self:AttemptDig()
						task.hasDug = true
					end
					
					-- Wait for dig to complete (digging state handles this)
					if task.hasDug and self.currentState ~= AIController.State.DIGGING then
						-- Digging complete, task done
						if task.onComplete then
							task.onComplete()
						end
						self:ClearDirectTask()
					end
				else
					-- Still moving to target - use pathfinding (update periodically)
					local now = tick()
					if not self.isFollowingPath and (now - self.lastPathUpdate >= self.pathUpdateInterval) then
						self.lastPathUpdate = now
						self:MoveToWithPathfinding(checkPos)
					end
				end
			else
				-- No target position, just dig in place immediately
				if not task.hasDug then
					-- Force dig immediately (ignore cooldown for direct tasks)
					self.digCooldown = 0
					self:AttemptDig()
					task.hasDug = true
				end
				
				-- Wait for dig to complete
				if task.hasDug and self.currentState ~= AIController.State.DIGGING then
					if task.onComplete then
						task.onComplete()
					end
					self:ClearDirectTask()
				end
			end
		elseif task.type == "WAIT_AND_DIG" then
			-- Wait for duration, then dig
			if elapsed < task.duration then
				-- Still waiting - stay in place
				if self.humanoid then
					self.humanoid:MoveTo(self.pet.PrimaryPart.Position)
				end
			else
				-- Wait complete, now dig immediately
				if not task.hasDug then
					-- Force dig immediately (ignore cooldown for direct tasks)
					self.digCooldown = 0
					self:AttemptDig()
					task.hasDug = true
				end
				
				-- Wait for dig to complete
				if task.hasDug and self.currentState ~= AIController.State.DIGGING then
					if task.onComplete then
						task.onComplete()
					end
					self:ClearDirectTask()
				end
			end
		end
	end

	-- Start update loop
	local connection
	connection = RunService.Heartbeat:Connect(function(deltaTime)
		controller:Update(deltaTime)
		if controller.currentState == AIController.State.DEAD then
			connection:Disconnect()
		end
	end)

	return controller
end

return AIController


