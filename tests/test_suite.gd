extends RefCounted
class_name TrailboundTestSuite
## Automated verification suite covering Part 22 (22.1 - 22.9) of the Trailbound brief.
## Can be executed headless via `run_tests.gd` or interactively from the Dev/QA tab.


static func run_all() -> Dictionary:
	var results: Array[Dictionary] = []
	var prev_headless := GameState._headless_test_mode
	var backup_save := GameState.serialize_state() if GameState.has_active_save else {}
	GameState._headless_test_mode = true

	results.append(_test_step_and_energy_cells())
	results.append(_test_xp_and_carryover())
	results.append(_test_battle_victory_and_deduction())
	results.append(_test_defeat_penalties_and_regression())
	results.append(_test_retreat_hiding_and_anti_exploit())
	results.append(_test_stamina_and_rest())
	results.append(_test_chests_and_weapon_hierarchy())
	results.append(_test_character_abilities())
	results.append(_test_locations_and_progression())

	# Restore player state after isolated test runs
	if not backup_save.is_empty():
		GameState.deserialize_state(backup_save)
	else:
		GameState.has_active_save = false
	GameState._headless_test_mode = prev_headless

	var passed := 0
	for r in results:
		if bool(r["passed"]):
			passed += 1

	return {
		"total": results.size(),
		"passed": passed,
		"failed": results.size() - passed,
		"cases": results
	}


static func _make_case(name: String, expected: String, actual: String, passed: bool) -> Dictionary:
	return {
		"name": name,
		"expected": expected,
		"actual": actual,
		"passed": passed
	}


static func _test_step_and_energy_cells() -> Dictionary:
	GameState.new_game("lyra", 101, true)
	# 99 steps -> 0 cells, advances Journey trail to 99%
	GameState.record_steps(99, true)
	var c99 := GameState.energy_cells
	var rem99 := GameState.cell_step_accumulator
	var trail_99 := GameState.trail_distance_progress

	# +1 step -> 1 cell, 0 partial, reaches 100% trail & triggers encounter
	GameState.record_steps(1, true)
	var c100 := GameState.energy_cells
	var rem100 := GameState.cell_step_accumulator
	var enc_triggered := GameState.active_state == "encounter"

	# +50 steps -> 1 cell, 50 retained
	GameState.record_steps(50, true)
	var rem150 := GameState.cell_step_accumulator

	# Exceed cap: add 2500 steps -> capped at 20, NO overflow
	GameState.record_steps(2500, true)
	var c_cap := GameState.energy_cells
	var rem_cap := GameState.cell_step_accumulator

	# Spend 1 cell -> 19, partial must STILL be 0 (no overflow refill!)
	GameState.rest_with_energy_cells(1) # won't spend if stamina == 100
	GameState.stamina = 40.0
	var spent := GameState.rest_with_energy_cells(1)
	var after_spend := GameState.energy_cells
	var rem_after_spend := GameState.cell_step_accumulator

	# Verify orientation-independent Android accelerometer step detector rejects noise/spikes & counts rhythmic walking
	var accel_tracker := StepTracker.new()
	var stationary_steps := 0
	for _i in range(20):
		stationary_steps += accel_tracker._process_accelerometer_sample(9.81)
	var walk_steps := 0
	for k in range(5):
		# Simulate rising->falling footstep cadence at ~0.5s intervals
		accel_tracker._elapsed = float(k) * 0.50
		walk_steps += accel_tracker._process_accelerometer_sample(9.81)
		walk_steps += accel_tracker._process_accelerometer_sample(12.2)
		walk_steps += accel_tracker._process_accelerometer_sample(9.9)

	var ok: bool = (
		c99 == 0 and rem99 == 99 and trail_99 >= 99.0
		and c100 == 1 and rem100 == 0 and enc_triggered
		and rem150 == 50
		and c_cap == 20 and rem_cap == 0
		and spent and after_spend == 19 and rem_after_spend == 0
		and stationary_steps == 0 and walk_steps >= 3
	)
	return _make_case(
		"22.1 Steps & Energy Cells (Cap 20, No Overflow)",
		"99->0(99), 100->1(0), 150->1(50), cap=20(0), spend->19(0)",
		"99->%d(%d), 100->%d(%d), 150->(%d), cap=%d(%d), spend->%d(%d)" % [
			c99, rem99, c100, rem100, rem150, c_cap, rem_cap, after_spend, rem_after_spend
		],
		ok
	)


static func _test_xp_and_carryover() -> Dictionary:
	GameState.new_game("lyra", 102, true)
	# 2000 steps -> 40 XP
	GameState.record_steps(2000, true)
	var xp_steps := GameState.xp

	# Add 70 more XP from steps (3500 steps) -> total 110 XP, still Level 1 because 0/5 obstacles & 0/3 enemies
	GameState.record_steps(3500, true)
	var lv_gated := GameState.level
	var xp_before_activities := GameState.xp

	# Clear 5 obstacles (+20 XP) & defeat 3 enemies (+40 XP), ensuring no duplicate XP
	var loc := GameData.get_location(0)
	for obs in loc["obstacles"]:
		GameState.clear_obstacle(obs)
	# Duplicate clear must award 0 XP
	var dup_obs := GameState.clear_obstacle(loc["obstacles"][0])
	var dup_xp := int(dup_obs["xp_awarded"])

	GameState.energy_cells = 20
	for en in loc["enemies"]:
		GameState.resolve_battle(en)

	# Total XP earned in Lv1: 110 (steps) + 20 (obs) + 40 (enemies) = 170 -> Lv2 with 70 XP carryover!
	var ok := (
		xp_steps == 40
		and lv_gated == 1
		and xp_before_activities == 110
		and dup_xp == 0
		and GameState.level == 2
		and GameState.xp == 70
	)
	return _make_case(
		"22.2 XP Sources, Gating & Carryover",
		"2000 steps=40XP, gated at Lv1@110XP, dup=0, Lv2 with 70XP carryover",
		"steps=%d, gatedLv=%d@%dXP, dup=%d, finalLv=%d@%dXP" % [
			xp_steps, lv_gated, xp_before_activities, dup_xp, GameState.level, GameState.xp
		],
		ok
	)


static func _test_battle_victory_and_deduction() -> Dictionary:
	GameState.new_game("kaelen", 103, true)
	var loc := GameData.get_location(0)
	var e0: Dictionary = loc["enemies"][0] # req 2, xp 5
	var e1: Dictionary = loc["enemies"][1] # req 4, xp 10

	# Equal Energy Cells -> Win (2 == 2)
	GameState.energy_cells = 2
	var r_eq := GameState.resolve_battle(e0)

	# Exceed Energy Cells -> Win (10 >= 4 -> 6 left)
	GameState.energy_cells = 10
	var r_ex := GameState.resolve_battle(e1)

	# Below Energy Cells -> Lose (3 < 6)
	var e2: Dictionary = loc["enemies"][2] # req 6
	GameState.energy_cells = 3
	var r_lo := GameState.resolve_battle(e2)

	var ok := (
		bool(r_eq["won"]) and int(r_eq["cells_after"]) == 0
		and bool(r_ex["won"]) and int(r_ex["cells_after"]) == 6
		and (not bool(r_lo["won"]))
	)
	return _make_case(
		"22.3 Battle Win/Lose & Single Cell Deduction",
		"2>=2 win(0 left), 10>=4 win(6 left), 3<6 lose",
		"eq=%s(%d), ex=%s(%d), lo=%s" % [
			str(r_eq["won"]), int(r_eq["cells_after"]),
			str(r_ex["won"]), int(r_ex["cells_after"]),
			str(r_lo["won"])
		],
		ok
	)


static func _test_defeat_penalties_and_regression() -> Dictionary:
	GameState.new_game("sera", 104, true)
	# Advance cleanly to Level 2 (Power=6, Speed=6)
	GameState.record_steps(2000, true)
	var loc0 := GameData.get_location(0)
	for obs in loc0["obstacles"]:
		GameState.clear_obstacle(obs)
	GameState.energy_cells = 20
	for en in loc0["enemies"]:
		GameState.resolve_battle(en)

	var lv_pre := GameState.level # 2
	var pow_pre := GameState.power # 6.0
	var spd_pre := GameState.speed # 6.0
	# Give a normal weapon to verify inventory survives defeat
	GameState.owned_weapons.append("norm_staff")
	GameState.energy_cells = 5 # Less than Location 2 Boss (9)
	var boss1: Dictionary = GameData.get_location(1)["enemies"][2]
	var res := GameState.resolve_battle(boss1)

	var expected_pow := pow_pre * 0.99
	var pow_ok := absf(GameState.power - expected_pow) < 0.001
	var cells_ok := GameState.energy_cells == 2 # floor(5 / 2)
	var lv_ok := GameState.level == 1 and lv_pre == 2
	var spd_ok := GameState.speed == spd_pre
	var inv_ok := GameState.owned_weapons.has("norm_staff")

	# Test Level 1 floor (never below Level 1)
	GameState.energy_cells = 1
	GameState.resolve_battle(loc0["enemies"][2])
	var floor_ok := GameState.level == 1

	var ok := (not bool(res["won"])) and pow_ok and cells_ok and lv_ok and spd_ok and inv_ok and floor_ok
	return _make_case(
		"22.4 Defeat Penalties & Level Regression",
		"Lv2->1(min1), Pow 6->5.94, Cells 5->2, Speed=6, Inv kept",
		"Lv%d->%d, Pow %.2f->%.2f, Cells 5->%d, Spd=%.1f, Inv=%s" % [
			lv_pre, GameState.level, pow_pre, GameState.power, GameState.energy_cells, GameState.speed, str(inv_ok)
		],
		ok
	)


static func _test_retreat_hiding_and_anti_exploit() -> Dictionary:
	GameState.new_game("lyra", 105, true)
	var enemy: Dictionary = GameData.get_location(2)["enemies"][2] # req 12
	GameState.energy_cells = 2 # Shortfall 10 (unrecoverable in 60s!)
	GameState.start_hiding(enemy)

	var analysis := GameState.get_hiding_shortfall_analysis()
	var anti_exploit_flagged := not bool(analysis["recoverable_in_safe_window"])

	# Premature emerge without engaging must be blocked before 60s
	GameState.tick_hiding(25.0) # recovers +1 cell at 20s
	var early_free_emerge := GameState.emerge_from_hiding(false)
	var cells_at_25s := GameState.energy_cells

	# Advance past 60s safe duration (total +3 cells -> 5 cells)
	GameState.tick_hiding(36.0) # total 61s
	var can_emerge_61s := GameState.can_emerge_safely()
	var cells_at_61s := GameState.energy_cells

	# Advance past 75s detection deadline -> triggers detection signal
	var detected_flag: Array[bool] = [false]
	var cb := func(_en): detected_flag[0] = true
	GameState.hiding_detected.connect(cb)
	GameState.tick_hiding(15.0) # total 76s
	GameState.hiding_detected.disconnect(cb)
	var battle_on_detect := GameState.active_state == "battle"

	# Verify Avoid encounter detours cleanly (-10 stamina, 0 XP, stays uncleared)
	GameState.new_game("lyra", 105, true)
	GameState.trigger_next_encounter_now()
	var avoid_res := GameState.avoid_pending_encounter()
	var avoid_ok := (
		bool(avoid_res.get("ok", false))
		and GameState.active_state == "idle"
		and absf(GameState.stamina - 90.0) < 0.01
		and GameState.xp == 0
		and GameState.get_location_obstacles_cleared_count(0) == 0
	)

	var ok: bool = (
		anti_exploit_flagged
		and (not early_free_emerge)
		and cells_at_25s == 3
		and can_emerge_61s
		and cells_at_61s == 5
		and detected_flag[0]
		and battle_on_detect
		and avoid_ok
	)
	return _make_case(
		"22.5 Retreat, Hiding & Anti-Exploit Detection",
		"Shortfall=10 unrecoverable, no early escape, +3 cells max, detected@75s",
		"unrec=%s, early=%s, c25=%d, c61=%d, detected=%s" % [
			str(anti_exploit_flagged), str(early_free_emerge), cells_at_25s, cells_at_61s, str(detected_flag[0])
		],
		ok
	)


static func _test_stamina_and_rest() -> Dictionary:
	GameState.new_game("kaelen", 106, true)
	var rate_lv1 := GameData.get_stamina_depletion_rate(1)
	var rate_lv3 := GameData.get_stamina_depletion_rate(3)

	GameState.start_traveling()
	GameState.tick_travel(5.0)
	var after_travel := GameState.stamina

	# Energy recovery: 1 cell = +50, 2 cells = +100, cannot overspend
	GameState.stamina = 10.0
	GameState.energy_cells = 0
	var fail_spend := GameState.rest_with_energy_cells(1)
	GameState.energy_cells = 3
	var ok_one := GameState.rest_with_energy_cells(1)
	var after_one := GameState.stamina # 60
	var ok_two := GameState.rest_with_energy_cells(2)
	var after_two := GameState.stamina # clamped 100

	# Steps still recorded at 0 stamina
	GameState.stamina = 0.0
	GameState.record_steps(100, true)
	var steps_at_zero := GameState.total_steps

	var ok := (
		rate_lv3 < rate_lv1
		and after_travel < 100.0
		and (not fail_spend)
		and ok_one and absf(after_one - 60.0) < 0.01
		and ok_two and absf(after_two - 100.0) < 0.01
		and steps_at_zero == 100
	)
	return _make_case(
		"22.6 Stamina Depletion, Scaling & Recovery",
		"Lv3 slower than Lv1, 1cell=+50, 2cell=100cap, 0-stam steps ok",
		"r1=%.2f>r3=%.2f, 1c=%.0f, 2c=%.0f, steps@0=%d" % [
			rate_lv1, rate_lv3, after_one, after_two, steps_at_zero
		],
		ok
	)


static func _test_chests_and_weapon_hierarchy() -> Dictionary:
	GameState.new_game("lyra", 107, true)
	var hierarchy_ok := GameData.validate_weapon_hierarchy()

	# Defeat 2nd enemy with only 2 cells left -> chest spawned, stored locked!
	var e1: Dictionary = GameData.get_location(0)["enemies"][1] # req 4
	GameState.energy_cells = 5
	var res := GameState.resolve_battle(e1) # 1 cell left, chest spawns
	var spawned_chest: Dictionary = res["spawned_chest"]
	var chest_spawned: bool = not spawned_chest.is_empty()
	var chest_uid := String(spawned_chest["uid"])

	# Try unlock with 1 cell -> must fail
	var fail_unlock := GameState.unlock_chest(chest_uid)
	# Gain 4 cells and unlock
	GameState.energy_cells = 5
	var ok_unlock := GameState.unlock_chest(chest_uid)
	var unlocked_weapon: Dictionary = ok_unlock.get("weapon", {})

	var ok: bool = (
		hierarchy_ok
		and chest_spawned
		and (not bool(fail_unlock["ok"]))
		and bool(ok_unlock["ok"])
		and GameState.energy_cells == 1
		and int(unlocked_weapon.get("power", 0)) >= GameData.MIN_SPECIAL_WEAPON_POWER
		and GameState.owned_weapons.has(String(unlocked_weapon["id"]))
	)
	return _make_case(
		"22.7 Special Chests & Weapon Power Hierarchy",
		"MaxNormal<MinSpecial, Chest@Enemy2, lock@1cell, unlock@4cells",
		"hier=%s, spawn=%s, fail=%s, ok=%s, cells=%d" % [
			str(hierarchy_ok), str(chest_spawned), str(fail_unlock["ok"]), str(ok_unlock["ok"]), GameState.energy_cells
		],
		ok
	)


static func _test_character_abilities() -> Dictionary:
	# Journey ability (Orin: Phantom Veil)
	GameState.new_game("orin", 108, true)
	var battle_block := GameState.activate_ability("battle")
	var journey_ok := GameState.activate_ability("journey")
	var repeat_block := GameState.activate_ability("journey")

	# Battle ability (Thorne: Grove Surge)
	GameState.new_game("thorne", 109, true)
	var j_block := GameState.activate_ability("journey")
	var b_ok := GameState.activate_ability("battle")

	var ok: bool = (
		(not bool(battle_block["ok"]))
		and bool(journey_ok["ok"])
		and (not bool(repeat_block["ok"]))
		and (not bool(j_block["ok"]))
		and bool(b_ok["ok"])
	)
	return _make_case(
		"22.8 Character Abilities, Contexts & Cooldowns",
		"Orin journey-only+cd, Thorne battle-only",
		"orin(b=%s,j=%s,rep=%s) thorne(j=%s,b=%s)" % [
			str(battle_block["ok"]), str(journey_ok["ok"]), str(repeat_block["ok"]), str(j_block["ok"]), str(b_ok["ok"])
		],
		ok
	)


static func _test_locations_and_progression() -> Dictionary:
	GameState.new_game("sera", 110, true)
	var loc_count := GameData.LOCATIONS.size()
	for lvl_idx in range(4):
		var loc := GameData.get_location(lvl_idx)
		var req_xp := GameData.get_required_xp(lvl_idx + 1)
		GameState.record_steps(req_xp * GameData.STEPS_PER_XP, true)
		for obs in loc["obstacles"]:
			GameState.clear_obstacle(obs)
		GameState.energy_cells = 20
		for en in loc["enemies"]:
			GameState.resolve_battle(en)

	var ok := (
		loc_count == 4
		and GameState.level == 5
		and GameState.growth_stage == 4
		and GameState.journey_completed
	)
	return _make_case(
		"22.9 Full 4-Location Progression (Lv 1 -> Lv 5)",
		"4 locations, reach Lv5 Stage 4, journey completed",
		"locs=%d, Lv=%d, stage=%d, done=%s" % [
			loc_count, GameState.level, GameState.growth_stage, str(GameState.journey_completed)
		],
		ok
	)
