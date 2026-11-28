# Trailbound

**Trailbound** is a modern 2D, non-pixel-art, mobile-first walking adventure RPG built with **Godot 4.7** (`GL Compatibility` renderer, `720×1280` portrait viewport). Real-world (or clearly labeled simulated) walking steps power **Energy Cells**, **XP**, and **Journey trail progression** as you guide your Wayfarer across four connected realms from **Level 1 to Level 5**.

---

## Quick Start

### Open & Run in Godot 4.7
1. Launch **Godot 4.7**.
2. Click **Import** and select `project.godot`.
3. Press **F5** (or **Run Project**) to start (`res://scenes/Main.tscn`).

### Run from CLI
```powershell
godot --path "c:\Users\edwar\OneDrive - Ashesi University\Desktop\Nene temp\Trailbound"
```

### Run Automated Tests (Part 22)
You can run the automated test suite in two ways:
- **In-Game**: Open the **Dev/Sim** tab → click **Run Automated Tests (Part 22)**.
- **Headless CLI**:
  ```powershell
  godot --headless --path "c:\Users\edwar\OneDrive - Ashesi University\Desktop\Nene temp\Trailbound" --script res://tests/run_tests.gd
  ```

---

## Project Structure

```text
Trailbound/
├── project.godot                      # Godot 4.7 project config (720x1280 mobile portrait, linear filtering)
├── README.md                          # Project documentation
├── assets/svg/                        # 47 crisp non-pixel-art vector SVG assets
│   ├── characters/                    # 3 characters × 5 growth stages (15 SVGs)
│   ├── enemies/                       # 12 unique enemies across 4 realms (12 SVGs)
│   ├── weapons/                       # 8 Normal + 8 Special weapons (16 SVGs)
│   └── ui/                            # App icon, Energy Cell, locked/unlocked chests (4 SVGs)
├── scenes/
│   ├── Main.tscn                      # Root scene (Title, Intro, Character Select, HUD, Tabs, Modals)
│   └── BattleArena.tscn               # Dedicated auto-battle arena scene
├── scripts/
│   ├── main.gd                        # Master UI shell, navigation, modals, and battle handoff
│   ├── autoload/
│   │   └── game_state.gd              # Single source of truth for game state & JSON persistence
│   ├── data/
│   │   └── game_data.gd               # Characters, locations, enemies, weapons, XP matrices, constants
│   ├── systems/
│   │   └── step_tracker.gd            # Foreground accelerometer step detector & simulation mode
│   ├── ui/
│   │   ├── ui_theme.gd                # Modern 2D StyleBoxFlat/theme helpers
│   │   ├── panels_journey.gd          # Journey controls, obstacles, encounters, hiding, resting
│   │   ├── panels_secondary.gd        # Profile, Inventory/Chests, Quests & Map, Dev/Sim tabs
│   │   └── battle_arena_view.gd       # Auto-battle simulation, temporary HP bars, weapon & ability VFX
│   └── visuals/
│       └── world_stage.gd             # Layered parallax 2D biome stage & character animations
└── tests/
    ├── test_suite.gd                  # Automated tests covering Part 22.1–22.9
    └── run_tests.gd                   # Headless SceneTree CLI test runner
```

---

## Core Mechanics & Rules

### Step Tracking, Energy Cells & XP
- **Step Conversion**:
  - **100 steps = 1 Energy Cell** (partial steps `0..99` preserved).
  - **50 steps = 1 XP** (partial steps `0..49` preserved).
- **Energy Cell Cap**: Maximum **20 Energy Cells** from Level 1 onward (starts at `0`). Walking while at `20/20` does not create spendable overflow.
- **Linked to Journey**: Recorded steps advance `trail_distance_progress` (`+1%` per step) toward the next obstacle/enemy when on the trail with `Stamina > 0`. On desktop (where no hardware pedometer exists), the **Journey** tab's **Link `[SIM]` Steps** toggle automatically ticks clearly tagged `[SIM]` steps while **Start Journey** is active.
- **Platform Limitation**: Standard Godot 4 does not provide background OS pedometer services (Android Health Connect / `TYPE_STEP_COUNTER` or iOS `CMPedometer`) without a native plugin. Foreground accelerometer step detection works on mobile devices; desktop/QA testing uses clearly labeled **Simulated Steps**.

### Playable Characters & Special Abilities
All characters start at **Level 1**, **Power 3**, **Speed 3**, **Stamina 100**, **Energy Cells 0**, **XP 0**, and evolve visually across **5 growth stages** (`Stage 0–4`).

| Character | Role | Special Ability | Category | Active / Cooldown | Effect |
|---|---|---|---|---|---|
| **Lyra** | Whisperwind Scout | **Phantom Veil** | Journey (Invisibility) | `8.0s` / `45.0s` | Turns Lyra translucent and evades an active pre-battle encounter |
| **Kaelen** | Ironbark Warden | **Thousand Strikes** | Battle (Cinematic) | `2.2s` / `30.0s` | 6-hit rapid weapon barrage dealing `35%` temporary enemy battle HP |
| **Sera** | Starweaver Mystic | **Astral Surge** | Battle (Arcane Burst) | `2.0s` / `35.0s` | Starlight weapon burst dealing `40%` temporary enemy battle HP |

*Special abilities never override the Energy Cell combat win/loss rule.*

### Combat, Retreat, Avoid & Defeat Penalties
- **Auto-Battle (`BattleArena.tscn`)**: Choosing **Attack** runs an automated battle simulation (`~2.8–4.2s`). You **win** if `Current Energy Cells >= Enemy Requirement`, deducting the required cells once; otherwise you **lose**.
- **Avoid (Detour)**: Both obstacles and enemies include an **Avoid (`-10 Stamina`)** button so you can step back onto the trail without losing Energy Cells or XP when underpowered, then walk to build resources before re-engaging.
- **Retreat & Hiding**: Retreating from an enemy enters a **60-second safe hiding sequence** recovering `+1` Energy Cell every `20s` (max `+3` cells, capped at `20`), with anti-exploit shortfall diagnostics. Staying hidden past **75 seconds** (`60s + 15s` grace window) triggers enemy detection and forces a battle.
- **Defeat Penalties**:
  - `-1%` of current Power (fractional Power retained internally).
  - Pre-defeat Energy Cells halved (`floor(pre_cells / 2)`).
  - `-1` Level (minimum Level 1), reconciling growth stage, location, XP, and boss rematch.
  - **Speed**, **Stamina**, and **collected Weapons/Chests** are preserved.

### Four Locations & XP Scaling Matrix
Leveling up requires **both** reaching the XP threshold **and** clearing the location's **5 non-combat obstacles** and **3 enemies** (excess XP carries over; each level-up grants `+3 Power`, `+3 Speed`, slower stamina depletion, and a new Growth Stage):

| Progression | Location | Total XP | Step XP (`50 steps = 1 XP`) | Obstacles (`5`) | Enemies (`3`) |
|---|---|---:|---:|---:|---:|
| Level 1 → 2 | **Whispering Glade** | `100` | `40` (`2,000` steps) | `20` (`4` each) | `5 / 10 / 25` (`40`) |
| Level 2 → 3 | **Sunken Causeway** | `200` | `80` (`4,000` steps) | `40` (`8` each) | `10 / 20 / 50` (`80`) |
| Level 3 → 4 | **Embercrag Ascent** | `300` | `120` (`6,000` steps) | `60` (`12` each) | `15 / 30 / 75` (`120`) |
| Level 4 → 5 | **Astral Spire** | `400` | `160` (`8,000` steps) | `80` (`16` each) | `20 / 40 / 100` (`160`) |

### Weapons, Randomization & Special Chests
- **Normal Weapons (`Power 2–10`)**: 8 weapons distributed via run-seeded randomization across trail obstacles and early enemies.
- **Special Weapons (`Power 15–40`)**: 8 permanent relics obtained from **Special Locked Chests** that spawn after defeating the **2nd enemy** in each location.
  - Unlocking costs **4 Energy Cells**. If you have fewer than 4 cells, you can store the locked chest in **Inventory** and unlock it later.
- **Power Hierarchy**: `GameData.validate_weapon_hierarchy()` programmatically enforces that the strongest Normal weapon (`10`) is strictly weaker than the weakest Special weapon (`15`). Only **1 weapon** can be equipped at a time.

### Stamina & Persistence
- **Stamina (`0–100%`)**: Depletes while traveling (slower at higher levels). At `0%`, travel pauses for **Campfire Rest** with passive recovery (`+5%/s`) or Energy Cell recovery (**1 Cell = +50%**, **2 Cells = 100%**).
- **Persistence**: Game state auto-saves locally to `user://trailbound_save.json` in JSON format (no cloud sync).
