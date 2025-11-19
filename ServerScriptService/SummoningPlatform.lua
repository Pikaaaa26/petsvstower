-- SummoningPlatform.lua
-- Sets up the summoning platform interaction

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local summonUIEvent = ReplicatedStorage:FindFirstChild("OpenSummoningUI")
if not summonUIEvent then
	summonUIEvent = Instance.new("RemoteEvent")
	summonUIEvent.Name = "OpenSummoningUI"
	summonUIEvent.Parent = ReplicatedStorage
end

local SummoningPlatform = {}
local initialized = false

-- Find or create summoning platform
local function SetupSummoningPlatform()
	-- Look for summoning platform in barns
	local barns = workspace:FindFirstChild("Barns")
	if not barns then
		barns = Instance.new("Folder")
		barns.Name = "Barns"
		barns.Parent = workspace
	end
	
	-- Create a default platform if none exists
	local platform = workspace:FindFirstChild("SummoningPlatform")
	if not platform then
		platform = Instance.new("Part")
		platform.Name = "SummoningPlatform"
		platform.Size = Vector3.new(10, 1, 10)
		platform.Position = Vector3.new(0, 1, 0)
		platform.BrickColor = BrickColor.new("Bright yellow")
		platform.Material = Enum.Material.Neon
		platform.Anchored = true
		platform.CanCollide = true
		platform.Parent = workspace
		
		-- Add label
		local billboard = Instance.new("BillboardGui")
		billboard.Size = UDim2.new(0, 200, 0, 50)
		billboard.StudsOffset = Vector3.new(0, 3, 0)
		billboard.Parent = platform
		
		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.Text = "Summoning Platform"
		label.TextColor3 = Color3.new(1, 1, 1)
		label.TextScaled = true
		label.Parent = billboard
	end
	
	-- Add ProximityPrompt
	local prompt = platform:FindFirstChild("SummonPrompt")
	if not prompt then
		prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SummonPrompt"
		prompt.ActionText = "Summon Pet"
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 10
		prompt.Parent = platform
		
		prompt.Triggered:Connect(function(player)
			-- Show summoning UI
			if summonUIEvent then
				summonUIEvent:FireClient(player)
			else
				warn("SummoningPlatform: OpenSummoningUI RemoteEvent missing")
			end
		end)
	end
end

function SummoningPlatform.Initialize()
	if initialized then
		return
	end
	initialized = true
	
	task.spawn(function()
		task.wait(2)
		SetupSummoningPlatform()
	end)
end

return SummoningPlatform
