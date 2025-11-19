-- PetInventoryUI.lua
-- Enhanced pet and equipment inventory with tabs, selector dialog, and tower team display

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Get StatCalculator module
local Modules = ReplicatedStorage:WaitForChild("Modules")
local StatCalculator = require(Modules:WaitForChild("StatCalculator"))
local LevelConfig = require(Modules:WaitForChild("LevelConfig"))
local TowerFloorConfig = require(Modules:WaitForChild("TowerFloorConfig"))

-- RemoteEvents and RemoteFunctions
local getPlayerDataFunc = ReplicatedStorage:WaitForChild("GetPlayerData", 10)
local deployPetEvent = ReplicatedStorage:WaitForChild("DeployPet", 10)
local retrievePetEvent = ReplicatedStorage:WaitForChild("RetrievePet", 10)
local levelUpPetEvent = ReplicatedStorage:WaitForChild("LevelUpPet", 10)
local sellPetEvent = ReplicatedStorage:WaitForChild("SellPet", 10)
local addToTowerEvent = ReplicatedStorage:WaitForChild("AddToTowerTeam", 10)
local removeFromTowerEvent = ReplicatedStorage:WaitForChild("RemoveFromTowerTeam", 10)
local equipItemEvent = ReplicatedStorage:WaitForChild("EquipItem", 10)
local unequipItemEvent = ReplicatedStorage:WaitForChild("UnequipItem", 10)
local sellEquipmentEvent = ReplicatedStorage:WaitForChild("SellEquipment", 10)
local ascendEquipmentEvent = ReplicatedStorage:WaitForChild("AscendEquipment", 10)
local levelUpBarnEvent = ReplicatedStorage:WaitForChild("LevelUpBarn", 10)
local ascendPetEvent = ReplicatedStorage:WaitForChild("AscendPet", 10)
local setAutoSellEvent = ReplicatedStorage:WaitForChild("SetAutoSellConfig", 10)
local startTowerEvent = ReplicatedStorage:WaitForChild("StartTower", 10)
local openTowerUIEvent = ReplicatedStorage:FindFirstChild("OpenTowerUI")
local towerOpenInfoEvent = ReplicatedStorage:FindFirstChild("TowerOpenInfo")
local towerAddCommentEvent = ReplicatedStorage:FindFirstChild("TowerAddComment")
local towerDeleteCommentEvent = ReplicatedStorage:FindFirstChild("TowerDeleteComment")
local towerProgressUpdateEvent = ReplicatedStorage:FindFirstChild("TowerProgressUpdate")

if not (getPlayerDataFunc and deployPetEvent and retrievePetEvent and levelUpPetEvent and sellPetEvent and addToTowerEvent and removeFromTowerEvent and equipItemEvent and unequipItemEvent and sellEquipmentEvent and ascendEquipmentEvent and levelUpBarnEvent and ascendPetEvent) then
	warn("PetInventoryUI: One or more core RemoteEvents not found!")
	return
end

-- Create main UI
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "PetInventoryUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- ================= EQUIPMENT SELECTOR POPUP =================
local selectorPopup = Instance.new("Frame")
selectorPopup.Name = "SelectorPopup"
selectorPopup.Size = UDim2.new(0, 400, 0, 500)
selectorPopup.Position = UDim2.new(0.5, -200, 0.5, -250)
selectorPopup.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
selectorPopup.BorderSizePixel = 2
selectorPopup.BorderColor3 = Color3.fromRGB(200, 200, 200)
selectorPopup.Visible = false
selectorPopup.ZIndex = 10
selectorPopup.Parent = screenGui

local selectorTitle = Instance.new("TextLabel")
selectorTitle.Size = UDim2.new(1, 0, 0, 40)
selectorTitle.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
selectorTitle.Text = "Select Pet to Equip"
selectorTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
selectorTitle.Font = Enum.Font.GothamBold
selectorTitle.TextSize = 18
selectorTitle.ZIndex = 10
selectorTitle.Parent = selectorPopup

local selectorClose = Instance.new("TextButton")
selectorClose.Size = UDim2.new(0, 30, 0, 30)
selectorClose.Position = UDim2.new(1, -35, 0, 5)
selectorClose.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
selectorClose.Text = "X"
selectorClose.TextColor3 = Color3.fromRGB(255, 255, 255)
selectorClose.Font = Enum.Font.GothamBold
selectorClose.TextSize = 16
selectorClose.ZIndex = 10
selectorClose.Parent = selectorPopup

local selectorScroll = Instance.new("ScrollingFrame")
selectorScroll.Size = UDim2.new(1, -10, 1, -50)
selectorScroll.Position = UDim2.new(0, 5, 0, 45)
selectorScroll.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
selectorScroll.ScrollBarThickness = 8
selectorScroll.ZIndex = 10
selectorScroll.Parent = selectorPopup

local selectorLayout = Instance.new("UIListLayout")
selectorLayout.Padding = UDim.new(0, 5)
selectorLayout.SortOrder = Enum.SortOrder.LayoutOrder
selectorLayout.Parent = selectorScroll

-- ================= MAIN INVENTORY WINDOW =================
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 900, 0, 650)
mainFrame.Position = UDim2.new(0.5, -450, 0.5, -325)
mainFrame.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
mainFrame.BorderSizePixel = 2
mainFrame.BorderColor3 = Color3.fromRGB(200, 200, 200)
mainFrame.Visible = false
mainFrame.Parent = screenGui

-- Title bar
local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Size = UDim2.new(1, 0, 0, 40)
titleBar.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
titleBar.Parent = mainFrame

local title = Instance.new("TextLabel")
title.Name = "Title"
title.Size = UDim2.new(1, -40, 1, 0)
title.BackgroundTransparency = 1
title.Text = "Inventory"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 20
title.Parent = titleBar

local closeButton = Instance.new("TextButton")
closeButton.Name = "CloseButton"
closeButton.Size = UDim2.new(0, 30, 0, 30)
closeButton.Position = UDim2.new(1, -35, 0, 5)
closeButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
closeButton.Text = "X"
closeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
closeButton.Font = Enum.Font.GothamBold
closeButton.TextSize = 18
closeButton.Parent = titleBar

-- Tabs
local tabBar = Instance.new("Frame")
tabBar.Name = "TabBar"
tabBar.Size = UDim2.new(1, 0, 0, 35)
tabBar.Position = UDim2.new(0, 0, 0, 40)
tabBar.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
tabBar.Parent = mainFrame

local petsTab = Instance.new("TextButton")
petsTab.Name = "PetsTab"
petsTab.Size = UDim2.new(0, 150, 1, 0)
petsTab.BackgroundColor3 = Color3.fromRGB(70, 130, 180)
petsTab.Text = "PETS"
petsTab.TextColor3 = Color3.fromRGB(255, 255, 255)
petsTab.Font = Enum.Font.GothamBold
petsTab.TextSize = 16
petsTab.Parent = tabBar

local equipmentTab = Instance.new("TextButton")
equipmentTab.Name = "EquipmentTab"
equipmentTab.Size = UDim2.new(0, 150, 1, 0)
equipmentTab.Position = UDim2.new(0, 150, 0, 0)
equipmentTab.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
equipmentTab.Text = "EQUIPMENT"
equipmentTab.TextColor3 = Color3.fromRGB(255, 255, 255)
equipmentTab.Font = Enum.Font.GothamBold
equipmentTab.TextSize = 16
equipmentTab.Parent = tabBar

local barnTab = Instance.new("TextButton")
barnTab.Name = "BarnTab"
barnTab.Size = UDim2.new(0, 150, 1, 0)
barnTab.Position = UDim2.new(0, 300, 0, 0)
barnTab.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
barnTab.Text = "BARN"
barnTab.TextColor3 = Color3.fromRGB(255, 255, 255)
barnTab.Font = Enum.Font.GothamBold
barnTab.TextSize = 16
barnTab.Parent = tabBar

-- Content area
local contentArea = Instance.new("Frame")
contentArea.Name = "ContentArea"
contentArea.Size = UDim2.new(1, 0, 1, -75)
contentArea.Position = UDim2.new(0, 0, 0, 75)
contentArea.BackgroundTransparency = 1
contentArea.Parent = mainFrame

-- Grid container (left side)
local gridContainer = Instance.new("ScrollingFrame")
gridContainer.Name = "GridContainer"
gridContainer.Size = UDim2.new(0.5, -10, 1, 0)
gridContainer.Position = UDim2.new(0, 5, 0, 0)
gridContainer.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
gridContainer.BorderSizePixel = 1
gridContainer.ScrollBarThickness = 8
gridContainer.Parent = contentArea

local gridLayout = Instance.new("UIGridLayout")
gridLayout.CellSize = UDim2.new(0, 90, 0, 110)
gridLayout.CellPadding = UDim2.new(0, 5, 0, 5)
gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
gridLayout.Parent = gridContainer

-- Detail panel (right side)
local detailPanel = Instance.new("Frame")
detailPanel.Name = "DetailPanel"
detailPanel.Size = UDim2.new(0.5, -10, 1, 0)
detailPanel.Position = UDim2.new(0.5, 5, 0, 0)
detailPanel.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
detailPanel.BorderSizePixel = 1
detailPanel.Visible = false
detailPanel.Parent = contentArea

local detailScroll = Instance.new("ScrollingFrame")
detailScroll.Size = UDim2.new(1, 0, 1, 0)
detailScroll.BackgroundTransparency = 1
detailScroll.ScrollBarThickness = 8
detailScroll.Parent = detailPanel

local detailLayout = Instance.new("UIListLayout")
detailLayout.Padding = UDim.new(0, 5)
detailLayout.SortOrder = Enum.SortOrder.LayoutOrder
detailLayout.Parent = detailScroll

-- Barn manager panel (full content area)
local barnPanel = Instance.new("ScrollingFrame")
barnPanel.Name = "BarnPanel"
barnPanel.Size = UDim2.new(1, 0, 1, 0)
barnPanel.BackgroundTransparency = 1
barnPanel.ScrollBarThickness = 8
barnPanel.Visible = false
barnPanel.Parent = contentArea

local barnLayout = Instance.new("UIListLayout")
barnLayout.Padding = UDim.new(0, 5)
barnLayout.SortOrder = Enum.SortOrder.LayoutOrder
barnLayout.Parent = barnPanel

-- ================= TOWER TEAM DISPLAY (LEFT SIDE - SMALLER) =================
local towerTeamDisplay = Instance.new("Frame")
towerTeamDisplay.Name = "TowerTeamDisplay"
towerTeamDisplay.Size = UDim2.new(0, 140, 0, 300)
towerTeamDisplay.Position = UDim2.new(0, 10, 0, 100)
towerTeamDisplay.BackgroundColor3 = Color3.fromRGB(40, 40, 40)
towerTeamDisplay.BorderSizePixel = 2
towerTeamDisplay.BorderColor3 = Color3.fromRGB(200, 200, 200)
towerTeamDisplay.Parent = screenGui

-- Tower progress button (separate from barn/pets)
towerProgressButton = Instance.new("TextButton")
towerProgressButton.Name = "TowerProgressButton"
towerProgressButton.Size = UDim2.new(0, 160, 0, 40)
towerProgressButton.Position = UDim2.new(1, -180, 0, 40)
towerProgressButton.BackgroundColor3 = Color3.fromRGB(60, 60, 90)
towerProgressButton.TextColor3 = Color3.new(1, 1, 1)
towerProgressButton.Font = Enum.Font.GothamBold
towerProgressButton.TextSize = 14
towerProgressButton.Text = "Tower"
towerProgressButton.Parent = screenGui

-- Tower progress window
local towerWindow = Instance.new("Frame")
towerWindow.Name = "TowerProgressWindow"
towerWindow.Size = UDim2.new(0, 400, 0, 500)
towerWindow.Position = UDim2.new(0.5, -200, 0.5, -250)
towerWindow.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
towerWindow.BorderSizePixel = 2
towerWindow.BorderColor3 = Color3.fromRGB(200, 200, 200)
towerWindow.Visible = false
towerWindow.Parent = screenGui

local towerTitleBar = Instance.new("Frame")
towerTitleBar.Size = UDim2.new(1, 0, 0, 40)
towerTitleBar.BackgroundColor3 = Color3.fromRGB(60, 60, 90)
towerTitleBar.Parent = towerWindow

local towerTitleLabel = Instance.new("TextLabel")
towerTitleLabel.Size = UDim2.new(1, -40, 1, 0)
towerTitleLabel.BackgroundTransparency = 1
towerTitleLabel.Font = Enum.Font.GothamBold
towerTitleLabel.TextSize = 18
towerTitleLabel.TextColor3 = Color3.new(1, 1, 1)
towerTitleLabel.Text = "Tower Progress"
towerTitleLabel.Parent = towerTitleBar

local towerCloseButton = Instance.new("TextButton")
towerCloseButton.Size = UDim2.new(0, 30, 0, 30)
towerCloseButton.Position = UDim2.new(1, -35, 0, 5)
towerCloseButton.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
towerCloseButton.Text = "X"
towerCloseButton.TextColor3 = Color3.new(1, 1, 1)
towerCloseButton.Font = Enum.Font.GothamBold
towerCloseButton.TextSize = 16
towerCloseButton.Parent = towerTitleBar

local towerScroll = Instance.new("ScrollingFrame")
towerScroll.Name = "TowerScroll"
towerScroll.Size = UDim2.new(1, -10, 1, -90)
towerScroll.Position = UDim2.new(0, 5, 0, 45)
towerScroll.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
towerScroll.ScrollBarThickness = 8
towerScroll.Parent = towerWindow

local towerStartButton = Instance.new("TextButton")
towerStartButton.Name = "TowerStartButton"
towerStartButton.Size = UDim2.new(0, 200, 0, 30)
towerStartButton.Position = UDim2.new(0.5, -100, 1, -40)
towerStartButton.BackgroundColor3 = Color3.fromRGB(80, 120, 160)
towerStartButton.TextColor3 = Color3.fromRGB(255, 255, 255)
towerStartButton.Font = Enum.Font.GothamBold
towerStartButton.TextSize = 14
towerStartButton.Text = "Start"
towerStartButton.Parent = towerWindow

local towerLayout = Instance.new("UIListLayout")
towerLayout.Padding = UDim.new(0, 5)
towerLayout.SortOrder = Enum.SortOrder.LayoutOrder
towerLayout.Parent = towerScroll

-- Tower info window (for viewing/commenting on TowerInfo slabs)
local towerInfoWindow = Instance.new("Frame")
towerInfoWindow.Name = "TowerInfoWindow"
towerInfoWindow.Size = UDim2.new(0, 400, 0, 350)
towerInfoWindow.Position = UDim2.new(0.5, -200, 0.5, -175)
towerInfoWindow.BackgroundColor3 = Color3.fromRGB(35, 35, 55)
towerInfoWindow.BorderSizePixel = 2
towerInfoWindow.BorderColor3 = Color3.fromRGB(200, 200, 200)
towerInfoWindow.Visible = false
towerInfoWindow.Parent = screenGui

local towerInfoTitleBar = Instance.new("Frame")
towerInfoTitleBar.Size = UDim2.new(1, 0, 0, 32)
towerInfoTitleBar.BackgroundColor3 = Color3.fromRGB(55, 55, 90)
towerInfoTitleBar.Parent = towerInfoWindow

local towerInfoTitleLabel = Instance.new("TextLabel")
towerInfoTitleLabel.Size = UDim2.new(1, -40, 1, 0)
towerInfoTitleLabel.Position = UDim2.new(0, 8, 0, 0)
towerInfoTitleLabel.BackgroundTransparency = 1
towerInfoTitleLabel.Font = Enum.Font.GothamBold
towerInfoTitleLabel.TextSize = 18
towerInfoTitleLabel.TextColor3 = Color3.new(1, 1, 1)
towerInfoTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
towerInfoTitleLabel.Text = "Tower Info"
towerInfoTitleLabel.Parent = towerInfoTitleBar

local towerInfoClose = Instance.new("TextButton")
towerInfoClose.Size = UDim2.new(0, 28, 0, 28)
towerInfoClose.Position = UDim2.new(1, -32, 0, 2)
towerInfoClose.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
towerInfoClose.Text = "X"
towerInfoClose.TextColor3 = Color3.new(1, 1, 1)
towerInfoClose.Font = Enum.Font.GothamBold
towerInfoClose.TextSize = 16
towerInfoClose.Parent = towerInfoTitleBar

local towerInfoContent = Instance.new("Frame")
towerInfoContent.Size = UDim2.new(1, -10, 1, -42)
towerInfoContent.Position = UDim2.new(0, 5, 0, 38)
towerInfoContent.BackgroundTransparency = 1
towerInfoContent.Parent = towerInfoWindow

local towerInfoHeader = Instance.new("TextLabel")
towerInfoHeader.Size = UDim2.new(1, 0, 0, 40)
towerInfoHeader.BackgroundTransparency = 1
towerInfoHeader.Font = Enum.Font.Gotham
towerInfoHeader.TextSize = 16
towerInfoHeader.TextColor3 = Color3.new(1, 1, 1)
towerInfoHeader.TextWrapped = true
towerInfoHeader.TextXAlignment = Enum.TextXAlignment.Left
towerInfoHeader.TextYAlignment = Enum.TextYAlignment.Top
towerInfoHeader.Parent = towerInfoContent

local towerCommentsFrame = Instance.new("ScrollingFrame")
towerCommentsFrame.Name = "TowerComments"
towerCommentsFrame.Size = UDim2.new(1, 0, 0, 160)
towerCommentsFrame.Position = UDim2.new(0, 0, 0, 50)
towerCommentsFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
towerCommentsFrame.BorderSizePixel = 1
towerCommentsFrame.ScrollBarThickness = 8
towerCommentsFrame.Parent = towerInfoContent

local towerCommentsLayout = Instance.new("UIListLayout")
towerCommentsLayout.Padding = UDim.new(0, 4)
towerCommentsLayout.SortOrder = Enum.SortOrder.LayoutOrder
towerCommentsLayout.Parent = towerCommentsFrame

local commentBox = Instance.new("TextBox")
commentBox.Size = UDim2.new(1, 0, 0, 30)
commentBox.Position = UDim2.new(0, 0, 0, 220)
commentBox.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
commentBox.TextColor3 = Color3.new(1, 1, 1)
commentBox.Font = Enum.Font.Gotham
commentBox.TextSize = 14
commentBox.PlaceholderText = "Write a comment..."
commentBox.Parent = towerInfoContent

local commentButton = Instance.new("TextButton")
commentButton.Size = UDim2.new(0, 120, 0, 28)
commentButton.Position = UDim2.new(1, -125, 1, -32)
commentButton.BackgroundColor3 = Color3.fromRGB(80, 120, 160)
commentButton.TextColor3 = Color3.new(1, 1, 1)
commentButton.Font = Enum.Font.GothamBold
commentButton.TextSize = 14
commentButton.Text = "Post Comment"
commentButton.Parent = towerInfoContent

local teamTitle = Instance.new("TextLabel")
teamTitle.Size = UDim2.new(1, 0, 0, 25)
teamTitle.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
teamTitle.Text = "Tower Team"
teamTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
teamTitle.Font = Enum.Font.GothamBold
teamTitle.TextSize = 14
teamTitle.Parent = towerTeamDisplay

-- Create 3 pet slots (smaller)
local petSlots = {}
for i = 1, 3 do
	local slotFrame = Instance.new("TextButton")
	slotFrame.Name = "PetSlot" .. i
	slotFrame.Size = UDim2.new(1, -10, 0, 85)
	slotFrame.Position = UDim2.new(0, 5, 0, 30 + (i - 1) * 90)
	slotFrame.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
	slotFrame.BorderSizePixel = 1
	slotFrame.BorderColor3 = Color3.fromRGB(100, 100, 100)
	slotFrame.Text = ""
	slotFrame.Parent = towerTeamDisplay

	local petIcon = Instance.new("Frame")
	petIcon.Name = "PetIcon"
	petIcon.Size = UDim2.new(0, 50, 0, 50)
	petIcon.Position = UDim2.new(0, 5, 0, 5)
	petIcon.BackgroundColor3 = Color3.fromRGB(70, 70, 70)
	petIcon.Parent = slotFrame

	local petLabel = Instance.new("TextLabel")
	petLabel.Name = "PetLabel"
	petLabel.Size = UDim2.new(1, 0, 1, 0)
	petLabel.BackgroundTransparency = 1
	petLabel.Text = "Empty"
	petLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
	petLabel.Font = Enum.Font.Gotham
	petLabel.TextSize = 10
	petLabel.TextScaled = true
	petLabel.Parent = petIcon

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "NameLabel"
	nameLabel.Size = UDim2.new(1, -60, 0, 18)
	nameLabel.Position = UDim2.new(0, 60, 0, 5)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = "-"
	nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameLabel.Font = Enum.Font.Gotham
	nameLabel.TextSize = 10
	nameLabel.TextScaled = true
	nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	nameLabel.Parent = slotFrame

	local equip1 = Instance.new("Frame")
	equip1.Name = "Equip1"
	equip1.Size = UDim2.new(0, 25, 0, 25)
	equip1.Position = UDim2.new(0, 5, 0, 55)
	equip1.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	equip1.BorderSizePixel = 1
	equip1.Parent = slotFrame

	local equip1Label = Instance.new("TextLabel")
	equip1Label.Size = UDim2.new(1, 0, 1, 0)
	equip1Label.BackgroundTransparency = 1
	equip1Label.Text = "-"
	equip1Label.TextColor3 = Color3.fromRGB(150, 150, 150)
	equip1Label.Font = Enum.Font.Gotham
	equip1Label.TextSize = 9
	equip1Label.Parent = equip1

	local equip2 = Instance.new("Frame")
	equip2.Name = "Equip2"
	equip2.Size = UDim2.new(0, 25, 0, 25)
	equip2.Position = UDim2.new(0, 35, 0, 55)
	equip2.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	equip2.BorderSizePixel = 1
	equip2.Parent = slotFrame

	local equip2Label = Instance.new("TextLabel")
	equip2Label.Size = UDim2.new(1, 0, 1, 0)
	equip2Label.BackgroundTransparency = 1
	equip2Label.Text = "-"
	equip2Label.TextColor3 = Color3.fromRGB(150, 150, 150)
	equip2Label.Font = Enum.Font.Gotham
	equip2Label.TextSize = 9
	equip2Label.Parent = equip2

	table.insert(petSlots, slotFrame)
end

-- ================= TOGGLE BUTTON =================
local toggleButton = Instance.new("TextButton")
toggleButton.Name = "ToggleButton"
toggleButton.Size = UDim2.new(0, 150, 0, 40)
toggleButton.Position = UDim2.new(0, 10, 0, 50)
toggleButton.BackgroundColor3 = Color3.fromRGB(70, 130, 180)
toggleButton.Text = "Pets / Barn"
toggleButton.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleButton.Font = Enum.Font.GothamBold
toggleButton.TextSize = 16
toggleButton.Parent = screenGui

-- Local data cache
local currentData = nil
local selectedPetId = nil
local selectedEquipmentId = nil
local currentTab = "pets" -- "pets", "equipment", or "barn"
local openBarnTab -- forward declaration so linter sees it before use
local currentTowerInfoOwnerId = nil

-- Always fetch fresh data from server when refreshInventory() is called.
-- currentData is used only as the most recent snapshot, never as a cache to bypass the server.

-- Helper: Create a label
local function createLabel(text, parent, size)
	local label = Instance.new("TextLabel")
	label.Size = size or UDim2.new(1, -10, 0, 20)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.Font = Enum.Font.Gotham
	label.TextSize = 14
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	return label
end

-- Helper: Create a button
local function createButton(text, color, parent, callback)
	local button = Instance.new("TextButton")
	button.Size = UDim2.new(1, -10, 0, 35)
	button.BackgroundColor3 = color
	button.Text = text
	button.TextColor3 = Color3.fromRGB(255, 255, 255)
	button.Font = Enum.Font.GothamBold
	button.TextSize = 14
	button.Parent = parent

	button.MouseButton1Click:Connect(callback)
	return button
end

-- Calculate stat bonuses using StatCalculator
local function calculateBonuses(pet)
	-- Get equipment inventory
	local equipmentInventory = currentData.equipmentInventory or {}
	local decorations = currentData.decorations or {}
	
	-- Build equipment array for this pet
	local equipmentArray = {}
	for _, equipId in ipairs(pet.equipment or {}) do
		for _, equip in ipairs(equipmentInventory) do
			if equip.id == equipId then
				table.insert(equipmentArray, equip)
				break
			end
		end
	end
	
	-- Calculate decoration buffs
	local decorationBuffs = StatCalculator.CalculateDecorationBuffs(decorations)
	
	-- Call StatCalculator
	local totalStats, currentBaseStats = StatCalculator.CalculateStats({
		baseStats = pet.baseStats,
		level = pet.level,
		equipment = equipmentArray,
		decorationBuffs = decorationBuffs
	})
	
	-- Format for display (base + bonus)
	local result = {}
	for _, stat in ipairs({"HP", "DEF", "SPD", "WIS", "ATK"}) do
		local base = currentBaseStats[stat] or 0
		local total = totalStats[stat] or 0
		result[stat] = {
			base = base,
			bonus = total - base,
			total = total
		}
	end
	
	return result
end

-- Update tower team display
local function updateTowerTeamDisplay()
	if not currentData then return end

	local towerTeam = currentData.towerTeam or {}

	for i, slotFrame in ipairs(petSlots) do
		local petId = towerTeam[i]
		local petIcon = slotFrame:FindFirstChild("PetIcon")
		local petLabel = petIcon:FindFirstChild("PetLabel")
		local nameLabel = slotFrame:FindFirstChild("NameLabel")
		local equip1 = slotFrame:FindFirstChild("Equip1"):FindFirstChild("TextLabel")
		local equip2 = slotFrame:FindFirstChild("Equip2"):FindFirstChild("TextLabel")

		if petId then
			local petData = nil
			for _, pet in ipairs(currentData.pets or {}) do
				if pet.id == petId then
					petData = pet
					break
				end
			end

			if petData then
				petLabel.Text = petData.name:sub(1, 1)
				petLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
				nameLabel.Text = petData.name .. " Lv" .. (petData.level or 1)

				-- Enable click
				slotFrame.MouseButton1Click:Connect(function()
					if mainFrame.Visible == false then
						mainFrame.Visible = true
						towerTeamDisplay.Visible = false
					end
					showPetDetails(petData)
				end)

				local equipment = petData.equipment or {}
				if equipment[1] then
					local equip = nil
					for _, e in ipairs(currentData.equipmentInventory or {}) do
						if e.id == equipment[1] then equip = e break end
					end
					equip1.Text = equip and equip.name:sub(1, 1) or "?"
					equip1.TextColor3 = Color3.fromRGB(255, 200, 100)
				else
					equip1.Text = "-"
					equip1.TextColor3 = Color3.fromRGB(150, 150, 150)
				end

				if equipment[2] then
					local equip = nil
					for _, e in ipairs(currentData.equipmentInventory or {}) do
						if e.id == equipment[2] then equip = e break end
					end
					equip2.Text = equip and equip.name:sub(1, 1) or "?"
					equip2.TextColor3 = Color3.fromRGB(255, 200, 100)
				else
					equip2.Text = "-"
					equip2.TextColor3 = Color3.fromRGB(150, 150, 150)
				end
			end
		else
			petLabel.Text = "Empty"
			petLabel.TextColor3 = Color3.fromRGB(150, 150, 150)
			nameLabel.Text = "-"
			equip1.Text = "-"
			equip1.TextColor3 = Color3.fromRGB(150, 150, 150)
			equip2.Text = "-"
			equip2.TextColor3 = Color3.fromRGB(150, 150, 150)
		end
	end
end

-- Refresh pets tab
local function refreshPets()
	for _, child in ipairs(gridContainer:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end

	if not currentData then return end

	for _, pet in ipairs(currentData.pets or {}) do
		local petCard = Instance.new("Frame")
		petCard.Name = "PetCard_" .. pet.id
		petCard.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
		petCard.BorderSizePixel = 1
		petCard.BorderColor3 = Color3.fromRGB(100, 100, 100)
		petCard.Parent = gridContainer

		local icon = Instance.new("Frame")
		icon.Size = UDim2.new(1, -10, 0, 60)
		icon.Position = UDim2.new(0, 5, 0, 5)
		icon.BackgroundColor3 = Color3.fromRGB(70, 70, 70)
		icon.Parent = petCard

		local iconLabel = Instance.new("TextLabel")
		iconLabel.Size = UDim2.new(1, 0, 1, 0)
		iconLabel.BackgroundTransparency = 1
		iconLabel.Text = pet.name:sub(1, 1)
		iconLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		iconLabel.Font = Enum.Font.GothamBold
		iconLabel.TextSize = 30
		iconLabel.Parent = icon

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, -10, 0, 20)
		nameLabel.Position = UDim2.new(0, 5, 0, 70)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Text = pet.name
		nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		nameLabel.Font = Enum.Font.Gotham
		nameLabel.TextSize = 12
		nameLabel.TextScaled = true
		nameLabel.Parent = petCard

		local levelLabel = Instance.new("TextLabel")
		levelLabel.Size = UDim2.new(1, -10, 0, 15)
		levelLabel.Position = UDim2.new(0, 5, 0, 90)
		levelLabel.BackgroundTransparency = 1
		levelLabel.Text = "Lv " .. (pet.level or 1)
		levelLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
		levelLabel.Font = Enum.Font.Gotham
		levelLabel.TextSize = 11
		levelLabel.Parent = petCard

		local isDeployed = table.find(currentData.deployedPets or {}, pet.id) ~= nil
		local inTowerTeam = table.find(currentData.towerTeam or {}, pet.id) ~= nil

		if isDeployed then
			petCard.BorderColor3 = Color3.fromRGB(100, 200, 100)
		end
		if inTowerTeam then
			petCard.BorderColor3 = Color3.fromRGB(200, 100, 100)
		end

		local clickDetector = Instance.new("TextButton")
		clickDetector.Size = UDim2.new(1, 0, 1, 0)
		clickDetector.BackgroundTransparency = 1
		clickDetector.Text = ""
		clickDetector.Parent = petCard

		clickDetector.MouseButton1Click:Connect(function()
			showPetDetails(pet)
		end)
	end

	gridContainer.CanvasSize = UDim2.new(0, 0, 0, gridLayout.AbsoluteContentSize.Y + 10)
end

-- Auto-sell configuration UI (equipment tab footer)
local function renderAutoSellControls(parent)
	local config = (currentData and currentData.autoSellConfig) or {
		Common = false,
		Rare = false,
		Epic = false,
		Legendary = false
	}

	local function makeToggle(rarity, color)
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -10, 0, 24)
		row.BackgroundTransparency = 1
		row.Parent = parent

		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(0.6, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.Text = "Auto-sell " .. rarity
		label.TextColor3 = Color3.fromRGB(230, 230, 230)
		label.Font = Enum.Font.Gotham
		label.TextSize = 12
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Parent = row

		local button = Instance.new("TextButton")
		button.Size = UDim2.new(0.4, 0, 1, 0)
		button.Position = UDim2.new(0.6, 0, 0, 0)
		button.BackgroundColor3 = config[rarity] and color or Color3.fromRGB(60, 60, 60)
		button.Text = config[rarity] and "ON" or "OFF"
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Font = Enum.Font.GothamBold
		button.TextSize = 12
		button.Parent = row

		button.MouseButton1Click:Connect(function()
			local newState = not config[rarity]
			setAutoSellEvent:FireServer({ [rarity] = newState })
			task.wait(0.2)
			refreshInventory()
		end)
	end

	createLabel("", parent)
	createLabel("=== AUTO-SELL SETTINGS ===", parent)

	makeToggle("Common", Color3.fromRGB(90, 90, 90))
	makeToggle("Rare", Color3.fromRGB(70, 120, 180))
	makeToggle("Epic", Color3.fromRGB(150, 80, 200))
	makeToggle("Legendary", Color3.fromRGB(200, 160, 80))
end

-- Refresh equipment tab
local function refreshEquipment()
	for _, child in ipairs(gridContainer:GetChildren()) do
		if child:IsA("Frame") then child:Destroy() end
	end

	if not currentData then return end

	for _, equip in ipairs(currentData.equipmentInventory or {}) do
		local equipCard = Instance.new("Frame")
		equipCard.Name = "EquipCard_" .. equip.id
		equipCard.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
		equipCard.BorderSizePixel = 1
		equipCard.BorderColor3 = Color3.fromRGB(100, 100, 100)
		equipCard.Parent = gridContainer

		local icon = Instance.new("Frame")
		icon.Size = UDim2.new(1, -10, 0, 60)
		icon.Position = UDim2.new(0, 5, 0, 5)
		icon.BackgroundColor3 = Color3.fromRGB(180, 140, 70)
		icon.Parent = equipCard

		local iconLabel = Instance.new("TextLabel")
		iconLabel.Size = UDim2.new(1, 0, 1, 0)
		iconLabel.BackgroundTransparency = 1
		iconLabel.Text = equip.name:sub(1, 1)
		iconLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		iconLabel.Font = Enum.Font.GothamBold
		iconLabel.TextSize = 30
		iconLabel.Parent = icon

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Size = UDim2.new(1, -10, 0, 20)
		nameLabel.Position = UDim2.new(0, 5, 0, 70)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Text = equip.name
		nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
		nameLabel.Font = Enum.Font.Gotham
		nameLabel.TextSize = 10
		nameLabel.TextScaled = true
		nameLabel.Parent = equipCard

		local levelLabel = Instance.new("TextLabel")
		levelLabel.Size = UDim2.new(1, -10, 0, 15)
		levelLabel.Position = UDim2.new(0, 5, 0, 90)
		levelLabel.BackgroundTransparency = 1
		levelLabel.Text = "+" .. (equip.ascensionLevel or 1)
		levelLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
		levelLabel.Font = Enum.Font.Gotham
		levelLabel.TextSize = 11
		levelLabel.Parent = equipCard

		-- Indicator: which pet is currently using this equipment (if any)
		local equippedPetName = nil
		for _, pet in ipairs(currentData.pets or {}) do
			for _, eId in ipairs(pet.equipment or {}) do
				if eId == equip.id then
					equippedPetName = pet.name
					break
				end
			end
			if equippedPetName then break end
		end

		if equippedPetName then
			local holder = Instance.new("Frame")
			holder.Name = "EquippedIndicator"
			holder.Size = UDim2.new(0, 28, 0, 18)
			holder.Position = UDim2.new(1, -30, 1, -20)
			holder.BackgroundColor3 = Color3.fromRGB(40, 80, 40)
			holder.BorderSizePixel = 1
			holder.BorderColor3 = Color3.fromRGB(120, 200, 120)
			holder.Parent = equipCard

			local label = Instance.new("TextLabel")
			label.Size = UDim2.new(1, 0, 1, 0)
			label.BackgroundTransparency = 1
			label.Text = equippedPetName:sub(1, 1)
			label.TextColor3 = Color3.fromRGB(230, 255, 230)
			label.Font = Enum.Font.GothamBold
			label.TextSize = 12
			label.Parent = holder
		end

		local clickDetector = Instance.new("TextButton")
		clickDetector.Size = UDim2.new(1, 0, 1, 0)
		clickDetector.BackgroundTransparency = 1
		clickDetector.Text = ""
		clickDetector.Parent = equipCard

		clickDetector.MouseButton1Click:Connect(function()
			showEquipmentDetails(equip)
		end)
	end

	gridContainer.CanvasSize = UDim2.new(0, 0, 0, gridLayout.AbsoluteContentSize.Y + 10)

	-- Render auto-sell controls in the detail panel footer when Equipment tab is active
	if currentTab == "equipment" then
		-- Clear detail panel and show auto-sell settings
		for _, child in ipairs(detailScroll:GetChildren()) do
			if not child:IsA("UIListLayout") then
				child:Destroy()
			end
		end
		renderAutoSellControls(detailScroll)
		detailPanel.Visible = true
	end
end

-- Auto-sell configuration UI (equipment tab footer)
local function renderAutoSellControls(parent)
	local config = (currentData and currentData.autoSellConfig) or {
		Common = false,
		Rare = false,
		Epic = false,
		Legendary = false
	}

	local function makeToggle(rarity, color)
		local row = Instance.new("Frame")
		row.Size = UDim2.new(1, -10, 0, 24)
		row.BackgroundTransparency = 1
		row.Parent = parent

		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(0.6, 0, 1, 0)
		label.BackgroundTransparency = 1
		label.Text = "Auto-sell " .. rarity
		label.TextColor3 = Color3.fromRGB(230, 230, 230)
		label.Font = Enum.Font.Gotham
		label.TextSize = 12
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Parent = row

		local button = Instance.new("TextButton")
		button.Size = UDim2.new(0.4, 0, 1, 0)
		button.Position = UDim2.new(0.6, 0, 0, 0)
		button.BackgroundColor3 = config[rarity] and color or Color3.fromRGB(60, 60, 60)
		button.Text = config[rarity] and "ON" or "OFF"
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Font = Enum.Font.GothamBold
		button.TextSize = 12
		button.Parent = row

		button.MouseButton1Click:Connect(function()
			local newState = not config[rarity]
			setAutoSellEvent:FireServer({ [rarity] = newState })
			task.wait(0.2)
			refreshInventory()
		end)
	end

	createLabel("", parent)
	createLabel("=== AUTO-SELL SETTINGS ===", parent)

	makeToggle("Common", Color3.fromRGB(90, 90, 90))
	makeToggle("Rare", Color3.fromRGB(70, 120, 180))
	makeToggle("Epic", Color3.fromRGB(150, 80, 200))
	makeToggle("Legendary", Color3.fromRGB(200, 160, 80))
end

-- Show pet details
function showPetDetails(pet)
	selectedPetId = pet.id
	selectedEquipmentId = nil
	detailPanel.Visible = true

	for _, child in ipairs(detailScroll:GetChildren()) do
		if not child:IsA("UIListLayout") then child:Destroy() end
	end

	local nameHeader = Instance.new("TextLabel")
	nameHeader.Size = UDim2.new(1, -10, 0, 30)
	nameHeader.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	nameHeader.Text = pet.name .. " - Level " .. (pet.level or 1)
	nameHeader.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameHeader.Font = Enum.Font.GothamBold
	nameHeader.TextSize = 16
	nameHeader.Parent = detailScroll

	-- Stats with bonuses
	createLabel("=== STATS ===", detailScroll)
	local stats = calculateBonuses(pet)
	for _, stat in ipairs({"HP", "DEF", "SPD", "WIS", "ATK"}) do
		local statData = stats[stat]
		if statData.bonus > 0 then
			createLabel(stat .. ": " .. statData.base .. " + " .. statData.bonus, detailScroll)
		else
			createLabel(stat .. ": " .. statData.base, detailScroll)
		end
	end

	-- Equipment
	createLabel("", detailScroll)
	createLabel("=== EQUIPMENT (" .. #(pet.equipment or {}) .. "/2) ===", detailScroll)

	for _, equipId in ipairs(pet.equipment or {}) do
		local equip = nil
		for _, e in ipairs(currentData.equipmentInventory or {}) do
			if e.id == equipId then equip = e break end
		end

		if equip then
			createLabel("• " .. equip.name .. " +" .. (equip.ascensionLevel or 1), detailScroll)
			createButton("Unequip " .. equip.name, Color3.fromRGB(100, 100, 100), detailScroll, function()
				unequipItemEvent:FireServer(equipId, pet.id)
				task.wait(0.5)
				refreshInventory()
				showPetDetails(pet)
			end)
		end
	end

	-- Status
	createLabel("", detailScroll)
	createLabel("=== STATUS ===", detailScroll)
	local isDeployed = table.find(currentData.deployedPets or {}, pet.id) ~= nil
	local inTowerTeam = table.find(currentData.towerTeam or {}, pet.id) ~= nil
	createLabel("Deployed in Barn: " .. (isDeployed and "Yes" or "No"), detailScroll)
	createLabel("In Tower Team: " .. (inTowerTeam and "Yes" or "No"), detailScroll)

	-- Actions
	createLabel("", detailScroll)
	createLabel("=== ACTIONS ===", detailScroll)

	-- Level up button with cost and cap info
	local barnLevel = (currentData and currentData.barnLevel) or 1
	local barnCap = LevelConfig.GetPetMaxLevelForBarn(barnLevel)
	local globalMax = LevelConfig.MAX_PET_LEVEL
	local effectiveCap = math.min(globalMax, barnCap)
	local currentLevel = pet.level or 1

	if currentLevel >= effectiveCap then
		if currentLevel >= barnCap and barnCap < globalMax then
			createLabel("Level cap reached for current barn level (" .. barnLevel .. "). Upgrade barn to level up further.", detailScroll)
		else
			createLabel("This pet has reached the maximum level (" .. effectiveCap .. ").", detailScroll)
		end
	else
		local rebirthLevel = (currentData and currentData.rebirthLevel) or 0
		local cost = LevelConfig.GetPetLevelUpCost(currentLevel, rebirthLevel)
		createButton("Level Up (Cost: " .. cost .. " coins)", Color3.fromRGB(70, 130, 180), detailScroll, function()
			levelUpPetEvent:FireServer(pet.id)
			task.wait(0.5)
			refreshInventory()
			showPetDetails(pet)
		end)
	end

	if isDeployed then
		createButton("Retrieve from Barn", Color3.fromRGB(180, 130, 70), detailScroll, function()
			retrievePetEvent:FireServer(pet.id)
			task.wait(0.5)
			refreshInventory()
		end)
	else
		createButton("Deploy to Barn", Color3.fromRGB(100, 180, 100), detailScroll, function()
			deployPetEvent:FireServer(pet.id)
			task.wait(0.5)
			refreshInventory()
		end)
	end

	if inTowerTeam then
		createButton("Remove from Tower Team", Color3.fromRGB(180, 70, 70), detailScroll, function()
			removeFromTowerEvent:FireServer(pet.id)
			task.wait(0.5)
			refreshInventory()
			showPetDetails(pet)
		end)
	else
		createButton("Add to Tower Team", Color3.fromRGB(180, 100, 100), detailScroll, function()
			addToTowerEvent:FireServer(pet.id)
			task.wait(0.5)
			refreshInventory()
		end)
	end

	createButton("Sell Pet", Color3.fromRGB(150, 50, 50), detailScroll, function()
		sellPetEvent:FireServer(pet.id)
		task.wait(0.5)
		refreshInventory()
		detailPanel.Visible = false
	end)

	detailScroll.CanvasSize = UDim2.new(0, 0, 0, detailLayout.AbsoluteContentSize.Y + 10)
end

-- Show equipment selector popup
local function showEquipmentSelector(equipId)
	for _, child in ipairs(selectorScroll:GetChildren()) do
		if not child:IsA("UIListLayout") then child:Destroy() end
	end

	-- Show eligible pets
	for _, pet in ipairs(currentData.pets or {}) do
		local isEquipped = false
		for _, eId in ipairs(pet.equipment or {}) do
			if eId == equipId then isEquipped = true break end
		end

		if not isEquipped then
			local equipCount = pet.equipment and #pet.equipment or 0
			if equipCount < 2 then
				local petButton = Instance.new("TextButton")
				petButton.Size = UDim2.new(1, -10, 0, 40)
				petButton.BackgroundColor3 = Color3.fromRGB(70, 130, 180)
				petButton.Text = pet.name .. " Lv" .. (pet.level or 1) .. " (" .. equipCount .. "/2)"
				petButton.TextColor3 = Color3.fromRGB(255, 255, 255)
				petButton.Font = Enum.Font.Gotham
				petButton.TextSize = 14
				petButton.ZIndex = 10
				petButton.Parent = selectorScroll

				petButton.MouseButton1Click:Connect(function()
					equipItemEvent:FireServer(equipId, pet.id)
					task.wait(0.5)
					selectorPopup.Visible = false
					refreshInventory()
					showEquipmentDetails({id = equipId})
				end)
			end
		end
	end

	selectorScroll.CanvasSize = UDim2.new(0, 0, 0, selectorLayout.AbsoluteContentSize.Y + 10)
	selectorPopup.Visible = true
end

-- Show equipment details
function showEquipmentDetails(equip)
	-- Find full equipment data
	local fullEquip = nil
	for _, e in ipairs(currentData.equipmentInventory or {}) do
		if e.id == equip.id then fullEquip = e break end
	end
	if not fullEquip then return end

	selectedEquipmentId = fullEquip.id
	selectedPetId = nil
	detailPanel.Visible = true

	for _, child in ipairs(detailScroll:GetChildren()) do
		if not child:IsA("UIListLayout") then child:Destroy() end
	end

	local nameHeader = Instance.new("TextLabel")
	nameHeader.Size = UDim2.new(1, -10, 0, 30)
	nameHeader.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	nameHeader.Text = fullEquip.name .. " +" .. (fullEquip.ascensionLevel or 1)
	nameHeader.TextColor3 = Color3.fromRGB(255, 255, 255)
	nameHeader.Font = Enum.Font.GothamBold
	nameHeader.TextSize = 16
	nameHeader.Parent = detailScroll

	createLabel("Rarity: " .. (fullEquip.rarity or "Common"), detailScroll)

	createLabel("", detailScroll)
	createLabel("=== BONUSES ===", detailScroll)
	for stat, value in pairs(fullEquip.bonuses or {}) do
		createLabel(stat .. ": +" .. value, detailScroll)
	end

	-- Equipped to
	createLabel("", detailScroll)
	createLabel("=== EQUIPPED TO ===", detailScroll)
	local equippedTo = nil
	for _, pet in ipairs(currentData.pets or {}) do
		for _, eId in ipairs(pet.equipment or {}) do
			if eId == fullEquip.id then
				equippedTo = pet
				break
			end
		end
		if equippedTo then break end
	end

	if equippedTo then
		createLabel("Currently on: " .. equippedTo.name, detailScroll)
		createButton("Unequip", Color3.fromRGB(100, 100, 100), detailScroll, function()
			unequipItemEvent:FireServer(fullEquip.id, equippedTo.id)
			task.wait(0.5)
			refreshInventory()
			showEquipmentDetails(fullEquip)
		end)
	else
		createLabel("Not equipped", detailScroll)
		createButton("Equip to Pet...", Color3.fromRGB(70, 130, 180), detailScroll, function()
			showEquipmentSelector(fullEquip.id)
		end)
	end

	createLabel("", detailScroll)
	createLabel("=== ACTIONS ===", detailScroll)

	-- Ascension info & button
	local currentLevel = fullEquip.ascensionLevel or 1
	local nextLevel = currentLevel + 1
	local requiredCopies = nextLevel - 1 -- matches EquipmentSystem logic

	-- Count available UNEQUIPPED copies of same item (excluding this one)
	local sameItems = {}
	for _, e in ipairs(currentData.equipmentInventory or {}) do
		if e.id ~= fullEquip.id and e.name == fullEquip.name and e.rarity == fullEquip.rarity then
			-- Check if this equipment is currently equipped on any pet; equipped items can't be used as materials
			local isEquipped = false
			for _, pet in ipairs(currentData.pets or {}) do
				for _, equippedId in ipairs(pet.equipment or {}) do
					if equippedId == e.id then
						isEquipped = true
						break
					end
				end
				if isEquipped then break end
			end

			if not isEquipped then
				table.insert(sameItems, e)
			end
		end
	end

	createLabel("Ascension Level: +" .. currentLevel, detailScroll)
	createLabel("Copies needed for +" .. nextLevel .. ": " .. requiredCopies .. " (Unequipped copies: " .. #sameItems .. ")", detailScroll)

	createButton("Ascend (consume copies)", Color3.fromRGB(70, 130, 180), detailScroll, function()
		if #sameItems < requiredCopies then
			warn("Not enough copies to ascend equipment")
			return
		end

		local materialIds = {}
		for i = 1, requiredCopies do
			table.insert(materialIds, sameItems[i].id)
		end

		ascendEquipmentEvent:FireServer(fullEquip.id, materialIds)
		task.wait(0.5)
		refreshInventory()
		showEquipmentDetails(fullEquip)
	end)

	createButton("Sell Equipment", Color3.fromRGB(150, 50, 50), detailScroll, function()
		sellEquipmentEvent:FireServer(fullEquip.id)
		task.wait(0.5)
		refreshInventory()
		detailPanel.Visible = false
	end)

	detailScroll.CanvasSize = UDim2.new(0, 0, 0, detailLayout.AbsoluteContentSize.Y + 10)
end

-- Refresh inventory
function refreshInventory()
	local success, data = pcall(function()
		return getPlayerDataFunc:InvokeServer()
	end)

	if not success or not data then
		warn("PetInventoryUI: Failed to fetch player data")
		return
	end

	currentData = data

	if currentTab == "pets" then
		refreshPets()
	elseif currentTab == "equipment" then
		refreshEquipment()
	elseif currentTab == "barn" then
		-- Rebuild barn view if it's visible
		if barnPanel.Visible and openBarnTab then
			openBarnTab()
		end
	end

	updateTowerTeamDisplay()
end

-- Tab switching
petsTab.MouseButton1Click:Connect(function()
	currentTab = "pets"
	petsTab.BackgroundColor3 = Color3.fromRGB(70, 130, 180)
	equipmentTab.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	barnTab.BackgroundColor3 = Color3.fromRGB(60, 60, 60)

	-- Show standard pet grid / hide barn panel
	gridContainer.Visible = true
	detailPanel.Visible = false
	barnPanel.Visible = false

	detailPanel.Visible = false
	refreshPets()
end)

equipmentTab.MouseButton1Click:Connect(function()
	currentTab = "equipment"
	equipmentTab.BackgroundColor3 = Color3.fromRGB(70, 130, 180)
	petsTab.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	barnTab.BackgroundColor3 = Color3.fromRGB(60, 60, 60)

	-- Show equipment grid / hide barn panel
	gridContainer.Visible = true
	detailPanel.Visible = false
	barnPanel.Visible = false

	refreshEquipment()
end)

function openBarnTab()
	currentTab = "barn"
	barnTab.BackgroundColor3 = Color3.fromRGB(70, 130, 180)
	petsTab.BackgroundColor3 = Color3.fromRGB(60, 60, 60)
	equipmentTab.BackgroundColor3 = Color3.fromRGB(60, 60, 60)

	-- Hide standard grids/detail while in barn manager view
	gridContainer.Visible = false
	detailPanel.Visible = false

	-- Show barn panel and build its contents
	barnPanel.Visible = true

	-- Clear existing barn UI
	for _, child in ipairs(barnPanel:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end

	-- Helpers for barn view
	local function addHeader(text)
		local label = createLabel(text, barnPanel)
		label.Font = Enum.Font.GothamBold
		return label
	end

	local function addSeparator()
		local sep = Instance.new("Frame")
		sep.Size = UDim2.new(1, -10, 0, 1)
		sep.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
		sep.BorderSizePixel = 0
		sep.Parent = barnPanel
	end

	-- Barn summary
	local barnLevel = (currentData and currentData.barnLevel) or 1
	local MIN_SLOTS = 5
	local SLOTS_PER_LEVEL = 1
	local MAX_BARN_LEVEL = 10
	local maxSlots = MIN_SLOTS + (math.clamp(barnLevel, 1, MAX_BARN_LEVEL) - 1) * SLOTS_PER_LEVEL
	local deployed = #(currentData and currentData.deployedPets or {})

	addHeader("Barn Status")
	createLabel("Barn Level: " .. barnLevel, barnPanel)
	createLabel("Deployed Pets: " .. deployed .. " / " .. maxSlots, barnPanel)

	-- Barn level up button with cost
	if barnLevel < MAX_BARN_LEVEL then
		local cost = math.floor(1000 * (barnLevel ^ 1.5))
		createButton("Level Up Barn (Cost: " .. cost .. " coins)", Color3.fromRGB(90, 140, 200), barnPanel, function()
			levelUpBarnEvent:FireServer()
			task.wait(0.5)
			refreshInventory()
			-- Re-open barn view with updated data
			openBarnTab()
		end)
	else
		createLabel("Barn is at maximum level.", barnPanel)
	end

	addSeparator()

	-- Decoration overview
	addHeader("Decorations & Buffs")
	local decorations = (currentData and currentData.decorations) or {}

	if #decorations == 0 then
		createLabel("No decorations placed.", barnPanel)
	else
		for _, dec in ipairs(decorations) do
			local line = string.format("- %s", dec.name or "Decoration")
			createLabel(line, barnPanel)

			-- Allow removing decorations
			createButton("Remove " .. (dec.name or "Decoration"), Color3.fromRGB(120, 60, 60), barnPanel, function()
				ReplicatedStorage:WaitForChild("RemoveDecoration"):FireServer(dec.id)
				task.wait(0.5)
				refreshInventory()
				openBarnTab()
			end)
		end
	end

	-- Overall decoration buffs
	local buffs = StatCalculator.CalculateDecorationBuffs(decorations)
	local function fmtPercent(v)
		v = v or 0
		if v == 0 then return "0%" end
		return string.format("+%d%%", math.floor(v * 100))
	end

	createLabel("HP Buff:  " .. fmtPercent(buffs.HP), barnPanel)
	createLabel("DEF Buff: " .. fmtPercent(buffs.DEF), barnPanel)
	createLabel("SPD Buff: " .. fmtPercent(buffs.SPD), barnPanel)
	createLabel("WIS Buff: " .. fmtPercent(buffs.WIS), barnPanel)
	createLabel("ATK Buff: " .. fmtPercent(buffs.ATK), barnPanel)

	addSeparator()

	-- Decoration shop / management
	addHeader("Decoration Shop")

	-- Local decoration templates (mirrors DecorationSystem.Decorations)
	local decorationTemplates = {
		{ name = "Training Dummy", buffs = { ATK = 0.1 }, cost = 500 },
		{ name = "Armor Stand",    buffs = { DEF = 0.1 }, cost = 500 },
		{ name = "Speed Track",    buffs = { SPD = 0.1 }, cost = 500 },
		{ name = "Wisdom Shrine",  buffs = { WIS = 0.15 }, cost = 1000 },
		{ name = "Health Fountain",buffs = { HP  = 0.2 }, cost = 1500 },
		{ name = "Master Statue",  buffs = { ATK = 0.15, DEF = 0.15, SPD = 0.15 }, cost = 5000 },
	}

	local function buffsToString(buffsTable)
		local parts = {}
		for stat, val in pairs(buffsTable or {}) do
			table.insert(parts, stat .. " +" .. math.floor((val or 0) * 100) .. "%")
		end
		table.sort(parts)
		return table.concat(parts, ", ")
	end

	for _, template in ipairs(decorationTemplates) do
		local line = string.format("%s (Cost: %d, Buffs: %s)", template.name, template.cost, buffsToString(template.buffs))
		createLabel(line, barnPanel)

		createButton("Place " .. template.name .. " in Barn", Color3.fromRGB(80, 120, 80), barnPanel, function()
			ReplicatedStorage:WaitForChild("PlaceDecoration"):FireServer(template.name, nil)
			task.wait(0.5)
			refreshInventory()
			openBarnTab()
		end)
	end

	-- Currently deployed pets
	addHeader("Currently Deployed Pets")
	local petsById = {}
	for _, pet in ipairs(currentData and currentData.pets or {}) do
		petsById[pet.id] = pet
	end

	if #((currentData and currentData.deployedPets) or {}) == 0 then
		createLabel("No pets deployed.", barnPanel)
	else
		for _, id in ipairs(currentData.deployedPets) do
			local pet = petsById[id]
			if pet then
				local text = string.format("- %s (Lv.%d)", pet.name or "Pet", pet.level or 1)
				createLabel(text, barnPanel)
			end
		end
	end

	addSeparator()

	-- Pet ascension section
	addHeader("Pet Ascension")

	local rebirthLevel = (currentData and currentData.rebirthLevel) or 0
	if rebirthLevel <= 0 then
		createLabel("Rebirth at least once to unlock pet ascension.", barnPanel)
	else
		createLabel("Your Rebirth Level: " .. rebirthLevel, barnPanel)

		local anyAscendable = false
		for _, pet in ipairs(currentData.pets or {}) do
			local ascLevel = pet.ascensionLevel or 0
			if ascLevel < rebirthLevel then
				anyAscendable = true
				local line = string.format("- %s (Lv.%d, Asc.%d/%d)", pet.name or "Pet", pet.level or 1, ascLevel, rebirthLevel)
				createLabel(line, barnPanel)

				createButton("Ascend " .. pet.name, Color3.fromRGB(120, 80, 160), barnPanel, function()
					ascendPetEvent:FireServer(pet.id)
					task.wait(0.5)
					refreshInventory()
					openBarnTab()
				end)
			end
		end

		if not anyAscendable then
			createLabel("No pets can be ascended right now (all ascensions match your rebirth level).", barnPanel)
		end
	end

	barnPanel.CanvasSize = UDim2.new(0, 0, 0, barnLayout.AbsoluteContentSize.Y + 10)
end

barnTab.MouseButton1Click:Connect(openBarnTab)

-- Toggle main window
toggleButton.MouseButton1Click:Connect(function()
	mainFrame.Visible = not mainFrame.Visible
	-- Hide tower team display when main window opens
	if mainFrame.Visible then
		towerTeamDisplay.Visible = false
		refreshInventory()
	else
		towerTeamDisplay.Visible = true
	end
end)

-- Close buttons
closeButton.MouseButton1Click:Connect(function()
	mainFrame.Visible = false
	towerTeamDisplay.Visible = true
end)

selectorClose.MouseButton1Click:Connect(function()
	selectorPopup.Visible = false
end)

-- Tower progress population
local function refreshTowerProgress()
	local success, data = pcall(function()
		return getPlayerDataFunc:InvokeServer()
	end)
	if not success or not data then
		warn("PetInventoryUI: Failed to fetch player data for tower progress")
		return
	end

	for _, child in ipairs(towerScroll:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end

	local highestFloor = data.highestTowerFloor or 0
	local maxFloor = TowerFloorConfig.MAX_FLOOR or 20
	local previewLimit = highestFloor + 10

	-- Compute the next floor to start from (one above highest cleared)
	local nextFloor = math.min(highestFloor + 1, maxFloor)

	local headerForCurrentFloor = nil

	for floorNumber = 1, maxFloor do
		local unlocked = floorNumber <= previewLimit

		local labelText = "Floor " .. floorNumber
		if floorNumber <= highestFloor then
			labelText = labelText .. " ✓"
		end

		local header = createLabel(labelText, towerScroll)
		header.Size = UDim2.new(1, -10, 0, 24)
		header.Font = Enum.Font.GothamBold
		header.TextColor3 = unlocked and Color3.fromRGB(220, 220, 255) or Color3.fromRGB(100, 100, 120)

		if floorNumber == nextFloor then
			headerForCurrentFloor = header
		end

		if unlocked then
			local enemies = TowerFloorConfig.GetFloorEnemies(floorNumber)
			local enemyLevel = TowerFloorConfig.GetFloorEnemyLevel(floorNumber)
			local statMult = TowerFloorConfig.GetFloorStatMultiplier(floorNumber)

			-- Enemies line
			local enemyParts = {}
			for _, entry in ipairs(enemies or {}) do
				table.insert(enemyParts, string.format("%s x%d", entry.name or "?", entry.count or 1))
			end
			createLabel("Enemies: " .. (table.concat(enemyParts, ", ")), towerScroll)

			-- Basic stats/rewards preview
			createLabel(string.format("Enemy Level: %d   Stat Multiplier: x%.2f", enemyLevel, statMult), towerScroll)

			local coinReward = math.floor(100 * floorNumber * statMult)
			createLabel("Reward (approx): " .. coinReward .. " coins, chance of equipment", towerScroll)
		else
			createLabel("Locked. Clear more floors to preview this level.", towerScroll)
		end

		local sep = Instance.new("Frame")
		sep.Size = UDim2.new(1, -10, 0, 1)
		sep.BackgroundColor3 = Color3.fromRGB(80, 80, 100)
		sep.BorderSizePixel = 0
		sep.Parent = towerScroll
	end

	towerScroll.CanvasSize = UDim2.new(0, 0, 0, towerLayout.AbsoluteContentSize.Y + 10)

	-- Update button label and external start button
	towerProgressButton.Text = "Tower (Next: " .. nextFloor .. ")"
	towerStartButton.Text = "Start Floor " .. tostring(nextFloor)
	towerStartButton.MouseButton1Click:Connect(function()
		if startTowerEvent then
			startTowerEvent:FireServer(nextFloor)
		end
		towerWindow.Visible = false
	end)

	-- Scroll the list so the current floor is in view
	if headerForCurrentFloor then
		local targetY = headerForCurrentFloor.AbsolutePosition.Y - towerScroll.AbsolutePosition.Y
		towerScroll.CanvasPosition = Vector2.new(0, math.max(targetY - 40, 0))
	end
end

towerProgressButton.MouseButton1Click:Connect(function()
	towerWindow.Visible = not towerWindow.Visible
	if towerWindow.Visible then
		refreshTowerProgress()
	end
end)

towerCloseButton.MouseButton1Click:Connect(function()
	towerWindow.Visible = false
end)

-- Open tower UI when interacting with OutsideTowerSpawn prompt
if openTowerUIEvent then
	openTowerUIEvent.OnClientEvent:Connect(function()
		towerWindow.Visible = true
		refreshTowerProgress()
	end)
end

-- TowerInfo comment UI wiring
local function renderTowerComments(info)
	for _, child in ipairs(towerCommentsFrame:GetChildren()) do
		if not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end

	local comments = info.comments or {}
	for _, c in ipairs(comments) do
		local frame = Instance.new("Frame")
		frame.Size = UDim2.new(1, -8, 0, 28)
		frame.BackgroundTransparency = 1
		frame.Parent = towerCommentsFrame

		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, -60, 1, 0)
		label.Position = UDim2.new(0, 0, 0, 0)
		label.BackgroundTransparency = 1
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Font = Enum.Font.Gotham
		label.TextSize = 14
		local authorName = c.authorName or "?"
		local text = c.text or tostring(c)
		label.Text = authorName .. ": " .. text
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Parent = frame

		if towerDeleteCommentEvent and c.id then
			local canDelete = (c.authorUserId == player.UserId) or (info.ownerUserId == player.UserId)
			if canDelete then
				local btn = Instance.new("TextButton")
				btn.Size = UDim2.new(0, 50, 1, 0)
				btn.Position = UDim2.new(1, -54, 0, 0)
				btn.BackgroundColor3 = Color3.fromRGB(120, 60, 60)
				btn.TextColor3 = Color3.new(1, 1, 1)
				btn.Font = Enum.Font.GothamBold
				btn.TextSize = 12
				btn.Text = "Del"
				btn.Parent = frame

				btn.MouseButton1Click:Connect(function()
					towerDeleteCommentEvent:FireServer(info.ownerUserId, c.id)
				end)
			end
		end
	end

	towerCommentsFrame.CanvasSize = UDim2.new(0, 0, 0, towerCommentsLayout.AbsoluteContentSize.Y + 4)
end

if towerOpenInfoEvent then
	towerOpenInfoEvent.OnClientEvent:Connect(function(info)
		if not info or type(info) ~= "table" then
			return
		end
		currentTowerInfoOwnerId = info.ownerUserId

		local ownerName = info.ownerName or "?"
		local highestFloor = info.highestFloor or 0
		local likes = info.likes or 0
		local maxFloor = TowerFloorConfig.MAX_FLOOR or 20
		local nextFloor = math.min(highestFloor + 1, maxFloor)

		towerInfoHeader.Text = string.format(
			"Owner: %s\nCleared: %d   Next: %d   Likes: %d",
			ownerName,
			highestFloor,
			nextFloor,
			likes
		)

		renderTowerComments(info)

		towerInfoWindow.Visible = true
	end)
end

towerInfoClose.MouseButton1Click:Connect(function()
	towerInfoWindow.Visible = false
end)

commentButton.MouseButton1Click:Connect(function()
	if not towerAddCommentEvent or not currentTowerInfoOwnerId then
		return
	end
	local text = commentBox.Text or ""
	if text == "" then
		return
	end
	towerAddCommentEvent:FireServer(currentTowerInfoOwnerId, text)
	commentBox.Text = ""
end)

-- Keep the top-right Tower button label in sync with server progress
if towerProgressUpdateEvent then
	towerProgressUpdateEvent.OnClientEvent:Connect(function(highestFloor, maxFloor)
		highestFloor = highestFloor or 0
		maxFloor = maxFloor or (TowerFloorConfig.MAX_FLOOR or 20)
		local nextFloor = math.min(highestFloor + 1, maxFloor)
		towerProgressButton.Text = "Tower (Next: " .. nextFloor .. ")"
	end)
end
towerInfoClose.MouseButton1Click:Connect(function()
	towerInfoWindow.Visible = false
end)

commentButton.MouseButton1Click:Connect(function()
	if not towerAddCommentEvent or not currentTowerInfoOwnerId then
		return
	end
	local text = commentBox.Text or ""
	if text == "" then
		return
	end
	towerAddCommentEvent:FireServer(currentTowerInfoOwnerId, text)
	commentBox.Text = ""
end)

-- Initial load
task.wait(2)
refreshInventory()

print("PetInventoryUI initialized successfully")
