-- BasicCat.lua
-- Voxel Basic Cat pet model, matching game pet requirements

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

local function createBasicCat()
	local petModelsFolder = getPetModelsFolder()

	-- Remove existing model
	local existing = petModelsFolder:FindFirstChild("Basic Cat")
	if existing then
		existing:Destroy()
	end

	local model = Instance.new("Model")
	model.Name = "Basic Cat"

	-- Torso
	local torso = Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(2.3, 1.6, 3)
	torso.Material = Enum.Material.SmoothPlastic
	torso.BrickColor = BrickColor.new("Medium stone grey")
	torso.TopSurface = Enum.SurfaceType.Smooth
	torso.BottomSurface = Enum.SurfaceType.Smooth
	torso.Anchored = false
	torso.CanCollide = false
	torso.CFrame = CFrame.new(0, 2.3, 0)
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
	petInfo.Value = "Basic Cat - A simple voxel cat companion."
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

	-- Head (on front of body, facing -Z like Swift Rabbit)
	local head = createVoxel("Head", Vector3.new(1.8, 1.6, 1.8), Vector3.new(0, 1.1, -2), "Medium stone grey")

	-- Face details (slightly further forward than head center)
	createVoxel("LeftEye", Vector3.new(0.3, 0.3, 0.2), Vector3.new(-0.4, 1.3, -2.7), "Really black")
	createVoxel("RightEye", Vector3.new(0.3, 0.3, 0.2), Vector3.new(0.4, 1.3, -2.7), "Really black")
	createVoxel("Nose", Vector3.new(0.25, 0.2, 0.2), Vector3.new(0, 0.9, -2.8), "Bright yellow")

	-- Ears (triangular-ish cubes on top)
	createVoxel("LeftEar", Vector3.new(0.5, 0.7, 0.4), Vector3.new(-0.6, 2.0, -1.7), "Medium stone grey")
	createVoxel("RightEar", Vector3.new(0.5, 0.7, 0.4), Vector3.new(0.6, 2.0, -1.7), "Medium stone grey")

	-- Front paws (sitting)
	createVoxel("FrontLeftPaw", Vector3.new(0.5, 0.5, 0.8), Vector3.new(-0.6, -0.7, -1.2), "Medium stone grey")
	createVoxel("FrontRightPaw", Vector3.new(0.5, 0.5, 0.8), Vector3.new(0.6, -0.7, -1.2), "Medium stone grey")

	-- Back legs (folded)
	createVoxel("BackLeftLeg", Vector3.new(0.7, 0.8, 1.3), Vector3.new(-0.8, -0.4, 1.0), "Medium stone grey")
	createVoxel("BackRightLeg", Vector3.new(0.7, 0.8, 1.3), Vector3.new(0.8, -0.4, 1.0), "Medium stone grey")

	-- Tail (thin, up)
	createVoxel("TailBase", Vector3.new(0.3, 0.8, 0.3), Vector3.new(0, 0.3, 1.7), "Medium stone grey")
	createVoxel("TailTip", Vector3.new(0.3, 0.8, 0.3), Vector3.new(0, 1.1, 1.6), "Medium stone grey")

	model.PrimaryPart = torso
	model.Parent = petModelsFolder
	model:PivotTo(CFrame.new(0, 2.3, 0))

	print("Basic Cat voxel pet model created in ReplicatedStorage > PetModels")
	return model
end

createBasicCat()


