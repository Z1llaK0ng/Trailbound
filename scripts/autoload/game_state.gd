extends Node
## Single source of truth for Trailbound's game state, progression, economy,
## combat simulation, retreat/hiding, stamina/resting, inventory, and persistence.

signal state_changed
signal resources_updated
signal steps_recorded(step_count: int, is_simulated: bool)
signal travel_progress_updated(progress_pct: float)
signal encounter_triggered(node_data: Dictionary)
signal battle_requested(enemy_data: Dictionary, forced_by_detection: bool)
signal hiding_detected(enemy_data: Dictionary)
signal chest_discovered(chest_data: Dictionary)
signal weapon_discovered(weapon_data: Dictionary)
signal level_up_triggered(new_level: int, new_stage: int, new_location_index: int)
signal ability_activated(ability_data: Dictionary)
signal ability_expired(ability_data: Dictionary)
signal toast_requested(message: String, kind: String)

const SAVE_PATH: String = "user://trailbound_save.json"
const StepTrackerScript := preload("res://scripts/systems/step_tracker.gd")

var step_tracker = StepTrackerScript.new()

# Core player & progression state
var has_active_save: bool = false
var selected_character_id: String = "thorne"
var intro_seen: bool = false
var level: int = GameData.STARTING_LEVEL
var highest_level_reached: int = GameData.STARTING_LEVEL
var claimed_level_milestones: Dictionary = {1: true}
var growth_stage: int = 0
var power: float = GameData.STARTING_POWER
var speed: float = GameData.STARTING_SPEED
var stamina: float = GameData.STARTING_STAMINA
var energy_cells: int = 0
var xp: int = 0

# Step counters & accumulators
var total_steps: int = 0
var sensor_steps_total: int = 0
var simulated_steps_total: int = 0
var cell_step_accumulator: int = 0
var xp_step_accumulator: int = 0
var sensor_tracking_enabled: bool = true
var journey_step_link_enabled: bool = true

# Location, quest & trail progression
var current_location_index: int = 0
var completed_locations: Dictionary = {}
var completed_quests: Dictionary = {}
var cleared_obstacles: Dictionary = {}
var defeated_enemies: Dictionary = {}
var awarded_xp_sources: Dictionary = {}
var trail_distance_progress: float = 0.0
var journey_completed: bool = false

# Randomization & Inventory
var run_seed: int = 0
var randomized_normal_drops: Dictionary = {} # node_id -> weapon_id
var dropped_nodes_claimed: Dictionary = {}
var owned_weapons: Array[String] = []
var equipped_weapon_id: String = ""
var locked_chests: Array[Dictionary] = [] # [{uid, tier, location_id, location_name, unlocked, reward_weapon_id}]
var spawned_location_chests: Dictionary = {}

# Active sub-states ("idle", "traveling", "encounter", "battle", "hiding", "resting")
var active_state: String = "idle"
var active_tab: String = "journey"
var pending_encounter: Dictionary = {}
var active_battle_enemy: Dictionary = {}
var pending_level_up_modal: Dictionary = {}

# Hiding state
var hiding_enemy: Dictionary = {}
var hiding_elapsed: float = 0.0
var hiding_cells_recovered: int = 0
var _hiding_next_tick_time: float = GameData.HIDING_CELL_INTERVAL
var _hiding_detection_fired: bool = false

# Ability state
var ability_active_remaining: float = 0.0
var ability_cooldown_remaining: float = 0.0

# Auto-save throttle
var _save_timer: float = 0.0
var _needs_save: bool = false
var _headless_test_mode: bool = false


func _ready() -> void:
	GameData.validate_weapon_hierarchy()
	if not _headless_test_mode:
		load_game()


func _process(delta: float) -> void:
	if not has_active_save:
		return

	# 1. Poll step tracker (always records steps regardless of stamina/screen)
	step_tracker.journey_sim_linked = journey_step_link_enabled
	var step_result := step_tracker.poll(delta, sensor_tracking_enabled, active_state == "traveling")
	if int(step_result["sensor_steps"]) > 0:
		record_steps(int(step_result["sensor_steps"]), false)
	if int(step_result["simulated_steps"]) > 0:
		record_steps(int(step_result["simulated_steps"]), true)

	# 2. Ability active & cooldown timers
	_tick_ability(delta)

	# 3. Active mode ticks
	match active_state:
		"traveling":
			tick_travel(delta)
		"hiding":
			tick_hiding(delta)
		"resting":
			tick_resting(delta)

	# 4. Periodic deferred save
	if _needs_save:
		_save_timer += delta
		if _save_timer >= 1.5:
			_save_timer = 0.0
			_needs_save = false
			save_game()


func new_game(char_id: String, custom_seed: int = -1, skip_intro: bool = false) -> void:
	var char_data := GameData.get_character(char_id)
	has_active_save = true
	selected_character_id = String(char_data["id"])
	intro_seen = skip_intro
	level = int(char_data["starting_level"])
	highest_level_reached = level
	claimed_level_milestones = {1: true}
	growth_stage = 0
	power = float(char_data["starting_power"])
	speed = float(char_data["starting_speed"])
	stamina = float(char_data["stamina_capacity"])
	energy_cells = 0
	xp = 0

	total_steps = 0
	sensor_steps_total = 0
	simulated_steps_total = 0
	cell_step_accumulator = 0
	xp_step_accumulator = 0

	current_location_index = 0
	completed_locations = {}
	completed_quests = {}
	cleared_obstacles = {}
	defeated_enemies = {}
	awarded_xp_sources = {}
	trail_distance_progress = 0.0
	journey_completed = false

	run_seed = custom_seed if custom_seed >= 0 else int(Time.get_unix_time_from_system()) ^ randi()
	randomized_normal_drops = {}
	dropped_nodes_claimed = {}
	owned_weapons = []
	equipped_weapon_id = ""
	locked_chests = []
	spawned_location_chests = {}

	active_state = "idle"
	active_tab = "journey"
	pending_encounter = {}
	active_battle_enemy = {}
	pending_level_up_modal = {}
	hiding_enemy = {}
	hiding_elapsed = 0.0
	hiding_cells_recovered = 0
	_hiding_next_tick_time = GameData.HIDING_CELL_INTERVAL
	_hiding_detection_fired = false

	ability_active_remaining = 0.0
	ability_cooldown_remaining = 0.0
	step_tracker.reset_buffers()

	_generate_seeded_normal_drops()
	save_game()
	state_changed.emit()
	resources_updated.emit()


func _generate_seeded_normal_drops() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = run_seed

	var weapon_pool: Array[Dictionary] = []
	for w in GameData.NORMAL_WEAPONS:
		# Enforce programmatic power hierarchy
		assert(int(w["power"]) < GameData.MIN_SPECIAL_WEAPON_POWER)
		weapon_pool.append(w)

	# Fisher-Yates shuffle using seeded RNG
	for i in range(weapon_pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Dictionary = weapon_pool[i]
		weapon_pool[i] = weapon_pool[j]
		weapon_pool[j] = tmp

	var weapon_idx := 0
	for loc in GameData.LOCATIONS:
		var candidate_ids: Array[String] = []
		for obs in loc["obstacles"]:
			candidate_ids.append(String(obs["id"]))
		# First two enemies can also carry normal drops
		candidate_ids.append(String(loc["enemies"][0]["id"]))
		candidate_ids.append(String(loc["enemies"][1]["id"]))

		for i in range(candidate_ids.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp_id: String = candidate_ids[i]
			candidate_ids[i] = candidate_ids[j]
			candidate_ids[j] = tmp_id

		# Assign 2 randomized normal items per location
		for slot in range(2):
			if weapon_idx < weapon_pool.size():
				randomized_normal_drops[candidate_ids[slot]] = String(weapon_pool[weapon_idx]["id"])
				weapon_idx += 1


# ==============================================================================
# STEP TRACKING & RESOURCE CONVERSION
# ==============================================================================

func record_steps(step_count: int, is_simulated: bool = false) -> void:
	if step_count <= 0 or not has_active_save:
		return

	total_steps += step_count
	if is_simulated:
		simulated_steps_total += step_count
	else:
		sensor_steps_total += step_count

	# Energy Cell conversion: 100 steps = 1 Energy Cell, max 20, NO overflow while at cap
	if energy_cells >= GameData.MAX_ENERGY_CELLS:
		cell_step_accumulator = 0
	else:
		var combined := cell_step_accumulator + step_count
		@warning_ignore("integer_division")
		var earned_cells := combined / GameData.STEPS_PER_ENERGY_CELL
		var room := GameData.MAX_ENERGY_CELLS - energy_cells
		if earned_cells >= room:
			energy_cells = GameData.MAX_ENERGY_CELLS
			cell_step_accumulator = 0
		else:
			energy_cells += earned_cells
			cell_step_accumulator = combined % GameData.STEPS_PER_ENERGY_CELL

	# XP conversion: 50 steps = 1 XP, partial preserved
	xp_step_accumulator += step_count
	@warning_ignore("integer_division")
	var earned_xp := xp_step_accumulator / GameData.STEPS_PER_XP
	xp_step_accumulator = xp_step_accumulator % GameData.STEPS_PER_XP
	if earned_xp > 0:
		add_xp(earned_xp, "steps")

	# Link walking steps directly to Journey trail progression (100 steps = 1 trail segment)
	if (active_state == "idle" or active_state == "traveling") and stamina > 0.0:
		var next_node := get_next_uncleared_node()
		if not next_node.is_empty():
			trail_distance_progress = minf(100.0, trail_distance_progress + float(step_count))
			travel_progress_updated.emit(trail_distance_progress)
			if trail_distance_progress >= 100.0:
				trail_distance_progress = 0.0
				pending_encounter = next_node
				active_state = "encounter"
				encounter_triggered.emit(next_node)
				save_game()

	_mark_dirty()
	steps_recorded.emit(step_count, is_simulated)
	resources_updated.emit()
	state_changed.emit()


# ==============================================================================
# XP & LEVEL PROGRESSION
# ==============================================================================

func add_xp(amount: int, source_id: String = "") -> bool:
	if amount <= 0:
		return false
	if source_id != "" and source_id != "steps":
		if awarded_xp_sources.has(source_id):
			return false
		awarded_xp_sources[source_id] = true

	xp += amount
	check_and_apply_level_up()
	_mark_dirty()
	resources_updated.emit()
	state_changed.emit()
	return true


func get_location_obstacles_cleared_count(loc_index: int) -> int:
	var loc := GameData.get_location(loc_index)
	var count := 0
	for obs in loc["obstacles"]:
		if cleared_obstacles.has(String(obs["id"])):
			count += 1
	return count


func get_location_enemies_defeated_count(loc_index: int) -> int:
	var loc := GameData.get_location(loc_index)
	var count := 0
	for en in loc["enemies"]:
		if defeated_enemies.has(String(en["id"])):
			count += 1
	return count


func get_level_readiness_status() -> Dictionary:
	if level >= GameData.MAX_LEVEL:
		return {
			"at_max": true,
			"xp_current": xp,
			"xp_required": 0,
			"xp_met": true,
			"obstacles_done": 5,
			"obstacles_req": 5,
			"enemies_done": 3,
			"enemies_req": 3,
			"ready": false,
			"message": "Maximum level reached (Level 5 — Meridian Apex)."
		}

	var loc_idx := clampi(level - 1, 0, 3)
	var req_xp := GameData.get_required_xp(level)
	var obs_done := get_location_obstacles_cleared_count(loc_idx)
	var enemies_done := get_location_enemies_defeated_count(loc_idx)
	var xp_met := xp >= req_xp
	var activities_met := obs_done >= 5 and enemies_done >= 3

	var msg := ""
	if xp_met and not activities_met:
		var missing: Array[String] = []
		if obs_done < 5:
			missing.append("%d obstacle(s)" % (5 - obs_done))
		if enemies_done < 3:
			missing.append("%d enemy defeat(s)" % (3 - enemies_done))
		msg = "XP threshold reached (%d/%d)! Complete %s to unlock Level %d." % [xp, req_xp, " and ".join(missing), level + 1]
	elif not xp_met and activities_met:
		msg = "Location trials complete! Earn %d more XP (walk steps) to reach Level %d." % [req_xp - xp, level + 1]
	else:
		msg = "Clear obstacles (%d/5), defeat guardians (%d/3), and earn XP (%d/%d)." % [obs_done, enemies_done, xp, req_xp]

	return {
		"at_max": false,
		"xp_current": xp,
		"xp_required": req_xp,
		"xp_met": xp_met,
		"obstacles_done": obs_done,
		"obstacles_req": 5,
		"enemies_done": enemies_done,
		"enemies_req": 3,
		"ready": xp_met and activities_met,
		"message": msg
	}


func check_and_apply_level_up() -> int:
	var levels_gained := 0
	while level < GameData.MAX_LEVEL:
		var loc_idx := clampi(level - 1, 0, 3)
		var req_xp := GameData.get_required_xp(level)
		var obs_done := get_location_obstacles_cleared_count(loc_idx) >= 5
		var enemies_done := get_location_enemies_defeated_count(loc_idx) >= 3
		if xp >= req_xp and obs_done and enemies_done:
			var finished_loc := GameData.get_location(loc_idx)
			completed_locations[String(finished_loc["id"])] = true
			completed_quests[String(finished_loc["quest"]["id"])] = true

			xp -= req_xp # Carryover remaining XP
			level += 1
			levels_gained += 1
			growth_stage = level - 1
			current_location_index = clampi(level - 1, 0, 3)
			trail_distance_progress = 0.0

			if not claimed_level_milestones.has(level):
				claimed_level_milestones[level] = true
				power += GameData.POWER_PER_LEVEL
				speed += GameData.SPEED_PER_LEVEL
			highest_level_reached = maxi(highest_level_reached, level)

			if level >= GameData.MAX_LEVEL:
				journey_completed = true

			pending_level_up_modal = {
				"new_level": level,
				"growth_stage": growth_stage,
				"location_index": current_location_index,
				"completed_location_name": String(finished_loc["name"]),
				"next_location_name": String(GameData.get_location(current_location_index)["name"])
			}
			level_up_triggered.emit(level, growth_stage, current_location_index)
		else:
			break

	if levels_gained > 0:
		save_game()
	return levels_gained


# ==============================================================================
# JOURNEY, OBSTACLES & TRAIL ENCOUNTERS
# ==============================================================================

func get_ordered_location_nodes(loc_index: int = -1) -> Array[Dictionary]:
	var idx := current_location_index if loc_index < 0 else clampi(loc_index, 0, 3)
	var loc := GameData.get_location(idx)
	var obs: Array = loc["obstacles"]
	var ens: Array = loc["enemies"]
	# Interleaved adventure trail: Obs0 -> Obs1 -> En0 -> Obs2 -> En1 -> Obs3 -> Obs4 -> En2
	var nodes: Array[Dictionary] = []
	nodes.append({"kind": "obstacle", "data": obs[0], "loc_index": idx})
	nodes.append({"kind": "obstacle", "data": obs[1], "loc_index": idx})
	nodes.append({"kind": "enemy", "data": ens[0], "loc_index": idx})
	nodes.append({"kind": "obstacle", "data": obs[2], "loc_index": idx})
	nodes.append({"kind": "enemy", "data": ens[1], "loc_index": idx})
	nodes.append({"kind": "obstacle", "data": obs[3], "loc_index": idx})
	nodes.append({"kind": "obstacle", "data": obs[4], "loc_index": idx})
	nodes.append({"kind": "enemy", "data": ens[2], "loc_index": idx})
	return nodes


func get_next_uncleared_node() -> Dictionary:
	var nodes := get_ordered_location_nodes(current_location_index)
	for node in nodes:
		var node_id := String(node["data"]["id"])
		if node["kind"] == "obstacle" and not cleared_obstacles.has(node_id):
			return node
		if node["kind"] == "enemy" and not defeated_enemies.has(node_id):
			return node
	return {}


func start_traveling() -> bool:
	if stamina <= 0.0:
		active_state = "resting"
		toast_requested.emit("Stamina depleted! Rest or spend Energy Cells to continue.", "warning")
		state_changed.emit()
		return false
	if active_state == "hiding" or active_state == "battle":
		return false
	active_state = "traveling"
	state_changed.emit()
	return true


func pause_traveling() -> void:
	if active_state == "traveling":
		active_state = "idle"
		save_game()
		state_changed.emit()


func tick_travel(delta: float) -> void:
	if stamina <= 0.0:
		stamina = 0.0
		active_state = "resting"
		toast_requested.emit("Out of stamina! Resting to recover.", "warning")
		state_changed.emit()
		return

	var dep_rate := GameData.get_stamina_depletion_rate(level)
	stamina = maxf(0.0, stamina - dep_rate * delta)

	var next_node := get_next_uncleared_node()
	if next_node.is_empty():
		# Location activities complete; player may need more XP from walking
		trail_distance_progress = 100.0
		travel_progress_updated.emit(trail_distance_progress)
		if stamina <= 0.0:
			active_state = "resting"
		_mark_dirty()
		resources_updated.emit()
		return

	var speed_tier := GameData.get_speed_tier(speed)
	var rate := float(speed_tier["travel_rate"])
	trail_distance_progress = minf(100.0, trail_distance_progress + rate * delta)
	travel_progress_updated.emit(trail_distance_progress)

	if trail_distance_progress >= 100.0:
		trail_distance_progress = 0.0
		pending_encounter = next_node
		active_state = "encounter"
		encounter_triggered.emit(next_node)
		save_game()
		state_changed.emit()
	else:
		_mark_dirty()
		resources_updated.emit()


func trigger_next_encounter_now() -> bool:
	var next_node := get_next_uncleared_node()
	if next_node.is_empty():
		return false
	pending_encounter = next_node
	active_state = "encounter"
	trail_distance_progress = 0.0
	encounter_triggered.emit(next_node)
	save_game()
	state_changed.emit()
	return true


func avoid_pending_encounter() -> Dictionary:
	if active_state != "encounter" or pending_encounter.is_empty():
		return {"ok": false, "reason": "No active encounter to avoid."}
	var kind := String(pending_encounter.get("kind", ""))
	var data: Dictionary = pending_encounter.get("data", {})
	var enc_name := String(data.get("name", "Encounter"))

	stamina = maxf(0.0, stamina - GameData.AVOID_STAMINA_COST)
	pending_encounter = {}
	trail_distance_progress = 0.0
	active_state = "resting" if stamina <= 0.0 else "idle"

	save_game()
	resources_updated.emit()
	state_changed.emit()
	return {
		"ok": true,
		"kind": kind,
		"name": enc_name,
		"stamina_after": stamina
	}


func clear_obstacle(obstacle_data: Dictionary) -> Dictionary:
	var obs_id := String(obstacle_data["id"])
	var already_cleared := cleared_obstacles.has(obs_id)
	cleared_obstacles[obs_id] = true

	var matrix := GameData.get_xp_matrix(level)
	var xp_gain := int(matrix["obstacle_xp_each"])
	var awarded := false
	if not already_cleared:
		awarded = add_xp(xp_gain, obs_id)

	var dropped_weapon := _try_claim_normal_drop(obs_id)

	pending_encounter = {}
	if active_state == "encounter":
		active_state = "idle"
	save_game()
	state_changed.emit()

	return {
		"obstacle_id": obs_id,
		"xp_awarded": xp_gain if awarded else 0,
		"dropped_weapon": dropped_weapon
	}


func _try_claim_normal_drop(node_id: String) -> Dictionary:
	if dropped_nodes_claimed.has(node_id):
		return {}
	if not randomized_normal_drops.has(node_id):
		return {}
	dropped_nodes_claimed[node_id] = true
	var weapon_id := String(randomized_normal_drops[node_id])
	var weapon := GameData.get_weapon(weapon_id)
	if weapon.is_empty():
		return {}
	if not owned_weapons.has(weapon_id):
		owned_weapons.append(weapon_id)
		if equipped_weapon_id == "":
			equipped_weapon_id = weapon_id
	weapon_discovered.emit(weapon)
	return weapon


# ==============================================================================
# COMBAT & DEFEAT PENALTIES
# ==============================================================================

func begin_battle(enemy_data: Dictionary, forced_by_detection: bool = false) -> void:
	active_battle_enemy = enemy_data.duplicate(true)
	pending_encounter = {}
	active_state = "battle"
	save_game()
	battle_requested.emit(active_battle_enemy, forced_by_detection)
	state_changed.emit()


func resolve_battle(enemy_data: Dictionary) -> Dictionary:
	var enemy_id := String(enemy_data["id"])
	var req_cells := int(enemy_data["energy_req"])
	var pre_cells := energy_cells
	var won := pre_cells >= req_cells

	var result := {
		"won": won,
		"enemy_id": enemy_id,
		"enemy_name": String(enemy_data["name"]),
		"pre_cells": pre_cells,
		"required_cells": req_cells,
		"xp_awarded": 0,
		"dropped_weapon": {},
		"spawned_chest": {},
		"power_before": power,
		"power_after": power,
		"level_before": level,
		"level_after": level,
		"cells_after": energy_cells
	}

	if won:
		# Deduct required Energy Cells ONCE
		energy_cells = maxi(0, pre_cells - req_cells)
		var was_defeated := defeated_enemies.has(enemy_id)
		defeated_enemies[enemy_id] = true

		var matrix := GameData.get_xp_matrix(level)
		var slot_idx := int(enemy_data["slot"])
		var xp_reward := int(matrix["enemy_xps"][clampi(slot_idx, 0, 2)])
		if not was_defeated and add_xp(xp_reward, enemy_id):
			result["xp_awarded"] = xp_reward

		var dropped_weapon := _try_claim_normal_drop(enemy_id)
		result["dropped_weapon"] = dropped_weapon

		# Special weapon chest appears after defeating the 2nd enemy (slot == 1) in a location
		var loc := GameData.get_location(clampi(level - 1, 0, 3))
		var loc_id := String(loc["id"])
		# Note: check enemy's own location in case level just incremented from add_xp!
		for l in GameData.LOCATIONS:
			for en in l["enemies"]:
				if String(en["id"]) == enemy_id:
					loc = l
					loc_id = String(l["id"])
					break

		if slot_idx == 1 and not spawned_location_chests.has(loc_id):
			spawned_location_chests[loc_id] = true
			var chest := {
				"uid": "chest_%s" % loc_id,
				"tier": int(loc["index"]) + 1,
				"location_id": loc_id,
				"location_name": String(loc["name"]),
				"unlocked": false,
				"reward_weapon_id": ""
			}
			locked_chests.append(chest)
			result["spawned_chest"] = chest
			chest_discovered.emit(chest)

		result["cells_after"] = energy_cells
		result["power_after"] = power
		result["level_after"] = level
	else:
		# DEFEAT PENALTIES (Part 10)
		# 1. Lose 1% of current Power (fractional retained internally)
		power = maxf(0.01, power * (1.0 - GameData.DEFEAT_POWER_LOSS_RATIO))
		# 2. Lose half of pre-defeat Energy Cells (floor rounding rule)
		energy_cells = int(floor(float(pre_cells) / 2.0))
		# 3. Lose 1 level (minimum Level 1)
		var old_level := level
		level = maxi(1, level - 1)
		# 4. Reconcile level-dependent systems consistently
		if level < old_level:
			growth_stage = level - 1
			current_location_index = clampi(level - 1, 0, 3)
			trail_distance_progress = 0.0
			var new_req := GameData.get_required_xp(level)
			# Prevent instant auto-level-up loop and re-open location boss rematch
			xp = mini(xp, maxi(0, new_req - 15))
			var regressed_loc := GameData.get_location(current_location_index)
			var boss_id := String(regressed_loc["enemies"][2]["id"])
			defeated_enemies.erase(boss_id)
			completed_locations.erase(String(regressed_loc["id"]))
			completed_quests.erase(String(regressed_loc["quest"]["id"]))

		result["cells_after"] = energy_cells
		result["power_after"] = power
		result["level_after"] = level

	active_battle_enemy = {}
	active_state = "idle"
	save_game()
	resources_updated.emit()
	state_changed.emit()
	return result


# ==============================================================================
# RETREAT & HIDING SYSTEM (PART 8)
# ==============================================================================

func start_hiding(enemy_data: Dictionary) -> void:
	hiding_enemy = enemy_data.duplicate(true)
	pending_encounter = {}
	hiding_elapsed = 0.0
	hiding_cells_recovered = 0
	_hiding_next_tick_time = GameData.HIDING_CELL_INTERVAL
	_hiding_detection_fired = false
	active_state = "hiding"
	save_game()
	state_changed.emit()


func tick_hiding(delta: float) -> void:
	if active_state != "hiding" or _hiding_detection_fired:
		return

	hiding_elapsed += delta
	# Recover +1 Energy Cell every 20s during the 60s safe hiding period (max +3 cells, cap 20)
	while hiding_elapsed >= _hiding_next_tick_time and _hiding_next_tick_time <= GameData.HIDING_SAFE_DURATION + 0.001:
		_hiding_next_tick_time += GameData.HIDING_CELL_INTERVAL
		if energy_cells < GameData.MAX_ENERGY_CELLS:
			energy_cells += 1
			hiding_cells_recovered += 1
			resources_updated.emit()

	var detection_deadline := GameData.HIDING_SAFE_DURATION + GameData.HIDING_GRACE_WINDOW
	if hiding_elapsed >= detection_deadline:
		_hiding_detection_fired = true
		var detected_enemy := hiding_enemy.duplicate(true)
		hiding_enemy = {}
		hiding_elapsed = 0.0
		active_state = "battle"
		active_battle_enemy = detected_enemy
		save_game()
		hiding_detected.emit(detected_enemy)
		state_changed.emit()
	else:
		_mark_dirty()


func can_emerge_safely() -> bool:
	return hiding_elapsed >= GameData.HIDING_SAFE_DURATION


func get_hiding_shortfall_analysis() -> Dictionary:
	var req := int(hiding_enemy.get("energy_req", 0))
	var shortfall := maxi(0, req - energy_cells)
	var max_safe_ticks := int(floor(GameData.HIDING_SAFE_DURATION / GameData.HIDING_CELL_INTERVAL))
	var ticks_done := int(floor(minf(hiding_elapsed, GameData.HIDING_SAFE_DURATION) / GameData.HIDING_CELL_INTERVAL))
	var remaining_safe_recovery := maxi(0, max_safe_ticks - ticks_done)
	var room := maxi(0, GameData.MAX_ENERGY_CELLS - energy_cells)
	var achievable_gain := mini(remaining_safe_recovery, room)
	var recoverable := shortfall <= achievable_gain
	var safe_remaining := maxf(0.0, GameData.HIDING_SAFE_DURATION - hiding_elapsed)
	var total_until_detection := maxf(0.0, (GameData.HIDING_SAFE_DURATION + GameData.HIDING_GRACE_WINDOW) - hiding_elapsed)

	return {
		"current_cells": energy_cells,
		"required_cells": req,
		"shortfall": shortfall,
		"achievable_gain": achievable_gain,
		"recoverable_in_safe_window": recoverable,
		"safe_remaining": safe_remaining,
		"detection_remaining": total_until_detection,
		"can_emerge_safely": can_emerge_safely()
	}


func emerge_from_hiding(engage_battle: bool) -> bool:
	if active_state != "hiding":
		return false
	if not engage_battle and not can_emerge_safely():
		# Prevent premature free emergence before safe hiding duration completes
		return false

	var enemy := hiding_enemy.duplicate(true)
	hiding_enemy = {}
	hiding_elapsed = 0.0
	if engage_battle:
		begin_battle(enemy, false)
	else:
		active_state = "idle"
		save_game()
		state_changed.emit()
	return true


# ==============================================================================
# STAMINA & RESTING (PART 9)
# ==============================================================================

func start_resting() -> void:
	if active_state in ["battle", "hiding"]:
		return
	active_state = "resting"
	save_game()
	state_changed.emit()


func tick_resting(delta: float) -> void:
	if stamina < GameData.MAX_STAMINA:
		stamina = minf(GameData.MAX_STAMINA, stamina + GameData.STAMINA_TIME_RECOVERY_PER_SEC * delta)
		_mark_dirty()
		resources_updated.emit()


func rest_with_energy_cells(cells_to_spend: int) -> bool:
	if cells_to_spend != 1 and cells_to_spend != 2:
		return false
	if energy_cells < cells_to_spend:
		return false
	if stamina >= GameData.MAX_STAMINA:
		return false

	energy_cells -= cells_to_spend
	var restore := GameData.STAMINA_ENERGY_ONE_RESTORE if cells_to_spend == 1 else GameData.STAMINA_ENERGY_TWO_RESTORE
	stamina = minf(GameData.MAX_STAMINA, stamina + restore)
	if active_state == "resting" and stamina >= GameData.STAMINA_MIN_RESUME_THRESHOLD:
		active_state = "idle"
	save_game()
	resources_updated.emit()
	state_changed.emit()
	return true


func finish_resting() -> bool:
	if stamina < GameData.STAMINA_MIN_RESUME_THRESHOLD:
		return false
	if active_state == "resting":
		active_state = "idle"
		save_game()
		state_changed.emit()
	return true


# ==============================================================================
# WEAPONS, CHESTS & INVENTORY (PART 13, 14, 16)
# ==============================================================================

func equip_weapon(weapon_id: String) -> bool:
	if weapon_id == "":
		equipped_weapon_id = ""
		save_game()
		state_changed.emit()
		return true
	if not owned_weapons.has(weapon_id):
		return false
	equipped_weapon_id = weapon_id
	save_game()
	state_changed.emit()
	return true


func get_equipped_weapon() -> Dictionary:
	if equipped_weapon_id == "":
		return {}
	return GameData.get_weapon(equipped_weapon_id)


func get_total_combat_power() -> float:
	var w := get_equipped_weapon()
	var w_pow := float(w.get("power", 0))
	return power + w_pow


func unlock_chest(chest_uid: String) -> Dictionary:
	for i in range(locked_chests.size()):
		var chest: Dictionary = locked_chests[i]
		if String(chest["uid"]) == chest_uid:
			if bool(chest["unlocked"]):
				return {"ok": false, "reason": "Chest already unlocked."}
			if energy_cells < GameData.CHEST_UNLOCK_COST:
				return {"ok": false, "reason": "Requires 4 Energy Cells to unlock."}

			energy_cells -= GameData.CHEST_UNLOCK_COST
			var tier := int(chest["tier"])
			var pool := GameData.get_special_pool_for_tier(tier)
			var unowned_pool: Array = []
			for w in pool:
				if not owned_weapons.has(String(w["id"])):
					unowned_pool.append(w)
			var chosen_pool := unowned_pool if unowned_pool.size() > 0 else pool
			var rng := RandomNumberGenerator.new()
			rng.seed = run_seed + tier * 97 + locked_chests.size()
			var picked: Dictionary = chosen_pool[rng.randi_range(0, chosen_pool.size() - 1)]
			var weapon_id := String(picked["id"])

			assert(int(picked["power"]) > GameData.MAX_NORMAL_WEAPON_POWER)

			chest["unlocked"] = true
			chest["reward_weapon_id"] = weapon_id
			locked_chests[i] = chest

			if not owned_weapons.has(weapon_id):
				owned_weapons.append(weapon_id)
			if equipped_weapon_id == "":
				equipped_weapon_id = weapon_id

			save_game()
			resources_updated.emit()
			state_changed.emit()
			weapon_discovered.emit(picked)
			return {"ok": true, "weapon": picked, "chest": chest}

	return {"ok": false, "reason": "Chest not found."}


# ==============================================================================
# SPECIAL ABILITIES & COOLDOWNS (PART 15)
# ==============================================================================

func get_character_ability() -> Dictionary:
	var c := GameData.get_character(selected_character_id)
	return c["ability"]


func can_activate_ability(context: String) -> Dictionary:
	var ab := get_character_ability()
	if String(ab["category"]) != context:
		return {"ok": false, "reason": "Usable only during %s." % String(ab["category"]).capitalize()}
	if ability_active_remaining > 0.0:
		return {"ok": false, "reason": "Ability already active."}
	if ability_cooldown_remaining > 0.0:
		return {"ok": false, "reason": "Recharging (%.0fs)." % ceil(ability_cooldown_remaining)}
	return {"ok": true, "reason": "Ready"}


func activate_ability(context: String) -> Dictionary:
	var check := can_activate_ability(context)
	if not bool(check["ok"]):
		return check

	var ab := get_character_ability()
	ability_active_remaining = float(ab["duration"])
	ability_cooldown_remaining = float(ab["cooldown"])

	# Journey invisibility can immediately slip past a pending combat encounter
	if String(ab["id"]) == "phantom_veil" and active_state == "encounter" and pending_encounter.get("kind", "") == "enemy":
		pending_encounter = {}
		active_state = "idle"

	save_game()
	ability_activated.emit(ab)
	state_changed.emit()
	return {"ok": true, "ability": ab}


func _tick_ability(delta: float) -> void:
	var changed := false
	if ability_active_remaining > 0.0:
		ability_active_remaining = maxf(0.0, ability_active_remaining - delta)
		changed = true
		if ability_active_remaining <= 0.0:
			ability_expired.emit(get_character_ability())
	if ability_cooldown_remaining > 0.0:
		ability_cooldown_remaining = maxf(0.0, ability_cooldown_remaining - delta)
		changed = true
	if changed:
		_mark_dirty()


# ==============================================================================
# PERSISTENCE (PART 18)
# ==============================================================================

func _mark_dirty() -> void:
	_needs_save = true


func save_game() -> void:
	if _headless_test_mode:
		return
	var payload := serialize_state()
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(payload, "\t"))
		file.close()


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		has_active_save = false
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var text := file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	deserialize_state(parsed)
	return true


func delete_save() -> void:
	has_active_save = false
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	state_changed.emit()


func serialize_state() -> Dictionary:
	return {
		"version": 2,
		"has_active_save": has_active_save,
		"selected_character_id": selected_character_id,
		"intro_seen": intro_seen,
		"level": level,
		"highest_level_reached": highest_level_reached,
		"claimed_level_milestones": claimed_level_milestones,
		"growth_stage": growth_stage,
		"power": power,
		"speed": speed,
		"stamina": stamina,
		"energy_cells": energy_cells,
		"xp": xp,
		"total_steps": total_steps,
		"sensor_steps_total": sensor_steps_total,
		"simulated_steps_total": simulated_steps_total,
		"cell_step_accumulator": cell_step_accumulator,
		"xp_step_accumulator": xp_step_accumulator,
		"sensor_tracking_enabled": sensor_tracking_enabled,
		"journey_step_link_enabled": journey_step_link_enabled,
		"current_location_index": current_location_index,
		"completed_locations": completed_locations,
		"completed_quests": completed_quests,
		"cleared_obstacles": cleared_obstacles,
		"defeated_enemies": defeated_enemies,
		"awarded_xp_sources": awarded_xp_sources,
		"trail_distance_progress": trail_distance_progress,
		"journey_completed": journey_completed,
		"run_seed": run_seed,
		"randomized_normal_drops": randomized_normal_drops,
		"dropped_nodes_claimed": dropped_nodes_claimed,
		"owned_weapons": owned_weapons,
		"equipped_weapon_id": equipped_weapon_id,
		"locked_chests": locked_chests,
		"spawned_location_chests": spawned_location_chests,
		"active_state": active_state if active_state != "battle" else "idle",
		"active_tab": active_tab,
		"pending_encounter": pending_encounter,
		"hiding_enemy": hiding_enemy,
		"hiding_elapsed": hiding_elapsed,
		"hiding_cells_recovered": hiding_cells_recovered,
		"ability_active_remaining": ability_active_remaining,
		"ability_cooldown_remaining": ability_cooldown_remaining
	}


func deserialize_state(d: Dictionary) -> void:
	has_active_save = bool(d.get("has_active_save", true))
	var save_ver := int(d.get("version", 1))
	selected_character_id = String(d.get("selected_character_id", "thorne"))
	if save_ver < 2:
		selected_character_id = "thorne"
	intro_seen = bool(d.get("intro_seen", false))
	level = clampi(int(d.get("level", 1)), 1, GameData.MAX_LEVEL)
	highest_level_reached = clampi(int(d.get("highest_level_reached", level)), 1, GameData.MAX_LEVEL)

	claimed_level_milestones = {}
	var raw_claims: Dictionary = d.get("claimed_level_milestones", {1: true})
	for k in raw_claims.keys():
		claimed_level_milestones[int(k)] = bool(raw_claims[k])

	growth_stage = int(d.get("growth_stage", level - 1))
	power = float(d.get("power", GameData.STARTING_POWER))
	speed = float(d.get("speed", GameData.STARTING_SPEED))
	stamina = clampf(float(d.get("stamina", GameData.STARTING_STAMINA)), 0.0, GameData.MAX_STAMINA)
	energy_cells = clampi(int(d.get("energy_cells", 0)), 0, GameData.MAX_ENERGY_CELLS)
	xp = maxi(0, int(d.get("xp", 0)))

	total_steps = int(d.get("total_steps", 0))
	sensor_steps_total = int(d.get("sensor_steps_total", 0))
	simulated_steps_total = int(d.get("simulated_steps_total", 0))
	cell_step_accumulator = int(d.get("cell_step_accumulator", 0))
	xp_step_accumulator = int(d.get("xp_step_accumulator", 0))
	sensor_tracking_enabled = bool(d.get("sensor_tracking_enabled", true))
	journey_step_link_enabled = bool(d.get("journey_step_link_enabled", true))

	current_location_index = clampi(int(d.get("current_location_index", level - 1)), 0, 3)
	completed_locations = d.get("completed_locations", {}).duplicate()
	completed_quests = d.get("completed_quests", {}).duplicate()
	cleared_obstacles = d.get("cleared_obstacles", {}).duplicate()
	defeated_enemies = d.get("defeated_enemies", {}).duplicate()
	awarded_xp_sources = d.get("awarded_xp_sources", {}).duplicate()
	trail_distance_progress = float(d.get("trail_distance_progress", 0.0))
	journey_completed = bool(d.get("journey_completed", false))

	run_seed = int(d.get("run_seed", 12345))
	randomized_normal_drops = d.get("randomized_normal_drops", {}).duplicate()
	dropped_nodes_claimed = d.get("dropped_nodes_claimed", {}).duplicate()

	owned_weapons = []
	for w in d.get("owned_weapons", []):
		owned_weapons.append(String(w))
	equipped_weapon_id = String(d.get("equipped_weapon_id", ""))

	locked_chests = []
	for ch in d.get("locked_chests", []):
		locked_chests.append(ch.duplicate(true))
	spawned_location_chests = d.get("spawned_location_chests", {}).duplicate()

	active_state = String(d.get("active_state", "idle"))
	active_tab = String(d.get("active_tab", "journey"))
	pending_encounter = d.get("pending_encounter", {}).duplicate(true)
	hiding_enemy = d.get("hiding_enemy", {}).duplicate(true)
	if save_ver < 2:
		pending_encounter = {}
		hiding_enemy = {}
		if active_state == "encounter" or active_state == "hiding":
			active_state = "idle"
	hiding_elapsed = float(d.get("hiding_elapsed", 0.0))
	hiding_cells_recovered = int(d.get("hiding_cells_recovered", 0))
	_hiding_next_tick_time = GameData.HIDING_CELL_INTERVAL * float(int(floor(hiding_elapsed / GameData.HIDING_CELL_INTERVAL)) + 1)
	_hiding_detection_fired = false

	ability_active_remaining = float(d.get("ability_active_remaining", 0.0))
	ability_cooldown_remaining = float(d.get("ability_cooldown_remaining", 0.0))
	state_changed.emit()
	resources_updated.emit()
