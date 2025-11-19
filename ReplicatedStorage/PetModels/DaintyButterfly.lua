-- DaintyButterfly.lua
-- Voxel Dainty Butterfly pet model (epic, flying healer)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function getPetModelsFolder()
	local folder = ReplicatedStorage:FindFirstChild("PetModels")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "PetModels"
		folder.Parent = ReplicatedStorage
	end
	return folder
end

local function createDaintyButterfly()
	local petModelsFolder = getPetModelsFolder()

	local existing = petModelsFolder:FindFirstChild("Dainty Butterfly")
	if existing then
		existing:Destroy()
	end

	local model = Instance.new("Model")
	model.Name = "Dainty Butterfly"

	-- Torso / body
	local torso = Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(1, 1.2, 2)
	torso.Material = Enum.Material.SmoothPlastic
	torso.BrickColor = BrickColor.new("Lavender")
	torso.TopSurface = Enum.SurfaceType.Smooth
	torso.BottomSurface = Enum.SurfaceType.Smooth
	torso.Anchored = false
	torso.CanCollide = false
	torso.CFrame = CFrame.new(0, 5, 0)
	torso.Parent = model

	-- HumanoidRootPart (invisible root for AI/Humanoid)
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Size = Vector3.new(1.5, 1.5, 1.5)
	hrp.Transparency = 1
	hrp.CanCollide = false
	hrp.Anchored = false
	hrp.Material = Enum.Material.SmoothPlastic
	hrp.CFrame = torso.CFrame
	hrp.Parent = model

	local rootWeld = Instance.new("WeldConstraint")
	rootWeld.Part0 = torso
	rootWeld.Part1 = hrp
	rootWeld.Parent = torso

	-- Humanoid
	local humanoid = Instance.new("Humanoid")
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayDistance = 0
	humanoid.NameDisplayDistance = 0
	humanoid.Parent = model

	-- Info
	local petInfo = Instance.new("StringValue")
	petInfo.Name = "PetInfo"
	petInfo.Value = "Dainty Butterfly - A gentle flying healer."
	petInfo.Parent = model

	-- Helper for voxel parts
	local function createVoxel(name, size, offset, color)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Material = Enum.Material.SmoothPlastic
		part.BrickColor = BrickColor.new(color)
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Anchored = false
		part.CanCollide = false
		part.CFrame = torso.CFrame * CFrame.new(offset)
		part.Parent = model

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = torso
		weld.Part1 = part
		weld.Parent = torso

		return part
	end

	-- Head
	local head = createVoxel("Head", Vector3.new(0.8, 0.8, 0.8), Vector3.new(0, 0.9, -1.4), "Lavender")

	-- Eyes
	createVoxel("LeftEye", Vector3.new(0.15, 0.15, 0.1), Vector3.new(-0.2, 1.0, -1.7), "Really black")
	createVoxel("RightEye", Vector3.new(0.15, 0.15, 0.1), Vector3.new(0.2, 1.0, -1.7), "Really black")

	-- Antennae
	createVoxel("LeftAntenna", Vector3.new(0.1, 0.6, 0.1), Vector3.new(-0.2, 1.4, -1.4), "Black")
	createVoxel("RightAntenna", Vector3.new(0.1, 0.6, 0.1), Vector3.new(0.2, 1.4, -1.4), "Black")

	-- Large wings (named to integrate with animation / hinges)
	local leftWing = createVoxel("LeftWing", Vector3.new(0.2, 2.5, 3.5), Vector3.new(-0.7, 0.3, 0.2), "Pastel violet")
	local rightWing = createVoxel("RightWing", Vector3.new(0.2, 2.5, 3.5), Vector3.new(0.7, 0.3, 0.2), "Pastel violet")

	-- Add simple hinges for each wing so they can flap (axis configured along local Y by default)
	local function setupWingHinge(wingPart, side)
		if not wingPart then return end

		-- Remove existing weld between torso and this wing so hinge controls rotation
		for _, child in ipairs(torso:GetChildren()) do
			if child:IsA("WeldConstraint") and (child.Part1 == wingPart or child.Part0 == wingPart) then
				child:Destroy()
			end
		end

		local attachTorso = Instance.new("Attachment")
		attachTorso.Name = side .. "WingTorsoAttachment"
		attachTorso.Parent = torso
		attachTorso.Position = torso.CFrame:PointToObjectSpace(wingPart.Position)
		-- Hinge axis should be perpendicular to forward (Z), so use local Y as axis
		attachTorso.Axis = Vector3.new(0, 1, 0)
		attachTorso.SecondaryAxis = Vector3.new(0, 0, -1)

		local attachWing = Instance.new("Attachment")
		attachWing.Name = side .. "WingAttachment"
		attachWing.Parent = wingPart
		attachWing.Axis = Vector3.new(0, 1, 0)
		attachWing.SecondaryAxis = Vector3.new(0, 0, -1)

		local hinge = Instance.new("HingeConstraint")
		hinge.Name = side .. "WingHinge"
		hinge.Attachment0 = attachTorso
		hinge.Attachment1 = attachWing
		hinge.ActuatorType = Enum.ActuatorType.Servo
		hinge.ServoMaxTorque = 5000
		-- Let animation controller decide TargetAngle; keep default limits
		hinge.Parent = wingPart
	end

	setupWingHinge(leftWing, "Left")
	setupWingHinge(rightWing, "Right")

	-- Decorative inner wing color
	createVoxel("LeftWingInner", Vector3.new(0.05, 2.0, 3.0), Vector3.new(-0.85, 0.3, 0.2), "Pink")
	createVoxel("RightWingInner", Vector3.new(0.05, 2.0, 3.0), Vector3.new(0.85, 0.3, 0.2), "Pink")

	-- Small lower body segment
	createVoxel("LowerBody", Vector3.new(0.6, 0.8, 1.2), Vector3.new(0, -0.8, 0.5), "Lilac")

	model.PrimaryPart = torso
	model.Parent = petModelsFolder

	print("Dainty Butterfly voxel pet model created in ReplicatedStorage > PetModels")
	return model
end

createDaintyButterfly()


