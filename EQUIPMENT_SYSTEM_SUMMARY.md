# Equipment System Summary

## Overview
The Equipment System handles equipment inventory, equipping items to pets, and ascending equipment by consuming copies.

## Equipment Mechanics

### Equipment Properties
Each equipment item has:
- `id`: Unique identifier (GUID)
- `name`: Equipment name (e.g., "Basic Collar", "Legendary Blade")
- `rarity`: Common, Rare, Epic, or Legendary
- `bonuses`: Current stat bonuses (HP, DEF, SPD, WIS, ATK) - **includes ascension multipliers**
- `ascensionLevel`: Current ascension level (starts at 1)
- `originalBonuses`: Original stat bonuses before any ascension (used for calculations)

### Equipment Sources
1. **Digging**: Pets dig up equipment while deployed in the barn
   - Rarity chance is based on the pet's WIS stat
   - Equipment is automatically added to inventory (no pickup needed)
   - If inventory is full, equipment spawns as a pickup model

2. **Tower Rewards**: Clearing tower floors has a chance to reward equipment
   - Base chance: 10% + 2% per floor (max 50%)
   - Higher floors simulate better WIS for better rarity drops

### Inventory Management

#### Equipment Inventory
- **Maximum Size**: 100 items (configurable via `EquipmentSystem.MAX_INVENTORY_SIZE`)
- **Storage**: Stored in `data.equipmentInventory` array
- **Full Inventory**: If inventory is full when digging, equipment spawns as a pickup model that can be collected later

#### Pet Inventory
- **Maximum Size**: 50 pets (configurable via `data.maxPetInventory`)
- **Prevents Infinite Pulling**: Players cannot summon pets if their inventory is full
- **Storage**: Stored in `data.pets` array

### Equipping Equipment

#### How It Works
1. Equipment is stored as **equipment IDs** in the pet's `equipment` array
2. Multiple equipment can be equipped to a single pet (no limit currently)
3. When a pet is spawned, `EquipmentSystem.GetPetEquipmentBonuses()` looks up all equipped items and sums their bonuses
4. Bonuses are applied during stat calculation in `StatCalculator`

#### RemoteEvents
- `EquipItem`: Equip an item from inventory to a pet
  - Parameters: `equipmentId`, `petId`
  - Validates equipment exists, pet exists, and equipment isn't already equipped
  - Automatically respawns deployed pets to update stats

- `UnequipItem`: Remove equipment from a pet
  - Parameters: `equipmentId`, `petId`
  - Returns equipment to inventory (it's still there, just not equipped)
  - Automatically respawns deployed pets to update stats

### Equipment Ascension

#### Mechanics
- **Ascension Method**: Consume copies of the same equipment
- **Cost Formula**: To ascend to level N, you need (N - 1) copies
  - Level 1 → Level 2: 1 copy
  - Level 2 → Level 3: 2 copies
  - Level 3 → Level 4: 3 copies
  - etc.

#### Bonus Calculation
- **Per Level Bonus**: +10% to all stat bonuses per ascension level
- **Formula**: `bonus = originalBonus * (1 + 0.1 * (ascensionLevel - 1))`
  - Level 1: 1.0x (100%)
  - Level 2: 1.1x (110%)
  - Level 3: 1.2x (120%)
  - Level 4: 1.3x (130%)
  - etc.

#### Ascension Rules
1. Materials must be the **same equipment** (same name and rarity)
2. Materials cannot be **equipped** to any pet
3. Materials are **consumed** (removed from inventory)
4. Target equipment's bonuses are **permanently increased**
5. `originalBonuses` is preserved for future ascensions

#### RemoteEvent
- `AscendEquipment`: Ascend equipment by consuming copies
  - Parameters: `equipmentId`, `materialIds` (array of equipment IDs to consume)
  - Validates materials, checks if equipped, and performs ascension
  - Automatically respawns all deployed pets to update stats

### Selling Equipment

#### Mechanics
- **Base Value**: 10 coins
- **Rarity Multipliers**:
  - Common: 1x
  - Rare: 2x
  - Epic: 5x
  - Legendary: 10x
- **Ascension Multiplier**: 1 + (ascensionLevel - 1) * 0.5
  - Level 1: 1.0x
  - Level 2: 1.5x
  - Level 3: 2.0x
  - etc.

#### Rules
- Cannot sell equipped equipment (must unequip first)

#### RemoteEvent
- `SellEquipment`: Sell equipment for coins
  - Parameters: `equipmentId`
  - Removes equipment from inventory and adds coins to player currency

## Integration Points

### StatCalculator
- Equipment bonuses are applied **after** level bonuses but **before** decoration buffs
- Equipment bonuses are **flat additions** (not percentages)
- Ascension bonuses are already calculated in the equipment's `bonuses` field

### PetManager
- When spawning pets, retrieves equipment bonuses via `EquipmentSystem.GetPetEquipmentBonuses()`
- Automatically respawns pets when equipment is equipped/unequipped/ascended

### DiggingSystem
- Generates equipment with `ascensionLevel = 1` and stores `originalBonuses`
- Adds equipment directly to inventory via `EquipmentSystem.AddToInventory()`
- Falls back to pickup model if inventory is full

### TowerSystem
- Rewards equipment on floor clear (chance-based)
- Uses `DiggingSystem.GetRandomEquipment()` with simulated WIS based on floor level

### SummoningSystem
- Checks pet inventory limit before allowing pulls
- Prevents pulling if `#data.pets >= maxPetInventory`

## Data Structure

### Equipment Item
```lua
{
    id = "guid-string",
    name = "Basic Collar",
    rarity = "Common",
    bonuses = { ATK = 5 },  -- Current bonuses (with ascension)
    ascensionLevel = 1,
    originalBonuses = { ATK = 5 }  -- Original bonuses (before ascension)
}
```

### Pet Equipment Reference
```lua
pet.equipment = { "equipment-id-1", "equipment-id-2" }  -- Array of equipment IDs
```

## Client-Server Communication

All equipment operations use RemoteEvents in `ReplicatedStorage`:
- `EquipItem`
- `UnequipItem`
- `AscendEquipment`
- `SellEquipment`

Clients should call these events to perform equipment operations. The server validates and executes the operations, then sends notifications via `NotificationSystem`.

