-- DragonHatchling.lua
-- Voxel Dragon Hatchling pet model (legendary, wings & horns)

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

local function createDragonHatchling()
	local petModelsFolder = getPetModelsFolder()

	local existing = petModelsFolder:FindFirstChild("Dragon Hatchling")
	if existing then
		existing:Destroy()
	end

	local model = Instance.new("Model")
	model.Name = "Dragon Hatchling"

	-- Torso (slim-ish body)
	local torso = Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(2.6, 2.0, 3.0)
	torso.Material = Enum.Material.SmoothPlastic
	torso.BrickColor = BrickColor.new("Bright green")
	torso.TopSurface = Enum.SurfaceType.Smooth
	torso.BottomSurface = Enum.SurfaceType.Smooth
	torso.Anchored = false
	torso.CanCollide = false
	torso.CFrame = CFrame.new(0, 2.8, 0)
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
	petInfo.Value = "Dragon Hatchling - A tiny voxel dragon with big power."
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

	-- Head (facing -Z)
	local head = createVoxel("Head", Vector3.new(1.8, 1.6, 2.0), Vector3.new(0, 1.2, -2.0), "Bright green")

	-- Snout
	createVoxel("Snout", Vector3.new(1.2, 0.8, 1.0), Vector3.new(0, 0.8, -2.9), "Bright green")

	-- Eyes
	createVoxel("LeftEye", Vector3.new(0.35, 0.35, 0.2), Vector3.new(-0.4, 1.3, -2.7), "Really black")
	createVoxel("RightEye", Vector3.new(0.35, 0.35, 0.2), Vector3.new(0.4, 1.3, -2.7), "Really black")

	-- Horns
	createVoxel("LeftHorn", Vector3.new(0.3, 0.9, 0.3), Vector3.new(-0.5, 2.0, -1.5), "Dark stone grey")
	createVoxel("RightHorn", Vector3.new(0.3, 0.9, 0.3), Vector3.new(0.5, 2.0, -1.5), "Dark stone grey")

	-- Belly highlight
	createVoxel("Belly", Vector3.new(1.8, 1.2, 1.5), Vector3.new(0, -0.1, -0.4), "Lime green")

	-- Wings
	createVoxel("LeftWing", Vector3.new(0.4, 1.8, 1.6), Vector3.new(-1.6, 0.5, -0.2), "Br. yellowish green")
	createVoxel("RightWing", Vector3.new(0.4, 1.8, 1.6), Vector3.new(1.6, 0.5, -0.2), "Br. yellowish green")

	-- Tail (segmented)
	createVoxel("TailBase", Vector3.new(0.6, 0.8, 1.4), Vector3.new(0, 0.1, 1.6), "Bright green")
	createVoxel("TailMid", Vector3.new(0.5, 0.7, 1.3), Vector3.new(0, -0.1, 2.6), "Bright green")
	createVoxel("TailTip", Vector3.new(0.5, 0.7, 0.8), Vector3.new(0, -0.3, 3.5), "Dark green")

	-- Legs / claws
	createVoxel("FrontLeftLeg", Vector3.new(0.5, 0.9, 0.8), Vector3.new(-0.7, -0.6, -1.0), "Bright green")
	createVoxel("FrontRightLeg", Vector3.new(0.5, 0.9, 0.8), Vector3.new(0.7, -0.6, -1.0), "Bright green")
	createVoxel("BackLeftLeg", Vector3.new(0.6, 1.0, 0.9), Vector3.new(-0.9, -0.4, 1.0), "Bright green")
	createVoxel("BackRightLeg", Vector3.new(0.6, 1.0, 0.9), Vector3.new(0.9, -0.4, 1.0), "Bright green")

	model.PrimaryPart = torso
	model.Parent = petModelsFolder
	model:PivotTo(CFrame.new(0, 2.8, 0))

	print("Dragon Hatchling voxel pet model created in ReplicatedStorage > PetModels")
	return model
end

createDragonHatchling()


