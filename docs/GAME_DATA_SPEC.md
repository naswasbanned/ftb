# Game Data Specification — Feed the Beast

Concrete starter tables ready to be converted directly into `src/shared/Data/*.luau` for **Phase 1 (Vertical Slice)** and expanded in **Phase 2**.

---

## 1. Elemental Matrix (6 Elements)

Two clean rock-paper-scissors triangles keep matchups readable and balanced:

| Attacker | Super Effective (`1.25x`) | Resisted (`0.80x`) |
| :--- | :--- | :--- |
| **Pyro** | Nature | Frost |
| **Nature** | Frost | Pyro |
| **Frost** | Pyro | Nature |
| **Volt** | Venom | Void |
| **Venom** | Void | Volt |
| **Void** | Volt | Venom |

---

## 2. Core Status Effects (MVP Set of 6)

| StatusId | Duration | Effect | Notes |
| :--- | :--- | :--- | :--- |
| `Burn` | 3 turns | 8% Max HP damage/turn + `-10% ATK` | Refreshes duration, does not stack |
| `Poison` | 3 turns | 5% Max HP/turn per stack (max 3 stacks) | Strong vs high-HP bosses |
| `Frostbite` | 2 turns | `-25% SPD` | Disrupts turn order |
| `Shock` | 2 turns | `+1 Energy` cost on Skills | Punishes Energy-hungry builds |
| `Shield` | 2 turns | Absorbs flat damage (`25%–40%` of caster HP) | Consumed before HP |
| `Stun` | 1 turn | Skips next action | Grants 1-turn `StunImmune` afterward |

---

## 3. Phase 1 Starter Beasts & Sample Evolution Tree

| SpeciesId | Name | Stage | Base Element | Base Stats (`HP/ATK/DEF/SPD`) | Evolution Paths (Diet-Driven) |
| :--- | :--- | :---: | :--- | :--- | :--- |
| `pebble_pup` | **Pebble Pup** | 1 | Nature | `110 / 22 / 24 / 18` | Pyro -> `cinder_hound` / Frost -> `slush_wolf` / Void -> `shadow_maw` |
| `spark_kit` | **Spark Kit** | 1 | Volt | `90 / 26 / 16 / 28` | Volt -> `tempest_lynx` / Pyro -> `plasma_fox` / Venom -> `acid_serval` |
| `slime_grub` | **Slime Grub** | 1 | Venom | `125 / 18 / 26 / 14` | Venom -> `mire_drake` / Nature -> `bloom_wyrm` / Frost -> `cryo_slug` |

---

## 4. Phase 1 Starter Foods (15 Initial Foods)

Demonstrates all 6 food categories (Stat Shapers, Teach Move, Mutate Move, Upgrade Move, Traits/Mutations, Cursed):

| FoodId | Name | Rarity | Primary Effect | Diet Affinity | Visual / Secondary Effect |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `crunchy_apple` | Crunchy Apple | Common | `+8 HP, +2 DEF` | `+10 Nature` | Small heal/chomp hearts |
| `chili_nibble` | Chili Nibble | Common | `+4 ATK` | `+10 Pyro` | Fire hiccup VFX |
| `mint_cube` | Mint Cube | Common | `+4 DEF` | `+10 Frost` | Frosty breath VFX |
| `zesty_lemon` | Zesty Lemon | Common | `+4 SPD` | `+10 Volt` | Static sparks |
| `sour_shroom` | Sour Shroom | Common | `+6 HP, +2 ATK` | `+10 Venom` | Green bubble burp |
| `shadow_plum` | Shadow Plum | Uncommon | `+5 ATK, +2% CRIT` | `+15 Void` | Dark wispy particles |
| `magma_pepper` | **Magma Pepper** | Rare | **Teach Move:** `inferno_belch` (Pyro Skill) | `+25 Pyro` | `+6 ATK`, flame collar tint |
| `frost_popsicle` | **Frost Popsicle** | Rare | **Teach Move:** `glacier_chomp` (Frost Skill) | `+25 Frost` | `+6 DEF`, icy spikes |
| `volt_jelly` | **Volt Jelly** | Rare | **Mutate Move:** Converts chosen move to `Volt` + 20% `Shock` | `+25 Volt` | Electric aura |
| `venom_truffle` | **Venom Truffle** | Rare | **Mutate Move:** Adds 35% `Poison` chance to chosen move | `+25 Venom` | Toxic drip particles |
| `iron_steak` | **Iron Steak** | Epic | **Teach Move:** `titan_guard` (Shield Skill) + Trait `iron_gut` | `+15 Nature` | `+18 HP, +8 DEF`, metallic sheen |
| `golden_honey` | **Golden Honey** | Epic | **Upgrade Move:** Raises chosen move Tier (`+1`, max Tier 3) | `+15 Nature` | Golden sparkle aura |
| `chaos_chili` | **Chaos Chili** | Epic | **Cursed:** `+18 ATK, -8 DEF` + `10% CRIT` | `+30 Pyro` | Glowing red eyes mutation |
| `void_donut` | **Void Donut** | Legendary | **Teach Move:** `abyss_devour` (Void Ultimate, Lifesteal) | `+40 Void` | Orbiting void ring mutation |
| `glitch_berry` | **Glitch Berry** | Mythic | **Cursed Mutator:** Rerolls 1 unlocked slot into Epic+ Move + `+15 All Stats` | `+35 Void` | Pixel glitch aura |

---

## 5. Sample Phase 1 Moveset Catalog

| MoveId | Name | Slot Type | Element | Energy Cost | Power | Secondary Effect |
| :--- | :--- | :--- | :--- | :---: | :---: | :--- |
| `chomp` | Chomp | Basic | Nature | `0` (+1 E) | 35 | Reliable starter hit |
| `spark_nip` | Spark Nip | Basic | Volt | `0` (+2 E) | 28 | Fast energy battery |
| `sludge_spit` | Sludge Spit | Basic | Venom | `0` (+1 E) | 30 | 20% chance `Poison` |
| `inferno_belch` | Inferno Belch | Skill | Pyro | `2` | 65 | 35% chance `Burn` |
| `glacier_chomp` | Glacier Chomp | Skill | Frost | `2` | 60 | 45% chance `Frostbite` |
| `titan_guard` | Titan Guard | Skill | Nature | `2` | 0 | Gain `Shield` (35% Max HP) |
| `volt_rush` | Volt Rush | Skill | Volt | `3` | 75 | 25% chance `Stun` |
| `venom_burst` | Venom Burst | Skill | Venom | `3` | 55 | Deals `+30%` damage per `Poison` stack |
| `abyss_devour` | Abyss Devour | Ultimate | Void | `4` | 110 | Heals caster for `35%` of damage dealt |

---

## 6. Passive Traits (MVP Sample)

- `iron_gut`: `-12%` incoming damage from non-Super-Effective hits.
- `glutton`: `+20%` stat gains from future meals.
- `vampiric_fang`: Basic attacks restore `10%` of damage dealt as HP.
- `quick_digest`: Burns `2x` Fullness per battle won.
- `spiky_shell`: Reflects `12%` of incoming direct attack damage.
