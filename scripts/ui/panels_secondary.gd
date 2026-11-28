extends RefCounted
class_name SecondaryPanels
## Builds and refreshes the Profile, Inventory, Quests & Map, and Dev/Settings tabs.


class ProfilePanel extends VBoxContainer:
	var _avatar: TextureRect
	var _name_lbl: Label
	var _stage_lbl: Label
	var _stats_lbl: Label
	var _ability_lbl: Label
	var _weapon_lbl: Label
	var _stages_grid: GridContainer

	signal open_story_codex

	func _ready() -> void:
		add_theme_constant_override("separation", 12)
		var card := UiTheme.make_card(UiTheme.BG_CARD, UiTheme.BORDER_SUBTLE, 14)
		add_child(card)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 14)
		card.add_child(top)

		_avatar = TextureRect.new()
		_avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_avatar.custom_minimum_size = Vector2(108, 108)
		top.add_child(_avatar)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		top.add_child(info)

		_name_lbl = UiTheme.make_label("", 20, UiTheme.TEXT_PRIMARY, true)
		info.add_child(_name_lbl)
		_stage_lbl = UiTheme.make_label("", 14, UiTheme.ACCENT_CYAN, true)
		info.add_child(_stage_lbl)
		_stats_lbl = UiTheme.make_label("", 14, UiTheme.TEXT_PRIMARY)
		info.add_child(_stats_lbl)

		var ab_card := UiTheme.make_card(UiTheme.BG_CARD_ALT, UiTheme.ACCENT_VIOLET, 12)
		add_child(ab_card)
		var ab_box := VBoxContainer.new()
		ab_box.add_theme_constant_override("separation", 6)
		ab_card.add_child(ab_box)
		_ability_lbl = UiTheme.make_label("", 14, UiTheme.TEXT_PRIMARY)
		ab_box.add_child(_ability_lbl)
		_weapon_lbl = UiTheme.make_label("", 14, UiTheme.ACCENT_AMBER)
		ab_box.add_child(_weapon_lbl)

		var codex_btn := Button.new()
		codex_btn.text = "Revisit Story Codex & Lore"
		codex_btn.custom_minimum_size = Vector2(0, 44)
		UiTheme.style_button(codex_btn, Color("#334155"))
		codex_btn.pressed.connect(func(): open_story_codex.emit())
		add_child(codex_btn)

		var evo_card := UiTheme.make_card(UiTheme.BG_CARD, UiTheme.BORDER_SUBTLE, 14)
		add_child(evo_card)
		var evo_box := VBoxContainer.new()
		evo_box.add_theme_constant_override("separation", 10)
		evo_card.add_child(evo_box)
		evo_box.add_child(UiTheme.make_label("Character Growth Stages (Lv 1 -> Lv 5)", 16, UiTheme.ACCENT_EMERALD, true))

		_stages_grid = GridContainer.new()
		_stages_grid.columns = 2
		_stages_grid.add_theme_constant_override("h_separation", 10)
		_stages_grid.add_theme_constant_override("v_separation", 10)
		evo_box.add_child(_stages_grid)

	func refresh() -> void:
		if not GameState.has_active_save:
			return
		var ch := GameData.get_character(GameState.selected_character_id)
		var st_info: Dictionary = ch["growth_stages"][clampi(GameState.growth_stage, 0, 4)]
		_avatar.texture = UiTheme.load_svg_texture(UiTheme.get_character_svg_path(GameState.selected_character_id, GameState.growth_stage))
		_name_lbl.text = "%s — %s" % [String(ch["name"]), String(ch["title"])]
		_stage_lbl.text = "Level %d | Stage %d: %s" % [GameState.level, GameState.growth_stage + 1, String(st_info["name"])]

		var req_xp := GameData.get_required_xp(GameState.level)
		var xp_txt := "%d / %d" % [GameState.xp, req_xp] if GameState.level < 5 else "MAX (%d)" % GameState.xp
		var spd_label := String(GameData.get_speed_tier(GameState.speed)["label"])
		_stats_lbl.text = "Power: %.2f | Speed: %.0f (%s)\nStamina: %d%% | Cells: %d/20 | XP: %s" % [
			GameState.power, GameState.speed, spd_label, int(round(GameState.stamina)), GameState.energy_cells, xp_txt
		]

		var ab: Dictionary = ch["ability"]
		var cd_state := "Ready"
		if GameState.ability_active_remaining > 0.0:
			cd_state = "Active (%.1fs)" % GameState.ability_active_remaining
		elif GameState.ability_cooldown_remaining > 0.0:
			cd_state = "Recharging (%.0fs)" % ceil(GameState.ability_cooldown_remaining)
		_ability_lbl.text = "Special Ability: %s [%s]\nStatus: %s — %s" % [
			String(ab["name"]), String(ab["category_label"]), cd_state, String(ab["description"])
		]

		var w := GameState.get_equipped_weapon()
		if w.is_empty():
			_weapon_lbl.text = "Equipped Weapon: None (Visit Inventory to equip)"
		else:
			_weapon_lbl.text = "Equipped Weapon: %s (+%d Power, %s)" % [String(w["name"]), int(w["power"]), String(w["rarity"])]

		for child in _stages_grid.get_children():
			child.queue_free()
		for st in ch["growth_stages"]:
			var idx := int(st["stage"])
			var unlocked := idx <= GameState.growth_stage
			var border := UiTheme.ACCENT_EMERALD if idx == GameState.growth_stage else (UiTheme.BORDER_SUBTLE if unlocked else Color("#9e947d"))
			var cell := UiTheme.make_card(UiTheme.BG_CARD_ALT if unlocked else Color("#dfd5bc"), border, 10)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_stages_grid.add_child(cell)
			var vb := VBoxContainer.new()
			vb.add_theme_constant_override("separation", 4)
			cell.add_child(vb)
			var tex := TextureRect.new()
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex.custom_minimum_size = Vector2(72, 72)
			tex.texture = UiTheme.load_svg_texture(UiTheme.get_character_svg_path(GameState.selected_character_id, idx))
			tex.modulate = Color.WHITE if unlocked else Color(0.55, 0.52, 0.45, 0.55)
			vb.add_child(tex)
			vb.add_child(UiTheme.make_label("Lv %d: %s" % [int(st["level"]), String(st["name"])], 13, UiTheme.TEXT_PRIMARY if unlocked else UiTheme.TEXT_MUTED, true))
			vb.add_child(UiTheme.make_label(String(st["desc"]), 12, UiTheme.TEXT_MUTED))


class InventoryPanel extends VBoxContainer:
	var _equipped_lbl: Label
	var _inspect_lbl: Label
	var _chests_box: VBoxContainer
	var _weapons_box: VBoxContainer
	var _selected_inspect_id: String = ""

	func _ready() -> void:
		add_theme_constant_override("separation", 12)

		var eq_card := UiTheme.make_card(UiTheme.BG_CARD, UiTheme.ACCENT_AMBER, 14)
		add_child(eq_card)
		var eq_vb := VBoxContainer.new()
		eq_vb.add_theme_constant_override("separation", 6)
		eq_card.add_child(eq_vb)
		eq_vb.add_child(UiTheme.make_label("ACTIVE EQUIPPED WEAPON (Max 1)", 15, UiTheme.ACCENT_AMBER, true))
		_equipped_lbl = UiTheme.make_label("", 14, UiTheme.TEXT_PRIMARY)
		eq_vb.add_child(_equipped_lbl)
		var unequip_btn := Button.new()
		unequip_btn.text = "Unequip Current Weapon"
		unequip_btn.custom_minimum_size = Vector2(0, 38)
		UiTheme.style_button(unequip_btn, Color("#334155"))
		unequip_btn.pressed.connect(func(): GameState.equip_weapon(""); refresh())
		eq_vb.add_child(unequip_btn)

		var insp_card := UiTheme.make_card(UiTheme.BG_CARD_ALT, UiTheme.BORDER_SUBTLE, 12)
		add_child(insp_card)
		_inspect_lbl = UiTheme.make_label("Select any weapon below to inspect details.", 13, UiTheme.TEXT_MUTED)
		insp_card.add_child(_inspect_lbl)

		var ch_card := UiTheme.make_card(UiTheme.BG_CARD, UiTheme.BORDER_SUBTLE, 14)
		add_child(ch_card)
		var ch_wrap := VBoxContainer.new()
		ch_wrap.add_theme_constant_override("separation", 8)
		ch_card.add_child(ch_wrap)
		ch_wrap.add_child(UiTheme.make_label("Special Weapon Chests (4 Energy Cells to Unlock)", 16, UiTheme.ACCENT_CYAN, true))
		_chests_box = VBoxContainer.new()
		_chests_box.add_theme_constant_override("separation", 8)
		ch_wrap.add_child(_chests_box)

		var wp_card := UiTheme.make_card(UiTheme.BG_CARD, UiTheme.BORDER_SUBTLE, 14)
		add_child(wp_card)
		var wp_wrap := VBoxContainer.new()
		wp_wrap.add_theme_constant_override("separation", 8)
		wp_card.add_child(wp_wrap)
		wp_wrap.add_child(UiTheme.make_label("Weapon & Tool Collection", 16, UiTheme.ACCENT_EMERALD, true))
		_weapons_box = VBoxContainer.new()
		_weapons_box.add_theme_constant_override("separation", 8)
		wp_wrap.add_child(_weapons_box)

	func refresh() -> void:
		if not GameState.has_active_save:
			return

		var eq := GameState.get_equipped_weapon()
		if eq.is_empty():
			_equipped_lbl.text = "None equipped — bare Wayfarer resonance (Base Power %.2f)." % GameState.power
		else:
			_equipped_lbl.text = "%s | %s (%s) | +%d Power | Move: %s" % [
				String(eq["name"]), String(eq["rarity"]), String(eq["category"]).capitalize(),
				int(eq["power"]), String(eq["cinematic_verb"])
			]

		if _selected_inspect_id != "":
			var iw := GameData.get_weapon(_selected_inspect_id)
			if not iw.is_empty():
				_inspect_lbl.text = "%s [%s — %s] | Power: %d | %s\n%s" % [
					String(iw["name"]), String(iw["category"]).capitalize(), String(iw["rarity"]),
					int(iw["power"]), String(iw["type"]), String(iw["desc"])
				]

		for c in _chests_box.get_children():
			c.queue_free()
		if GameState.locked_chests.is_empty():
			_chests_box.add_child(UiTheme.make_label("No special chests collected yet. Defeat the 2nd enemy in a location!", 13, UiTheme.TEXT_MUTED))
		else:
			for ch in GameState.locked_chests:
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 10)
				_chests_box.add_child(row)
				var tex := TextureRect.new()
				tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tex.custom_minimum_size = Vector2(48, 48)
				var unlocked := bool(ch["unlocked"])
				tex.texture = UiTheme.get_chest_texture(unlocked)
				row.add_child(tex)

				var txt := "%s Chest (Tier %d)" % [String(ch["location_name"]), int(ch["tier"])]
				if unlocked:
					var rw := GameData.get_weapon(String(ch["reward_weapon_id"]))
					txt += " — UNLOCKED: %s" % String(rw.get("name", "Relic"))
				else:
					txt += " — LOCKED (Needs 4 Cells)"
				var lbl := UiTheme.make_label(txt, 13, UiTheme.TEXT_PRIMARY)
				lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(lbl)

				if not unlocked:
					var btn := Button.new()
					btn.text = "Unlock (4)"
					btn.disabled = GameState.energy_cells < GameData.CHEST_UNLOCK_COST
					UiTheme.style_button(btn, Color("#d97706"))
					var uid := String(ch["uid"])
					btn.pressed.connect(_on_unlock_chest_pressed.bind(uid))
					row.add_child(btn)

		for c in _weapons_box.get_children():
			c.queue_free()
		if GameState.owned_weapons.is_empty():
			_weapons_box.add_child(UiTheme.make_label("No weapons discovered yet. Explore trails and unlock chests!", 13, UiTheme.TEXT_MUTED))
		else:
			for wid_raw in GameState.owned_weapons:
				var wid := String(wid_raw)
				var w := GameData.get_weapon(wid)
				if w.is_empty():
					continue
				var is_eq := (wid == GameState.equipped_weapon_id)
				var is_spec := String(w["category"]) == "special"
				var row_card := UiTheme.make_card(UiTheme.BG_CARD_ALT, UiTheme.ACCENT_AMBER if is_eq else (UiTheme.ACCENT_VIOLET if is_spec else UiTheme.BORDER_SUBTLE), 10)
				_weapons_box.add_child(row_card)
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 10)
				row_card.add_child(row)

				var icon := TextureRect.new()
				icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				icon.custom_minimum_size = Vector2(52, 52)
				icon.texture = UiTheme.load_svg_texture(UiTheme.get_weapon_svg_path(wid))
				row.add_child(icon)

				var info_lbl := UiTheme.make_label("%s\n%s | %s | Power %d" % [
					String(w["name"]), String(w["category"]).capitalize(), String(w["rarity"]), int(w["power"])
				], 13, UiTheme.TEXT_PRIMARY)
				info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				row.add_child(info_lbl)

				var insp_btn := Button.new()
				insp_btn.text = "Inspect"
				UiTheme.style_button(insp_btn, Color("#334155"))
				insp_btn.pressed.connect(_on_inspect_weapon_pressed.bind(wid))
				row.add_child(insp_btn)

				var eq_btn := Button.new()
				eq_btn.text = "Equipped" if is_eq else "Equip"
				eq_btn.disabled = is_eq
				UiTheme.style_button(eq_btn, Color("#059669"))
				eq_btn.pressed.connect(_on_equip_weapon_pressed.bind(wid))
				row.add_child(eq_btn)

	func _on_unlock_chest_pressed(uid: String) -> void:
		var res := GameState.unlock_chest(uid)
		if bool(res["ok"]):
			var w: Dictionary = res["weapon"]
			GameState.toast_requested.emit("Unlocked Special Weapon: %s (Power %d)!" % [String(w["name"]), int(w["power"])], "success")
		else:
			GameState.toast_requested.emit(String(res["reason"]), "warning")
		refresh()

	func _on_inspect_weapon_pressed(wid: String) -> void:
		_selected_inspect_id = wid
		refresh()

	func _on_equip_weapon_pressed(wid: String) -> void:
		GameState.equip_weapon(wid)
		refresh()


class QuestsPanel extends VBoxContainer:
	var _list_box: VBoxContainer

	func _ready() -> void:
		add_theme_constant_override("separation", 12)
		var hdr := UiTheme.make_card(UiTheme.BG_CARD, UiTheme.ACCENT_CYAN, 14)
		add_child(hdr)
		hdr.add_child(UiTheme.make_label("Four Meridian Locations & Story Quests (Level 1 -> Level 5)", 16, UiTheme.ACCENT_CYAN, true))
		_list_box = VBoxContainer.new()
		_list_box.add_theme_constant_override("separation", 10)
		add_child(_list_box)

	func refresh() -> void:
		if not GameState.has_active_save:
			return
		for c in _list_box.get_children():
			c.queue_free()

		for i in range(GameData.LOCATIONS.size()):
			var loc := GameData.get_location(i)
			var loc_id := String(loc["id"])
			var is_done := GameState.completed_locations.has(loc_id)
			var is_current := (i == GameState.current_location_index and not GameState.journey_completed)
			var border := UiTheme.ACCENT_EMERALD if is_done else (UiTheme.ACCENT_AMBER if is_current else UiTheme.BORDER_SUBTLE)
			var card := UiTheme.make_card(UiTheme.BG_CARD, border, 14)
			_list_box.add_child(card)
			var vb := VBoxContainer.new()
			vb.add_theme_constant_override("separation", 6)
			card.add_child(vb)

			var status := "COMPLETED" if is_done else ("ACTIVE" if is_current else "LOCKED")
			vb.add_child(UiTheme.make_label("%d. %s [%s] (Lv %d -> %d)" % [
				i + 1, String(loc["name"]), status, int(loc["level_requirement"]), int(loc["target_level"])
			], 16, border if (is_done or is_current) else UiTheme.TEXT_MUTED, true))
			vb.add_child(UiTheme.make_label(String(loc["story_purpose"]), 13, UiTheme.TEXT_MUTED))

			var q: Dictionary = loc["quest"]
			var obs_c := GameState.get_location_obstacles_cleared_count(i)
			var en_c := GameState.get_location_enemies_defeated_count(i)
			vb.add_child(UiTheme.make_label("Quest: %s — %s\nObstacles: %d/5 | Enemies: %d/3 | Reward: %s" % [
				String(q["title"]), String(q["objective"]), obs_c, en_c, String(q["reward_text"])
			], 13, UiTheme.TEXT_PRIMARY))


class DevPanel extends VBoxContainer:
	var _sensor_lbl: Label
	var _sensor_toggle: CheckButton
	var _autowalk_toggle: CheckButton
	var _test_output_lbl: Label

	signal reset_save_requested

	func _ready() -> void:
		add_theme_constant_override("separation", 12)

		var warn_card := UiTheme.make_card(Color("#efe1bf"), UiTheme.ACCENT_AMBER, 14)
		add_child(warn_card)
		var warn_vb := VBoxContainer.new()
		warn_vb.add_theme_constant_override("separation", 6)
		warn_card.add_child(warn_vb)
		warn_vb.add_child(UiTheme.make_label("DEVELOPMENT & STEP SIMULATION MODE", 16, UiTheme.ACCENT_AMBER, true))
		warn_vb.add_child(UiTheme.make_label(
			"Platform Limitation: Standard Godot 4 does not expose background OS hardware pedometers (Health Connect / CMPedometer) without a native mobile plugin. Foreground accelerometer step detection is supported on mobile devices; desktop/QA testing uses clearly labeled SIMULATED steps below.",
			13, UiTheme.TEXT_PRIMARY
		))

		var sensor_card := UiTheme.make_card(UiTheme.BG_CARD, UiTheme.BORDER_SUBTLE, 14)
		add_child(sensor_card)
		var s_vb := VBoxContainer.new()
		s_vb.add_theme_constant_override("separation", 8)
		sensor_card.add_child(s_vb)
		_sensor_lbl = UiTheme.make_label("", 14, UiTheme.ACCENT_CYAN)
		s_vb.add_child(_sensor_lbl)
		_sensor_toggle = CheckButton.new()
		_sensor_toggle.text = "Enable Android / Hardware Step Sensor"
		_sensor_toggle.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
		_sensor_toggle.add_theme_color_override("font_hover_color", UiTheme.TEXT_PRIMARY)
		_sensor_toggle.add_theme_color_override("font_pressed_color", UiTheme.TEXT_PRIMARY)
		_sensor_toggle.toggled.connect(func(on: bool): GameState.sensor_tracking_enabled = on; GameState.save_game(); refresh())
		s_vb.add_child(_sensor_toggle)

		var perm_btn := Button.new()
		perm_btn.text = "Request Android Step Permission"
		perm_btn.custom_minimum_size = Vector2(0, 40)
		UiTheme.style_button(perm_btn, Color("#247a4f"))
		perm_btn.pressed.connect(func():
			var msg := GameState.step_tracker.request_android_permission()
			GameState.toast_requested.emit(msg, "info")
			refresh()
		)
		s_vb.add_child(perm_btn)

		var sim_card := UiTheme.make_card(UiTheme.BG_CARD_ALT, UiTheme.ACCENT_CYAN, 14)
		add_child(sim_card)
		var sim_vb := VBoxContainer.new()
		sim_vb.add_theme_constant_override("separation", 8)
		sim_card.add_child(sim_vb)
		sim_vb.add_child(UiTheme.make_label("[SIMULATED STEPS] QA Step Simulator", 15, UiTheme.ACCENT_CYAN, true))

		var sim_row := HBoxContainer.new()
		sim_row.add_theme_constant_override("separation", 8)
		sim_vb.add_child(sim_row)
		for amt in [10, 50, 100, 500, 2000]:
			var b := Button.new()
			b.text = "+%d" % amt
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UiTheme.style_button(b, Color("#247a4f"))
			b.pressed.connect(_on_sim_steps_pressed.bind(int(amt)))
			sim_row.add_child(b)

		_autowalk_toggle = CheckButton.new()
		_autowalk_toggle.text = "Auto-Walk Simulator (2 simulated steps/sec)"
		_autowalk_toggle.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
		_autowalk_toggle.add_theme_color_override("font_hover_color", UiTheme.TEXT_PRIMARY)
		_autowalk_toggle.add_theme_color_override("font_pressed_color", UiTheme.TEXT_PRIMARY)
		_autowalk_toggle.toggled.connect(func(on: bool): GameState.step_tracker.auto_walk_sim_enabled = on)
		sim_vb.add_child(_autowalk_toggle)

		var qa_card := UiTheme.make_card(UiTheme.BG_CARD, UiTheme.BORDER_SUBTLE, 14)
		add_child(qa_card)
		var qa_vb := VBoxContainer.new()
		qa_vb.add_theme_constant_override("separation", 8)
		qa_card.add_child(qa_vb)
		qa_vb.add_child(UiTheme.make_label("QA Validation & Persistence Controls", 15, UiTheme.TEXT_PRIMARY, true))

		var qa_row := HBoxContainer.new()
		qa_row.add_theme_constant_override("separation", 8)
		qa_vb.add_child(qa_row)

		var run_tests_btn := Button.new()
		run_tests_btn.text = "Run Automated Tests (Part 22)"
		run_tests_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.style_button(run_tests_btn, Color("#059669"))
		run_tests_btn.pressed.connect(_on_run_tests_pressed)
		qa_row.add_child(run_tests_btn)

		var reset_btn := Button.new()
		reset_btn.text = "Reset Save / New Run"
		reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.style_button(reset_btn, Color("#be123c"))
		reset_btn.pressed.connect(func(): reset_save_requested.emit())
		qa_row.add_child(reset_btn)

		_test_output_lbl = UiTheme.make_label("Press 'Run Automated Tests' to execute Part 22 validation inside Godot.", 13, UiTheme.TEXT_MUTED)
		qa_vb.add_child(_test_output_lbl)

	func _process(_delta: float) -> void:
		if visible and GameState.has_active_save:
			_update_sensor_label()

	func _update_sensor_label() -> void:
		_sensor_lbl.text = "Source: %s\n%s | Sensor Steps: %d | Sim Steps: %d" % [
			GameState.step_tracker.get_sensor_source_label(),
			GameState.step_tracker.get_telemetry_summary(),
			GameState.sensor_steps_total,
			GameState.simulated_steps_total
		]

	func refresh() -> void:
		if not GameState.has_active_save:
			return
		_update_sensor_label()
		_sensor_toggle.set_pressed_no_signal(GameState.sensor_tracking_enabled)
		_autowalk_toggle.set_pressed_no_signal(GameState.step_tracker.auto_walk_sim_enabled)

	func _on_run_tests_pressed() -> void:
		var test_suite := load("res://tests/test_suite.gd")
		var summary: Dictionary = test_suite.run_all()
		var lines: Array[String] = ["Automated Suite: %d/%d PASSED" % [summary["passed"], summary["total"]]]
		for c in summary["cases"]:
			lines.append("[%s] %s -> %s" % ["PASS" if bool(c["passed"]) else "FAIL", String(c["name"]), String(c["actual"])])
		_test_output_lbl.text = "\n".join(lines)
		_test_output_lbl.add_theme_color_override("font_color", UiTheme.ACCENT_EMERALD if int(summary["failed"]) == 0 else UiTheme.ACCENT_CORAL)

	func _on_sim_steps_pressed(step_val: int) -> void:
		GameState.record_steps(step_val, true)
		refresh()
