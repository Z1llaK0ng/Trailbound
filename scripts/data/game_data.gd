extends Node
## Central immutable catalog of characters, locations, obstacles, enemies,
## weapons, XP scaling matrices, and fixed balance constants for Trailbound.

const MAX_ENERGY_CELLS: int = 20
const STEPS_PER_ENERGY_CELL: int = 100
const STEPS_PER_XP: int = 50
const STARTING_LEVEL: int = 1
const MAX_LEVEL: int = 5
const STARTING_POWER: float = 3.0
const STARTING_SPEED: float = 3.0
const STARTING_STAMINA: float = 100.0
const MAX_STAMINA: float = 100.0
const POWER_PER_LEVEL: float = 3.0
const SPEED_PER_LEVEL: float = 3.0
const DEFEAT_POWER_LOSS_RATIO: float = 0.01
const CHEST_UNLOCK_COST: int = 4

const HIDING_SAFE_DURATION: float = 60.0
const HIDING_GRACE_WINDOW: float = 15.0 # Total 75s before forced detection
const HIDING_CELL_INTERVAL: float = 20.0 # +1 Energy Cell every 20s (max +3)

const STAMINA_BASE_DEPLETION_PER_SEC: float = 2.2
const STAMINA_TIME_RECOVERY_PER_SEC: float = 5.0
const STAMINA_MIN_RESUME_THRESHOLD: float = 20.0
const STAMINA_ENERGY_ONE_RESTORE: float = 50.0
const STAMINA_ENERGY_TWO_RESTORE: float = 100.0
const AVOID_STAMINA_COST: float = 10.0

const MAX_NORMAL_WEAPON_POWER: int = 10
const MIN_SPECIAL_WEAPON_POWER: int = 15

const MAIN_STORY_CHAPTERS: Array = [
	{
		"title": "The Fractured Meridian",
		"text": "For centuries, four Waystone Sanctums wove the realms of Aethelgard together. When the Shattered Fog rolled across the Meridian Trail, the Waystones dimmed and ancient guardians awoke to bar every path."
	},
	{
		"title": "Footsteps Become Resonance",
		"text": "Chosen as a Wayfarer, every real-world stride you take charges Resonance Energy Cells and awakens your latent strength. Your steps fuel battles, unlock sealed relics, and restore your endurance."
	},
	{
		"title": "Four Realms, One Ascent",
		"text": "Journey from the Whispering Glade through the Sunken Causeway and Embercrag Ascent to the Astral Spire. Overcome each realm's trials to evolve through four milestones and rekindle the Meridian Crown."
	}
]

const CHARACTERS: Array = [
	{
		"id": "lyra",
		"name": "Lyra",
		"title": "Whisperwind Scout",
		"profile": "A nimble frontier pathfinder guided by a sky-steel compass. Excels at evading sudden ambushes before blades are drawn.",
		"personality": "Observant, swift, and resourceful.",
		"accent_color": Color("#2dd4bf"),
		"secondary_color": Color("#0f766e"),
		"starting_level": 1,
		"starting_power": 3.0,
		"starting_speed": 3.0,
		"stamina_capacity": 100.0,
		"ability": {
			"id": "phantom_veil",
			"name": "Phantom Veil",
			"category": "journey",
			"category_label": "Journey Ability (Evasion / Invisibility)",
			"description": "Cloaks Lyra in mist for 8s, blinding the encountered enemy so she can safely evade and reposition without losing Energy Cells.",
			"duration": 8.0,
			"cooldown": 45.0,
			"avoids_encounter": true,
			"battle_damage_ratio": 0.0,
			"alters_battle_outcome": false
		},
		"growth_stages": [
			{"stage": 0, "level": 1, "name": "Apprentice Scout", "desc": "Light hooded cloak and brass trail compass."},
			{"stage": 1, "level": 2, "name": "Glade Ranger", "desc": "Leaf-trimmed mantle and twin leather pauldrons."},
			{"stage": 2, "level": 3, "name": "Gale Strider", "desc": "Flowing wind-scarf and silver wind-bracers."},
			{"stage": 3, "level": 4, "name": "Tempest Vanguard", "desc": "Astral-etched armor and luminous wind-crest."},
			{"stage": 4, "level": 5, "name": "Meridian Pathfinder", "desc": "Radiant emerald-gold regalia with orbiting compass halo."}
		]
	},
	{
		"id": "kaelen",
		"name": "Kaelen",
		"title": "Ironbark Warden",
		"profile": "A resolute vanguard forged in highland garrisons. Channels equipped weapons into blindingly fast flurries inside the arena.",
		"personality": "Steadfast, disciplined, and courageous.",
		"accent_color": Color("#f97316"),
		"secondary_color": Color("#9a3412"),
		"starting_level": 1,
		"starting_power": 3.0,
		"starting_speed": 3.0,
		"stamina_capacity": 100.0,
		"ability": {
			"id": "thousand_strikes",
			"name": "Thousand Strikes",
			"category": "battle",
			"category_label": "Battle Ability (Cinematic Strike)",
			"description": "Unleashes a rapid 6-hit cinematic barrage with the equipped weapon, tearing 35% off the foe's temporary battle health.",
			"duration": 2.2,
			"cooldown": 30.0,
			"avoids_encounter": false,
			"battle_damage_ratio": 0.35,
			"alters_battle_outcome": false
		},
		"growth_stages": [
			{"stage": 0, "level": 1, "name": "Hearth Initiate", "desc": "Crimson tunic and bronze forearm wraps."},
			{"stage": 1, "level": 2, "name": "Ironbark Squire", "desc": "Bark-plated shoulder guard and woven sash."},
			{"stage": 2, "level": 3, "name": "Emberforged Knight", "desc": "Bronze-steel breastplate and ember cape."},
			{"stage": 3, "level": 4, "name": "Sunshield Champion", "desc": "Gilded pauldrons and radiant rune tabard."},
			{"stage": 4, "level": 5, "name": "Eternal Meridian Bulwark", "desc": "Sun-forged golden armor with runic shield aura."}
		]
	},
	{
		"id": "sera",
		"name": "Sera",
		"title": "Starweaver Mystic",
		"profile": "A scholar of celestial Waystones who bends ambient resonance into dazzling starlight surges during combat.",
		"personality": "Curious, calm, and deeply attuned to ancient lore.",
		"accent_color": Color("#a855f7"),
		"secondary_color": Color("#581c87"),
		"starting_level": 1,
		"starting_power": 3.0,
		"starting_speed": 3.0,
		"stamina_capacity": 100.0,
		"ability": {
			"id": "astral_surge",
			"name": "Astral Surge",
			"category": "battle",
			"category_label": "Battle Ability (Arcane Burst)",
			"description": "Channels starlight through the equipped weapon to blast 40% of the enemy's temporary battle health in a radiant arc.",
			"duration": 2.0,
			"cooldown": 35.0,
			"avoids_encounter": false,
			"battle_damage_ratio": 0.40,
			"alters_battle_outcome": false
		},
		"growth_stages": [
			{"stage": 0, "level": 1, "name": "Stargazer Novice", "desc": "Indigo traveler robes with one orbiting star mote."},
			{"stage": 1, "level": 2, "name": "Veil Apprentice", "desc": "Gold-hemmed cloak and twin celestial motes."},
			{"stage": 2, "level": 3, "name": "Aether Conduit", "desc": "Runic sash, crescent mantle, and arcane ring."},
			{"stage": 3, "level": 4, "name": "Astral Archmage", "desc": "Nebula mantle, star diadem, and tri-orb halo."},
			{"stage": 4, "level": 5, "name": "Sovereign of the Meridian", "desc": "Celestial star-woven wings and golden crown halo."}
		]
	}
]

# Exact XP scaling matrix for Levels 1->2, 2->3, 3->4, 4->5
# Level 1->2 is strictly fixed per specification (100 XP: 40 steps, 20 obstacles, 40 enemies).
# Levels 2->5 preserve the exact 40% / 20% / 40% ratios and 1:2:5 enemy ratio.
const XP_LEVEL_MATRIX: Dictionary = {
	1: {
		"next_level": 2,
		"required_xp": 100,
		"step_requirement": 2000,
		"step_xp": 40,
		"obstacle_count": 5,
		"obstacle_xp_each": 4,
		"obstacle_xp_total": 20,
		"enemy_count": 3,
		"enemy_xps": [5, 10, 25],
		"enemy_xp_total": 40
	},
	2: {
		"next_level": 3,
		"required_xp": 200,
		"step_requirement": 4000,
		"step_xp": 80,
		"obstacle_count": 5,
		"obstacle_xp_each": 8,
		"obstacle_xp_total": 40,
		"enemy_count": 3,
		"enemy_xps": [10, 20, 50],
		"enemy_xp_total": 80
	},
	3: {
		"next_level": 4,
		"required_xp": 300,
		"step_requirement": 6000,
		"step_xp": 120,
		"obstacle_count": 5,
		"obstacle_xp_each": 12,
		"obstacle_xp_total": 60,
		"enemy_count": 3,
		"enemy_xps": [15, 30, 75],
		"enemy_xp_total": 120
	},
	4: {
		"next_level": 5,
		"required_xp": 400,
		"step_requirement": 8000,
		"step_xp": 160,
		"obstacle_count": 5,
		"obstacle_xp_each": 16,
		"obstacle_xp_total": 80,
		"enemy_count": 3,
		"enemy_xps": [20, 40, 100],
		"enemy_xp_total": 160
	}
}

const LOCATIONS: Array = [
	{
		"id": "whispering_glade",
		"index": 0,
		"level_requirement": 1,
		"target_level": 2,
		"name": "Whispering Glade",
		"subtitle": "Sun-Dappled Canopy & Mossy Ruins",
		"atmosphere": "Warm emerald light filters through ancient cedars while golden pollen drifts over ruined stone arches.",
		"story_purpose": "Rekindle the First Waystone at the woodland threshold and awaken your Wayfarer resonance.",
		"quest": {
			"id": "quest_glade",
			"title": "Clear the Overgrown Trail",
			"objective": "Clear 5 glade obstructions, defeat 3 woodland guardians, and walk 2,000 steps of resonance (100 XP).",
			"story_link": "Unlocks the Mossbound Waystone leading toward the Mistwater Basin.",
			"reward_text": "+3 Power, +3 Speed, Growth Stage 2, Unlock Sunken Causeway"
		},
		"sky_top": Color("#133a33"),
		"sky_bottom": Color("#2c6e58"),
		"hill_far": Color("#1c4b3f"),
		"hill_near": Color("#14382d"),
		"ground_color": Color("#1d5137"),
		"accent_color": Color("#4ade80"),
		"obstacles": [
			{"id": "glade_obs_0", "name": "Fallen Cedar", "action": "Leap Over", "verb": "Vaulting across the mossy trunk...", "type": "jump"},
			{"id": "glade_obs_1", "name": "Sunken Root Hollow", "action": "Dodge Past", "verb": "Sidestepping the tangled sinkhole...", "type": "dodge"},
			{"id": "glade_obs_2", "name": "Mossy Ravine Gap", "action": "Dash Across", "verb": "Bounding over the fern chasm...", "type": "jump"},
			{"id": "glade_obs_3", "name": "Thorn Brambles", "action": "Clear Path", "verb": "Parting the dense briar wall...", "type": "clear"},
			{"id": "glade_obs_4", "name": "Crumbled Culvert", "action": "Traverse", "verb": "Stepping cleanly past shattered stone...", "type": "dodge"}
		],
		"enemies": [
			{"id": "glade_enemy_0", "slot": 0, "name": "Bramble Skitterer", "enemy_class": "Woodland Beast", "difficulty": "Low", "energy_req": 2, "xp_reward": 5, "sprite_id": "bramble_skitterer"},
			{"id": "glade_enemy_1", "slot": 1, "name": "Briar Stalker", "enemy_class": "Shadow Prowler", "difficulty": "Moderate", "energy_req": 4, "xp_reward": 10, "sprite_id": "briar_stalker"},
			{"id": "glade_enemy_2", "slot": 2, "name": "Mossback Sentinel", "enemy_class": "Sanctum Guardian", "difficulty": "Boss", "energy_req": 6, "xp_reward": 25, "sprite_id": "mossback_sentinel"}
		]
	},
	{
		"id": "sunken_causeway",
		"index": 1,
		"level_requirement": 2,
		"target_level": 3,
		"name": "Sunken Causeway",
		"subtitle": "Twilight Marshes & Flooded Viaducts",
		"atmosphere": "Luminous cyan reed-lanterns shimmer through drifting twilight mist over half-submerged marble arches.",
		"story_purpose": "Bridge the Mistwater Basin and restore the Sunken Viaduct Waystone.",
		"quest": {
			"id": "quest_causeway",
			"title": "Bridge the Mistwater",
			"objective": "Clear 5 causeway hazards, defeat 3 tidebound foes, and gather 200 total XP.",
			"story_link": "Drains the fog barrier blocking the ascent to Embercrag.",
			"reward_text": "+3 Power, +3 Speed, Growth Stage 3, Unlock Embercrag Ascent"
		},
		"sky_top": Color("#0f2537"),
		"sky_bottom": Color("#1d546d"),
		"hill_far": Color("#14394d"),
		"hill_near": Color("#0d2a3a"),
		"ground_color": Color("#194659"),
		"accent_color": Color("#38bdf8"),
		"obstacles": [
			{"id": "cause_obs_0", "name": "Shattered Plank", "action": "Leap Gap", "verb": "Leaping cleanly over missing timber...", "type": "jump"},
			{"id": "cause_obs_1", "name": "Mire Sinkhole", "action": "Evade", "verb": "Skirting the bubbling marsh pit...", "type": "dodge"},
			{"id": "cause_obs_2", "name": "Flooded Sluice", "action": "Vault", "verb": "Vaulting across rushing viaduct water...", "type": "jump"},
			{"id": "cause_obs_3", "name": "Driftwood Snarl", "action": "Clear Debris", "verb": "Pushing heavy driftwood aside...", "type": "clear"},
			{"id": "cause_obs_4", "name": "Slick Silt Ledge", "action": "Balance", "verb": "Gliding swiftly across slick stone...", "type": "dodge"}
		],
		"enemies": [
			{"id": "cause_enemy_0", "slot": 0, "name": "Mire Crawler", "enemy_class": "Marsh Amphibian", "difficulty": "Low", "energy_req": 4, "xp_reward": 10, "sprite_id": "mire_crawler"},
			{"id": "cause_enemy_1", "slot": 1, "name": "Reed Wraith", "enemy_class": "Mist Specter", "difficulty": "Moderate", "energy_req": 6, "xp_reward": 20, "sprite_id": "reed_wraith"},
			{"id": "cause_enemy_2", "slot": 2, "name": "Tideborn Colossus", "enemy_class": "Viaduct Guardian", "difficulty": "Boss", "energy_req": 9, "xp_reward": 50, "sprite_id": "tideborn_colossus"}
		]
	},
	{
		"id": "embercrag_ascent",
		"index": 2,
		"level_requirement": 3,
		"target_level": 4,
		"name": "Embercrag Ascent",
		"subtitle": "Amber Basalt Cliffs & Forge Shrines",
		"atmosphere": "Glowing embers spiral upward from ancient basalt switchbacks bathed in warm sunset crimson and gold.",
		"story_purpose": "Temper your Wayfarer spirit at the Forge-Shrine and unlock the skyward causeway.",
		"quest": {
			"id": "quest_embercrag",
			"title": "Climb the Cinder Switchbacks",
			"objective": "Clear 5 volcanic obstacles, defeat 3 forge sentinels, and gather 300 total XP.",
			"story_link": "Ignites the Forge Beacon to reveal the stairs of the Astral Spire.",
			"reward_text": "+3 Power, +3 Speed, Growth Stage 4, Unlock Astral Spire"
		},
		"sky_top": Color("#2d132c"),
		"sky_bottom": Color("#801336"),
		"hill_far": Color("#511834"),
		"hill_near": Color("#381126"),
		"ground_color": Color("#461922"),
		"accent_color": Color("#fb923c"),
		"obstacles": [
			{"id": "ember_obs_0", "name": "Basalt Rockslide", "action": "Clear Boulders", "verb": "Heaving fractured basalt off the trail...", "type": "clear"},
			{"id": "ember_obs_1", "name": "Thermal Vent", "action": "Dodge Plume", "verb": "Dashing past a roaring steam fissure...", "type": "dodge"},
			{"id": "ember_obs_2", "name": "Magma Trench", "action": "Vault Chasm", "verb": "Soaring across the glowing cleft...", "type": "jump"},
			{"id": "ember_obs_3", "name": "Ash-Choked Gate", "action": "Force Open", "verb": "Unsealing the ancient forge portcullis...", "type": "clear"},
			{"id": "ember_obs_4", "name": "Cinder Dropoff", "action": "Sidestep", "verb": "Threading along the narrow ridge...", "type": "dodge"}
		],
		"enemies": [
			{"id": "ember_enemy_0", "slot": 0, "name": "Cinder Hound", "enemy_class": "Volcanic Beast", "difficulty": "Low", "energy_req": 6, "xp_reward": 15, "sprite_id": "cinder_hound"},
			{"id": "ember_enemy_1", "slot": 1, "name": "Obsidian Duelist", "enemy_class": "Crag Raider", "difficulty": "Moderate", "energy_req": 9, "xp_reward": 30, "sprite_id": "obsidian_duelist"},
			{"id": "ember_enemy_2", "slot": 2, "name": "Pyreheart Warden", "enemy_class": "Forge Guardian", "difficulty": "Boss", "energy_req": 12, "xp_reward": 75, "sprite_id": "pyreheart_warden"}
		]
	},
	{
		"id": "astral_spire",
		"index": 3,
		"level_requirement": 4,
		"target_level": 5,
		"name": "Astral Spire",
		"subtitle": "Starlit Cloud Ruins & Celestial Crown",
		"atmosphere": "Aurora ribbons ripple behind suspended crystalline monoliths high above the world's clouds.",
		"story_purpose": "Restore the Meridian Crown at the summit and achieve final Wayfarer ascension.",
		"quest": {
			"id": "quest_spire",
			"title": "Crown of the Meridian",
			"objective": "Clear 5 astral fractures, defeat the 3 Spire guardians, and gather 400 total XP.",
			"story_link": "Completes the Meridian restoration and unlocks final Growth Stage 5.",
			"reward_text": "+3 Power, +3 Speed, Final Evolution (Stage 5), Meridian Restored!"
		},
		"sky_top": Color("#11102d"),
		"sky_bottom": Color("#32266b"),
		"hill_far": Color("#231c54"),
		"hill_near": Color("#18133d"),
		"ground_color": Color("#241e58"),
		"accent_color": Color("#c084fc"),
		"obstacles": [
			{"id": "astral_obs_0", "name": "Floating Shard Gap", "action": "Sky-Leap", "verb": "Stepping lightly across suspended crystal...", "type": "jump"},
			{"id": "astral_obs_1", "name": "Void Ripple", "action": "Phase Dodge", "verb": "Weaving around an astral distortion...", "type": "dodge"},
			{"id": "astral_obs_2", "name": "Starlight Barrier", "action": "Dispel Seal", "verb": "Dispelling the ancient prism ward...", "type": "clear"},
			{"id": "astral_obs_3", "name": "Fallen Monolith", "action": "Vault Crest", "verb": "Springing over the carved obelisk...", "type": "jump"},
			{"id": "astral_obs_4", "name": "Gravity Eddy", "action": "Slip Past", "verb": "Gliding cleanly through the low-gravity swirl...", "type": "dodge"}
		],
		"enemies": [
			{"id": "astral_enemy_0", "slot": 0, "name": "Starlight Mimic", "enemy_class": "Astral Construct", "difficulty": "Low", "energy_req": 8, "xp_reward": 20, "sprite_id": "starlight_mimic"},
			{"id": "astral_enemy_1", "slot": 1, "name": "Aether Vanguard", "enemy_class": "Celestial Knight", "difficulty": "Moderate", "energy_req": 12, "xp_reward": 40, "sprite_id": "aether_vanguard"},
			{"id": "astral_enemy_2", "slot": 2, "name": "Eclipse Sovereign", "enemy_class": "Apex Guardian", "difficulty": "Final Boss", "energy_req": 15, "xp_reward": 100, "sprite_id": "eclipse_sovereign"}
		]
	}
]

# Normal weapons: Power strictly 2..10 (< MIN_SPECIAL_WEAPON_POWER 15)
const NORMAL_WEAPONS: Array = [
	{"id": "norm_staff", "name": "Ashwood Walking Staff", "category": "normal", "rarity": "Common", "power": 2, "type": "Staff", "effect_color": Color("#84cc16"), "cinematic_verb": "Sweeping Staff Arc", "desc": "A balanced trail staff carved from living ashwood."},
	{"id": "norm_hatchet", "name": "Flint Trail Hatchet", "category": "normal", "rarity": "Common", "power": 3, "type": "Hatchet", "effect_color": Color("#f59e0b"), "cinematic_verb": "Splitting Cleave", "desc": "Compact woodcutter hatchet ideal for clearing thorny trails."},
	{"id": "norm_slingbow", "name": "Hunter's Slingbow", "category": "normal", "rarity": "Common", "power": 4, "type": "Bow", "effect_color": Color("#22d3ee"), "cinematic_verb": "Twin Gale Volley", "desc": "Lightweight recurve slingbow that fires whistling bolts."},
	{"id": "norm_spear", "name": "Iron-Shod Spear", "category": "normal", "rarity": "Common", "power": 5, "type": "Spear", "effect_color": Color("#cbd5e1"), "cinematic_verb": "Piercing Lunge", "desc": "Long-reach iron-tipped spear used by ridge scouts."},
	{"id": "norm_scimitar", "name": "Mossforged Scimitar", "category": "normal", "rarity": "Uncommon", "power": 6, "type": "Blade", "effect_color": Color("#34d399"), "cinematic_verb": "Crescent Leaf Slash", "desc": "Curved woodland blade tempered with glade resin."},
	{"id": "norm_hammer", "name": "Riverstone Warhammer", "category": "normal", "rarity": "Uncommon", "power": 8, "type": "Hammer", "effect_color": Color("#38bdf8"), "cinematic_verb": "Tidal Slam", "desc": "Heavy polished river-stone maul that sends shockwaves."},
	{"id": "norm_daggers", "name": "Gale-Feather Daggers", "category": "normal", "rarity": "Uncommon", "power": 9, "type": "Twin Blades", "effect_color": Color("#2dd4bf"), "cinematic_verb": "Whirlwind Flurry", "desc": "Paired swift blades etched with feather grooves."},
	{"id": "norm_halberd", "name": "Cinder-Tempered Halberd", "category": "normal", "rarity": "Uncommon", "power": 10, "type": "Polearm", "effect_color": Color("#fb923c"), "cinematic_verb": "Blazing Sweep", "desc": "Forerunner polearm quenched in volcanic ash."}
]

# Special weapons: Power strictly 15..40 (> MAX_NORMAL_WEAPON_POWER 10), tiered by level 1..4
const SPECIAL_WEAPONS: Array = [
	{"id": "spec_verdant_edge", "name": "Wayfarer's Verdant Edge", "category": "special", "rarity": "Rare", "tier": 1, "power": 15, "type": "Relic Blade", "effect_color": Color("#10b981"), "cinematic_verb": "Emerald Cross-Slash", "desc": "Relic saber pulsing with Whispering Glade heartwood."},
	{"id": "spec_sunpetal_bow", "name": "Sunpetal Resonance Bow", "category": "special", "rarity": "Rare", "tier": 1, "power": 18, "type": "Relic Bow", "effect_color": Color("#facc15"), "cinematic_verb": "Solar Arrow Rain", "desc": "Golden recurve bow woven from sunlit sanctuary petals."},
	{"id": "spec_tidecaller_trident", "name": "Tidecaller Trident", "category": "special", "rarity": "Rare", "tier": 2, "power": 21, "type": "Relic Polearm", "effect_color": Color("#06b6d4"), "cinematic_verb": "Maelstrom Thrust", "desc": "Three-pronged sea-glass lance from the Sunken Viaduct."},
	{"id": "spec_mistveil_blade", "name": "Mistveil Moonblade", "category": "special", "rarity": "Epic", "tier": 2, "power": 24, "type": "Relic Blade", "effect_color": Color("#60a5fa"), "cinematic_verb": "Lunar Crescent Cleave", "desc": "Translucent moon-silver katana forged in deep marsh mist."},
	{"id": "spec_emberheart_blade", "name": "Emberheart Greatblade", "category": "special", "rarity": "Epic", "tier": 3, "power": 27, "type": "Relic Greatsword", "effect_color": Color("#f97316"), "cinematic_verb": "Volcanic Nova", "desc": "Molten-veined broadsword humming with forgefire."},
	{"id": "spec_pyre_glaives", "name": "Pyre-Forged Twin Glaives", "category": "special", "rarity": "Epic", "tier": 3, "power": 31, "type": "Relic Glaives", "effect_color": Color("#ef4444"), "cinematic_verb": "Crimson Vortex", "desc": "Interlocking ember glaives spun in blazing arcs."},
	{"id": "spec_astral_scepter", "name": "Starweaver Astral Scepter", "category": "special", "rarity": "Mythic", "tier": 4, "power": 35, "type": "Relic Scepter", "effect_color": Color("#c084fc"), "cinematic_verb": "Celestial Starfall", "desc": "Star-crowned spire rod channeling pure Meridian light."},
	{"id": "spec_meridian_blade", "name": "Crownbreaker Meridian Blade", "category": "special", "rarity": "Mythic", "tier": 4, "power": 40, "type": "Relic Sword", "effect_color": Color("#fde047"), "cinematic_verb": "Meridian Judgment", "desc": "Apex Wayfarer relic forged from the Four Waystones."}
]


func _ready() -> void:
	assert(validate_weapon_hierarchy(), "Weapon hierarchy violated: normal weapon power must be strictly less than special weapon power!")


func validate_weapon_hierarchy() -> bool:
	var max_norm := 0
	for w in NORMAL_WEAPONS:
		max_norm = maxi(max_norm, int(w["power"]))
	var min_spec := 999999
	for w in SPECIAL_WEAPONS:
		min_spec = mini(min_spec, int(w["power"]))
	return max_norm < min_spec


func get_character(char_id: String) -> Dictionary:
	for c in CHARACTERS:
		if c["id"] == char_id:
			return c
	return CHARACTERS[0]


func get_location(index: int) -> Dictionary:
	var clamped := clampi(index, 0, LOCATIONS.size() - 1)
	return LOCATIONS[clamped]


func get_xp_matrix(level: int) -> Dictionary:
	var clamped := clampi(level, 1, 4)
	return XP_LEVEL_MATRIX[clamped]


func get_required_xp(level: int) -> int:
	if level >= MAX_LEVEL:
		return 0
	return int(get_xp_matrix(level)["required_xp"])


func get_weapon(weapon_id: String) -> Dictionary:
	for w in NORMAL_WEAPONS:
		if w["id"] == weapon_id:
			return w
	for w in SPECIAL_WEAPONS:
		if w["id"] == weapon_id:
			return w
	return {}


func get_special_pool_for_tier(tier: int) -> Array:
	var clamped_tier := clampi(tier, 1, 4)
	var pool: Array = []
	for w in SPECIAL_WEAPONS:
		if int(w["tier"]) == clamped_tier:
			pool.append(w)
	return pool


func get_stamina_depletion_rate(level: int) -> float:
	# Higher levels consume stamina noticeably slower
	match clampi(level, 1, MAX_LEVEL):
		1: return STAMINA_BASE_DEPLETION_PER_SEC * 1.00 # 2.20 / sec
		2: return STAMINA_BASE_DEPLETION_PER_SEC * 0.80 # 1.76 / sec
		3: return STAMINA_BASE_DEPLETION_PER_SEC * 0.64 # 1.41 / sec
		4: return STAMINA_BASE_DEPLETION_PER_SEC * 0.50 # 1.10 / sec
		_: return STAMINA_BASE_DEPLETION_PER_SEC * 0.38 # 0.84 / sec


func get_speed_tier(speed: float) -> Dictionary:
	if speed < 5.5:
		return {"label": "Walking", "anim_scale": 1.0, "travel_rate": 14.0}
	elif speed < 8.5:
		return {"label": "Brisk Walk", "anim_scale": 1.35, "travel_rate": 18.5}
	elif speed < 11.5:
		return {"label": "Jogging", "anim_scale": 1.75, "travel_rate": 24.0}
	else:
		return {"label": "Sprinting", "anim_scale": 2.20, "travel_rate": 31.0}
