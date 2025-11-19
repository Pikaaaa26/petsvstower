# Setup Guide for Roblox Barn Defender

This guide will help you set up all the scripts and systems in Roblox Studio.

## Step 1: Folder Structure

1. Open Roblox Studio
2. In **ReplicatedStorage**, create a folder named **"Modules"**
3. In **ServerScriptService**, all scripts should be placed directly (no subfolder needed)
4. In **StarterPlayer > StarterPlayerScripts**, place all client scripts

## Step 2: Import Scripts

### ReplicatedStorage/Modules/
Copy these files into the Modules folder (as ModuleScripts):
- `PetData.lua` → Rename to `PetData` (ModuleScript)
- `StatCalculator.lua` → Rename to `StatCalculator` (ModuleScript)
- `DataManager.lua` → Rename to `DataManager` (ModuleScript)
- `AIController.lua` → Rename to `AIController` (ModuleScript)
- `BarnSlotManager.lua` → Rename to `BarnSlotManager` (ModuleScript)
- `TowerSlotManager.lua` → Rename to `TowerSlotManager` (ModuleScript)
- `PlayerStructureManager.lua` → Rename to `PlayerStructureManager` (ModuleScript)

### ServerScriptService/
Copy these files as ServerScripts:
- `GameInitializer.lua`
- `PetManager.lua`
- `InteractionHandler.lua`
- `SummoningSystem.lua`
- `DiggingSystem.lua`
- `DecorationSystem.lua`
- `ArenaSystem.lua`
- `TowerSystem.lua`
- `TowerTeamSystem.lua`
- `TeleportSystem.lua`
- `SummoningPlatform.lua`
- `NotificationSystem.lua`
- `BarnSystem.lua`
- `RebirthSystem.lua`
- `EquipmentSystem.lua`

### StarterPlayer/StarterPlayerScripts/
Copy these files as LocalScripts:
- `PlayerDataLoader.lua`
- `PetInteractionUI.lua`
- `SummoningUI.lua`
- `CurrencyDisplay.lua`
- `NotificationUI.lua`

## Step 3: Create Map Areas

### Hub
1. Create a Part named **"Hub"** in Workspace
2. Set Position: `(0, -0.5, 0)`
3. Set Size: `(1000, 1, 500)`
4. Add a Part named **"Spawn"** inside Hub for player spawning
5. Position Spawn at the center or desired location within Hub
6. **Note**: Players inside this area are considered "in the Hub" - this is where teleporters are located

### Barn Area
1. The **BarnSlotManager** will automatically create the **"BarnArea"** Model in Workspace when the game starts
2. **Barn Area Configuration**:
   - Position: `(0, -0.5, 500)` (north of Hub)
   - Size: `(1000, 1, 500)` (covers the entire barn region)
   - Accommodates up to **10 concurrent barn slots**
   - Each barn slot is a **200x200 square** within the Barn Area
3. **Slot Layout**:
   - **Row 1** (Z = 400-600): Slots 1-5 (X: -400, -200, 0, 200, 400)
   - **Row 2** (Z = 600-800): Slots 6-10 (X: -400, -200, 0, 200, 400)
4. **Automatic Slot Assignment**:
   - Players are automatically assigned to a barn slot when they enter
   - Slots are assigned dynamically based on availability
   - Each slot has a SpawnArea and DecorationArea (created automatically)
5. **Note**: The system handles slot assignment per server session. Players in different servers will have different slot assignments.

### Tower Area
1. The **TowerSlotManager** will automatically create the **"TowerArea"** Model in Workspace when the game starts
2. **Tower Area Configuration**:
   - Position: `(0, -0.5, -500)` (south of Hub)
   - Size: `(1000, 1, 500)` (covers the entire tower region)
   - Accommodates up to **10 concurrent tower slots**
   - Each tower slot is a **200x200 square** within the Tower Area
3. **Slot Layout**:
   - **Row 1** (Z = -600 to -400): Slots 1-5 (X: -400, -200, 0, 200, 400)
   - **Row 2** (Z = -800 to -600): Slots 6-10 (X: -400, -200, 0, 200, 400)
4. **Tower Structure**:
   - Each player gets their own tower model when they join
   - Each floor is **100 x 100 studs** in size
   - Each floor is **40 studs high**
   - Floor 1 starts at ground level (Y = 0)
   - Each subsequent floor is 40 studs higher (Floor 2 at Y = 40, Floor 3 at Y = 80, etc.)
   - Floors are automatically created as players progress
5. **Automatic Tower Assignment**:
   - Players are automatically assigned to a tower slot when they enter
   - Their tower structure is created automatically
   - Each player's tower is independent and grows as they clear floors

### Arena
**Note**: Arena is planned for a separate place with queueing system. Not implemented in the current version.

## Step 4: Create Summoning Platform

The `SummoningPlatform.lua` script will create a default platform, but you can create your own:
1. Create a Part named **"SummoningPlatform"** in Workspace
2. The script will automatically add the interaction prompt

## Step 5: Enable DataStore

1. Go to **Game Settings** in Roblox Studio
2. Enable **"Enable Studio Access to API Services"**
3. This allows DataStore to work in Studio for testing

## Step 6: Test in Studio

1. Press **Play** to test
2. Check the Output window for any errors
3. Test each system:
   - Teleportation between areas
   - Pet summoning
   - Pet interactions
   - Equipment digging
   - Decoration placement

## Step 7: Create Pet Models

Currently, the system uses placeholder pet models. To add real pets:

1. Create your pet model with:
   - A Model as the root
   - Parts for body (Head, Torso, etc.)
   - A Humanoid
   - PrimaryPart set to the main body part
   - Animations (optional but recommended)

2. Update `PetData.lua`:
   - Add your pet model to ReplicatedStorage or use InsertService
   - Set the `modelId` field for each pet definition

## Step 8: Customization

### Adjust Pull Rates
Edit `PetData.lua` → `PullRates` table

### Change Costs
- Summoning: Edit `SummoningSystem.lua` → `PULL_COST`
- Level Up: Formula in `StatCalculator.lua` → `GetLevelUpCost`

### Add More Pets
Add entries to `PetData.lua` → `Pets` table

### Add More Decorations
Add entries to `DecorationSystem.lua` → `Decorations` table

## Troubleshooting

### "Module not found" errors
- Make sure all ModuleScripts are in ReplicatedStorage/Modules/
- Check that names match exactly (case-sensitive)

### DataStore not working
- Enable "Enable Studio Access to API Services" in Game Settings
- Make sure you're testing in Studio, not in a published game (for testing)

### Pets not spawning
- Check that player data is loading (check Output for errors)
- Verify that "BarnArea" Model exists in Workspace (created automatically by BarnSlotManager)
- Check that player has been assigned a barn slot (should happen automatically on join)
- Check Output for slot assignment errors

### Towers not appearing
- Verify that "TowerArea" Model exists in Workspace (created automatically by TowerSlotManager)
- Check that player has been assigned a tower slot (should happen automatically on join)
- Check Output for tower creation errors
- Ensure PlayerStructureManager is initializing structures correctly

### UI not showing
- Make sure all LocalScripts are in StarterPlayer/StarterPlayerScripts/
- Check that RemoteEvents are being created (they're created automatically)

## Next Steps

1. Create custom pet models
2. Design your map areas
3. Add animations to pets
4. Customize UI appearance
5. Add sound effects and particles
6. Test with multiple players
7. Balance game mechanics

Good luck with your game development!


