-- PetModelHelper.lua
-- Consolidated pet model setup and welding logic

local PetModelHelper = {}

function PetModelHelper.EnsureWelds(petModel)
	if not petModel then
		return false
	end
	
	local hasWelds = false
	for _, descendant in ipairs(petModel:GetDescendants()) do
		if descendant:IsA("WeldConstraint") or descendant:IsA("Weld") then
			hasWelds = true
			break
		end
	end
	
	if hasWelds then
		return true
	end
	
	local torso = petModel:FindFirstChild("Torso")
	local head = petModel:FindFirstChild("Head")
	local humanoidRootPart = petModel:FindFirstChild("HumanoidRootPart")
	
	if not torso then
		return false
	end
	
	if head and not head:FindFirstChildOfClass("WeldConstraint") then
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = torso
		weld.Part1 = head
		weld.Parent = torso
	end
	
	if humanoidRootPart and not humanoidRootPart:FindFirstChildOfClass("WeldConstraint") then
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = torso
		weld.Part1 = humanoidRootPart
		weld.Parent = torso
	end
	
	for _, part in ipairs(petModel:GetChildren()) do
		if part:IsA("BasePart") and part ~= torso and part ~= humanoidRootPart then
			local existingWeld = part:FindFirstChildOfClass("WeldConstraint")
			if not existingWeld then
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = torso
				weld.Part1 = part
				weld.Parent = torso
			end
		end
	end
	
	return true
end

function PetModelHelper.SetupPrimaryPart(petModel)
	if not petModel then
		return false
	end
	
	if petModel.PrimaryPart then
		return true
	end
	
	local torso = petModel:FindFirstChild("Torso") or petModel:FindFirstChild("HumanoidRootPart")
	if torso and torso:IsA("BasePart") then
		petModel.PrimaryPart = torso
		return true
	end
	
	for _, child in ipairs(petModel:GetDescendants()) do
		if child:IsA("BasePart") then
			petModel.PrimaryPart = child
			return true
		end
	end
	
	return false
end

function PetModelHelper.PrepareModel(petModel)
	if not petModel then
		return false
	end
	
	PetModelHelper.EnsureWelds(petModel)
	return PetModelHelper.SetupPrimaryPart(petModel)
end

return PetModelHelper

