-- PlayerDataLoader.lua
-- Client-side script that waits for player data to be loaded
-- Note: Actual data loading happens server-side in DataManager

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer

print("PlayerDataLoader started for " .. player.Name)

-- Wait for character
player.CharacterAdded:Wait()
print("Character loaded for " .. player.Name)

-- Give server more time to initialize
task.wait(1)

-- Extended debugging for PlayerData
local function debugPlayerData()
	print("=== PlayerData Debug for " .. player.Name .. " ===")
	print("Player object: " .. tostring(player))
	print("Children in player:")
	for _, child in ipairs(player:GetChildren()) do
		print("  - " .. child.Name .. " (" .. child.ClassName .. ")")
	end
	print("=====================================")
end

-- Try to find PlayerData with extended timeout and debugging
local function findPlayerData()
	local maxAttempts = 10
	local waitTime = 2
	
	for attempt = 1, maxAttempts do
		print("Attempt " .. attempt .. " to find PlayerData for " .. player.Name)
		
		-- Check if PlayerData exists
		local playerData = player:FindFirstChild("PlayerData")
		if playerData then
			print("✅ PlayerData found on attempt " .. attempt .. " for " .. player.Name)
			return playerData
		end
		
		-- Debug what's available
		debugPlayerData()
		
		-- Wait before next attempt
		if attempt < maxAttempts then
			task.wait(waitTime)
		end
	end
	
	return nil
end

-- Main PlayerData loading
local playerData = findPlayerData()

if playerData then
	print("Player data loaded successfully for " .. player.Name)
	
	-- Test if we can require it
	local success, data = pcall(function()
		return require(playerData)
	end)
	
	if success then
		print("PlayerData module can be required successfully")
	else
		warn("PlayerData module failed to require: " .. tostring(data))
	end
else
	warn("❌ PlayerData NOT FOUND for " .. player.Name .. " after all attempts")
	warn("This indicates a server-side initialization issue")
end

-- The actual data loading and saving is handled entirely on the server
-- Client scripts should use RemoteEvents to request data updates or perform actions


