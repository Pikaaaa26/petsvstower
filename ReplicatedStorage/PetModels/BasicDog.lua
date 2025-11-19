-- BasicDog.lua
-- Voxel Basic Dog pet model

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

local function createBasicDog()
	local petModelsFolder = getPetModelsFolder()

	local existing = petModelsFolder:FindFirstChild("Basic Dog")
	if existing then
		existing:Destroy()
	end

	local model = Instance.new("Model")
	model.Name = "Basic Dog"

	-- Torso
	local torso = Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(2.6, 1.8, 3.2)
	torso.Material = Enum.Material.SmoothPlastic
	torso.BrickColor = BrickColor.new("Reddish brown")
	torso.TopSurface = Enum.SurfaceType.Smooth
	torso.BottomSurface = Enum.SurfaceType.Smooth
	torso.Anchored = false
	torso.CanCollide = false
	torso.CFrame = CFrame.new(0, 2.4, 0)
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
	petInfo.Value = "Basic Dog - A loyal voxel dog companion."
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

	-- Head (forward, facing -Z like Swift Rabbit)
	local head = createVoxel("Head", Vector3.new(1.8, 1.8, 2), Vector3.new(0, 1.1, -2.1), "Reddish brown")

	-- Muzzle
	createVoxel("Muzzle", Vector3.new(1.2, 0.8, 1), Vector3.new(0, 0.5, -3.0), "Nougat")

	-- Eyes & nose
	createVoxel("LeftEye", Vector3.new(0.35, 0.35, 0.2), Vector3.new(-0.4, 1.3, -2.9), "Really black")
	createVoxel("RightEye", Vector3.new(0.35, 0.35, 0.2), Vector3.new(0.4, 1.3, -2.9), "Really black")
	createVoxel("Nose", Vector3.new(0.3, 0.25, 0.25), Vector3.new(0, 0.7, -3.4), "Really black")

	-- Floppy ears
	createVoxel("LeftEar", Vector3.new(0.4, 1.0, 0.3), Vector3.new(-0.9, 1.3, -1.8), "Reddish brown")
	createVoxel("RightEar", Vector3.new(0.4, 1.0, 0.3), Vector3.new(0.9, 1.3, -1.8), "Reddish brown")

	-- Front paws (sitting)
	createVoxel("FrontLeftPaw", Vector3.new(0.6, 0.5, 0.9), Vector3.new(-0.8, -0.7, -1.3), "Reddish brown")
	createVoxel("FrontRightPaw", Vector3.new(0.6, 0.5, 0.9), Vector3.new(0.8, -0.7, -1.3), "Reddish brown")

	-- Back legs (more chunky)
	createVoxel("BackLeftLeg", Vector3.new(0.8, 1.0, 1.4), Vector3.new(-0.9, -0.3, 1.2), "Reddish brown")
	createVoxel("BackRightLeg", Vector3.new(0.8, 1.0, 1.4), Vector3.new(0.9, -0.3, 1.2), "Reddish brown")

	-- Tail
	createVoxel("TailBase", Vector3.new(0.4, 0.6, 0.4), Vector3.new(0, 0.4, 1.9), "Reddish brown")
	createVoxel("TailTip", Vector3.new(0.4, 0.8, 0.4), Vector3.new(0, 1.0, 1.8), "Reddish brown")

	model.PrimaryPart = torso
	model.Parent = petModelsFolder
	model:PivotTo(CFrame.new(0, 2.4, 0))

	print("Basic Dog voxel pet model created in ReplicatedStorage > PetModels")
	return model
end

createBasicDog()


