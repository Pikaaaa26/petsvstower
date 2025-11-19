-- PlayerDataHelper.lua
-- Centralized helper for player data access patterns

local PlayerDataHelper = {}

function PlayerDataHelper.GetData(player)
	if not player then return nil end
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then return nil end
	
	local success, dataModule = pcall(function()
		return require(playerData)
	end)
	
	if not success or not dataModule then
		return nil
	end
	
	return dataModule.GetData()
end

function PlayerDataHelper.UpdateData(player, newData)
	if not player or not newData then return false end
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then return false end
	
	local success, dataModule = pcall(function()
		return require(playerData)
	end)
	
	if not success or not dataModule then
		return false
	end
	
	dataModule.UpdateData(newData)
	return true
end

function PlayerDataHelper.GetDataModule(player)
	if not player then return nil end
	local playerData = player:FindFirstChild("PlayerData")
	if not playerData then return nil end
	
	local success, dataModule = pcall(function()
		return require(playerData)
	end)
	
	if success and dataModule then
		return dataModule
	end
	return nil
end

return PlayerDataHelper

