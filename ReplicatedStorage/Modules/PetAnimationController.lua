-- PetAnimationController.lua
-- Lightweight, script‑driven "fake animations" to make voxel pets feel alive
-- Features per‑species:
--   - All: idle breathing bob + random head/body turns
--   - All: random blinking (eyes briefly invisible)
--   - Rabbit: hopping while moving (using Humanoid.Jump pulses)
--   - Chicken: more frequent peck‑like micro movements while idle (extra bob)

local RunService = game:GetService("RunService")

local PetAnimationController = {}

-- Utility: safe descendant find by name and class
local function findPart(model, name)
	if not model then
		return nil
	end
	local child = model:FindFirstChild(name, true)
	if child and child:IsA("BasePart") then
		return child
	end
	return nil
end

-- Infer simple species tag from model name
local function getSpecies(model)
	if not model or not model.Name then
		return "Generic"
	end
	local name = string.lower(model.Name)
	if string.find(name, "rabbit") then
		return "Rabbit"
	elseif string.find(name, "chicken") then
		return "Chicken"
	elseif string.find(name, "cat") then
		return "Cat"
	elseif string.find(name, "dog") then
		return "Dog"
	elseif string.find(name, "bear") then
		return "Bear"
	elseif string.find(name, "dragon") then
		return "Dragon"
	elseif string.find(name, "butterfly") then
		return "Butterfly"
	end
	return "Generic"
end

-- Create animation controller for one pet
function PetAnimationController.Create(petModel, aiController)
	if not petModel or not petModel.PrimaryPart then
		return nil
	end

	local self = {}
	self.pet = petModel
	self.root = petModel.PrimaryPart
	self.ai = aiController
	self.humanoid = petModel:FindFirstChildOfClass("Humanoid")
	self.species = getSpecies(petModel)

	-- Cached parts
	self.head = findPart(petModel, "Head")
	self.leftEye = findPart(petModel, "LeftEye")
	self.rightEye = findPart(petModel, "RightEye")

	-- Dragon wings (optional; only used for flapping when flying)
	self.leftWing = findPart(petModel, "LeftWing")
	self.rightWing = findPart(petModel, "RightWing")
	-- Optional hinges (user-placed) used for physical flapping
	self.leftWingHinge = nil
	self.rightWingHinge = nil

	-- Blink state
	self.blinkTimer = 0
	self.nextBlinkIn = math.random(2, 6) -- seconds
	self.isBlinking = false
	self.blinkDuration = 0.12

	-- Breathing / idle bob
	self.breathTime = 0
	self.baseIdlePos = self.root.Position
	self.baseLookVector = self.root.CFrame.LookVector -- cached when entering idle
	self.lastState = aiController and aiController.currentState or nil

	-- Head/body turn
	self.turnTimer = 0
	self.nextTurnIn = math.random(3, 7)
	self.currentYawOffset = 0
	self.targetYawOffset = 0

	-- Species‑specific (no longer needed for rabbit)

	-- Dragon flight & wings: cache base hip height so we can smoothly lift/lower while roaming
	-- and, if possible, drive user‑placed HingeConstraints on the wings for flapping.
	if self.species == "Dragon" and self.humanoid then
		self.baseHipHeight = self.humanoid.HipHeight
		-- How high dragon flies above its normal standing height while roaming
		self.flightHipHeight = self.baseHipHeight + 4

		if self.leftWing and self.rightWing then
			-- Look for HingeConstraints on each wing; we assume the user created them in Studio.
			self.leftWingHinge = self.leftWing:FindFirstChildOfClass("HingeConstraint")
			self.rightWingHinge = self.rightWing:FindFirstChildOfClass("HingeConstraint")

			-- Configure hinges for servo‑style angle control if present
			local function setupHinge(hinge)
				if not hinge then return end
				hinge.ActuatorType = Enum.ActuatorType.Servo
				hinge.ServoMaxTorque = hinge.ServoMaxTorque > 0 and hinge.ServoMaxTorque or 10000
				hinge.LimitsEnabled = hinge.LimitsEnabled -- respect whatever limits the user set
			end

			setupHinge(self.leftWingHinge)
			setupHinge(self.rightWingHinge)

			-- Phase used for sinusoidal flapping
			self.wingFlapPhase = 0
		end
	end

	-- Butterfly flight: always hover when not digging, flapping decorative wings
	if self.species == "Butterfly" and self.humanoid then
		self.baseHipHeight = self.humanoid.HipHeight
		self.flightHipHeight = self.baseHipHeight + 2.5

		if self.leftWing and self.rightWing then
			-- Optional hinges placed in Studio
			self.leftWingHinge = self.leftWing:FindFirstChildOfClass("HingeConstraint")
			self.rightWingHinge = self.rightWing:FindFirstChildOfClass("HingeConstraint")

			local function setupHinge(hinge)
				if not hinge then return end
				hinge.ActuatorType = Enum.ActuatorType.Servo
				hinge.ServoMaxTorque = hinge.ServoMaxTorque > 0 and hinge.ServoMaxTorque or 5000
				-- Keep user limits
			end

			setupHinge(self.leftWingHinge)
			setupHinge(self.rightWingHinge)

			self.butterflyWingPhase = 0
		end
	end

	local connection
	connection = RunService.Heartbeat:Connect(function(dt)
		if not self.pet or not self.pet.Parent or not self.root or not self.root.Parent then
			connection:Disconnect()
			return
		end

		-- Update blink
		self.blinkTimer = self.blinkTimer + dt
		if self.isBlinking then
			if self.blinkTimer >= self.blinkDuration then
				-- End blink
				self.isBlinking = false
				self.blinkTimer = 0
				if self.leftEye then self.leftEye.Transparency = 0 end
				if self.rightEye then self.rightEye.Transparency = 0 end
				self.nextBlinkIn = math.random(2, 6)
			end
		else
			if self.blinkTimer >= self.nextBlinkIn then
				-- Start blink
				self.isBlinking = true
				self.blinkTimer = 0
				if self.leftEye then self.leftEye.Transparency = 1 end
				if self.rightEye then self.rightEye.Transparency = 1 end
			end
		end

		-- Determine simple motion / state
		local velocity = self.root.Velocity
		local speedXZ = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		local isMoving = speedXZ > 0.5
		local state = self.ai and self.ai.currentState or "Idle"
		-- AIController.State uses "Idle", "Roaming", etc. Normalize here.
		local normalized = string.upper(tostring(state))
		-- Only treat true IDLE as "pose‑driven" to avoid fighting the AI movement
		local isIdleLike = (normalized == "IDLE")

		-- Rabbit now behaves like other pets (no special hopping behavior)

		-- Dragon: when roaming/moving, visually "fly" by increasing HipHeight; when not, land
		if self.species == "Dragon" and self.humanoid and self.baseHipHeight and self.flightHipHeight then
			local targetHip = self.baseHipHeight
			-- Treat ROAMING as relaxed movement where dragon should fly from point to point
			if normalized == "ROAMING" and isMoving then
				targetHip = self.flightHipHeight
			end
			-- Smoothly interpolate HipHeight so it doesn't pop
			local currentHip = self.humanoid.HipHeight
			local lerpAlpha = math.clamp(dt * 3, 0, 1) -- approach in ~0.3s
			self.humanoid.HipHeight = currentHip + (targetHip - currentHip) * lerpAlpha

			-- Wings flapping when "in the air": treat significantly raised HipHeight as flying.
			-- We now drive user‑placed HingeConstraints on each wing instead of forcing CFrame.
			if self.leftWingHinge and self.rightWingHinge then
				local hipDelta = self.humanoid.HipHeight - self.baseHipHeight
				local flying = hipDelta > 1.5
				if flying then
					-- Advance flap phase
					self.wingFlapPhase = (self.wingFlapPhase or 0) + dt * 6 -- ~6 cycles per second
					local flapAngleDeg = 25 * math.sin(self.wingFlapPhase)

					-- Let the hinge axis (configured in Studio) define how the wing rotates.
					self.leftWingHinge.TargetAngle = flapAngleDeg
					self.rightWingHinge.TargetAngle = -flapAngleDeg
				else
					-- Ease back to neutral angle when not flying
					local currentLeft = self.leftWingHinge.TargetAngle or 0
					local currentRight = self.rightWingHinge.TargetAngle or 0
					local alpha = math.clamp(dt * 6, 0, 1)
					self.leftWingHinge.TargetAngle = currentLeft + (0 - currentLeft) * alpha
					self.rightWingHinge.TargetAngle = currentRight + (0 - currentRight) * alpha
				end
			end

			-- Mark airborne so AI won't try to dig while flying
			local hipDelta = self.humanoid.HipHeight - self.baseHipHeight
			self.pet:SetAttribute("IsAirborne", hipDelta > 1.5)
		end

		-- Butterfly: hover midair except when digging; flap wings softly
		if self.species == "Butterfly" and self.humanoid and self.baseHipHeight and self.flightHipHeight then
			local normalized = string.upper(tostring(state))
			-- Hover in the air in all states except DIGGING and DEAD
			local targetHip = self.flightHipHeight
			if normalized == "DIGGING" or normalized == "DEAD" then
				targetHip = self.baseHipHeight
			end

			local currentHip = self.humanoid.HipHeight
			local lerpAlpha = math.clamp(dt * 2, 0, 1)
			self.humanoid.HipHeight = currentHip + (targetHip - currentHip) * lerpAlpha

			-- Mark airborne state for other systems (e.g., dig prevention)
			local hipDelta = self.humanoid.HipHeight - self.baseHipHeight
			self.pet:SetAttribute("IsAirborne", hipDelta > 0.8)

			-- Soft wing flapping while airborne
			if hipDelta > 0.8 then
				self.butterflyWingPhase = (self.butterflyWingPhase or 0) + dt * 4
				local flapAngleDeg = 15 * math.sin(self.butterflyWingPhase)

				if self.leftWingHinge and self.rightWingHinge then
					self.leftWingHinge.TargetAngle = flapAngleDeg
					self.rightWingHinge.TargetAngle = -flapAngleDeg
				elseif self.leftWing and self.rightWing then
					-- Fallback: very subtle manual CFrame flapping
					local flapAngle = math.rad(flapAngleDeg)
					self.leftWing.CFrame = self.leftWing.CFrame * CFrame.Angles(0, 0, flapAngle)
					self.rightWing.CFrame = self.rightWing.CFrame * CFrame.Angles(0, 0, -flapAngle)
				end
			end
		end

		-- Idle "breathing" & subtle head/body turn – only while fully idle so we don't fight pathing
		if isIdleLike then
			-- Reset idle base when state changes into idle‑like state
			if not self.lastState or string.upper(tostring(self.lastState)) ~= normalized then
				self.baseIdlePos = self.root.Position
				self.baseLookVector = self.root.CFrame.LookVector
				self.currentYawOffset = 0
				self.targetYawOffset = 0
				self.turnTimer = 0
				self.nextTurnIn = math.random(3, 7)
			end

			-- Breathing bob (small up/down) – species‑tuned
			self.breathTime = self.breathTime + dt
			local freq = 2
			local amp = 0.12
			if self.species == "Butterfly" then
				-- Much more subtle hover bob for Dainty Butterfly
				freq = 1
				amp = 0.03
			end
			local breathHeight = math.sin(self.breathTime * freq) * amp

			-- Random turn target (very small angle)
			self.turnTimer = self.turnTimer + dt
			if self.turnTimer >= self.nextTurnIn then
				self.turnTimer = 0
				self.nextTurnIn = math.random(3, 7)
				self.targetYawOffset = math.rad(math.random(-8, 8)) -- max ~8 degrees
			end

			-- Smooth toward target yaw
			local turnSpeed = 2
			self.currentYawOffset = self.currentYawOffset + (self.targetYawOffset - self.currentYawOffset) * math.clamp(dt * turnSpeed, 0, 1)

			-- Apply idle pose
			-- Keep original look direction (captured once) but add small yaw offset and vertical bob
			local basePos = self.baseIdlePos
			local lookDir = self.baseLookVector
			-- Construct a CFrame looking in (lookDir rotated by yawOffset)
			local yawRot = CFrame.Angles(0, self.currentYawOffset, 0)
			local newLook = (yawRot:VectorToWorldSpace(lookDir)).Unit
			local newCF = CFrame.lookAt(basePos + Vector3.new(0, breathHeight, 0), basePos + Vector3.new(0, breathHeight, 0) + newLook)
			self.pet:PivotTo(newCF)

			-- Chicken: occasional sharper "peck" bob while idle
			if self.species == "Chicken" then
				-- small chance each second to do a quick peck dip
				if math.random() < dt * 0.5 then
					local dip = 0.35
					self.pet:PivotTo(newCF * CFrame.new(0, -dip, 0))
				end
			end
		end

		self.lastState = normalized
	end)

	return self
end

return PetAnimationController


