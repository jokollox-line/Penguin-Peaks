# Economy Design — Penguin Peaks

**Title:** Penguin Peaks
**System:** Progression, Cosmetics, Ice Crates
**Engine:** Godot 4.8 stable (Typed GDScript)
**Persistence:** Versioned local save (`user://penguin_peaks_save.json`, SAVE_VERSION=2)

## 1. Design philosophy

- **Offline-first:** All progression, currency, and inventory stored locally. No online accounts, databases, or network calls.
- **No pay-to-win:** Cosmetics never affect movement, collision, acceleration, or competitive capabilities.
- **No paid randomised loot boxes:** Ice Crates are earned through gameplay only, never purchased with real money.
- **No manipulative monetisation:** No paid keys, no trading, no artificial scarcity, no dark patterns.
- **Duplicate protection:** Opening a crate that yields an already-owned cosmetic awards Fish currency instead.
- **Transparent odds:** Crate rarity probabilities are disclosed and configurable.

## 2. Currency: Fish

- **Source:** Earned per run based on completion time/medal; awarded as crate duplicate fallback.
- **Sink:** Direct cosmetic purchases (fixed price, no randomness).
- **Accounting:** Integer-based, validated non-negative on save load.
- **Atomic operations:** Award and spend both persist atomically (temp file + rename).

## 3. Medals

Per course/difficulty, awarded by par time:

| Medal | Condition |
|-------|-----------|
| Platinum | Time ≤ par_platinum |
| Gold | Time ≤ par_gold |
| Silver | Time ≤ par_silver |
| Bronze | Time ≤ par_bronze |
| None | Above par_bronze |

Medals are stored per course/difficulty in `course_completions`. A course is "completed" when any valid finish is recorded.

## 4. Mountain unlocks

Mountains are gated behind progression (course completion / medal requirements). Unlock state stored in `mountain_unlocks`. Unlocking is one-way (no relocking).

## 5. Achievements

Stored in `achievements` dictionary with `unlocked` flag and timestamp. Achievements are one-way unlocks. No duplicate grants.

## 6. Cosmetics

### Slots
| Slot | Description |
|------|-------------|
| hat | Head accessory |
| goggles | Eye/face accessory |
| scarf | Neck accessory |
| skin | Character body skin |
| trail | Air ribbon |
| landing_effect | Landing visual |
| emote | Celebration animation |
| banner | Player banner |
| title | Display title |

### Rarity
| Rarity | Chance (Snow Crate) | Chance (Glacier Crate) | Chance (Summit Crate) |
|--------|---------------------|------------------------|-----------------------|
| Common | 50% | 40% | 30% |
| Uncommon | 27% | 30% | 25% |
| Rare | 15% | 20% | 25% |
| Epic | 7% | 9% | 15% |
| Legendary | 1% | 1% | 5% |

Probabilities are stored per crate in `CrateDefinition` and must sum to 100.0 (validated by `is_valid_distribution()`).

### Competitive parity
Cosmetic rarity and type never affect:
- Movement speed, acceleration, friction
- Collision geometry or masks
- Jump velocity or air acceleration
- Any competitive capability

## 7. Ice Crates

### Crate types
| Crate | Source | Description |
|-------|--------|-------------|
| Snow Crate | Early gameplay (Easy courses) | Common cosmetics, accessible entry |
| Glacier Crate | Advanced gameplay (Hard/Expert) | Premium cosmetics, better odds |
| Summit Crate | Mastery (Insane courses, achievements) | Rarest cosmetics, highest legendary chance |

### Acquisition
Crates are earned through gameplay milestones (course completion, medals, achievements). Quantities stored in `crates_owned`.

### Opening
- Consumes 1 crate of the type
- Rolls rarity based on crate's probability table
- Rolls cosmetic within that rarity's pool
- If already owned: duplicate protection triggers, Fish fallback awarded instead
- Emits signals for UI feedback: `crate_opened`, `cosmetic_acquired`, `no_duplicates_available`

### Fish fallback (duplicate protection)
| Rarity | Fallback Fish |
|--------|---------------|
| Common | 10 |
| Uncommon | 25 |
| Rare | 50 |
| Epic | 100 |
| Legendary | 250 |

## 8. Prototype inventory (12 cosmetics)

| ID | Slot | Rarity | Fish Cost |
|----|------|--------|-----------|
| rookie_default_skin | skin | Common | 0 (default) |
| aviator_goggles | goggles | Common | 50 |
| red_scarf | scarf | Common | 75 |
| wool_hat | hat | Common | 100 |
| sunglasses | goggles | Common | 125 |
| neck_scarf | scarf | Common | 100 |
| flat_cap | hat | Uncommon | 250 |
| goggle_gold | goggles | Uncommon | 300 |
| knit_scarf | scarf | Uncommon | 275 |
| ice_skin | skin | Rare | 500 |
| velvet_hat | hat | Rare | 450 |
| rainbow_scarf | scarf | Epic | 1000 |
| crown_hat | hat | Legendary | 2500 |

## 9. Persistence

### Save schema (v2)
Stored as JSON at `user://penguin_peaks_save.json`:

| Field | Type | Description |
|-------|------|-------------|
| version | int | Save schema version (2) |
| fish | int | Player currency |
| best_times | Dict | "course\|difficulty" → best time (float) |
| course_completions | Dict | course_id → {best_time, medals, completed} |
| mountain_unlocks | Dict | mountain_id → bool |
| achievements | Dict | achievement_id → {unlocked, unlocked_at} |
| cosmetic_inventory | Dict | cosmetic_id → {owned, quantity} |
| equipped_loadout | Dict | slot → cosmetic_id |
| crates_owned | Dict | crate_type → quantity |
| processed_events | Array | Processed event IDs (duplicate protection) |

### Atomic saves
Writes to `user://penguin_peaks_save.tmp`, then atomically renames to the real save file. Prevents corruption from interrupted writes.

### Corrupted save handling
- Invalid JSON → defaults, emits `save_corrupted`
- Wrong version → attempts migration (v1→v2 preserves fish and best_times)
- Unsupported version → emits `save_corrupted`, uses defaults

### Integrity validation
`validate_integrity()` checks:
- Equipped items exist in inventory (unequips if missing)
- Cosmetic quantities ≥ 1
- Fish ≥ 0
- Auto-fixes and re-saves when issues found

### Duplicate protection
`processed_events` array tracks processed reward event IDs. `mark_event_processed()` / `is_event_processed()` prevent duplicate grants from repeated event processing.

## 10. Integration contracts

| System | Provides | Consumes |
|--------|----------|----------|
| GameManager (`systems/persistence/`) | Save/load, fish, medals, inventory, crates, achievements, unlocks | Course results, crate openings, cosmetic acquisitions |
| CrateOpener (`systems/crates/`) | Crate opening with rarity rolls + duplicate protection | CrateDefinition resources, GameManager |
| CosmeticItem (`resources/cosmetics/`) | Cosmetic metadata (slot, rarity, cost, scene) | Inventory UI, equip system |
| Movement (`systems/movement/`) | Velocity, state (read-only) | Animation controller (visuals only) |

Cosmetics never modify movement or collision. The animation controller reads movement state for visual feedback only.

## 11. Tests

`tests/progression/progression_test.gd` — SceneTree-based validation covering:

- Fish award/spend/negative rejection
- Best time recording (improvement only, no regression)
- Medal award logic
- Course completion tracking
- Mountain unlock/uniqueness
- Achievement unlock/uniqueness
- Cosmetic acquisition, quantity stacking, equip/unequip
- Equipping non-owned cosmetics rejected
- Integrity validation (missing equipped items auto-fixed)
- Crate acquire/consume, insufficient crates rejected
- Crate opening with duplicate protection + fish fallback
- Save/load roundtrip (all data persisted)
- Corrupted save handling (defaults, no crash)
- Processed events duplicate protection

Run headless:
```
Godot_v4.8-stable_win64.exe --path . --headless --scene "res://tests/progression/runner.tscn" --quit-after 30
```

## 12. Limitations

- No direct cosmetic purchase UI yet (Fish cost stored but no shop scene)
- Cosmetic scenes are placeholders (primitive-based; see docs/CHARACTER_DESIGN.md)
- Crate drop rates from gameplay not yet wired to course completion (CrateOpener ready, game integration pending)
- No visual crate opening animation yet
