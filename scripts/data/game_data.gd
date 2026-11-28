extends Node
## Central immutable catalog of characters, locations, obstacles, enemies,
## weapons, XP scaling matrices, and fixed balance constants for Trailbound: The Enchanted Wilds.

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
		"title": "The Enchanted Wilds",
		"text": "Beyond the mossy archways of Whisperwood Forest lie four ancient sanctuaries woven together by living Waystones. When shadow wolves, stone golems, and forgotten guardians stirred across the trails, the paths between realms grew wild and perilous."
	},
	{
		"title": "Footsteps Fuel Your Journey",
		"text": "Every real-world stride you take awakens golden Resonance Energy Cells and builds your strength. Your walking fuels battles against hostile creatures, unlocks sealed relic chests, and restores your endurance at camp."
	},
	{
		"title": "Four Realms, Five Evolutions",
		"text": "Travel from Whisperwood Forest through Crystal Hollow and the Forgotten Ruins to the Celestial Summit. Clear each realm's trials to evolve across five forms and achieve your final transformation."
	}
]

const CHARACTERS: Array = [
	{
		"id": "thorne",
		"name": "Thorne",
		"title": "Forest Guardian",
		"profile": "A young forest spirit that grows in strength and form through the journey. Channels nature's roots and radiant leaves in battle.",
		"personality": "Resilient, gentle, and fiercely protective of the wilds.",
		"accent_color": Color("#2e7d5b"),
		"secondary_color": Color("#14352c"),
		"starting_level": 1,
		"starting_power": 3.0,
		"starting_speed": 3.0,
		"stamina_capacity": 100.0,
		"ability": {
			"id": "grove_surge",
			"name": "Grove Surge",
			"category": "battle",
			"category_label": "Battle Ability (Nature Resonance)",
			"description": "Summons emerald roots and golden leaves through the equipped weapon, cleaving 35% of the foe's temporary battle health.",
			"duration": 2.2,
			"cooldown": 30.0,
			"avoids_encounter": false,
			"battle_damage_ratio": 0.35,
			"alters_battle_outcome": false
		},
		"growth_stages": [
			{"stage": 0, "level": 1, "name": "Seed Guardian", "desc": "Small woodland spirit wearing a fresh leaf mantle and bud antlers."},
			{"stage": 1, "level": 2, "name": "Sprout Guardian", "desc": "Upright forest walker with branching young antlers and leaf tunic."},
			{"stage": 2, "level": 3, "name": "Vine Guardian", "desc": "Nimble woodland protector draped in a flowing emerald leaf cloak."},
			{"stage": 3, "level": 4, "name": "Grove Guardian", "desc": "Bark-armored warden with wooden pauldrons and golden-tipped antlers."},
			{"stage": 4, "level": 5, "name": "Ancient Guardian", "desc": "Majestic forest stag spirit with cream mane and luminous golden antlers."}
		]
	},
	{
		"id": "lyra",
		"name": "Lyra",
		"title": "Whisperwind Scout",
		"profile": "A nimble frontier pathfinder guided by a sky-steel compass. Excels at vanishing from ambushes before blades are drawn.",
		"personality": "Observant, swift, and resourceful.",
		"accent_color": Color("#2e7d5b"),
		"secondary_color": Color("#14352c"),
		"starting_level": 1,
		"starting_power": 3.0,
		"starting_speed": 3.0,
		"stamina_capacity": 100.0,
		"ability": {
			"id": "phantom_veil",
			"name": "Phantom Veil",
			"category": "journey",
			"category_label": "Journey Ability (Evasion / Invisibility)",
			"description": "Cloaks Lyra in mist for 8s, blinding the encountered enemy so she can safely evade without losing Energy Cells.",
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
		"accent_color": Color("#c26528"),
		"secondary_color": Color("#7c2d12"),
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
		"accent_color": Color("#5a5096"),
		"secondary_color": Color("#3d335c"),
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
		"id": "whisperwood_forest",
		"index": 0,
		"level_requirement": 1,
		"target_level": 2,
		"name": "Whisperwood Forest",
		"subtitle": "Lush Sunlit Canopy & Mossy Archways",
		"atmosphere": "A lush, peaceful forest and the start of the journey, bathed in golden sunbeams and firefly light.",
		"story_purpose": "Awaken the Forest Waystone beyond the mossy archway and earn your Sprout Guardian form.",
		"bg_path": "res://assets/art/bg_whisperwood_forest.jpg",
		"quest": {
			"id": "quest_whisperwood",
			"title": "Explore Whisperwood Trail",
			"objective": "Clear 5 forest obstacles, defeat 3 woodland creatures, and walk 2,000 steps of resonance (100 XP).",
			"story_link": "Opens the cavern threshold leading into Crystal Hollow.",
			"reward_text": "+3 Power, +3 Speed, Sprout Guardian, Unlock Crystal Hollow"
		},
		"sky_top": Color("#14352c"),
		"sky_bottom": Color("#2e7d5b"),
		"hill_far": Color("#1f4f41"),
		"hill_near": Color("#14352c"),
		"ground_color": Color("#1d4338"),
		"accent_color": Color("#5fc497"),
		"obstacles": [
			{"id": "glade_obs_0", "name": "Fallen Tree", "action": "Leap Over", "verb": "Vaulting across the mossy oak trunk...", "type": "jump", "sprite_id": "fallen_tree"},
			{"id": "glade_obs_1", "name": "Rock Barrier", "action": "Climb Past", "verb": "Clambering over mossy boulders...", "type": "dodge", "sprite_id": "rock_barrier"},
			{"id": "glade_obs_2", "name": "Forest Gap", "action": "Dash Across", "verb": "Bounding cleanly over the creek ravine...", "type": "jump", "sprite_id": "rock_barrier"},
			{"id": "glade_obs_3", "name": "Thorn Vines", "action": "Clear Vines", "verb": "Parting the tangled woodland brambles...", "type": "clear", "sprite_id": "thorn_vines"},
			{"id": "glade_obs_4", "name": "Mossy Logjam", "action": "Vault Past", "verb": "Stepping lightly past fallen timber...", "type": "jump", "sprite_id": "fallen_tree"}
		],
		"enemies": [
			{"id": "glade_enemy_0", "slot": 0, "name": "Grumcap Shroom", "enemy_class": "Forest Spore", "difficulty": "Low", "energy_req": 2, "xp_reward": 5, "sprite_id": "grumcap_shroom"},
			{"id": "glade_enemy_1", "slot": 1, "name": "Shadowfang Wolf", "enemy_class": "Dark Prowler", "difficulty": "Moderate", "energy_req": 4, "xp_reward": 10, "sprite_id": "shadowfang_wolf"},
			{"id": "glade_enemy_2", "slot": 2, "name": "Mossbound Golem", "enemy_class": "Forest Guardian", "difficulty": "Boss", "energy_req": 6, "xp_reward": 25, "sprite_id": "mossbound_golem"}
		]
	},
	{
		"id": "crystal_hollow",
		"index": 1,
		"level_requirement": 2,
		"target_level": 3,
		"name": "Crystal Hollow",
		"subtitle": "Luminous Caverns & Arcane Geodes",
		"atmosphere": "A luminous cave filled with magical cyan and violet crystals shimmering through glowing mist.",
		"story_purpose": "Harmonize the subterranean resonance veins and ascend to the Vine Guardian form.",
		"bg_path": "res://assets/art/bg_crystal_hollow.jpg",
		"quest": {
			"id": "quest_crystal",
			"title": "Explore Crystal Hollow",
			"objective": "Clear 5 cavern obstacles, defeat 3 hollow creatures, and gather 200 total XP.",
			"story_link": "Unseals the crystal stairway ascending toward Forgotten Ruins.",
			"reward_text": "+3 Power, +3 Speed, Vine Guardian, Unlock Forgotten Ruins"
		},
		"sky_top": Color("#1d2445"),
		"sky_bottom": Color("#3d335c"),
		"hill_far": Color("#2a3761"),
		"hill_near": Color("#19223d"),
		"ground_color": Color("#242f4f"),
		"accent_color": Color("#79b4eb"),
		"obstacles": [
			{"id": "cause_obs_0", "name": "Crystal Chasm", "action": "Leap Gap", "verb": "Leaping across a glowing cavern fissure...", "type": "jump", "sprite_id": "rock_barrier"},
			{"id": "cause_obs_1", "name": "Geode Rockslide", "action": "Slip Past", "verb": "Threading past jagged crystal boulders...", "type": "dodge", "sprite_id": "rock_barrier"},
			{"id": "cause_obs_2", "name": "Cavern Vines", "action": "Clear Path", "verb": "Clearing luminescent cave tendrils...", "type": "clear", "sprite_id": "thorn_vines"},
			{"id": "cause_obs_3", "name": "Petrified Log", "action": "Vault", "verb": "Bounding over an ancient crystalized trunk...", "type": "jump", "sprite_id": "fallen_tree"},
			{"id": "cause_obs_4", "name": "Quartz Ridge", "action": "Scale", "verb": "Traversing slick crystal flagstones...", "type": "dodge", "sprite_id": "rock_barrier"}
		],
		"enemies": [
			{"id": "cause_enemy_0", "slot": 0, "name": "Cavern Shroomling", "enemy_class": "Glow Spore", "difficulty": "Low", "energy_req": 4, "xp_reward": 10, "sprite_id": "grumcap_shroom"},
			{"id": "cause_enemy_1", "slot": 1, "name": "Duskfang Prowler", "enemy_class": "Cavern Wolf", "difficulty": "Moderate", "energy_req": 6, "xp_reward": 20, "sprite_id": "shadowfang_wolf"},
			{"id": "cause_enemy_2", "slot": 2, "name": "Crystal Wraith", "enemy_class": "Hollow Elemental", "difficulty": "Boss", "energy_req": 9, "xp_reward": 50, "sprite_id": "crystal_wraith"}
		]
	},
	{
		"id": "forgotten_ruins",
		"index": 2,
		"level_requirement": 3,
		"target_level": 4,
		"name": "Forgotten Ruins",
		"subtitle": "Overgrown Arches & Sunset Colonnades",
		"atmosphere": "Ancient remains of a lost civilisation bathed in warm sunset rose, amber, and climbing ivy.",
		"story_purpose": "Reclaim the sun-drenched temple path and awaken the Grove Guardian form.",
		"bg_path": "res://assets/art/bg_forgotten_ruins.jpg",
		"quest": {
			"id": "quest_ruins",
			"title": "Reclaim Forgotten Ruins",
			"objective": "Clear 5 temple obstructions, defeat 3 ruin wardens, and gather 300 total XP.",
			"story_link": "Opens the high mountain trail ascending to Celestial Summit.",
			"reward_text": "+3 Power, +3 Speed, Grove Guardian, Unlock Celestial Summit"
		},
		"sky_top": Color("#3d335c"),
		"sky_bottom": Color("#b46b5c"),
		"hill_far": Color("#5a4564"),
		"hill_near": Color("#3a3247"),
		"ground_color": Color("#463f38"),
		"accent_color": Color("#f4c24d"),
		"obstacles": [
			{"id": "ember_obs_0", "name": "Fallen Pillar", "action": "Vault Pillar", "verb": "Springing over carved temple masonry...", "type": "jump", "sprite_id": "fallen_tree"},
			{"id": "ember_obs_1", "name": "Ruin Rock Barrier", "action": "Scale Stones", "verb": "Climbing past collapsed stone blocks...", "type": "dodge", "sprite_id": "rock_barrier"},
			{"id": "ember_obs_2", "name": "Ivy Thorn Gate", "action": "Cut Brambles", "verb": "Clearing ancient thorny courtyard vines...", "type": "clear", "sprite_id": "thorn_vines"},
			{"id": "ember_obs_3", "name": "Sunken Aqueduct", "action": "Leap Gap", "verb": "Jumping cleanly across the broken viaduct...", "type": "jump", "sprite_id": "rock_barrier"},
			{"id": "ember_obs_4", "name": "Briar Courtyard", "action": "Clear Path", "verb": "Slipping past tangled temple thorns...", "type": "clear", "sprite_id": "thorn_vines"}
		],
		"enemies": [
			{"id": "ember_enemy_0", "slot": 0, "name": "Ashfang Stalker", "enemy_class": "Ruin Beast", "difficulty": "Low", "energy_req": 6, "xp_reward": 15, "sprite_id": "shadowfang_wolf"},
			{"id": "ember_enemy_1", "slot": 1, "name": "Temple Stone Golem", "enemy_class": "Ancient Construct", "difficulty": "Moderate", "energy_req": 9, "xp_reward": 30, "sprite_id": "mossbound_golem"},
			{"id": "ember_enemy_2", "slot": 2, "name": "Ruin Sentinel", "enemy_class": "Temple Guardian", "difficulty": "Boss", "energy_req": 12, "xp_reward": 75, "sprite_id": "ruin_sentinel"}
		]
	},
	{
		"id": "celestial_summit",
		"index": 3,
		"level_requirement": 4,
		"target_level": 5,
		"name": "Celestial Summit",
		"subtitle": "Sacred Peak & Golden Citadel",
		"atmosphere": "A sacred peak above sunlit clouds where the white-stone celestial citadel and final transformation await.",
		"story_purpose": "Ascend the sacred stone stairs and attain the Ancient Guardian transformation.",
		"bg_path": "res://assets/art/bg_celestial_summit.jpg",
		"quest": {
			"id": "quest_summit",
			"title": "Crown of the Celestial Summit",
			"objective": "Clear 5 summit obstacles, defeat the 3 summit guardians, and gather 400 total XP.",
			"story_link": "Completes the Enchanted Wilds journey and unlocks final Level 5 evolution.",
			"reward_text": "+3 Power, +3 Speed, Ancient Guardian (Lv 5), Journey Complete!"
		},
		"sky_top": Color("#3b6fa8"),
		"sky_bottom": Color("#a8d4f7"),
		"hill_far": Color("#5a6ea0"),
		"hill_near": Color("#3b4a6b"),
		"ground_color": Color("#4d5669"),
		"accent_color": Color("#f4c24d"),
		"obstacles": [
			{"id": "astral_obs_0", "name": "Cloudline Gap", "action": "Sky-Leap", "verb": "Leaping across a sunlit cliff chasm...", "type": "jump", "sprite_id": "rock_barrier"},
			{"id": "astral_obs_1", "name": "Summit Boulders", "action": "Traverse", "verb": "Weaving around alpine granite spires...", "type": "dodge", "sprite_id": "rock_barrier"},
			{"id": "astral_obs_2", "name": "Windfallen Cedar", "action": "Vault", "verb": "Springing over an ancient summit cedar...", "type": "jump", "sprite_id": "fallen_tree"},
			{"id": "astral_obs_3", "name": "Skybriar Seal", "action": "Clear Vines", "verb": "Parting enchanted golden-thorned vines...", "type": "clear", "sprite_id": "thorn_vines"},
			{"id": "astral_obs_4", "name": "Citadel Steps", "action": "Ascend", "verb": "Climbing past weathered marble debris...", "type": "dodge", "sprite_id": "rock_barrier"}
		],
		"enemies": [
			{"id": "astral_enemy_0", "slot": 0, "name": "Starlight Wraith", "enemy_class": "Astral Construct", "difficulty": "Low", "energy_req": 8, "xp_reward": 20, "sprite_id": "crystal_wraith"},
			{"id": "astral_enemy_1", "slot": 1, "name": "Citadel Sentinel", "enemy_class": "Sacred Warden", "difficulty": "Moderate", "energy_req": 12, "xp_reward": 40, "sprite_id": "ruin_sentinel"},
			{"id": "astral_enemy_2", "slot": 2, "name": "Celestial Sovereign", "enemy_class": "Apex Guardian", "difficulty": "Final Boss", "energy_req": 15, "xp_reward": 100, "sprite_id": "celestial_sovereign"}
		]
	}
]

# Normal weapons: Power strictly 2..10 (< MIN_SPECIAL_WEAPON_POWER 15)
const NORMAL_WEAPONS: Array = [
	{"id": "norm_staff", "sprite_id": "bark_staff", "name": "Bark Staff", "category": "normal", "rarity": "Common", "power": 2, "type": "Staff", "effect_color": Color("#5fc497"), "cinematic_verb": "Living Root Sweep", "desc": "Gnarled woodland staff crowned with a glowing forest gem."},
	{"id": "norm_hatchet", "sprite_id": "forest_blade", "name": "Forest Blade", "category": "normal", "rarity": "Common", "power": 3, "type": "Blade", "effect_color": Color("#f4c24d"), "cinematic_verb": "Guardian Cleave", "desc": "Sturdy broadsword wrapped in moss-trimmed leather."},
	{"id": "norm_slingbow", "sprite_id": "sprout_bow", "name": "Sprout Bow", "category": "normal", "rarity": "Common", "power": 4, "type": "Bow", "effect_color": Color("#84cc16"), "cinematic_verb": "Twin Leaf Volley", "desc": "Flexible curved ash bow sprouted with living green leaves."},
	{"id": "norm_spear", "sprite_id": "norm_spear", "name": "Iron-Shod Spear", "category": "normal", "rarity": "Common", "power": 5, "type": "Spear", "effect_color": Color("#cbd5e1"), "cinematic_verb": "Piercing Lunge", "desc": "Long-reach iron-tipped spear used by woodland scouts."},
	{"id": "norm_scimitar", "sprite_id": "norm_scimitar", "name": "Mossforged Scimitar", "category": "normal", "rarity": "Uncommon", "power": 6, "type": "Blade", "effect_color": Color("#34d399"), "cinematic_verb": "Crescent Leaf Slash", "desc": "Curved woodland blade tempered with glade resin."},
	{"id": "norm_hammer", "sprite_id": "norm_hammer", "name": "Riverstone Warhammer", "category": "normal", "rarity": "Uncommon", "power": 8, "type": "Hammer", "effect_color": Color("#79b4eb"), "cinematic_verb": "Tidal Slam", "desc": "Heavy polished river-stone maul that sends shockwaves."},
	{"id": "norm_daggers", "sprite_id": "norm_daggers", "name": "Gale-Feather Daggers", "category": "normal", "rarity": "Uncommon", "power": 9, "type": "Twin Blades", "effect_color": Color("#5fc497"), "cinematic_verb": "Whirlwind Flurry", "desc": "Paired swift blades etched with owl-feather grooves."},
	{"id": "norm_halberd", "sprite_id": "norm_halberd", "name": "Cinder-Tempered Halberd", "category": "normal", "rarity": "Uncommon", "power": 10, "type": "Polearm", "effect_color": Color("#fb923c"), "cinematic_verb": "Blazing Sweep", "desc": "Forerunner polearm forged at ancient ruin hearths."}
]

# Special weapons: Power strictly 15..40 (> MAX_NORMAL_WEAPON_POWER 10), tiered by level 1..4
const SPECIAL_WEAPONS: Array = [
	{"id": "spec_verdant_edge", "sprite_id": "verdant_edge", "name": "Verdant Edge", "category": "special", "rarity": "Rare", "tier": 1, "power": 15, "type": "Relic Blade", "effect_color": Color("#2e7d5b"), "cinematic_verb": "Emerald Cross-Slash", "desc": "Radiant emerald crystal blade with a golden guardian crossguard."},
	{"id": "spec_sunpetal_bow", "sprite_id": "moonleaf_bow", "name": "Moonleaf Bow", "category": "special", "rarity": "Rare", "tier": 1, "power": 18, "type": "Relic Bow", "effect_color": Color("#79b4eb"), "cinematic_verb": "Moonlight Arrow Rain", "desc": "Luminous silver-cyan crescent bow fletched with glowing leaves."},
	{"id": "spec_tidecaller_trident", "sprite_id": "elder_staff", "name": "Elder Staff", "category": "special", "rarity": "Rare", "tier": 2, "power": 21, "type": "Relic Staff", "effect_color": Color("#38bdf8"), "cinematic_verb": "Celestial Orb Surge", "desc": "Gold-crowned ancient staff cradling a radiant astral sphere."},
	{"id": "spec_mistveil_blade", "sprite_id": "spec_mistveil_blade", "name": "Mistveil Moonblade", "category": "special", "rarity": "Epic", "tier": 2, "power": 24, "type": "Relic Blade", "effect_color": Color("#79b4eb"), "cinematic_verb": "Lunar Crescent Cleave", "desc": "Translucent moon-silver blade forged in crystal mist."},
	{"id": "spec_emberheart_blade", "sprite_id": "spec_emberheart_blade", "name": "Emberheart Greatblade", "category": "special", "rarity": "Epic", "tier": 3, "power": 27, "type": "Relic Greatsword", "effect_color": Color("#f97316"), "cinematic_verb": "Sunset Nova", "desc": "Gilded relic broadsword humming with forgotten temple fire."},
	{"id": "spec_pyre_glaives", "sprite_id": "spec_pyre_glaives", "name": "Pyre-Forged Twin Glaives", "category": "special", "rarity": "Epic", "tier": 3, "power": 31, "type": "Relic Glaives", "effect_color": Color("#ef4444"), "cinematic_verb": "Crimson Vortex", "desc": "Interlocking golden-crimson glaives spun in blazing arcs."},
	{"id": "spec_astral_scepter", "sprite_id": "spec_astral_scepter", "name": "Starweaver Astral Scepter", "category": "special", "rarity": "Mythic", "tier": 4, "power": 35, "type": "Relic Scepter", "effect_color": Color("#a855f7"), "cinematic_verb": "Celestial Starfall", "desc": "Star-crowned summit rod channeling pure golden halo light."},
	{"id": "spec_meridian_blade", "sprite_id": "spec_meridian_blade", "name": "Ancient Guardian Blade", "category": "special", "rarity": "Mythic", "tier": 4, "power": 40, "type": "Relic Sword", "effect_color": Color("#f4c24d"), "cinematic_verb": "Enchanted Wilds Judgment", "desc": "Apex Wayfarer relic uniting all four Enchanted Wilds realms."}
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
	match clampi(level, 1, MAX_LEVEL):
		1: return STAMINA_BASE_DEPLETION_PER_SEC * 1.00
		2: return STAMINA_BASE_DEPLETION_PER_SEC * 0.80
		3: return STAMINA_BASE_DEPLETION_PER_SEC * 0.64
		4: return STAMINA_BASE_DEPLETION_PER_SEC * 0.50
		_: return STAMINA_BASE_DEPLETION_PER_SEC * 0.38


func get_speed_tier(speed: float) -> Dictionary:
	if speed < 5.5:
		return {"label": "Walking", "anim_scale": 1.0, "travel_rate": 14.0}
	elif speed < 8.5:
		return {"label": "Brisk Walk", "anim_scale": 1.35, "travel_rate": 18.5}
	elif speed < 11.5:
		return {"label": "Jogging", "anim_scale": 1.75, "travel_rate": 24.0}
	else:
		return {"label": "Sprinting", "anim_scale": 2.20, "travel_rate": 31.0}
