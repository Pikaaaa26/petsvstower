-- TowerTeamSystem.lua
-- Handles tower team selection (max 3 pets)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

-- Cache module references
local Modules = ReplicatedStorage:WaitForChild("Modules")
local DataManager = require(Modules:WaitForChild("DataManager"))
local NotificationSystem = require(ServerScriptService:WaitForChild("NotificationSystem"))

local TowerTeamSystem = {}

TowerTeamSystem.MAX_TEAM_SIZE = 3

-- RemoteEvents
local addToTeamEvent = Instance.new("RemoteEvent")
addToTeamEvent.Name = "AddToTowerTeam"
addToTeamEvent.Parent = ReplicatedStorage

local removeFromTeamEvent = Instance.new("RemoteEvent")
removeFromTeamEvent.Name = "RemoveFromTowerTeam"
removeFromTeamEvent.Parent = ReplicatedStorage

local clearTeamEvent = Instance.new("RemoteEvent")
clearTeamEvent.Name = "ClearTowerTeam"
clearTeamEvent.Parent = ReplicatedStorage

-- Add pet to tower team
addToTeamEvent.OnServerEvent:Connect(function(player, petId)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Initialize tower team if needed
	if not data.towerTeam then
		data.towerTeam = {}
	end
	
	-- Check if team is full
	if #data.towerTeam >= TowerTeamSystem.MAX_TEAM_SIZE then
		NotificationSystem.Error(player, "Tower team is full! Maximum " .. TowerTeamSystem.MAX_TEAM_SIZE .. " pets.")
		return
	end
	
	-- Check if pet exists
	local petData = nil
	for _, pet in ipairs(data.pets) do
		if pet.id == petId then
			petData = pet
			break
		end
	end
	
	if not petData then
		NotificationSystem.Error(player, "Pet not found!")
		return
	end
	
	-- Check if already in team
	if table.find(data.towerTeam, petId) then
		NotificationSystem.Error(player, "Pet is already in tower team!")
		return
	end
	
	-- Auto-retrieve from barn if deployed
	local deployedIndex = table.find(data.deployedPets or {}, petId)
	if deployedIndex then
		table.remove(data.deployedPets, deployedIndex)
		
		-- Remove pet model from barn
		local PetManager = require(ServerScriptService:WaitForChild("PetManager"))
		if PetManager.PlayerPets[player] then
			for i, petInfo in ipairs(PetManager.PlayerPets[player]) do
				if petInfo.data and petInfo.data.id == petId then
					if petInfo.model and petInfo.model.Parent then
						petInfo.model:Destroy()
					end
					table.remove(PetManager.PlayerPets[player], i)
					break
				end
			end
		end
	end
	
	-- Add to team
	table.insert(data.towerTeam, petId)
	
	-- Update data
	dataModule.UpdateData(data)
	DataManager.SaveData(player, data)
	
	NotificationSystem.Success(player, petData.name .. " added to tower team! (Auto-retrieved from barn if deployed)")
end)

-- Remove pet from tower team
removeFromTeamEvent.OnServerEvent:Connect(function(player, petId)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	-- Initialize tower team if needed
	if not data.towerTeam then
		data.towerTeam = {}
	end
	
	-- Find and remove pet
	local petIndex = table.find(data.towerTeam, petId)
	if not petIndex then
		NotificationSystem.Error(player, "Pet is not in tower team!")
		return
	end
	
	table.remove(data.towerTeam, petIndex)
	
	-- Update data
	dataModule.UpdateData(data)
	DataManager.SaveData(player, data)
	
	NotificationSystem.Success(player, "Pet removed from tower team!")
end)

-- Clear tower team
clearTeamEvent.OnServerEvent:Connect(function(player)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	
	data.towerTeam = {}
	
	-- Update data
	dataModule.UpdateData(data)
	DataManager.SaveData(player, data)
	
	NotificationSystem.Success(player, "Tower team cleared!")
end)

-- Get tower team
function TowerTeamSystem.GetTowerTeam(player)
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then
		return {}
	end
	
	local dataModule = require(playerData)
	local data = dataModule.GetData()
	return data.towerTeam or {}
end

return TowerTeamSystem

