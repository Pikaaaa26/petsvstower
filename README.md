# Roblox Barn Defender Game

A comprehensive barn defender game for Roblox Studio with pets, AI, PvP battles, tower climbing, and more!

## Project Structure

### ReplicatedStorage/Modules/
- **PetData.lua** - Pet definitions, stats, and rarity system
- **StatCalculator.lua** - Stat calculations including level bonuses, equipment, and decorations
- **DataManager.lua** - Player data persistence using DataStore
- **AIController.lua** - AI state machine for pet behaviors (Idle, Roaming, Chasing, Attack, Stun, Death)

### ServerScriptService/
- **GameInitializer.lua** - Initializes game systems on server start
- **PetManager.lua** - Manages pet spawning and lifecycle
- **InteractionHandler.lua** - Handles pet interactions (Level Up, Sell, Pet)
- **SummoningSystem.lua** - Pet summoning/pulling system with rarity rates
- **DiggingSystem.lua** - Equipment digging system based on pet stats
- **DecorationSystem.lua** - Barn decoration placement and buff system
- **ArenaSystem.lua** - PvP battle system with matchmaking
- **TowerSystem.lua** - Solo tower climbing system with progressive difficulty
- **TeleportSystem.lua** - Teleportation between Hub, Arena, Barn, and Tower

### StarterPlayer/StarterPlayerScripts/
- **PlayerDataLoader.lua** - Client-side player data initialization

## Setup Instructions

1. **Create Folder Structure in Roblox Studio:**
   - In ReplicatedStorage, create a folder named "Modules"
   - Place all ModuleScripts from ReplicatedStorage/Modules/ into this folder
   - Place all ServerScripts from ServerScriptService/ into ServerScriptService
   - Place PlayerDataLoader.lua into StarterPlayer > StarterPlayerScripts

2. **Create Map Areas:**
   - Create a "Hub" model in Workspace
   - Create "Arena" model in Workspace
   - Create "Barn" model in Workspace (or "Barns" folder for player-specific barns)
   - Create "Tower" model in Workspace
   - Each area should have a "Spawn" part for teleportation

3. **Create Pet Models:**
   - Design pet models with proper structure (Head, Torso, Humanoid, PrimaryPart)
   - Add animations for idle, walk, attack
   - Update PetData.lua with model references

4. **Enable DataStore:**
   - Ensure DataStore is enabled in your game settings
   - Test in Studio with "Enable Studio Access to API Services" checked

## Features

### Pet System
- 5 stats: HP, DEF, SPD, WIS, ATK
- Full AI with 6 states: Idle, Roaming, Chasing, Attacking, Stunned, Dead
- Leveling system with stat growth
- Equipment system from digging
- Decoration buffs

### Summoning System
- Gacha-style pet pulling
- 4 rarity tiers: Common (70%), Rare (20%), Epic (8%), Legendary (2%)
- Costs 100 currency per pull

### Interaction System
- Level Up: Costs increase with level
- Sell: Value based on rarity and level
- Pet: Cosmetic interaction

### Arena PvP
- Matchmaking system
- 3 pets per player
- Real-time combat
- Rewards for winners

### Tower Climbing
- Progressive difficulty
- Floor-based progression
- Enemy scaling
- Rewards per floor

### Barn Decorations
- Place decorations for stat buffs
- Buffs apply to all pets
- Various decoration types

## Customization

- Adjust pull rates in `PetData.lua`
- Modify stat calculations in `StatCalculator.lua`
- Change costs in respective system files
- Add more pets to `PetData.Pets` table
- Add more decorations to `DecorationSystem.Decorations`

## Notes

- All scripts are server-side except PlayerDataLoader
- RemoteEvents are created automatically by each system
- Pet models are placeholders - replace with actual models
- Map areas need to be created in Roblox Studio
- Test thoroughly before publishing!





