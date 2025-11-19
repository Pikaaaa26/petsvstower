-- MightyBear.lua
-- Voxel Mighty Bear pet model (chunky, epic)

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

local function createMightyBear()
	local petModelsFolder = getPetModelsFolder()

	local existing = petModelsFolder:FindFirstChild("Mighty Bear")
	if existing then
		existing:Destroy()
	end

	local model = Instance.new("Model")
	model.Name = "Mighty Bear"

	-- Torso (big body)
	local torso = Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(3.2, 2.4, 3.2)
	torso.Material = Enum.Material.SmoothPlastic
	torso.BrickColor = BrickColor.new("Brown")
	torso.TopSurface = Enum.SurfaceType.Smooth
	torso.BottomSurface = Enum.SurfaceType.Smooth
	torso.Anchored = false
	torso.CanCollide = false
	torso.CFrame = CFrame.new(0, 3, 0)
	torso.Parent = model

	-- HumanoidRootPart
	local hrp = Instance.new("Part")
	hrp.Name = "HumanoidRootPart"
	hrp.Size = Vector3.new(2, 2, 2)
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
	petInfo.Value = "Mighty Bear - A powerful voxel bear warrior."
	petInfo.Parent = model

	-- Helper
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

	-- Head (large, facing -Z)
	local head = createVoxel("Head", Vector3.new(2.0, 1.8, 2.0), Vector3.new(0, 1.6, -2.1), "Brown")

	-- Snout
	createVoxel("Snout", Vector3.new(1.4, 0.9, 1.0), Vector3.new(0, 0.9, -3.0), "Nougat")

	-- Eyes, nose
	createVoxel("LeftEye", Vector3.new(0.4, 0.4, 0.2), Vector3.new(-0.5, 1.4, -2.8), "Really black")
	createVoxel("RightEye", Vector3.new(0.4, 0.4, 0.2), Vector3.new(0.5, 1.4, -2.8), "Really black")
	createVoxel("Nose", Vector3.new(0.4, 0.35, 0.3), Vector3.new(0, 1.0, -3.4), "Really black")

	-- Ears (small rounded cubes)
	createVoxel("LeftEar", Vector3.new(0.6, 0.6, 0.4), Vector3.new(-0.9, 2.1, -1.8), "Brown")
	createVoxel("RightEar", Vector3.new(0.6, 0.6, 0.4), Vector3.new(0.9, 2.1, -1.8), "Brown")

	-- Front legs (thick, planted)
	createVoxel("FrontLeftLeg", Vector3.new(0.9, 1.3, 1.0), Vector3.new(-1.0, -0.4, -1.2), "Brown")
	createVoxel("FrontRightLeg", Vector3.new(0.9, 1.3, 1.0), Vector3.new(1.0, -0.4, -1.2), "Brown")

	-- Back legs
	createVoxel("BackLeftLeg", Vector3.new(1.0, 1.5, 1.2), Vector3.new(-1.1, -0.3, 1.2), "Brown")
	createVoxel("BackRightLeg", Vector3.new(1.0, 1.5, 1.2), Vector3.new(1.1, -0.3, 1.2), "Brown")

	-- Back hump / shoulders
	createVoxel("Shoulder", Vector3.new(3.0, 0.8, 2.4), Vector3.new(0, 0.9, -0.2), "Brown")

	-- Tail (stub)
	createVoxel("Tail", Vector3.new(0.6, 0.6, 0.6), Vector3.new(0, 0.3, 1.8), "Brown")

	model.PrimaryPart = torso
	model.Parent = petModelsFolder
	model:PivotTo(CFrame.new(0, 3, 0))

	print("Mighty Bear voxel pet model created in ReplicatedStorage > PetModels")
	return model
end

createMightyBear()


