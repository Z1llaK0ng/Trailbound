extends Control
class_name WorldStage
## Hand-painted 2D biome viewport for Trailbound: The Enchanted Wilds.
## Renders the current biome painting with gentle parallax drift, floating fireflies/motes,
## friendly Moss Owl companion, speed-scaled character stride, obstacle & enemy sprites,
## hiding cover, and resting campfire glow.

var _scroll_offset: float = 0.0
var _anim_time: float = 0.0
var _motes: Array[Dictionary] = []
var _obstacle_anim_timer: float = 0.0
var _obstacle_anim_type: String = ""

var _bg_tex: Texture2D
var _bg_loc_index: int = -1

var _owl_sprite: TextureRect
var _char_sprite: TextureRect
var _weapon_sprite: TextureRect
var _obstacle_sprite: TextureRect
var _enemy_preview_sprite: TextureRect
var _state_pill: PanelContainer
var _state_badge: Label


func _ready() -> void:
	custom_minimum_size = Vector2(0, 290)
	clip_contents = true
	_init_motes()

	_owl_sprite = TextureRect.new()
	_owl_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_owl_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_owl_sprite.size = Vector2(68, 68)
	_owl_sprite.texture = UiTheme.get_companion_owl_texture()
	add_child(_owl_sprite)

	_obstacle_sprite = TextureRect.new()
	_obstacle_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_obstacle_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_obstacle_sprite.size = Vector2(124, 124)
	_obstacle_sprite.visible = false
	add_child(_obstacle_sprite)

	_char_sprite = TextureRect.new()
	_char_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_char_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_char_sprite.custom_minimum_size = Vector2(144, 144)
	_char_sprite.size = Vector2(144, 144)
	add_child(_char_sprite)

	_weapon_sprite = TextureRect.new()
	_weapon_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weapon_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weapon_sprite.size = Vector2(56, 56)
	add_child(_weapon_sprite)

	_enemy_preview_sprite = TextureRect.new()
	_enemy_preview_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_enemy_preview_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_enemy_preview_sprite.size = Vector2(138, 138)
	_enemy_preview_sprite.visible = false
	add_child(_enemy_preview_sprite)

	_state_pill = UiTheme.make_card(Color(0.08, 0.21, 0.17, 0.88), Color("#d4a656"), 8)
	_state_pill.position = Vector2(12, 10)
	add_child(_state_pill)
	_state_badge = UiTheme.make_label("", 13, UiTheme.TEXT_LIGHT, true, false)
	_state_pill.add_child(_state_badge)

	GameState.steps_recorded.connect(_on_steps_recorded)
	refresh_visuals()


func _on_steps_recorded(step_count: int, _is_simulated: bool) -> void:
	if GameState._headless_test_mode:
		return
	if (GameState.active_state == "idle" or GameState.active_state == "traveling") and GameState.stamina > 0.0:
		_scroll_offset += minf(float(step_count) * 4.5, 90.0)


func _init_motes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	_motes.clear()
	for i in range(24):
		_motes.append({
			"x": rng.randf(),
			"y": rng.randf_range(0.08, 0.85),
			"r": rng.randf_range(2.2, 5.0),
			"spd": rng.randf_range(0.02, 0.08),
			"phase": rng.randf_range(0.0, TAU)
		})


func play_obstacle_action(obs_type: String) -> void:
	_obstacle_anim_type = obs_type
	_obstacle_anim_timer = 0.75


func refresh_visuals() -> void:
	if not is_inside_tree() or _char_sprite == null:
		return
	if _bg_loc_index != GameState.current_location_index or _bg_tex == null:
		_bg_loc_index = GameState.current_location_index
		_bg_tex = UiTheme.get_biome_bg_texture(_bg_loc_index)

	var char_path := UiTheme.get_character_svg_path(GameState.selected_character_id, GameState.growth_stage)
	_char_sprite.texture = UiTheme.load_svg_texture(char_path)

	if GameState.equipped_weapon_id != "":
		_weapon_sprite.texture = UiTheme.load_svg_texture(UiTheme.get_weapon_svg_path(GameState.equipped_weapon_id))
		_weapon_sprite.visible = true
	else:
		_weapon_sprite.visible = false

	_owl_sprite.visible = (GameState.current_location_index == 0 and GameState.active_state != "hiding")

	if GameState.active_state == "encounter" and GameState.pending_encounter.get("kind", "") == "obstacle":
		var ob_sp := String(GameState.pending_encounter["data"].get("sprite_id", "fallen_tree"))
		_obstacle_sprite.texture = UiTheme.get_obstacle_texture(ob_sp)
		_obstacle_sprite.visible = (_obstacle_sprite.texture != null)
	else:
		_obstacle_sprite.visible = false

	if GameState.active_state == "encounter" and GameState.pending_encounter.get("kind", "") == "enemy":
		var sp := String(GameState.pending_encounter["data"].get("sprite_id", ""))
		_enemy_preview_sprite.texture = UiTheme.load_svg_texture(UiTheme.get_enemy_svg_path(sp))
		_enemy_preview_sprite.visible = true
	elif GameState.active_state == "hiding" and not GameState.hiding_enemy.is_empty():
		var sp := String(GameState.hiding_enemy.get("sprite_id", ""))
		_enemy_preview_sprite.texture = UiTheme.load_svg_texture(UiTheme.get_enemy_svg_path(sp))
		_enemy_preview_sprite.visible = true
	else:
		_enemy_preview_sprite.visible = false

	queue_redraw()


func _process(delta: float) -> void:
	_anim_time += delta
	if _obstacle_anim_timer > 0.0:
		_obstacle_anim_timer = maxf(0.0, _obstacle_anim_timer - delta)

	var speed_tier := GameData.get_speed_tier(GameState.speed)
	var anim_scale := float(speed_tier["anim_scale"])

	if GameState.active_state == "traveling":
		_scroll_offset += delta * 52.0 * anim_scale

	_update_actor_transforms(anim_scale)
	queue_redraw()


func _update_actor_transforms(anim_scale: float) -> void:
	var w := size.x
	var h := size.y
	if w <= 10.0 or h <= 10.0:
		return

	var base_y := h * 0.42
	var base_x := w * 0.22
	var bob := sin(_anim_time * 3.0) * 2.5
	var tilt := 0.0
	var alpha := 1.0

	if GameState.ability_active_remaining > 0.0 and String(GameState.get_character_ability()["id"]) == "phantom_veil":
		alpha = 0.34

	match GameState.active_state:
		"traveling":
			bob = abs(sin(_anim_time * 5.2 * anim_scale)) * -10.0
			tilt = 0.05 * anim_scale
			_state_badge.text = "%s (Speed %.0f)" % [GameData.get_speed_tier(GameState.speed)["label"], GameState.speed]
		"hiding":
			base_x = w * 0.14
			base_y = h * 0.48
			bob = sin(_anim_time * 2.0) * 1.5
			alpha = minf(alpha, 0.65)
			_state_badge.text = "HIDING IN COVER"
		"resting":
			base_x = w * 0.24
			base_y = h * 0.45
			bob = sin(_anim_time * 1.8) * 1.8
			_state_badge.text = "RESTING AT CAMPFIRE"
		"encounter":
			_state_badge.text = "TRAIL ENCOUNTER"
		_:
			_state_badge.text = String(GameData.get_location(GameState.current_location_index)["name"])

	if _obstacle_anim_timer > 0.0:
		var t := 1.0 - (_obstacle_anim_timer / 0.75)
		if _obstacle_anim_type == "jump":
			bob -= sin(t * PI) * 50.0
		elif _obstacle_anim_type == "dodge":
			base_x += sin(t * TAU) * 18.0
		else:
			tilt = sin(t * TAU) * 0.18

	_char_sprite.position = Vector2(base_x, base_y + bob)
	_char_sprite.rotation = tilt
	_char_sprite.modulate = Color(1, 1, 1, alpha)

	_weapon_sprite.position = _char_sprite.position + Vector2(98, 44 + bob * 0.25)
	_weapon_sprite.rotation = tilt + 0.12 * sin(_anim_time * 2.5)
	_weapon_sprite.modulate = Color(1, 1, 1, alpha)

	if _owl_sprite.visible:
		_owl_sprite.position = Vector2(w * 0.07, h * 0.22 + sin(_anim_time * 2.4) * 5.0)

	if _obstacle_sprite.visible:
		_obstacle_sprite.position = Vector2(w * 0.62, h * 0.49)

	if _enemy_preview_sprite.visible:
		var enemy_x := w * 0.64
		if GameState.active_state == "hiding":
			enemy_x = w * 0.60 + sin(_anim_time * 1.4) * 28.0
		_enemy_preview_sprite.position = Vector2(enemy_x, h * 0.42 + sin(_anim_time * 3.0) * 4.0)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 2.0 or h <= 2.0:
		return

	var loc := GameData.get_location(GameState.current_location_index)
	var accent: Color = loc["accent_color"]

	# 1. Hand-painted biome backdrop (aspect-cover + gentle horizontal pan)
	if _bg_tex != null:
		var tex_sz := _bg_tex.get_size()
		var scale_cover := maxf((w * 1.08) / tex_sz.x, h / tex_sz.y)
		var draw_w := tex_sz.x * scale_cover
		var draw_h := tex_sz.y * scale_cover
		var max_pan := maxf(0.0, draw_w - w)
		var pan_t := 0.5 + 0.5 * sin(_scroll_offset * 0.008)
		var dx := -max_pan * pan_t
		var dy := (h - draw_h) * 0.5
		draw_texture_rect(_bg_tex, Rect2(dx, dy, draw_w, draw_h), false)
		# Soft bottom grounding vignette
		draw_rect(Rect2(0, h * 0.72, w, h * 0.28), Color(0.06, 0.11, 0.09, 0.24))
	else:
		var sky_top: Color = loc["sky_top"]
		var sky_bot: Color = loc["sky_bottom"]
		draw_polygon(
			PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([sky_top, sky_top, sky_bot, sky_bot])
		)

	# 2. Ground shadows under characters
	draw_circle(Vector2(w * 0.22 + 72.0, h * 0.87), 34.0, Color(0, 0, 0, 0.25))
	if _enemy_preview_sprite.visible:
		draw_circle(_enemy_preview_sprite.position + Vector2(68.0, 124.0), 36.0, Color(0, 0, 0, 0.28))

	# 3. Ambient fireflies / crystal sparks / sun motes
	for m in _motes:
		var mx := fmod(float(m["x"]) * w + _anim_time * float(m["spd"]) * 120.0, w)
		var my := float(m["y"]) * h + sin(_anim_time * 1.6 + float(m["phase"])) * 8.0
		var glow := 0.35 + 0.25 * sin(_anim_time * 3.0 + float(m["phase"]))
		draw_circle(Vector2(mx, my), float(m["r"]) * 1.8, Color(accent.r, accent.g, accent.b, glow * 0.35))
		draw_circle(Vector2(mx, my), float(m["r"]) * 0.85, Color(1.0, 0.96, 0.72, glow))

	# 4. Speed lines when jogging/sprinting
	if GameState.active_state == "traveling" and GameState.speed >= 6.0:
		for l in range(4):
			var ly := h * (0.48 + float(l) * 0.08)
			var lx := w * 0.12 - fmod(_anim_time * 240.0 + float(l) * 35.0, 90.0)
			draw_line(Vector2(lx, ly), Vector2(lx + 28.0, ly), Color(1, 0.96, 0.82, 0.42), 2.5)

	# 5. Hiding foliage cover
	if GameState.active_state == "hiding":
		var bx := w * 0.23
		var by := h * 0.79
		draw_circle(Vector2(bx - 22, by - 12), 28.0, Color("#1d4d3a"))
		draw_circle(Vector2(bx + 18, by - 18), 34.0, Color("#246349"))
		draw_circle(Vector2(bx + 48, by - 10), 24.0, Color("#1a4232"))

	# 6. Resting campfire glow
	if GameState.active_state == "resting":
		var fx := w * 0.50
		var fy := h * 0.81
		draw_circle(Vector2(fx, fy - 14), 30.0 + sin(_anim_time * 7.0) * 4.0, Color(1.0, 0.58, 0.14, 0.30))
		draw_colored_polygon(PackedVector2Array([
			Vector2(fx - 12, fy), Vector2(fx, fy - 28 - sin(_anim_time * 9.0) * 4.0), Vector2(fx + 12, fy)
		]), Color("#fb923c"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(fx - 6, fy), Vector2(fx, fy - 16), Vector2(fx + 6, fy)
		]), Color("#fde047"))
