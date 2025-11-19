-- CreatePetModels.lua
-- CommandBar script to create all pet models from PetData
-- Run this in Roblox Studio Command Bar (View > Command Bar)
-- Usage: Just paste and run in Command Bar

local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Load PetData module with error handling
local Modules = ReplicatedStorage:FindFirstChild("Modules")
if not Modules then
	error("ReplicatedStorage.Modules not found! Make sure PetData.lua is in ReplicatedStorage/Modules/")
end

local PetDataModule = Modules:FindFirstChild("PetData")
if not PetDataModule then
	error("PetData module not found! Make sure PetData.lua exists in ReplicatedStorage/Modules/")
end

-- Require the module
local success, PetData = pcall(function()
	return require(PetDataModule)
end)

if not success then
	error("Failed to require PetData module: " .. tostring(PetData))
end

if not PetData then
	error("PetData module returned nil!")
end

-- Check if module executed fully by checking for expected properties
if not PetData.Rarity then
	warn("PetData.Rarity is missing - module may not have executed fully")
end

if not PetData.Skills then
	warn("PetData.Skills is missing - module may not have executed fully")
end

-- Debug: Print what PetData contains
print("PetData module loaded successfully")
local keys = {}
for key, value in pairs(PetData) do
	table.insert(keys, key)
	if type(value) == "table" then
		local length = "N/A"
		if #value > 0 or next(value) then
			length = tostring(#value)
		end
		print("  " .. key .. " = table (length: " .. length .. ")")
	else
		print("  " .. key .. " = " .. type(value))
	end
end
print("PetData keys: " .. table.concat(keys, ", "))

-- Try to access Pets directly
print("\nChecking PetData.Pets...")
if PetData.Pets then
	print("PetData.Pets exists! Type: " .. type(PetData.Pets) .. ", Length: " .. tostring(#PetData.Pets))
else
	print("PetData.Pets is nil!")
	-- Try alternative access methods
	if PetData["Pets"] then
		print("Found PetData['Pets'] instead!")
		PetData.Pets = PetData["Pets"]
	end
end

-- Rarity colors
local RarityColors = {
	Common = BrickColor.new("Medium stone grey"),
	Rare = BrickColor.new("Bright blue"),
	Epic = BrickColor.new("Bright purple"),
	Legendary = BrickColor.new("Bright orange")
}

-- Rarity sizes (scale factor)
local RaritySizes = {
	Common = 1.0,
	Rare = 1.1,
	Epic = 1.2,
	Legendary = 1.3
}

-- Create a pet model
local function createPetModel(petData)
	-- Create model
	local petModel = Instance.new("Model")
	petModel.Name = petData.name
	
	-- Base size based on rarity
	local sizeMultiplier = RaritySizes[petData.rarity] or 1.0
	local rarityColor = RarityColors[petData.rarity] or BrickColor.new("White")
	
	-- Create Torso (main body part)
	local torso = Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(2 * sizeMultiplier, 2 * sizeMultiplier, 1.5 * sizeMultiplier)
	torso.BrickColor = rarityColor
	torso.Material = Enum.Material.SmoothPlastic
	torso.TopSurface = Enum.SurfaceType.Smooth
	torso.BottomSurface = Enum.SurfaceType.Smooth
	torso.Parent = petModel
	
	-- Create Head
	local head = Instance.new("Part")
	head.Name = "Head"
	head.Size = Vector3.new(1.5 * sizeMultiplier, 1.2 * sizeMultiplier, 1.2 * sizeMultiplier)
	head.BrickColor = rarityColor
	head.Material = Enum.Material.SmoothPlastic
	head.TopSurface = Enum.SurfaceType.Smooth
	head.BottomSurface = Enum.SurfaceType.Smooth
	head.Position = torso.Position + Vector3.new(0, (torso.Size.Y/2 + head.Size.Y/2), 0)
	head.Parent = petModel
	
	-- Create HumanoidRootPart (required for Humanoid)
	local humanoidRootPart = Instance.new("Part")
	humanoidRootPart.Name = "HumanoidRootPart"
	humanoidRootPart.Size = Vector3.new(2, 2, 1)
	humanoidRootPart.Transparency = 1
	humanoidRootPart.CanCollide = false
	humanoidRootPart.Position = torso.Position
	humanoidRootPart.Parent = petModel
	
	-- Add Humanoid
	local humanoid = Instance.new("Humanoid")
	humanoid.MaxHealth = petData.baseStats.HP or 100
	humanoid.Health = humanoid.MaxHealth
	humanoid.WalkSpeed = petData.baseStats.SPD or 10
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.Parent = petModel
	
	-- Set PrimaryPart
	petModel.PrimaryPart = torso
	
	-- Weld Head to Torso
	local headWeld = Instance.new("WeldConstraint")
	headWeld.Part0 = torso
	headWeld.Part1 = head
	headWeld.Parent = torso
	
	-- Weld HumanoidRootPart to Torso
	local rootWeld = Instance.new("WeldConstraint")
	rootWeld.Part0 = torso
	rootWeld.Part1 = humanoidRootPart
	rootWeld.Parent = torso
	
	-- Add pet-specific details based on name
	if petData.name:find("Cat") then
		-- Cat: Add ears
		local leftEar = Instance.new("Part")
		leftEar.Name = "LeftEar"
		leftEar.Size = Vector3.new(0.3 * sizeMultiplier, 0.5 * sizeMultiplier, 0.3 * sizeMultiplier)
		leftEar.BrickColor = rarityColor
		leftEar.Material = Enum.Material.SmoothPlastic
		leftEar.Position = head.Position + Vector3.new(-head.Size.X/2 - 0.2, head.Size.Y/2, 0)
		leftEar.Parent = petModel
		
		local rightEar = Instance.new("Part")
		rightEar.Name = "RightEar"
		rightEar.Size = Vector3.new(0.3 * sizeMultiplier, 0.5 * sizeMultiplier, 0.3 * sizeMultiplier)
		rightEar.BrickColor = rarityColor
		rightEar.Material = Enum.Material.SmoothPlastic
		rightEar.Position = head.Position + Vector3.new(head.Size.X/2 + 0.2, head.Size.Y/2, 0)
		rightEar.Parent = petModel
		
		-- Weld ears
		local leftEarWeld = Instance.new("WeldConstraint")
		leftEarWeld.Part0 = head
		leftEarWeld.Part1 = leftEar
		leftEarWeld.Parent = head
		
		local rightEarWeld = Instance.new("WeldConstraint")
		rightEarWeld.Part0 = head
		rightEarWeld.Part1 = rightEar
		rightEarWeld.Parent = head
		
	elseif petData.name:find("Dog") then
		-- Dog: Add floppy ears
		local leftEar = Instance.new("Part")
		leftEar.Name = "LeftEar"
		leftEar.Size = Vector3.new(0.4 * sizeMultiplier, 0.6 * sizeMultiplier, 0.2 * sizeMultiplier)
		leftEar.BrickColor = rarityColor
		leftEar.Material = Enum.Material.SmoothPlastic
		leftEar.Position = head.Position + Vector3.new(-head.Size.X/2 - 0.1, head.Size.Y/3, 0)
		leftEar.Parent = petModel
		
		local rightEar = Instance.new("Part")
		rightEar.Name = "RightEar"
		rightEar.Size = Vector3.new(0.4 * sizeMultiplier, 0.6 * sizeMultiplier, 0.2 * sizeMultiplier)
		rightEar.BrickColor = rarityColor
		rightEar.Material = Enum.Material.SmoothPlastic
		rightEar.Position = head.Position + Vector3.new(head.Size.X/2 + 0.1, head.Size.Y/3, 0)
		rightEar.Parent = petModel
		
		-- Weld ears
		local leftEarWeld = Instance.new("WeldConstraint")
		leftEarWeld.Part0 = head
		leftEarWeld.Part1 = leftEar
		leftEarWeld.Parent = head
		
		local rightEarWeld = Instance.new("WeldConstraint")
		rightEarWeld.Part0 = head
		rightEarWeld.Part1 = rightEar
		rightEarWeld.Parent = head
		
	elseif petData.name:find("Chicken") then
		-- Chicken: Add beak and comb
		local beak = Instance.new("Part")
		beak.Name = "Beak"
		beak.Size = Vector3.new(0.3 * sizeMultiplier, 0.2 * sizeMultiplier, 0.4 * sizeMultiplier)
		beak.BrickColor = BrickColor.new("Bright yellow")
		beak.Material = Enum.Material.SmoothPlastic
		beak.Position = head.Position + Vector3.new(0, 0, head.Size.Z/2 + beak.Size.Z/2)
		beak.Parent = petModel
		
		local comb = Instance.new("Part")
		comb.Name = "Comb"
		comb.Size = Vector3.new(0.2 * sizeMultiplier, 0.4 * sizeMultiplier, 0.1 * sizeMultiplier)
		comb.BrickColor = BrickColor.new("Bright red")
		comb.Material = Enum.Material.SmoothPlastic
		comb.Position = head.Position + Vector3.new(0, head.Size.Y/2 + comb.Size.Y/2, 0)
		comb.Parent = petModel
		
		-- Weld beak and comb
		local beakWeld = Instance.new("WeldConstraint")
		beakWeld.Part0 = head
		beakWeld.Part1 = beak
		beakWeld.Parent = head
		
		local combWeld = Instance.new("WeldConstraint")
		combWeld.Part0 = head
		combWeld.Part1 = comb
		combWeld.Parent = head
		
	elseif petData.name:find("Rabbit") then
		-- Rabbit: Add long ears
		local leftEar = Instance.new("Part")
		leftEar.Name = "LeftEar"
		leftEar.Size = Vector3.new(0.2 * sizeMultiplier, 1.2 * sizeMultiplier, 0.2 * sizeMultiplier)
		leftEar.BrickColor = rarityColor
		leftEar.Material = Enum.Material.SmoothPlastic
		leftEar.Position = head.Position + Vector3.new(-head.Size.X/2 - 0.1, head.Size.Y/2 + leftEar.Size.Y/2, 0)
		leftEar.Parent = petModel
		
		local rightEar = Instance.new("Part")
		rightEar.Name = "RightEar"
		rightEar.Size = Vector3.new(0.2 * sizeMultiplier, 1.2 * sizeMultiplier, 0.2 * sizeMultiplier)
		rightEar.BrickColor = rarityColor
		rightEar.Material = Enum.Material.SmoothPlastic
		rightEar.Position = head.Position + Vector3.new(head.Size.X/2 + 0.1, head.Size.Y/2 + rightEar.Size.Y/2, 0)
		rightEar.Parent = petModel
		
		-- Weld ears
		local leftEarWeld = Instance.new("WeldConstraint")
		leftEarWeld.Part0 = head
		leftEarWeld.Part1 = leftEar
		leftEarWeld.Parent = head
		
		local rightEarWeld = Instance.new("WeldConstraint")
		rightEarWeld.Part0 = head
		rightEarWeld.Part1 = rightEar
		rightEarWeld.Parent = head
		
	elseif petData.name:find("Bear") then
		-- Bear: Larger, add small ears
		local leftEar = Instance.new("Part")
		leftEar.Name = "LeftEar"
		leftEar.Size = Vector3.new(0.4 * sizeMultiplier, 0.4 * sizeMultiplier, 0.3 * sizeMultiplier)
		leftEar.BrickColor = BrickColor.new("Brown")
		leftEar.Material = Enum.Material.SmoothPlastic
		leftEar.Position = head.Position + Vector3.new(-head.Size.X/2 - 0.15, head.Size.Y/2, 0)
		leftEar.Parent = petModel
		
		local rightEar = Instance.new("Part")
		rightEar.Name = "RightEar"
		rightEar.Size = Vector3.new(0.4 * sizeMultiplier, 0.4 * sizeMultiplier, 0.3 * sizeMultiplier)
		rightEar.BrickColor = BrickColor.new("Brown")
		rightEar.Material = Enum.Material.SmoothPlastic
		rightEar.Position = head.Position + Vector3.new(head.Size.X/2 + 0.15, head.Size.Y/2, 0)
		rightEar.Parent = petModel
		
		-- Weld ears
		local leftEarWeld = Instance.new("WeldConstraint")
		leftEarWeld.Part0 = head
		leftEarWeld.Part1 = leftEar
		leftEarWeld.Parent = head
		
		local rightEarWeld = Instance.new("WeldConstraint")
		rightEarWeld.Part0 = head
		rightEarWeld.Part1 = rightEar
		rightEarWeld.Parent = head
		
	elseif petData.name:find("Dragon") then
		-- Dragon: Add wings and horns
		local leftWing = Instance.new("Part")
		leftWing.Name = "LeftWing"
		leftWing.Size = Vector3.new(0.2 * sizeMultiplier, 1.5 * sizeMultiplier, 0.8 * sizeMultiplier)
		leftWing.BrickColor = rarityColor
		leftWing.Material = Enum.Material.SmoothPlastic
		leftWing.Position = torso.Position + Vector3.new(-torso.Size.X/2 - 0.3, 0, 0)
		leftWing.Parent = petModel
		
		local rightWing = Instance.new("Part")
		rightWing.Name = "RightWing"
		rightWing.Size = Vector3.new(0.2 * sizeMultiplier, 1.5 * sizeMultiplier, 0.8 * sizeMultiplier)
		rightWing.BrickColor = rarityColor
		rightWing.Material = Enum.Material.SmoothPlastic
		rightWing.Position = torso.Position + Vector3.new(torso.Size.X/2 + 0.3, 0, 0)
		rightWing.Parent = petModel
		
		local leftHorn = Instance.new("Part")
		leftHorn.Name = "LeftHorn"
		leftHorn.Size = Vector3.new(0.2 * sizeMultiplier, 0.6 * sizeMultiplier, 0.2 * sizeMultiplier)
		leftHorn.BrickColor = BrickColor.new("Dark stone grey")
		leftHorn.Material = Enum.Material.SmoothPlastic
		leftHorn.Position = head.Position + Vector3.new(-head.Size.X/3, head.Size.Y/2 + leftHorn.Size.Y/2, 0)
		leftHorn.Parent = petModel
		
		local rightHorn = Instance.new("Part")
		rightHorn.Name = "RightHorn"
		rightHorn.Size = Vector3.new(0.2 * sizeMultiplier, 0.6 * sizeMultiplier, 0.2 * sizeMultiplier)
		rightHorn.BrickColor = BrickColor.new("Dark stone grey")
		rightHorn.Material = Enum.Material.SmoothPlastic
		rightHorn.Position = head.Position + Vector3.new(head.Size.X/3, head.Size.Y/2 + rightHorn.Size.Y/2, 0)
		rightHorn.Parent = petModel
		
		-- Weld wings and horns
		local leftWingWeld = Instance.new("WeldConstraint")
		leftWingWeld.Part0 = torso
		leftWingWeld.Part1 = leftWing
		leftWingWeld.Parent = torso
		
		local rightWingWeld = Instance.new("WeldConstraint")
		rightWingWeld.Part0 = torso
		rightWingWeld.Part1 = rightWing
		rightWingWeld.Parent = torso
		
		local leftHornWeld = Instance.new("WeldConstraint")
		leftHornWeld.Part0 = head
		leftHornWeld.Part1 = leftHorn
		leftHornWeld.Parent = head
		
		local rightHornWeld = Instance.new("WeldConstraint")
		rightHornWeld.Part0 = head
		rightHornWeld.Part1 = rightHorn
		rightHornWeld.Parent = head
	end
	
	-- Add StringValue with pet data for reference
	local petInfo = Instance.new("StringValue")
	petInfo.Name = "PetInfo"
	petInfo.Value = petData.name .. " (" .. petData.rarity .. ")"
	petInfo.Parent = petModel
	
	return petModel
end

-- Main execution
local function main()
	-- Verify PetData module loaded correctly
	if not PetData then
		error("PetData module failed to load!")
		return
	end
	
	-- Try to get pets - use fallback if Pets is nil
	local pets = PetData.Pets
	
	if not pets then
		warn("PetData.Pets is nil! Attempting to reconstruct from GetPetsByRarity...")
		-- Try to get all pets by combining all rarities
		if PetData.GetPetsByRarity and PetData.Rarity then
			pets = {}
			for _, rarity in pairs(PetData.Rarity) do
				local rarityPets = PetData.GetPetsByRarity(rarity)
				for _, pet in ipairs(rarityPets) do
					table.insert(pets, pet)
				end
			end
			if #pets > 0 then
				print("Successfully reconstructed " .. #pets .. " pets from GetPetsByRarity")
			else
				error("Could not get pets from PetData module. Check for syntax errors in PetData.lua")
				return
			end
		else
			error("PetData.Pets is nil and GetPetsByRarity is not available! Check if PetData module has Pets table defined.")
			return
		end
	end
	
	if type(pets) ~= "table" then
		error("PetData.Pets is not a table! Got: " .. type(pets))
		return
	end
	
	if #pets == 0 then
		warn("PetData.Pets is empty! No pets to create models for.")
		return
	end
	
	print("Found " .. #pets .. " pets to create models for")
	
	-- Create folder for pet models
	local petModelsFolder = ReplicatedStorage:FindFirstChild("PetModels")
	if not petModelsFolder then
		petModelsFolder = Instance.new("Folder")
		petModelsFolder.Name = "PetModels"
		petModelsFolder.Parent = ReplicatedStorage
	end
	
	-- Clear existing models (optional - comment out if you want to keep existing)
	-- petModelsFolder:ClearAllChildren()
	
	-- Create models for all pets
	local createdCount = 0
	for _, petData in ipairs(pets) do
		-- Check if model already exists
		local existingModel = petModelsFolder:FindFirstChild(petData.name)
		if existingModel then
			print("Model already exists: " .. petData.name .. " - Skipping")
		else
			local petModel = createPetModel(petData)
			petModel.Parent = petModelsFolder
			createdCount = createdCount + 1
			print("Created model: " .. petData.name .. " (" .. petData.rarity .. ")")
		end
	end
	
	print("\n=== Pet Models Creation Complete ===")
	print("Created " .. createdCount .. " new pet models")
	print("Total models in PetModels folder: " .. #petModelsFolder:GetChildren())
	print("\nModels are located in: ReplicatedStorage > PetModels")
	print("You can now edit these models to add more details, animations, etc.")
end

-- Run the script
main()

