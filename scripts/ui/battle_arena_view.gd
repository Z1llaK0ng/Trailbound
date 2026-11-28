extends Control
class_name BattleArenaView
## Dedicated automatic battle arena scene (Part 7 & Part 15).
## Visually simulates combat with temporary battle HP bars, weapon animations,
## Power-scaled strikes, Battle Ability cinematics, and Energy-Cell-decided outcomes.

signal battle_finished(result: Dictionary)

var _enemy_data: Dictionary = {}
var _forced_by_detection: bool = false
var _pre_cells: int = 0
var _will_win: bool = false
var _player_hp: float = 100.0
var _enemy_hp: float = 100.0
var _sim_time: float = 0.0
var _sim_duration: float = 3.6
var _strike_timer: float = 0.0
var _strike_interval: float = 0.55
var _battle_running: bool = false
var _ability_used_in_battle: bool = false
var _cinematic_timer: float = 0.0
var _slash_effects: Array[Dictionary] = []
var _result: Dictionary = {}

# UI Nodes
var _stage_canvas: Control
var _title_lbl: Label
var _energy_status_lbl: Label
var _player_hp_bar: ProgressBar
var _enemy_hp_bar: ProgressBar
var _player_hp_lbl: Label
var _enemy_hp_lbl: Label
var _player_sprite: TextureRect
var _weapon_sprite: TextureRect
var _enemy_sprite: TextureRect
var _ability_btn: Button
var _combat_log_lbl: Label
var _cinematic_banner: PanelContainer
var _cinematic_lbl: Label
var _result_overlay: PanelContainer
var _result_title_lbl: Label
var _result_body_lbl: Label
var _continue_btn: Button


func _ready() -> void:
	_build_ui()


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.06, 0.14, 0.11, 0.96)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	margin.add_child(root)

	# Header Card
	var header_card := UiTheme.make_card(UiTheme.BG_HUD, UiTheme.BORDER_SUBTLE, 14)
	root.add_child(header_card)
	var h_box := VBoxContainer.new()
	h_box.add_theme_constant_override("separation", 6)
	header_card.add_child(h_box)

	_title_lbl = UiTheme.make_label("BATTLE ARENA", 22, UiTheme.TEXT_LIGHT, true)
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_box.add_child(_title_lbl)

	_energy_status_lbl = UiTheme.make_label("", 15, UiTheme.ACCENT_GOLD, false)
	_energy_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h_box.add_child(_energy_status_lbl)

	# Arena Stage
	var arena_frame := UiTheme.make_card(UiTheme.BG_CARD_DARK, UiTheme.BORDER_SUBTLE, 0)
	arena_frame.custom_minimum_size = Vector2(0, 360)
	arena_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(arena_frame)

	_stage_canvas = _ArenaDrawLayer.new(self)
	_stage_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arena_frame.add_child(_stage_canvas)

	_player_sprite = TextureRect.new()
	_player_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_player_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_player_sprite.size = Vector2(148, 148)
	_stage_canvas.add_child(_player_sprite)

	_weapon_sprite = TextureRect.new()
	_weapon_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weapon_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weapon_sprite.size = Vector2(68, 68)
	_stage_canvas.add_child(_weapon_sprite)

	_enemy_sprite = TextureRect.new()
	_enemy_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_enemy_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_enemy_sprite.size = Vector2(156, 156)
	_stage_canvas.add_child(_enemy_sprite)

	_cinematic_banner = UiTheme.make_card(Color(0.15, 0.08, 0.25, 0.94), UiTheme.ACCENT_AMBER, 10)
	_cinematic_banner.visible = false
	_cinematic_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_cinematic_banner.offset_left = -210.0
	_cinematic_banner.offset_right = 210.0
	_cinematic_banner.offset_top = 14.0
	_cinematic_banner.offset_bottom = 64.0
	_stage_canvas.add_child(_cinematic_banner)
	_cinematic_lbl = UiTheme.make_label("SPECIAL ABILITY!", 18, UiTheme.ACCENT_AMBER, true)
	_cinematic_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cinematic_banner.add_child(_cinematic_lbl)

	# Temporary Battle Health Bars
	var bars_card := UiTheme.make_card(UiTheme.BG_CARD, UiTheme.BORDER_SUBTLE, 14)
	root.add_child(bars_card)
	var bars_grid := GridContainer.new()
	bars_grid.columns = 2
	bars_grid.add_theme_constant_override("h_separation", 16)
	bars_grid.add_theme_constant_override("v_separation", 8)
	bars_card.add_child(bars_grid)

	var p_col := VBoxContainer.new()
	p_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars_grid.add_child(p_col)
	_player_hp_lbl = UiTheme.make_label("Wayfarer HP: 100%", 14, UiTheme.ACCENT_EMERALD, true)
	p_col.add_child(_player_hp_lbl)
	_player_hp_bar = ProgressBar.new()
	_player_hp_bar.max_value = 100.0
	_player_hp_bar.value = 100.0
	_player_hp_bar.show_percentage = false
	_player_hp_bar.custom_minimum_size = Vector2(0, 18)
	UiTheme.style_progress_bar(_player_hp_bar, UiTheme.ACCENT_EMERALD)
	p_col.add_child(_player_hp_bar)

	var e_col := VBoxContainer.new()
	e_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars_grid.add_child(e_col)
	_enemy_hp_lbl = UiTheme.make_label("Enemy HP: 100%", 14, UiTheme.ACCENT_CORAL, true)
	e_col.add_child(_enemy_hp_lbl)
	_enemy_hp_bar = ProgressBar.new()
	_enemy_hp_bar.max_value = 100.0
	_enemy_hp_bar.value = 100.0
	_enemy_hp_bar.show_percentage = false
	_enemy_hp_bar.custom_minimum_size = Vector2(0, 18)
	UiTheme.style_progress_bar(_enemy_hp_bar, UiTheme.ACCENT_CORAL)
	e_col.add_child(_enemy_hp_bar)

	# Combat Log + Battle Ability Control
	var ctrl_card := UiTheme.make_card(UiTheme.BG_CARD_ALT, UiTheme.BORDER_SUBTLE, 14)
	root.add_child(ctrl_card)
	var ctrl_box := VBoxContainer.new()
	ctrl_box.add_theme_constant_override("separation", 10)
	ctrl_card.add_child(ctrl_box)

	_combat_log_lbl = UiTheme.make_label("Auto-battle simulating...", 15, UiTheme.TEXT_PRIMARY)
	_combat_log_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ctrl_box.add_child(_combat_log_lbl)

	_ability_btn = Button.new()
	_ability_btn.custom_minimum_size = Vector2(0, 48)
	UiTheme.style_button(_ability_btn, Color("#6d28d9"))
	_ability_btn.pressed.connect(_on_ability_pressed)
	ctrl_box.add_child(_ability_btn)

	# Result Overlay Card
	_result_overlay = UiTheme.make_card(UiTheme.BG_CARD, UiTheme.ACCENT_EMERALD, 18)
	_result_overlay.visible = false
	root.add_child(_result_overlay)
	var res_box := VBoxContainer.new()
	res_box.add_theme_constant_override("separation", 10)
	_result_overlay.add_child(res_box)

	_result_title_lbl = UiTheme.make_label("VICTORY!", 22, UiTheme.ACCENT_EMERALD, true)
	_result_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	res_box.add_child(_result_title_lbl)

	_result_body_lbl = UiTheme.make_label("", 15, UiTheme.TEXT_PRIMARY)
	res_box.add_child(_result_body_lbl)

	_continue_btn = Button.new()
	_continue_btn.text = "Return to Journey"
	_continue_btn.custom_minimum_size = Vector2(0, 48)
	UiTheme.style_button(_continue_btn, Color("#059669"))
	_continue_btn.pressed.connect(_on_continue_pressed)
	res_box.add_child(_continue_btn)


func start_battle(enemy_data: Dictionary, forced_by_detection: bool = false) -> void:
	_enemy_data = enemy_data.duplicate(true)
	_forced_by_detection = forced_by_detection
	_pre_cells = GameState.energy_cells
	var req := int(_enemy_data["energy_req"])
	_will_win = _pre_cells >= req

	# Reset temporary battle health bars to 100%
	_player_hp = 100.0
	_enemy_hp = 100.0
	_sim_time = 0.0
	_ability_used_in_battle = false
	_cinematic_timer = 0.0
	_slash_effects.clear()
	_result = {}

	var total_pow := GameState.get_total_combat_power()
	# Higher Power & Weapon make strike animations faster & battle punchier (within mobile timing)
	_strike_interval = clampf(0.68 - total_pow * 0.012, 0.28, 0.65)
	_sim_duration = clampf(4.2 - total_pow * 0.035, 2.8, 4.2) if _will_win else 3.8
	_strike_timer = 0.2

	var char_data := GameData.get_character(GameState.selected_character_id)
	_player_sprite.texture = UiTheme.load_svg_texture(UiTheme.get_character_svg_path(GameState.selected_character_id, GameState.growth_stage))
	_enemy_sprite.texture = UiTheme.load_svg_texture(UiTheme.get_enemy_svg_path(String(_enemy_data["sprite_id"])))

	var w := GameState.get_equipped_weapon()
	if not w.is_empty():
		_weapon_sprite.texture = UiTheme.load_svg_texture(UiTheme.get_weapon_svg_path(String(w["id"])))
		_weapon_sprite.visible = true
	else:
		_weapon_sprite.visible = false

	var prefix := "AMBUSHED! " if _forced_by_detection else ""
	_title_lbl.text = "%s%s vs %s" % [prefix, String(char_data["name"]), String(_enemy_data["name"])]
	_energy_status_lbl.text = "Energy Check: You have %d / %d Required Cells (%s)" % [
		_pre_cells,
		req,
		"SUFFICIENT" if _will_win else "INSUFFICIENT"
	]
	_energy_status_lbl.add_theme_color_override("font_color", UiTheme.ACCENT_GOLD if _will_win else Color("#fca5a5"))

	_combat_log_lbl.text = "Auto-battle engaged! Power %.1f%s" % [
		GameState.power,
		(" + %s (%d)" % [String(w["name"]), int(w["power"])]) if not w.is_empty() else ""
	]

	_result_overlay.visible = false
	_cinematic_banner.visible = false
	_battle_running = true
	_refresh_ability_button()
	_update_bars()


func _refresh_ability_button() -> void:
	var ab := GameState.get_character_ability()
	var ab_name := String(ab["name"])
	if String(ab["category"]) != "battle":
		_ability_btn.disabled = true
		_ability_btn.text = "%s (Journey Ability — Not Usable in Battle)" % ab_name
	elif not _battle_running:
		_ability_btn.disabled = true
		_ability_btn.text = "%s" % ab_name
	elif _ability_used_in_battle:
		_ability_btn.disabled = true
		_ability_btn.text = "%s Activated!" % ab_name
	elif GameState.ability_cooldown_remaining > 0.0:
		_ability_btn.disabled = true
		_ability_btn.text = "%s Recharging (%.0fs)" % [ab_name, ceil(GameState.ability_cooldown_remaining)]
	else:
		_ability_btn.disabled = false
		_ability_btn.text = "Activate %s!" % ab_name


func _on_ability_pressed() -> void:
	if not _battle_running or _ability_used_in_battle:
		return
	var res := GameState.activate_ability("battle")
	if not bool(res["ok"]):
		_combat_log_lbl.text = String(res["reason"])
		return

	_ability_used_in_battle = true
	var ab: Dictionary = res["ability"]
	var dmg_pct := float(ab["battle_damage_ratio"]) * 100.0
	_cinematic_timer = float(ab["duration"])
	_cinematic_lbl.text = "%s! (-%.0f%% Enemy HP)" % [String(ab["name"]).to_upper(), dmg_pct]
	_cinematic_banner.visible = true

	var w := GameState.get_equipped_weapon()
	var w_col: Color = w.get("effect_color", UiTheme.ACCENT_AMBER) if not w.is_empty() else UiTheme.ACCENT_AMBER

	# Spawn dramatic multi-slash or starlight burst visuals (uses equipped weapon color!)
	for i in range(6):
		_slash_effects.append({
			"t": 0.0,
			"dur": 0.45 + float(i) * 0.08,
			"color": w_col,
			"angle": -0.8 + float(i) * 0.35,
			"scale": 1.4
		})

	# Reduce enemy temporary HP bar cleanly while NEVER overriding Energy Cell win/loss condition
	var floor_hp := 0.0 if _will_win else 15.0
	_enemy_hp = maxf(floor_hp, _enemy_hp - dmg_pct)
	_combat_log_lbl.text = "%s unleashed with %s!" % [
		String(ab["name"]),
		String(w["name"]) if not w.is_empty() else "bare resonance"
	]
	_refresh_ability_button()
	_update_bars()


func _process(delta: float) -> void:
	if not visible:
		return

	# Update slash effects
	for i in range(_slash_effects.size() - 1, -1, -1):
		_slash_effects[i]["t"] += delta
		if _slash_effects[i]["t"] >= _slash_effects[i]["dur"]:
			_slash_effects.remove_at(i)

	if _cinematic_timer > 0.0:
		_cinematic_timer = maxf(0.0, _cinematic_timer - delta)
		if _cinematic_timer <= 0.0:
			_cinematic_banner.visible = false

	_position_sprites()
	_stage_canvas.queue_redraw()

	if not _battle_running:
		return

	_refresh_ability_button()
	_sim_time += delta
	_strike_timer -= delta
	if _strike_timer <= 0.0:
		_strike_timer = _strike_interval
		_trigger_auto_strike()

	# Smoothly advance temporary health bars toward outcome
	var progress := clampf(_sim_time / _sim_duration, 0.0, 1.0)
	if _will_win:
		_enemy_hp = minf(_enemy_hp, maxf(0.0, (1.0 - progress) * 100.0))
		_player_hp = maxf(35.0, 100.0 - progress * 42.0)
	else:
		# Even if player damaged enemy bar, enemy resists because Energy Cells < req
		_player_hp = maxf(0.0, (1.0 - progress) * 100.0)
		_enemy_hp = maxf(18.0, minf(_enemy_hp, 100.0 - progress * 48.0))

	_update_bars()

	if _sim_time >= _sim_duration:
		_complete_battle()


func _trigger_auto_strike() -> void:
	var w := GameState.get_equipped_weapon()
	var col: Color = w.get("effect_color", UiTheme.ACCENT_CYAN) if not w.is_empty() else UiTheme.ACCENT_CYAN
	_slash_effects.append({
		"t": 0.0,
		"dur": 0.35,
		"color": col,
		"angle": randf_range(-0.9, 0.9),
		"scale": clampf(0.85 + GameState.get_total_combat_power() * 0.03, 0.9, 1.55)
	})
	if not w.is_empty():
		_combat_log_lbl.text = "%s — %s!" % [String(w["name"]), String(w["cinematic_verb"])]
	else:
		_combat_log_lbl.text = "Resonance strike landed!"


func _position_sprites() -> void:
	var sz := _stage_canvas.size
	if sz.x <= 10.0:
		return
	var lunge := sin(_sim_time * 10.0) * 14.0 if _battle_running else 0.0
	_player_sprite.position = Vector2(sz.x * 0.12 + maxf(0.0, lunge), sz.y * 0.34)
	_weapon_sprite.position = _player_sprite.position + Vector2(96, 36)
	_weapon_sprite.rotation = (0.45 * sin(_sim_time * 12.0)) if _battle_running else 0.0
	_enemy_sprite.position = Vector2(sz.x * 0.62 - maxf(0.0, -lunge), sz.y * 0.32)

	if not _battle_running and not _result.is_empty():
		if bool(_result["won"]):
			_enemy_sprite.modulate = Color(1, 0.5, 0.5, 0.28)
			_player_sprite.modulate = Color.WHITE
		else:
			_player_sprite.modulate = Color(1, 0.5, 0.5, 0.35)
			_enemy_sprite.modulate = Color.WHITE
	else:
		_player_sprite.modulate = Color.WHITE
		_enemy_sprite.modulate = Color.WHITE


func _update_bars() -> void:
	_player_hp_bar.value = _player_hp
	_enemy_hp_bar.value = _enemy_hp
	_player_hp_lbl.text = "Wayfarer HP: %d%%" % int(round(_player_hp))
	_enemy_hp_lbl.text = "%s HP: %d%%" % [String(_enemy_data.get("name", "Enemy")), int(round(_enemy_hp))]


func _complete_battle() -> void:
	_battle_running = false
	_cinematic_banner.visible = false
	_result = GameState.resolve_battle(_enemy_data)

	if bool(_result["won"]):
		_enemy_hp = 0.0
		_result_overlay.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_CARD, UiTheme.ACCENT_EMERALD, 18, 2, 16))
		_result_title_lbl.text = "VICTORY!"
		_result_title_lbl.add_theme_color_override("font_color", UiTheme.ACCENT_EMERALD)
		UiTheme.style_button(_continue_btn, Color("#247a4f"))

		var lines: Array[String] = [
			"Defeated %s!" % String(_result["enemy_name"]),
			"Energy Cells spent: -%d (Remaining: %d/20)" % [int(_result["required_cells"]), int(_result["cells_after"])],
			"XP earned: +%d XP" % int(_result["xp_awarded"])
		]
		var dw: Dictionary = _result["dropped_weapon"]
		if not dw.is_empty():
			lines.append("Found Normal Weapon: %s (Power %d)!" % [String(dw["name"]), int(dw["power"])])
		var chest: Dictionary = _result["spawned_chest"]
		if not chest.is_empty():
			lines.append("Special Locked Chest appeared! (Costs 4 Energy Cells to unlock)")
		_result_body_lbl.text = "\n".join(lines)
	else:
		_player_hp = 0.0
		_result_overlay.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color("#f8e6e2"), UiTheme.ACCENT_CORAL, 18, 2, 16))
		_result_title_lbl.text = "DEFEATED"
		_result_title_lbl.add_theme_color_override("font_color", UiTheme.ACCENT_CORAL)
		UiTheme.style_button(_continue_btn, Color("#9f2c2c"))

		var lines: Array[String] = [
			"Your %d Energy Cells were below %s's requirement (%d)." % [
				int(_result["pre_cells"]), String(_result["enemy_name"]), int(_result["required_cells"])
			],
			"Power reduced by 1%%: %.2f -> %.2f" % [float(_result["power_before"]), float(_result["power_after"])],
			"Pre-defeat Energy Cells halved: %d -> %d/20" % [int(_result["pre_cells"]), int(_result["cells_after"])],
			"Level: %d -> %d (Min 1) | Speed, Stamina & Weapons kept!" % [int(_result["level_before"]), int(_result["level_after"])]
		]
		_result_body_lbl.text = "\n".join(lines)

	_update_bars()
	_refresh_ability_button()
	_result_overlay.visible = true


func _on_continue_pressed() -> void:
	visible = false
	battle_finished.emit(_result)


class _ArenaDrawLayer extends Control:
	var _owner_view: BattleArenaView

	func _init(owner_view: BattleArenaView) -> void:
		_owner_view = owner_view
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 4.0:
			return
		var loc := GameData.get_location(GameState.current_location_index)
		var accent: Color = loc["accent_color"]
		var bg_tex := UiTheme.get_biome_bg_texture(GameState.current_location_index)

		if bg_tex != null:
			var tsz := bg_tex.get_size()
			var sc_cov := maxf(w / tsz.x, h / tsz.y)
			var dw := tsz.x * sc_cov
			var dh := tsz.y * sc_cov
			draw_texture_rect(bg_tex, Rect2((w - dw) * 0.5, (h - dh) * 0.5, dw, dh), false)
			draw_rect(Rect2(0, 0, w, h), Color(0.05, 0.10, 0.08, 0.36))
		else:
			draw_rect(Rect2(0, h * 0.66, w, h * 0.34), Color(0.08, 0.18, 0.14, 0.95))

		draw_circle(Vector2(w * 0.25, h * 0.72), 68.0, Color(accent.r, accent.g, accent.b, 0.18))
		draw_circle(Vector2(w * 0.75, h * 0.72), 74.0, Color(0.95, 0.30, 0.25, 0.18))

		# Slash / impact arcs over enemy
		var target := Vector2(w * 0.74, h * 0.50)
		for fx in _owner_view._slash_effects:
			var t := float(fx["t"]) / float(fx["dur"])
			var alpha := 1.0 - t
			var col: Color = fx["color"]
			var sc := float(fx["scale"])
			var ang := float(fx["angle"])
			var dir := Vector2(cos(ang), sin(ang)) * (56.0 * sc)
			draw_line(target - dir, target + dir, Color(col.r, col.g, col.b, alpha), 8.0 * (1.0 - t * 0.5))
			draw_circle(target, 28.0 * sc * t, Color(1, 1, 1, alpha * 0.45))
