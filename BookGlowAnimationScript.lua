-- BookGlowAnimationScript.lua
-- Script to animate pulsing glow on Wisdom Shrine book
-- Attach this script to the WisdomShrine model

local TweenService = game:GetService("TweenService")
local model = script.Parent

-- Wait for model to be fully loaded
local bookBase = model:WaitForChild("BookBase", 5)
if not bookBase then
	warn("WisdomShrine: BookBase not found, glow animation will not run")
	return
end

-- Find the wisdom light (PointLight on bookBase)
local wisdomLight = bookBase:FindFirstChildOfClass("PointLight")
if not wisdomLight then
	warn("WisdomShrine: WisdomLight not found on BookBase, glow animation will not run")
	return
end

-- Create pulsing glow animation
local function startPulseAnimation()
	local tweenInfo = TweenInfo.new(2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local goal = {Brightness = 3}
	local tween = TweenService:Create(wisdomLight, tweenInfo, goal)
	tween:Play()
end

-- Start the animation
startPulseAnimation()

