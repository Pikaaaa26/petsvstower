-- Voxel Sitting Rabbit Creator Script for Roblox Studio
-- Creates a Swift Rabbit pet model that matches the game's pet model requirements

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

local function createVoxelRabbit()
	local petModelsFolder = getPetModelsFolder()

	-- Remove existing Swift Rabbit model if present (optional)
	local existing = petModelsFolder:FindFirstChild("Swift Rabbit")
	if existing then
		existing:Destroy()
	end

	-- Main model (name must match PetData: "Swift Rabbit")
	local rabbitModel = Instance.new("Model")
	rabbitModel.Name = "Swift Rabbit"

	-- Create Torso (main body part / PrimaryPart)
	local torso = Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(2.5, 2, 2.5)
	torso.Material = Enum.Material.SmoothPlastic
	torso.BrickColor = BrickColor.new("White")
	torso.TopSurface = Enum.SurfaceType.Smooth
	torso.BottomSurface = Enum.SurfaceType.Smooth
	torso.Anchored = false
	torso.CanCollide = false
	torso.CFrame = CFrame.new(0, 2.5, 0)
	torso.Parent = rabbitModel

	-- Invisible HumanoidRootPart (required by Humanoid, welded to Torso)
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Size = Vector3.new(2, 2, 2)
	hrp.Transparency = 1
	hrp.CanCollide = false
	hrp.Anchored = false
	hrp.Material = Enum.Material.SmoothPlastic
	hrp.CFrame = torso.CFrame
	hrp.Parent = rabbitModel

	local rootWeld = Instance.new("WeldConstraint")
	rootWeld.Part0 = torso
	rootWeld.Part1 = hrp
	rootWeld.Parent = torso

	-- Humanoid (for AI / HP etc.)
	local humanoid = Instance.new("Humanoid")
	humanoid.Name = "Humanoid"
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayDistance = 0
	humanoid.NameDisplayDistance = 0
	humanoid.Parent = rabbitModel

	-- Optional info
	local petInfo = Instance.new("StringValue")
	petInfo.Name = "PetInfo"
	petInfo.Value = "Swift Rabbit - A cute sitting voxel companion!"
	petInfo.Parent = rabbitModel

	-- Helper to create voxel parts relative to the Torso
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
		part.Parent = rabbitModel

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = torso
		weld.Part1 = part
		weld.Parent = torso

		return part
	end

	-- Head (slightly forward)
	local head = createVoxel("Head", Vector3.new(2, 2, 2.5), Vector3.new(0, 1.5, -0.5), "White")

	-- Eyes
	createVoxel("LeftEye", Vector3.new(0.4, 0.4, 0.2), Vector3.new(-0.5, 1.7, -1.8), "Really black")
	createVoxel("RightEye", Vector3.new(0.4, 0.4, 0.2), Vector3.new(0.5, 1.7, -1.8), "Really black")

	-- Nose
	createVoxel("Nose", Vector3.new(0.4, 0.3, 0.3), Vector3.new(0, 1.2, -2), "Pink")

	-- Ears
	createVoxel("LeftEar", Vector3.new(0.5, 2.5, 0.4), Vector3.new(-0.6, 3.5, -0.3), "White")
	createVoxel("LeftEarInner", Vector3.new(0.25, 2, 0.25), Vector3.new(-0.6, 3.5, -0.25), "Pink")
	createVoxel("RightEar", Vector3.new(0.5, 2.5, 0.4), Vector3.new(0.6, 3.5, -0.3), "White")
	createVoxel("RightEarInner", Vector3.new(0.25, 2, 0.25), Vector3.new(0.6, 3.5, -0.25), "Pink")

	-- Body (already represented by Torso; this adds a slight front rounding if desired)
	-- You can comment this out if you want just Torso
	-- createVoxel("BodyFront", Vector3.new(2.5, 2, 2.5), Vector3.new(0, 0, 0.3), "White")

	-- Front paws + pads (sitting, touching ground)
	createVoxel("FrontLeftPaw", Vector3.new(0.5, 0.5, 0.8), Vector3.new(-1, -1.2, -0.8), "White")
	createVoxel("FrontLeftPad", Vector3.new(0.4, 0.2, 0.5), Vector3.new(-1, -1.55, -0.9), "Pink")

	createVoxel("FrontRightPaw", Vector3.new(0.5, 0.5, 0.8), Vector3.new(1, -1.2, -0.8), "White")
	createVoxel("FrontRightPad", Vector3.new(0.4, 0.2, 0.5), Vector3.new(1, -1.55, -0.9), "Pink")

	-- Back legs (folded, sitting)
	createVoxel("BackLeftThigh", Vector3.new(0.9, 1.2, 1.5), Vector3.new(-0.8, -0.5, 1), "White")
	createVoxel("BackLeftFoot", Vector3.new(0.9, 0.5, 2), Vector3.new(-0.8, -1.4, 1.8), "White")
	createVoxel("BackLeftPad", Vector3.new(0.7, 0.2, 1.5), Vector3.new(-0.8, -1.75, 1.9), "Pink")

	createVoxel("BackRightThigh", Vector3.new(0.9, 1.2, 1.5), Vector3.new(0.8, -0.5, 1), "White")
	createVoxel("BackRightFoot", Vector3.new(0.9, 0.5, 2), Vector3.new(0.8, -1.4, 1.8), "White")
	createVoxel("BackRightPad", Vector3.new(0.7, 0.2, 1.5), Vector3.new(0.8, -1.75, 1.9), "Pink")

	-- Tail (ball)
	local tail = createVoxel("Tail", Vector3.new(1, 1, 1), Vector3.new(0, 0.5, 2.2), "White")
	tail.Shape = Enum.PartType.Ball

	-- Set PrimaryPart so PetManager & AIController work correctly
	rabbitModel.PrimaryPart = torso

	-- Parent to ReplicatedStorage.PetModels
	rabbitModel.Parent = petModelsFolder

	-- Move model so feet are approximately on ground for editing/preview
	rabbitModel:PivotTo(CFrame.new(0, 2.5, 0))

	print("Swift Rabbit voxel pet model created in ReplicatedStorage > PetModels")
	return rabbitModel
end

createVoxelRabbit()