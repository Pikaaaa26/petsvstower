-- Chicken.lua
-- Voxel Chicken pet model (ranged, more upright)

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

local function createChicken()
	local petModelsFolder = getPetModelsFolder()

	local existing = petModelsFolder:FindFirstChild("Chicken")
	if existing then
		existing:Destroy()
	end

	local model = Instance.new("Model")
	model.Name = "Chicken"

	-- Torso (round-ish body)
	local torso = Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(2.0, 2.2, 2.0)
	torso.Material = Enum.Material.SmoothPlastic
	torso.BrickColor = BrickColor.new("White")
	torso.TopSurface = Enum.SurfaceType.Smooth
	torso.BottomSurface = Enum.SurfaceType.Smooth
	torso.Anchored = false
	torso.CanCollide = false
	torso.CFrame = CFrame.new(0, 2.5, 0)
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
	petInfo.Value = "Chicken - A speedy voxel chicken."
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

	-- Head (small cube on top/front, facing -Z)
	local head = createVoxel("Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 2.0, -0.6), "White")

	-- Beak & comb
	createVoxel("Beak", Vector3.new(0.5, 0.35, 0.6), Vector3.new(0, 1.7, -1.3), "Bright yellow")
	createVoxel("Comb", Vector3.new(0.4, 0.6, 0.3), Vector3.new(0, 2.6, -0.4), "Bright red")

	-- Eyes
	createVoxel("LeftEye", Vector3.new(0.25, 0.25, 0.2), Vector3.new(-0.35, 1.9, -1.0), "Really black")
	createVoxel("RightEye", Vector3.new(0.25, 0.25, 0.2), Vector3.new(0.35, 1.9, -1.0), "Really black")

	-- Wings
	createVoxel("LeftWing", Vector3.new(0.3, 1.3, 1.2), Vector3.new(-1.15, 0.1, 0), "White")
	createVoxel("RightWing", Vector3.new(0.3, 1.3, 1.2), Vector3.new(1.15, 0.1, 0), "White")

	-- Legs / feet (slightly toward -Z for front)
	createVoxel("LeftLeg", Vector3.new(0.25, 0.8, 0.25), Vector3.new(-0.4, -0.9, -0.1), "Bright yellow")
	createVoxel("RightLeg", Vector3.new(0.25, 0.8, 0.25), Vector3.new(0.4, -0.9, -0.1), "Bright yellow")
	createVoxel("LeftFoot", Vector3.new(0.6, 0.2, 0.8), Vector3.new(-0.4, -1.3, -0.3), "Bright yellow")
	createVoxel("RightFoot", Vector3.new(0.6, 0.2, 0.8), Vector3.new(0.4, -1.3, -0.3), "Bright yellow")

	-- Tail fluff
	createVoxel("Tail", Vector3.new(1.0, 1.0, 0.8), Vector3.new(0, 0.6, 1.0), "White")

	model.PrimaryPart = torso
	model.Parent = petModelsFolder
	model:PivotTo(CFrame.new(0, 2.5, 0))

	print("Chicken voxel pet model created in ReplicatedStorage > PetModels")
	return model
end

createChicken()


