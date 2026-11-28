extends VBoxContainer
class_name JourneyPanel
## Builds and updates the Journey Tab: WorldStage, objective/readiness banner,
## minimal-interaction walking controls, obstacle clearing, encounter choices,
## timed hiding with anti-exploit shortfall diagnostics, and stamina resting.

var world_stage: WorldStage

var _location_header_lbl: Label
var _objective_lbl: Label
var _trail_bar: ProgressBar
var _trail_lbl: Label

var _walk_controls_card: PanelContainer
var _step_link_lbl: Label
var _step_link_toggle: CheckButton
var _travel_btn: Button
var _rest_btn: Button
var _journey_ability_btn: Button
var _scout_now_btn: Button

var _obstacle_card: PanelContainer
var _obs_title_lbl: Label
var _obs_desc_lbl: Label
var _obs_action_btn: Button
var _obs_avoid_btn: Button

var _encounter_card: PanelContainer
var _enc_sprite: TextureRect
var _enc_name_lbl: Label
var _enc_meta_lbl: Label
var _enc_req_lbl: Label
var _enc_attack_btn: Button
var _enc_retreat_btn: Button
var _enc_avoid_btn: Button
var _enc_ability_btn: Button

var _hiding_card: PanelContainer
var _hide_timer_lbl: Label
var _hide_shortfall_lbl: Label
var _hide_bar: ProgressBar
var _hide_emerge_btn: Button
var _hide_confront_btn: Button

var _resting_card: PanelContainer
var _rest_status_lbl: Label
var _rest_bar: ProgressBar
var _rest_1cell_btn: Button
var _rest_2cell_btn: Button
var _rest_resume_btn: Button


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	_build_ui()


func _build_ui() -> void:
	# 1. Animated Hand-Painted 2D World Stage
	var stage_card := UiTheme.make_card(UiTheme.BG_CARD_DARK, UiTheme.BORDER_SUBTLE, 0)
	add_child(stage_card)
	world_stage = WorldStage.new()
	stage_card.add_child(world_stage)

	# 2. Objective & Level Readiness Card
	var obj_card := UiTheme.make_card(UiTheme.BG_CARD, UiTheme.BORDER_SUBTLE, 12)
	add_child(obj_card)
	var obj_box := VBoxContainer.new()
	obj_box.add_theme_constant_override("separation", 6)
	obj_card.add_child(obj_box)

	_location_header_lbl = UiTheme.make_label("", 17, UiTheme.ACCENT_EMERALD, true)
	obj_box.add_child(_location_header_lbl)

	_objective_lbl = UiTheme.make_label("", 14, UiTheme.TEXT_PRIMARY)
	obj_box.add_child(_objective_lbl)

	_trail_lbl = UiTheme.make_label("Trail Progress to Next Encounter: 0%", 13, UiTheme.TEXT_MUTED)
	obj_box.add_child(_trail_lbl)

	_trail_bar = ProgressBar.new()
	_trail_bar.max_value = 100.0
	_trail_bar.show_percentage = false
	_trail_bar.custom_minimum_size = Vector2(0, 12)
	UiTheme.style_progress_bar(_trail_bar, UiTheme.ACCENT_EMERALD)
	obj_box.add_child(_trail_bar)

	# 3. Minimal-Interaction Walking Controls
	_walk_controls_card = UiTheme.make_card(UiTheme.BG_CARD_ALT, UiTheme.BORDER_SUBTLE, 12)
	add_child(_walk_controls_card)
	var wc_box := VBoxContainer.new()
	wc_box.add_theme_constant_override("separation", 8)
	_walk_controls_card.add_child(wc_box)

	var step_bar_row := HBoxContainer.new()
	step_bar_row.add_theme_constant_override("separation", 8)
	wc_box.add_child(step_bar_row)

	_step_link_lbl = UiTheme.make_label("", 13, UiTheme.TEXT_PRIMARY, true)
	_step_link_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	step_bar_row.add_child(_step_link_lbl)

	_step_link_toggle = CheckButton.new()
	_step_link_toggle.text = "Link [SIM] Steps"
	_step_link_toggle.add_theme_color_override("font_color", UiTheme.TEXT_PRIMARY)
	_step_link_toggle.add_theme_color_override("font_hover_color", UiTheme.TEXT_PRIMARY)
	_step_link_toggle.add_theme_color_override("font_pressed_color", UiTheme.TEXT_PRIMARY)
	_step_link_toggle.toggled.connect(func(on: bool): GameState.journey_step_link_enabled = on; GameState.save_game(); refresh())
	step_bar_row.add_child(_step_link_toggle)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 10)
	wc_box.add_child(row1)

	_travel_btn = Button.new()
	_travel_btn.text = "Start Journey"
	_travel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_travel_btn.custom_minimum_size = Vector2(0, 48)
	UiTheme.style_button(_travel_btn, Color("#059669"))
	_travel_btn.pressed.connect(_on_travel_pressed)
	row1.add_child(_travel_btn)

	_rest_btn = Button.new()
	_rest_btn.text = "Make Camp (Rest)"
	_rest_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rest_btn.custom_minimum_size = Vector2(0, 48)
	UiTheme.style_button(_rest_btn, Color("#b45309"))
	_rest_btn.pressed.connect(func(): GameState.start_resting())
	row1.add_child(_rest_btn)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	wc_box.add_child(row2)

	_journey_ability_btn = Button.new()
	_journey_ability_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_journey_ability_btn.custom_minimum_size = Vector2(0, 44)
	UiTheme.style_button(_journey_ability_btn, Color("#0f766e"))
	_journey_ability_btn.pressed.connect(_on_journey_ability_pressed)
	row2.add_child(_journey_ability_btn)

	_scout_now_btn = Button.new()
	_scout_now_btn.text = "Advance to Next Spot"
	_scout_now_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scout_now_btn.custom_minimum_size = Vector2(0, 44)
	UiTheme.style_button(_scout_now_btn, Color("#1d4ed8"))
	_scout_now_btn.pressed.connect(func(): GameState.trigger_next_encounter_now())
	row2.add_child(_scout_now_btn)

	# 4. Non-Combat Obstacle Card
	_obstacle_card = UiTheme.make_card(Color("#ebf3df"), UiTheme.ACCENT_EMERALD, 14)
	_obstacle_card.visible = false
	add_child(_obstacle_card)
	var ob_box := VBoxContainer.new()
	ob_box.add_theme_constant_override("separation", 8)
	_obstacle_card.add_child(ob_box)

	_obs_title_lbl = UiTheme.make_label("Environmental Obstacle", 18, UiTheme.ACCENT_EMERALD, true)
	ob_box.add_child(_obs_title_lbl)
	_obs_desc_lbl = UiTheme.make_label("", 14, UiTheme.TEXT_PRIMARY)
	ob_box.add_child(_obs_desc_lbl)

	var ob_btns := HBoxContainer.new()
	ob_btns.add_theme_constant_override("separation", 10)
	ob_box.add_child(ob_btns)

	_obs_action_btn = Button.new()
	_obs_action_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_obs_action_btn.custom_minimum_size = Vector2(0, 48)
	UiTheme.style_button(_obs_action_btn, Color("#059669"))
	_obs_action_btn.pressed.connect(_on_clear_obstacle_pressed)
	ob_btns.add_child(_obs_action_btn)

	_obs_avoid_btn = Button.new()
	_obs_avoid_btn.text = "Avoid (-10 Stamina)"
	_obs_avoid_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_obs_avoid_btn.custom_minimum_size = Vector2(0, 48)
	UiTheme.style_button(_obs_avoid_btn, Color("#475569"))
	_obs_avoid_btn.pressed.connect(_on_avoid_encounter_pressed)
	ob_btns.add_child(_obs_avoid_btn)

	# 5. Combat Encounter Decision Card
	_encounter_card = UiTheme.make_card(Color("#f6e8e1"), UiTheme.ACCENT_CORAL, 14)
	_encounter_card.visible = false
	add_child(_encounter_card)
	var en_box := VBoxContainer.new()
	en_box.add_theme_constant_override("separation", 10)
	_encounter_card.add_child(en_box)

	var en_top := HBoxContainer.new()
	en_top.add_theme_constant_override("separation", 12)
	en_box.add_child(en_top)

	_enc_sprite = TextureRect.new()
	_enc_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_enc_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_enc_sprite.custom_minimum_size = Vector2(88, 88)
	en_top.add_child(_enc_sprite)

	var en_info := VBoxContainer.new()
	en_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	en_info.add_theme_constant_override("separation", 4)
	en_top.add_child(en_info)

	_enc_name_lbl = UiTheme.make_label("", 19, UiTheme.TEXT_PRIMARY, true)
	en_info.add_child(_enc_name_lbl)
	_enc_meta_lbl = UiTheme.make_label("", 14, UiTheme.TEXT_MUTED)
	en_info.add_child(_enc_meta_lbl)
	_enc_req_lbl = UiTheme.make_label("", 15, UiTheme.ACCENT_AMBER, true)
	en_info.add_child(_enc_req_lbl)

	var en_btns := HBoxContainer.new()
	en_btns.add_theme_constant_override("separation", 10)
	en_box.add_child(en_btns)

	_enc_attack_btn = Button.new()
	_enc_attack_btn.text = "Attack (Auto-Battle)"
	_enc_attack_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enc_attack_btn.custom_minimum_size = Vector2(0, 48)
	UiTheme.style_button(_enc_attack_btn, Color("#dc2626"))
	_enc_attack_btn.pressed.connect(_on_attack_pressed)
	en_btns.add_child(_enc_attack_btn)

	_enc_retreat_btn = Button.new()
	_enc_retreat_btn.text = "Retreat & Hide"
	_enc_retreat_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_enc_retreat_btn.custom_minimum_size = Vector2(0, 48)
	UiTheme.style_button(_enc_retreat_btn, Color("#475569"))
	_enc_retreat_btn.pressed.connect(_on_retreat_pressed)
	en_btns.add_child(_enc_retreat_btn)

	_enc_avoid_btn = Button.new()
	_enc_avoid_btn.text = "Avoid (Detour -10 Stamina)"
	_enc_avoid_btn.custom_minimum_size = Vector2(0, 44)
	UiTheme.style_button(_enc_avoid_btn, Color("#b45309"))
	_enc_avoid_btn.pressed.connect(_on_avoid_encounter_pressed)
	en_box.add_child(_enc_avoid_btn)

	_enc_ability_btn = Button.new()
	_enc_ability_btn.custom_minimum_size = Vector2(0, 44)
	UiTheme.style_button(_enc_ability_btn, Color("#0d9488"))
	_enc_ability_btn.pressed.connect(_on_encounter_ability_pressed)
	en_box.add_child(_enc_ability_btn)

	# 6. Hiding Panel (Part 8)
	_hiding_card = UiTheme.make_card(Color("#efe5ca"), UiTheme.ACCENT_AMBER, 14)
	_hiding_card.visible = false
	add_child(_hiding_card)
	var h_box := VBoxContainer.new()
	h_box.add_theme_constant_override("separation", 8)
	_hiding_card.add_child(h_box)

	var h_title := UiTheme.make_label("HIDING FROM ENEMY", 18, UiTheme.ACCENT_AMBER, true)
	h_box.add_child(h_title)
	_hide_timer_lbl = UiTheme.make_label("", 15, UiTheme.TEXT_PRIMARY)
	h_box.add_child(_hide_timer_lbl)
	_hide_shortfall_lbl = UiTheme.make_label("", 14, UiTheme.TEXT_MUTED)
	h_box.add_child(_hide_shortfall_lbl)

	_hide_bar = ProgressBar.new()
	_hide_bar.max_value = GameData.HIDING_SAFE_DURATION
	_hide_bar.show_percentage = false
	_hide_bar.custom_minimum_size = Vector2(0, 14)
	UiTheme.style_progress_bar(_hide_bar, UiTheme.ACCENT_AMBER)
	h_box.add_child(_hide_bar)

	var h_btns := HBoxContainer.new()
	h_btns.add_theme_constant_override("separation", 10)
	h_box.add_child(h_btns)

	_hide_emerge_btn = Button.new()
	_hide_emerge_btn.text = "Emerge Safely"
	_hide_emerge_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hide_emerge_btn.custom_minimum_size = Vector2(0, 46)
	UiTheme.style_button(_hide_emerge_btn, Color("#059669"))
	_hide_emerge_btn.pressed.connect(func(): GameState.emerge_from_hiding(false))
	h_btns.add_child(_hide_emerge_btn)

	_hide_confront_btn = Button.new()
	_hide_confront_btn.text = "Confront Enemy Now"
	_hide_confront_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hide_confront_btn.custom_minimum_size = Vector2(0, 46)
	UiTheme.style_button(_hide_confront_btn, Color("#dc2626"))
	_hide_confront_btn.pressed.connect(func(): GameState.emerge_from_hiding(true))
	h_btns.add_child(_hide_confront_btn)

	# 7. Resting Panel (Part 9)
	_resting_card = UiTheme.make_card(Color("#f4e8ce"), UiTheme.ACCENT_AMBER, 14)
	_resting_card.visible = false
	add_child(_resting_card)
	var r_box := VBoxContainer.new()
	r_box.add_theme_constant_override("separation", 8)
	_resting_card.add_child(r_box)

	var r_title := UiTheme.make_label("CAMPFIRE REST — STAMINA RECOVERY", 18, UiTheme.ACCENT_AMBER, true)
	r_box.add_child(r_title)
	_rest_status_lbl = UiTheme.make_label("", 14, UiTheme.TEXT_PRIMARY)
	r_box.add_child(_rest_status_lbl)

	_rest_bar = ProgressBar.new()
	_rest_bar.max_value = 100.0
	_rest_bar.show_percentage = false
	_rest_bar.custom_minimum_size = Vector2(0, 14)
	UiTheme.style_progress_bar(_rest_bar, UiTheme.ACCENT_EMERALD)
	r_box.add_child(_rest_bar)

	var r_cells := HBoxContainer.new()
	r_cells.add_theme_constant_override("separation", 10)
	r_box.add_child(r_cells)

	_rest_1cell_btn = Button.new()
	_rest_1cell_btn.text = "Spend 1 Cell (+50 Stamina)"
	_rest_1cell_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rest_1cell_btn.custom_minimum_size = Vector2(0, 44)
	UiTheme.style_button(_rest_1cell_btn, Color("#0284c7"))
	_rest_1cell_btn.pressed.connect(func(): GameState.rest_with_energy_cells(1))
	r_cells.add_child(_rest_1cell_btn)

	_rest_2cell_btn = Button.new()
	_rest_2cell_btn.text = "Spend 2 Cells (Full 100%)"
	_rest_2cell_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rest_2cell_btn.custom_minimum_size = Vector2(0, 44)
	UiTheme.style_button(_rest_2cell_btn, Color("#0369a1"))
	_rest_2cell_btn.pressed.connect(func(): GameState.rest_with_energy_cells(2))
	r_cells.add_child(_rest_2cell_btn)

	_rest_resume_btn = Button.new()
	_rest_resume_btn.text = "Resume Journey"
	_rest_resume_btn.custom_minimum_size = Vector2(0, 46)
	UiTheme.style_button(_rest_resume_btn, Color("#059669"))
	_rest_resume_btn.pressed.connect(func(): GameState.finish_resting())
	r_box.add_child(_rest_resume_btn)


func _process(_delta: float) -> void:
	if visible and GameState.has_active_save:
		_refresh_live_timers()


func refresh() -> void:
	if not is_inside_tree() or not GameState.has_active_save:
		return
	world_stage.refresh_visuals()

	var loc := GameData.get_location(GameState.current_location_index)
	var ready_info := GameState.get_level_readiness_status()
	_location_header_lbl.text = "%s — %s" % [String(loc["name"]), String(loc["quest"]["title"])]
	_objective_lbl.text = String(ready_info["message"])

	_trail_bar.value = GameState.trail_distance_progress
	var next_node := GameState.get_next_uncleared_node()
	if next_node.is_empty():
		_trail_lbl.text = "All realm obstacles & guardians cleared! Walk steps if XP is still needed."
		_scout_now_btn.disabled = true
	else:
		_trail_lbl.text = "Next on Trail: %s (%.0f%%)" % [String(next_node["data"]["name"]), GameState.trail_distance_progress]
		_scout_now_btn.disabled = GameState.stamina <= 0.0

	var st := GameState.active_state
	_walk_controls_card.visible = (st == "idle" or st == "traveling")
	_obstacle_card.visible = (st == "encounter" and GameState.pending_encounter.get("kind", "") == "obstacle")
	_encounter_card.visible = (st == "encounter" and GameState.pending_encounter.get("kind", "") == "enemy")
	_hiding_card.visible = (st == "hiding")
	_resting_card.visible = (st == "resting")

	if st == "traveling":
		_travel_btn.text = "Pause Journey"
		UiTheme.style_button(_travel_btn, Color("#475569"))
	else:
		_travel_btn.text = "Start Journey"
		UiTheme.style_button(_travel_btn, Color("#059669"))

	if _obstacle_card.visible:
		var ob: Dictionary = GameState.pending_encounter["data"]
		_obs_title_lbl.text = "Obstacle: %s" % String(ob["name"])
		_obs_desc_lbl.text = String(ob["verb"]) + " (Clearing grants +%d XP)" % int(GameData.get_xp_matrix(GameState.level)["obstacle_xp_each"])
		_obs_action_btn.text = String(ob["action"])

	if _encounter_card.visible:
		var en: Dictionary = GameState.pending_encounter["data"]
		_enc_sprite.texture = UiTheme.load_svg_texture(UiTheme.get_enemy_svg_path(String(en["sprite_id"])))
		_enc_name_lbl.text = String(en["name"])
		_enc_meta_lbl.text = "%s | Difficulty: %s | Reward: +%d XP" % [
			String(en["enemy_class"]), String(en["difficulty"]),
			int(GameData.get_xp_matrix(GameState.level)["enemy_xps"][int(en["slot"])])
		]
		var req := int(en["energy_req"])
		var enough := GameState.energy_cells >= req
		_enc_req_lbl.text = "Required Energy Cells: %d | Your Balance: %d/20 (%s)" % [
			req, GameState.energy_cells, "READY TO WIN" if enough else "SHORT BY %d" % (req - GameState.energy_cells)
		]
		_enc_req_lbl.add_theme_color_override("font_color", UiTheme.ACCENT_EMERALD if enough else UiTheme.ACCENT_AMBER)
		if enough:
			_enc_avoid_btn.text = "Avoid (Detour, -10 Stamina)"
			UiTheme.style_button(_enc_avoid_btn, Color("#475569"))
		else:
			_enc_avoid_btn.text = "Avoid — Low Energy (Detour -10 Stamina)"
			UiTheme.style_button(_enc_avoid_btn, Color("#d97706"))

	_refresh_live_timers()


func _refresh_live_timers() -> void:
	var ab := GameState.get_character_ability()
	var ab_name := String(ab["name"])
	var is_journey_ab := String(ab["category"]) == "journey"

	if _walk_controls_card.visible:
		_trail_bar.value = GameState.trail_distance_progress
		var sensor_live := GameState.step_tracker.is_sensor_available()
		var mode_txt := GameState.step_tracker.get_sensor_source_label() if sensor_live else ("[SIM] Linked to Journey" if GameState.journey_step_link_enabled else "Manual / Sensor Only")
		_step_link_lbl.text = "Steps: %d (Cell: %d/100) | %s" % [GameState.total_steps, GameState.cell_step_accumulator, mode_txt]
		_step_link_toggle.visible = not sensor_live
		_step_link_toggle.set_pressed_no_signal(GameState.journey_step_link_enabled)
		if is_journey_ab:
			var chk := GameState.can_activate_ability("journey")
			_journey_ability_btn.disabled = not bool(chk["ok"])
			if GameState.ability_active_remaining > 0.0:
				_journey_ability_btn.text = "%s Active (%.1fs)" % [ab_name, GameState.ability_active_remaining]
			elif GameState.ability_cooldown_remaining > 0.0:
				_journey_ability_btn.text = "%s Cooldown (%.0fs)" % [ab_name, ceil(GameState.ability_cooldown_remaining)]
			else:
				_journey_ability_btn.text = "Use %s" % ab_name
		else:
			_journey_ability_btn.disabled = true
			_journey_ability_btn.text = "%s (Battle Ability)" % ab_name

	if _encounter_card.visible:
		if is_journey_ab:
			var chk2 := GameState.can_activate_ability("journey")
			_enc_ability_btn.visible = true
			_enc_ability_btn.disabled = not bool(chk2["ok"])
			_enc_ability_btn.text = ("Use %s (Evade Encounter)" % ab_name) if bool(chk2["ok"]) else ("%s (%s)" % [ab_name, String(chk2["reason"])])
		else:
			_enc_ability_btn.visible = false

	if _hiding_card.visible:
		var info := GameState.get_hiding_shortfall_analysis()
		var can_emerge := bool(info["can_emerge_safely"])
		_hide_bar.value = minf(GameState.hiding_elapsed, GameData.HIDING_SAFE_DURATION)
		if not can_emerge:
			_hide_timer_lbl.text = "Safe Hiding: %.0fs remaining | +1 Cell every 20s (+%d gained)" % [
				ceil(float(info["safe_remaining"])), GameState.hiding_cells_recovered
			]
		else:
			_hide_timer_lbl.text = "Safe window complete! Emerge NOW — detection in %.0fs!" % ceil(float(info["detection_remaining"]))

		var rec_note := "Recoverable during safe hide!" if bool(info["recoverable_in_safe_window"]) else "UNRECOVERABLE by hiding alone (max +3 cells in 60s) — walk to earn more or confront!"
		_hide_shortfall_lbl.text = "Enemy needs %d Cells | You have %d/20 (Shortfall: %d). %s" % [
			int(info["required_cells"]), int(info["current_cells"]), int(info["shortfall"]), rec_note
		]
		_hide_emerge_btn.disabled = not can_emerge
		_hide_emerge_btn.text = "Emerge Safely" if can_emerge else "Locked (%.0fs)" % ceil(float(info["safe_remaining"]))

	if _resting_card.visible:
		_rest_bar.value = GameState.stamina
		_rest_status_lbl.text = "Stamina: %d%% | Passive recovery: +%.0f%%/s (No Energy Cells required; steps still record)" % [
			int(round(GameState.stamina)), GameData.STAMINA_TIME_RECOVERY_PER_SEC
		]
		_rest_1cell_btn.disabled = GameState.energy_cells < 1 or GameState.stamina >= GameData.MAX_STAMINA
		_rest_2cell_btn.disabled = GameState.energy_cells < 2 or GameState.stamina >= GameData.MAX_STAMINA
		_rest_resume_btn.disabled = GameState.stamina < GameData.STAMINA_MIN_RESUME_THRESHOLD
		_rest_resume_btn.text = "Resume Journey" if not _rest_resume_btn.disabled else "Recovering (Need 20% Stamina)"


func _on_travel_pressed() -> void:
	if GameState.active_state == "traveling":
		GameState.pause_traveling()
	else:
		GameState.start_traveling()


func _on_journey_ability_pressed() -> void:
	var res := GameState.activate_ability("journey")
	if not bool(res["ok"]):
		GameState.toast_requested.emit(String(res["reason"]), "warning")
	else:
		GameState.toast_requested.emit("Phantom Veil active! Hidden from enemies for 8s.", "info")
	refresh()


func _on_clear_obstacle_pressed() -> void:
	if GameState.pending_encounter.get("kind", "") != "obstacle":
		return
	var ob: Dictionary = GameState.pending_encounter["data"]
	world_stage.play_obstacle_action(String(ob.get("type", "jump")))
	var res := GameState.clear_obstacle(ob)
	var msg := "Cleared %s! +%d XP" % [String(ob["name"]), int(res["xp_awarded"])]
	var dw: Dictionary = res["dropped_weapon"]
	if not dw.is_empty():
		msg += " | Found %s!" % String(dw["name"])
	GameState.toast_requested.emit(msg, "success")
	refresh()


func _on_attack_pressed() -> void:
	if GameState.pending_encounter.get("kind", "") != "enemy":
		return
	var en: Dictionary = GameState.pending_encounter["data"]
	GameState.begin_battle(en, false)


func _on_retreat_pressed() -> void:
	if GameState.pending_encounter.get("kind", "") != "enemy":
		return
	var en: Dictionary = GameState.pending_encounter["data"]
	GameState.start_hiding(en)
	refresh()


func _on_avoid_encounter_pressed() -> void:
	var res := GameState.avoid_pending_encounter()
	if bool(res.get("ok", false)):
		var msg := "Avoided %s (-10 Stamina). Gather Energy Cells before re-engaging!" % String(res["name"])
		if GameState.active_state == "resting":
			msg = "Avoided %s! Stamina depleted — resting at campfire." % String(res["name"])
		GameState.toast_requested.emit(msg, "info")
	refresh()


func _on_encounter_ability_pressed() -> void:
	var res := GameState.activate_ability("journey")
	if bool(res["ok"]):
		GameState.toast_requested.emit("Phantom Veil concealed you! You slipped past the encounter.", "info")
	refresh()
