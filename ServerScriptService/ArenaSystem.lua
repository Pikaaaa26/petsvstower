-- ArenaSystem.lua
-- Handles Arena PvP battles

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

-- Cache module references
local Modules = ReplicatedStorage:WaitForChild("Modules")
local StatCalculator = require(Modules:WaitForChild("StatCalculator"))
local DataManager = require(Modules:WaitForChild("DataManager"))

local ArenaSystem = {}

-- Arena state
ArenaSystem.ActiveMatches = {}
ArenaSystem.Queue = {}

-- RemoteEvents
local queueEvent = Instance.new("RemoteEvent")
queueEvent.Name = "QueueArena"
queueEvent.Parent = ReplicatedStorage

local matchResultEvent = Instance.new("RemoteEvent")
matchResultEvent.Name = "ArenaMatchResult"
matchResultEvent.Parent = ReplicatedStorage

-- Queue for matchmaking
queueEvent.OnServerEvent:Connect(function(player)
	-- Add to queue
	if not table.find(ArenaSystem.Queue, player) then
		table.insert(ArenaSystem.Queue, player)
	end
	
	-- Try to find match
	if #ArenaSystem.Queue >= 2 then
		local player1 = table.remove(ArenaSystem.Queue, 1)
		local player2 = table.remove(ArenaSystem.Queue, 1)
		
		ArenaSystem.StartMatch(player1, player2)
	end
end)

-- Start a match
function ArenaSystem.StartMatch(player1, player2)
	-- Teleport players to arena
	local arena = workspace:FindFirstChild("Arena")
	if not arena then
		warn("Arena not found!")
		return
	end
	
	local spawn1 = arena:FindFirstChild("Spawn1")
	local spawn2 = arena:FindFirstChild("Spawn2")
	
	if spawn1 and player1.Character then
		local root1 = player1.Character:FindFirstChild("HumanoidRootPart")
		if root1 then
			root1.CFrame = spawn1.CFrame
		else
			player1.Character:PivotTo(spawn1.CFrame)
		end
	end
	if spawn2 and player2.Character then
		local root2 = player2.Character:FindFirstChild("HumanoidRootPart")
		if root2 then
			root2.CFrame = spawn2.CFrame
		else
			player2.Character:PivotTo(spawn2.CFrame)
		end
	end
	
	-- Get player pets
	local p1Pets = ArenaSystem.GetPlayerPets(player1)
	local p2Pets = ArenaSystem.GetPlayerPets(player2)
	
	-- Spawn pets in arena
	local p1Spawned = ArenaSystem.SpawnPetsInArena(player1, p1Pets, spawn1)
	local p2Spawned = ArenaSystem.SpawnPetsInArena(player2, p2Pets, spawn2)
	
	-- Start battle
	local match = {
		player1 = player1,
		player2 = player2,
		pets1 = p1Spawned,
		pets2 = p2Spawned,
		startTime = tick()
	}
	
	table.insert(ArenaSystem.ActiveMatches, match)
	
	-- Start battle loop
	ArenaSystem.BattleLoop(match)
end

-- Get player's pets for battle
function ArenaSystem.GetPlayerPets(player)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return {}
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Return first 3 pets (or all if less than 3)
	local pets = {}
	for i = 1, math.min(3, #data.pets) do
		table.insert(pets, data.pets[i])
	end
	
	return pets
end

-- Spawn pets in arena
function ArenaSystem.SpawnPetsInArena(player, pets, spawnPoint)
	local spawned = {}
	
	for i, petData in ipairs(pets) do
		-- Create pet model (simplified for arena)
		local petModel = Instance.new("Model")
		petModel.Name = petData.name
		
		local part = Instance.new("Part")
		part.Name = "Torso"
		part.Size = Vector3.new(2, 2, 1)
		part.BrickColor = BrickColor.new("Bright blue")
		part.Parent = petModel
		
		local humanoid = Instance.new("Humanoid")
		humanoid.MaxHealth = petData.stats.HP or 100
		humanoid.Health = humanoid.MaxHealth
		humanoid.Parent = petModel
		
		petModel.PrimaryPart = part
		
		-- Position
		local offset = Vector3.new((i - 2) * 5, 0, 0)
		petModel:PivotTo(spawnPoint.CFrame + offset)
		petModel.Parent = workspace
		
		-- Store pet info
		local petInfo = {
			model = petModel,
			data = petData,
			stats = petData.stats
		}
		table.insert(spawned, petInfo)
	end
	
	return spawned
end

-- Battle loop
function ArenaSystem.BattleLoop(match)
	-- Simple turn-based or time-based battle
	-- For now, use a simple damage calculation system
	
	local maxTime = 60 -- 60 second battle
	local startTime = tick()
	
	local connection
	connection = game:GetService("RunService").Heartbeat:Connect(function()
		local elapsed = tick() - startTime
		
		-- Check if battle should end
		if elapsed > maxTime then
			-- Time's up - determine winner by remaining HP
			ArenaSystem.EndMatch(match, "time")
			connection:Disconnect()
			return
		end
		
		-- Simple combat: pets attack each other
		for _, pet1 in ipairs(match.pets1) do
			if pet1.model and pet1.model.Parent then
				for _, pet2 in ipairs(match.pets2) do
					if pet2.model and pet2.model.Parent then
						local distance = (pet1.model.PrimaryPart.Position - pet2.model.PrimaryPart.Position).Magnitude
						if distance < 10 then
							-- Attack
							local humanoid2 = pet2.model:FindFirstChildOfClass("Humanoid")
							if humanoid2 and humanoid2.Health > 0 then
								local rawDmg = (pet1.stats.ATK or 10)
								local damage = StatCalculator.CalculateDamage(rawDmg, pet2.stats.DEF or 10)
								humanoid2.Health = math.max(0, humanoid2.Health - damage)
								
								if humanoid2.Health <= 0 then
									-- Pet defeated
									pet2.model:Destroy()
								end
							end
						end
					end
				end
			end
		end
		
		-- Check win conditions
		local p1Alive = 0
		local p2Alive = 0
		
		for _, pet in ipairs(match.pets1) do
			if pet.model and pet.model.Parent then
				local humanoid = pet.model:FindFirstChildOfClass("Humanoid")
				if humanoid and humanoid.Health > 0 then
					p1Alive = p1Alive + 1
				end
			end
		end
		
		for _, pet in ipairs(match.pets2) do
			if pet.model and pet.model.Parent then
				local humanoid = pet.model:FindFirstChildOfClass("Humanoid")
				if humanoid and humanoid.Health > 0 then
					p2Alive = p2Alive + 1
				end
			end
		end
		
		if p1Alive == 0 then
			ArenaSystem.EndMatch(match, match.player2)
			connection:Disconnect()
		elseif p2Alive == 0 then
			ArenaSystem.EndMatch(match, match.player1)
			connection:Disconnect()
		end
	end)
end

-- End match
function ArenaSystem.EndMatch(match, winner)
	-- Remove from active matches
	for i, m in ipairs(ArenaSystem.ActiveMatches) do
		if m == match then
			table.remove(ArenaSystem.ActiveMatches, i)
			break
		end
	end
	
	-- Clean up pets
	for _, pet in ipairs(match.pets1) do
		if pet.model then
			pet.model:Destroy()
		end
	end
	for _, pet in ipairs(match.pets2) do
		if pet.model then
			pet.model:Destroy()
		end
	end
	
	-- Give rewards
	if winner == "time" then
		-- Draw
		matchResultEvent:FireClient(match.player1, "Draw", 50)
		matchResultEvent:FireClient(match.player2, "Draw", 50)
	else
		-- Winner gets more
		local winnerPlayer = winner
		local loserPlayer = (winner == match.player1) and match.player2 or match.player1
		
		-- Update player data
		local winnerData = winnerPlayer:FindFirstChild("PlayerData")
		if winnerData then
			local dataModule = require(winnerData)
			local data = dataModule.GetData()
			data.currency = data.currency + 200
			data.arenaWins = (data.arenaWins or 0) + 1
			dataModule.UpdateData(data)
			DataManager.SaveData(winnerPlayer, data)
		end
		
		local loserData = loserPlayer:FindFirstChild("PlayerData")
		if loserData then
			local dataModule = require(loserData)
			local data = dataModule.GetData()
			data.currency = data.currency + 50
			data.arenaLosses = (data.arenaLosses or 0) + 1
			dataModule.UpdateData(data)
			DataManager.SaveData(loserPlayer, data)
		end
		
		matchResultEvent:FireClient(winnerPlayer, "Victory", 200)
		matchResultEvent:FireClient(loserPlayer, "Defeat", 50)
	end
	
	-- Teleport back to hub
	task.wait(3)
	local hub = workspace:FindFirstChild("Hub")
		if hub then
			local hubSpawn = hub:FindFirstChild("Spawn")
			if hubSpawn then
				if match.player1.Character then
					local r1 = match.player1.Character:FindFirstChild("HumanoidRootPart")
					if r1 then
						r1.CFrame = hubSpawn.CFrame
					else
						match.player1.Character:PivotTo(hubSpawn.CFrame)
					end
				end
				if match.player2.Character then
					local r2 = match.player2.Character:FindFirstChild("HumanoidRootPart")
					if r2 then
						r2.CFrame = hubSpawn.CFrame
					else
						match.player2.Character:PivotTo(hubSpawn.CFrame)
					end
				end
			end
		end
end

return ArenaSystem


