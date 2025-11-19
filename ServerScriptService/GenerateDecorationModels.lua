-- GenerateDecorationModels.lua
-- CommandBar script to generate all decoration models in workspace for editing
-- Usage: Run this script in CommandBar or execute in Studio

local ServerScriptService = game:GetService("ServerScriptService")
local DecorationModelGenerator = require(ServerScriptService.DecorationModelGenerator)

-- Create a folder to hold all generated models
local modelsFolder = workspace:FindFirstChild("DecorationModels")
if not modelsFolder then
	modelsFolder = Instance.new("Folder")
	modelsFolder.Name = "DecorationModels"
	modelsFolder.Parent = workspace
end

-- Clear existing models
modelsFolder:ClearAllChildren()

-- Generate all decoration models
local decorations = {
	"Training Dummy",
	"Armor Stand",
	"Speed Track",
	"Wisdom Shrine",
	"Health Fountain",
	"Master Statue"
}

local spacing = 10 -- Space between models
local startX = 0
local currentX = startX

for i, decorationName in ipairs(decorations) do
	local model = DecorationModelGenerator.CreateDecorationModel(decorationName)
	if model then
		model.Name = decorationName
		
		-- Position models in a row
		if model.PrimaryPart then
			model:PivotTo(CFrame.new(currentX, 0, 0))
		else
			model:MoveTo(Vector3.new(currentX, 0, 0))
		end
		
		model.Parent = modelsFolder
		
		-- Move to next position (estimate width based on model)
		currentX = currentX + spacing
		
		print("Generated: " .. decorationName)
	else
		warn("Failed to generate: " .. decorationName)
	end
end

print("All decoration models generated in workspace.DecorationModels")
print("You can now edit these models and save them as templates!")

