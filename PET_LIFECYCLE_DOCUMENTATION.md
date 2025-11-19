# Pet Lifecycle Documentation

## Overview
This document describes the complete lifecycle of a pet from spawning to destruction, including the responsibilities of each system and how they interact.

---

## 🎯 **Intended Architecture**

### **PetManager** (Spawner & Initializer)
- **Purpose**: Creates pet models and initializes them with stats/environment
- **Responsibilities**:
  - Clone/create pet model from template
  - Position pet in world (Barn/Tower)
  - Calculate stats (base + level + equipment + decorations)
  - Create AIController and pass environment info
  - Create PetAnimationController
  - Create HealthBar UI
  - Store pet reference in PlayerPets table
- **End of Responsibility**: After pet is spawned and controllers are created

### **AIController** (Runtime Behavior)
- **Purpose**: Controls all pet behavior during gameplay
- **Responsibilities**:
  - State machine (IDLE, ROAMING, CHASING, ATTACKING, STUNNED, DIGGING, DEAD)
  - Movement and pathfinding
  - Target finding and selection
  - Combat decisions
  - Boundary enforcement
- **Dependencies**: Calls PetManager only for:
  - `UpdateStateIndicator()` - UI updates
  - `PerformBasicAttack()` - Combat execution
  - `IsEnemy()` - Enemy detection

### **PetAnimationController** (Visual Behavior)
- **Purpose**: Handles visual animations and effects
- **Responsibilities**:
  - Idle animations (breathing, blinking)
  - Species-specific behaviors (dragon flight, butterfly hover)
  - Visual state representation

### **TowerSystem / BarnSystem** (Environment Providers)
- **Purpose**: Provide spawn location and environment context
- **Responsibilities**:
  - Call `PetManager.SpawnPet()` with:
    - Pet data (from player's inventory)
    - Spawn position/location info
    - Environment flags (isTowerCombat, boundaries, etc.)

---

## 📋 **Current Pet Lifecycle Flow**

### **Phase 1: Spawning (PetManager)**

```
1. TowerSystem/BarnSystem → PetManager.SpawnPet(player, petData, spawnPosition?)
   │
   ├─> Clone pet model from ReplicatedStorage/PetModels
   ├─> Set PrimaryPart (HumanoidRootPart)
   ├─> Position pet:
   │   ├─> Barn: Random position in player's barn slot
   │   └─> Tower: Specific position on floor (from spawnPosition)
   │
   ├─> Calculate stats:
   │   ├─> Get base stats from PetData
   │   ├─> Apply level scaling (StatCalculator)
   │   ├─> Add equipment bonuses
   │   ├─> Apply decoration buffs
   │   └─> Apply flower buff (if active)
   │
   ├─> Create AIController:
   │   ├─> Pass: petModel, stats (empty initially), boundaries, attackData, petData
   │   ├─> AIController.Create() initializes:
   │   │   ├─> State machine
   │   │   ├─> Pathfinding system
   │   │   ├─> Combat properties
   │   │   └─> Update loop (RunService.Heartbeat)
   │   └─> Set aiController.stats = calculatedStats (after creation)
   │
   ├─> Create PetAnimationController:
   │   └─> PetAnimationController.Create(petModel, aiController)
   │
   ├─> Create HealthBar:
   │   └─> PetManager.CreateHealthBar(petModel, maxHP)
   │
   ├─> Store in PlayerPets table:
   │   └─> PetManager.PlayerPets[player] = {
   │       model = petModel,
   │       data = petData,
   │       stats = stats,
   │       controller = aiController
   │   }
   │
   └─> Return petModel
```

### **Phase 2: Runtime (AIController + PetAnimationController)**

```
AIController.Update() [Every frame via RunService.Heartbeat]
   │
   ├─> Update timers (attack cooldown, stun, etc.)
   ├─> Enforce WalkSpeed based on SPD stat
   ├─> Enforce boundaries (ClampToFloorBounds / ClampToBarnBounds)
   │
   ├─> State Machine:
   │   ├─> IDLE: Check for targets, chance to roam/dig
   │   ├─> ROAMING: Move to random position
   │   ├─> CHASING: Move toward target
   │   ├─> ATTACKING: Perform attacks
   │   ├─> STUNNED: Wait for stun to end
   │   ├─> DIGGING: Play digging animation
   │   └─> DEAD: Stop all behavior
   │
   └─> Movement:
       ├─> Pathfinding (for long distances)
       ├─> Direct movement (for short distances)
       └─> Face target while chasing/attacking

PetAnimationController [Every frame via RunService.Heartbeat]
   │
   ├─> Idle animations (breathing, blinking)
   ├─> Species-specific behaviors:
   │   ├─> Dragon: Flight height adjustment
   │   ├─> Butterfly: Hover behavior
   │   └─> Chicken: Peck animations
   └─> Update IsAirborne attribute
```

### **Phase 3: Combat (AIController → PetManager)**

```
AIController.PerformAttack()
   │
   └─> PetManager.PerformBasicAttack(petModel, target, stats)
       │
       ├─> Check Energy (if 100, cast skill instead)
       ├─> Calculate damage (ATK vs DEF)
       ├─> Critical hit check (WIS vs target SPD)
       ├─> Apply damage to target
       ├─> Energy regeneration
       ├─> Visual effects (projectiles, flashes)
       └─> Return
```

### **Phase 4: Stat Updates (External Systems → PetManager)**

```
DecorationSystem / EquipmentSystem
   │
   └─> PetManager.UpdatePetStats(player)
       │
       ├─> Recalculate stats for all player pets
       ├─> Update aiController.stats
       ├─> Update PetData StringValue
       ├─> Update Humanoid.MaxHealth
       ├─> Update HealthBar
       └─> Update WalkSpeed
```

### **Phase 5: Destruction**

```
Pet Death / Removal
   │
   ├─> AIController: ChangeState(DEAD)
   ├─> Humanoid.Died event → PetManager.CreateHealthBar() cleanup
   ├─> Model destroyed
   └─> AIController update loop disconnects
```

---

## 🔍 **Current Issues & Recommendations**

### **Issue 1: PetManager Handles Combat (Runtime Behavior)**
**Current**: `PetManager.PerformBasicAttack()`, `ApplyDamage()`, `ApplyHeal()`, `ApplyBuff()`, etc. handle all combat logic
**Problem**: Combat is runtime behavior, should be in AIController or separate CombatSystem
**Impact**: PetManager is doing more than just spawning - it's managing runtime combat
**Recommendation**: Move combat logic to AIController or create CombatSystem module

### **Issue 2: AIController Calls Back to PetManager**
**Current**: AIController calls:
- `PetManager.UpdateStateIndicator()` - UI updates
- `PetManager.PerformBasicAttack()` - Combat execution
- `PetManager.IsEnemy()` - Enemy detection
- Accesses `PetManager.PlayerPets` table
**Problem**: Creates circular dependency and violates separation of concerns
**Impact**: AIController depends on PetManager for runtime behavior
**Recommendation**: 
- Move `UpdateStateIndicator()` to AIController (it's just UI)
- Move `PerformBasicAttack()` to AIController or CombatSystem
- Move `IsEnemy()` to AIController (it's just a check)
- AIController should not access PlayerPets table

### **Issue 3: TowerSystem Duplicates Spawn Logic**
**Current**: `TowerSystem.SpawnPetsInTower()` duplicates ~200 lines of spawn logic from `PetManager.SpawnPet()`
**Problem**: Code duplication, maintenance burden, inconsistent behavior
**Impact**: Tower pets might behave differently than Barn pets due to different spawn paths
**Recommendation**: TowerSystem should call `PetManager.SpawnPet()` with tower-specific parameters:
```lua
-- Instead of duplicating spawn logic, TowerSystem should:
local petModel = PetManager.SpawnPet(player, petData, spawnPosition, {
    isTowerCombat = true,
    towerFloorCenter = floorCenter,
    towerFloorSize = floorSize,
    boundaries = nil  -- No boundaries in tower
})
```

### **Issue 4: PetManager Maintains Runtime State**
**Current**: `PetManager.PlayerPets` table is accessed by AIController during runtime
**Problem**: PetManager should only track pets for management, not runtime queries
**Impact**: AIController needs PetManager to find player/other pets
**Recommendation**: Keep PlayerPets for management, but AIController should have its own state or use a different lookup method

---

## ✅ **Recommended Clean Architecture**

### **PetManager** (Spawner Only)
```lua
PetManager.SpawnPet(player, petData, spawnPosition, environmentData)
  → Returns: petModel, aiController
  → Responsibilities:
     - Model creation/cloning
     - Positioning
     - Stat calculation
     - Controller creation
     - HealthBar creation
     - Storage in PlayerPets
```

### **AIController** (Runtime Behavior)
```lua
AIController.Create(petModel, stats, boundaries, attackData, petData)
  → Returns: controller
  → Responsibilities:
     - All movement
     - All combat
     - All state management
     - UI updates (state indicator)
     - Enemy detection
```

### **CombatSystem** (Optional - for complex combat)
```lua
CombatSystem.PerformAttack(attacker, target, attackData)
  → Handles damage calculation, VFX, energy
```

### **TowerSystem / BarnSystem** (Environment Only)
```lua
TowerSystem.SpawnPetsInTower()
  → Calls PetManager.SpawnPet() with:
     - spawnPosition
     - isTowerCombat = true
     - towerFloorCenter
     - towerFloorSize
```

---

## 📊 **Function Responsibility Matrix**

| Function | Current Location | Should Be | Reason |
|----------|-----------------|-----------|--------|
| `SpawnPet` | PetManager | PetManager ✅ | Spawning is PetManager's job |
| `CreateHealthBar` | PetManager | PetManager ✅ | UI creation during spawn |
| `UpdateStateIndicator` | PetManager | AIController | Runtime UI update |
| `PerformBasicAttack` | PetManager | AIController/CombatSystem | Runtime combat behavior |
| `ApplyDamage` | PetManager | AIController/CombatSystem | Runtime combat behavior |
| `IsEnemy` | PetManager | AIController | Runtime logic check |
| `UpdatePetStats` | PetManager | PetManager ✅ | Management function |
| `RemovePlayerPets` | PetManager | PetManager ✅ | Management function |
| `FindNearestEnemy` | PetManager | AIController | Already in AIController.FindTarget() |
| `CastSkill` | PetManager | AIController/CombatSystem | Runtime combat behavior |

---

## 🔄 **Ideal Flow Diagram**

```
┌─────────────────┐
│ TowerSystem     │
│ / BarnSystem    │
└────────┬────────┘
         │
         │ 1. SpawnPet(player, petData, spawnInfo)
         ▼
┌─────────────────┐
│ PetManager      │
│ - Create model  │
│ - Position      │
│ - Calculate stats│
│ - Create controllers│
└────────┬────────┘
         │
         │ 2. AIController.Create(...)
         ▼
┌─────────────────┐
│ AIController    │◄──┐
│ - State machine │   │
│ - Movement      │   │
│ - Combat        │   │
│ - Boundaries    │   │
└────────┬────────┘   │
         │             │
         │ 3. Runtime │
         │    loop    │
         │             │
         └─────────────┘
         
┌─────────────────┐
│ PetAnimationController│
│ - Visual effects│
│ - Species behaviors│
└─────────────────┘
```

---

## 📝 **Summary**

### **Current State Analysis**

**✅ What's Working Correctly:**
- BarnSystem correctly calls `PetManager.SpawnPet()` and passes location info
- PetManager creates AIController and PetAnimationController during spawn
- PetManager calculates stats and sets up pet model correctly
- After spawning, AIController takes over runtime behavior

**❌ What's Not Following the Intended Flow:**

1. **TowerSystem Duplicates Spawn Logic** (Major Issue)
   - `TowerSystem.SpawnPetsInTower()` duplicates ~230 lines from `PetManager.SpawnPet()`
   - Same model cloning, welding, positioning, stat calculation logic
   - Creates maintenance burden and potential for bugs
   - **Should be**: TowerSystem calls `PetManager.SpawnPet()` with tower-specific parameters

2. **PetManager Handles Runtime Combat** (Architecture Violation)
   - `PerformBasicAttack()`, `ApplyDamage()`, `ApplyHeal()`, `ApplyBuff()` are runtime behaviors
   - These should be in AIController or a separate CombatSystem
   - **Should be**: AIController handles all combat internally

3. **AIController Calls Back to PetManager** (Circular Dependency)
   - AIController calls `PetManager.UpdateStateIndicator()`, `PerformBasicAttack()`, `IsEnemy()`
   - Creates unnecessary coupling
   - **Should be**: AIController handles these internally

4. **PetManager Maintains Runtime State** (Minor Issue)
   - `PlayerPets` table accessed by AIController during runtime
   - **Should be**: Only used for management, not runtime queries

### **Ideal State**

**PetManager**: Spawner & Initializer only
- Creates/clones model
- Positions pet
- Calculates stats
- Creates controllers
- Creates UI (HealthBar)
- Stores reference
- **End of responsibility after spawn**

**AIController**: All runtime behavior
- State machine
- Movement & pathfinding
- Combat (attacks, damage, healing)
- UI updates (state indicator)
- Enemy detection
- Boundary enforcement

**TowerSystem/BarnSystem**: Environment providers only
- Call `PetManager.SpawnPet()` with environment info
- No duplicate spawn logic

### **Key Changes Needed**

1. **Refactor TowerSystem.SpawnPetsInTower()** to call `PetManager.SpawnPet()` instead of duplicating logic
2. **Move combat functions** from PetManager to AIController (or create CombatSystem)
3. **Move UI update functions** from PetManager to AIController
4. **Remove circular dependencies** - AIController should be self-contained for runtime behavior

