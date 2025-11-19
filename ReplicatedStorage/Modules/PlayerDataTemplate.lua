-- PlayerDataTemplate.lua
-- Provides per-player data accessors

local PlayerDataTemplate = {}
local data = {}
local updateHook = nil

local function applyData(newData)
	data = newData or {}
	if updateHook then
		local success, err = pcall(function()
			updateHook(data)
		end)
		if not success then
			warn("PlayerDataTemplate update hook error: " .. tostring(err))
		end
	end
end

function PlayerDataTemplate.GetData()
	return data
end

function PlayerDataTemplate.UpdateData(newData)
	applyData(newData)
end

function PlayerDataTemplate.SetUpdateHook(callback)
	updateHook = callback
end

return PlayerDataTemplate

