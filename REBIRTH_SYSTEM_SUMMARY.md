# Rebirth System & Deployment Limits - Implementation Summary

## Overview
This document summarizes the implementation of barn deployment limits, tower team selection, and the Rebirth System.

## 1. Barn Deployment System

### Configuration
- **Minimum Slots**: 5 (at Barn Level 1)
- **Maximum Slots**: 15 (at Barn Level 10)
- **Slots per Level**: +1 slot per barn level
- **Formula**: `Max Slots = 5 + (Barn Level - 1)`

### Features
- Players must **deploy** pets to the barn (they don't auto-spawn)
- Only deployed pets appear in the barn and can dig for equipment
- Barn can be leveled up (Level 1-10) to increase deployment capacity
- Deployment costs nothing, but is limited by barn level

### RemoteEvents
- `LevelUpBarn` - Level up the barn (costs increase exponentially)
- `DeployPet` - Deploy a pet to the barn
- `RetrievePet` - Retrieve a pet from the barn

## 2. Tower Team System

### Configuration
- **Maximum Team Size**: 3 pets
- Players must **select** pets for their tower team
- Only selected pets are used in tower runs

### Features
- Players can add/remove pets from tower team
- Team is cleared on rebirth
- Tower progress (highestTowerFloor) is **NOT reset** on rebirth

### RemoteEvents
- `AddToTowerTeam` - Add pet to tower team
- `RemoveFromTowerTeam` - Remove pet from tower team
- `ClearTowerTeam` - Clear entire tower team

## 3. Rebirth System

### Rebirth Process
When a player rebirths:
1. **Barn Level** resets to 1
2. **All deployed pets** are automatically retrieved (removed from barn)
3. **Tower Team** is cleared
4. **Rebirth Level** increases by 1
5. **Tower Progress** (highestTowerFloor) is **NOT reset** - preserved!

### Pet Ascension
- Pets can ascend up to the player's **Rebirth Level**
- Each ascension:
  - **Doubles base stats** (from original base stats)
  - **Resets level** to 1
  - **Resets skill level** to 1
- Ascension formula: `newBaseStats = originalBaseStats * (2 ^ ascensionLevel)`
  - Ascension 1: 2x stats
  - Ascension 2: 4x stats
  - Ascension 3: 8x stats
  - etc.

### Data Structure
Each pet stores:
- `ascensionLevel` - Current ascension level (0 = not ascended)
- `originalBaseStats` - Original stats before any ascension (for proper doubling)
- `baseStats` - Current base stats (modified by ascension)
- `skillLevel` - Current skill level (resets on ascension)

### RemoteEvents
- `Rebirth` - Perform rebirth
- `AscendPet` - Ascend a specific pet

## 4. Updated Systems

### DataManager
Added to default data:
- `barnLevel` (starts at 1)
- `deployedPets` (array of pet IDs)
- `towerTeam` (array of pet IDs, max 3)
- `rebirthLevel` (starts at 0)

### PetManager
- Now only spawns **deployed pets** (not all pets)
- Updated `LoadPlayerPets()` to check deployment list

### SummoningSystem
- Pets are **NOT automatically spawned** when summoned
- Players must deploy them to the barn
- Original base stats are stored when pet is created

### TowerSystem
- Uses `towerTeam` instead of first 3 pets
- Validates team has pets before starting run

### StatCalculator
- Handles ascension level (stats already doubled in RebirthSystem)
- Base stats are pre-calculated with ascension multipliers

## 5. New Systems Created

### BarnSystem.lua
- Manages barn leveling
- Handles pet deployment/retrieval
- Enforces deployment limits

### TowerTeamSystem.lua
- Manages tower team selection
- Validates team size (max 3)

### RebirthSystem.lua
- Handles rebirth process
- Manages pet ascension
- Stores original base stats for proper stat doubling

## 6. Usage Flow

### Barn Deployment Flow
1. Player summons pet → Pet added to collection (not deployed)
2. Player deploys pet → Pet appears in barn, can dig
3. Player retrieves pet → Pet removed from barn, back to collection

### Tower Team Flow
1. Player selects pets → Added to tower team (max 3)
2. Player starts tower → Uses pets from tower team
3. Player can modify team → Add/remove pets as needed

### Rebirth Flow
1. Player rebirths → Barn resets, pets retrieved, rebirth level increases
2. Player redeploys pets → Can deploy again with new barn level
3. Player ascends pets → Doubles stats, resets level/skill

## 7. Important Notes

- **Tower progress is preserved** across rebirths
- **Pet ascension is cumulative** - each ascension doubles from original stats
- **Barn level resets** on rebirth (must level up again)
- **Pets must be deployed** to appear in barn (no auto-spawn)
- **Tower team must be set** before starting tower runs

## 8. Future Considerations

- Add UI for deployment management
- Add UI for tower team selection
- Add UI for rebirth/ascension
- Add confirmation dialogs for rebirth
- Add visual indicators for ascended pets
- Add barn level requirements for certain features

