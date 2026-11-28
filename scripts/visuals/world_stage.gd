extends Control
class_name WorldStage
## Modern 2D layered atmospheric canvas for Trailbound's journey viewport.
## Renders parallax hills, biome lighting, ambient motes, trail path, Waystone,
## character stride animation (linked to Speed), invisibility, hiding, resting,
## and obstacle clearing animations.

var _scroll_offset: float = 0.0
var _anim_time: float = 0.0
var _motes: Array[Dictionary] = []
var _obstacle_anim_timer: float = 0.0
var _obstacle_anim_type: String = ""

var _char_sprite: TextureRect
var _weapon_sprite: TextureRect
var _enemy_preview_sprite: TextureRect
var _state_badge: Label


func _ready() -> void:
	custom_minimum_size = Vector2(0, 265)
	clip_contents = true
	_init_motes()

	_char_sprite = TextureRect.new()
	_char_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_char_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_char_sprite.custom_minimum_size = Vector2(128, 128)
	_char_sprite.size = Vector2(128, 128)
	add_child(_char_sprite)

	_weapon_sprite = TextureRect.new()
	_weapon_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_weapon_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_weapon_sprite.size = Vector2(56, 56)
	add_child(_weapon_sprite)

	_enemy_preview_sprite = TextureRect.new()
	_enemy_preview_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_enemy_preview_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_enemy_preview_sprite.size = Vector2(116, 116)
	_enemy_preview_sprite.visible = false
	add_child(_enemy_preview_sprite)

	_state_badge = UiTheme.make_label("", 13, Color("#f8fafc"), true, false)
	_state_badge.position = Vector2(14, 10)
	add_child(_state_badge)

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
	for i in range(22):
		_motes.append({
			"x": rng.randf(),
			"y": rng.randf_range(0.08, 0.85),
			"r": rng.randf_range(2.0, 5.2),
			"spd": rng.randf_range(0.02, 0.08),
			"phase": rng.randf_range(0.0, TAU)
		})


func play_obstacle_action(obs_type: String) -> void:
	_obstacle_anim_type = obs_type
	_obstacle_anim_timer = 0.75


func refresh_visuals() -> void:
	if not is_inside_tree() or _char_sprite == null:
		return
	var char_path := UiTheme.get_character_svg_path(GameState.selected_character_id, GameState.growth_stage)
	_char_sprite.texture = UiTheme.load_svg_texture(char_path)

	if GameState.equipped_weapon_id != "":
		_weapon_sprite.texture = UiTheme.load_svg_texture(UiTheme.get_weapon_svg_path(GameState.equipped_weapon_id))
		_weapon_sprite.visible = true
	else:
		_weapon_sprite.visible = false

	# Enemy preview during encounter or hiding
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
		_scroll_offset += delta * 68.0 * anim_scale

	_update_actor_transforms(anim_scale)
	queue_redraw()


func _update_actor_transforms(anim_scale: float) -> void:
	var w := size.x
	var h := size.y
	if w <= 10.0 or h <= 10.0:
		return

	var base_y := h * 0.44
	var base_x := w * 0.22
	var bob := sin(_anim_time * 3.0) * 2.5
	var tilt := 0.0
	var alpha := 1.0

	if GameState.ability_active_remaining > 0.0 and String(GameState.get_character_ability()["id"]) == "phantom_veil":
		alpha = 0.34

	match GameState.active_state:
		"traveling":
			bob = abs(sin(_anim_time * 5.2 * anim_scale)) * -10.0
			tilt = 0.06 * anim_scale
			_state_badge.text = "%s (Speed %.0f)" % [GameData.get_speed_tier(GameState.speed)["label"], GameState.speed]
		"hiding":
			base_x = w * 0.16
			base_y = h * 0.50
			bob = sin(_anim_time * 2.0) * 1.5
			alpha = minf(alpha, 0.65)
			_state_badge.text = "HIDING IN COVER"
		"resting":
			base_x = w * 0.25
			base_y = h * 0.48
			bob = sin(_anim_time * 1.8) * 1.8
			_state_badge.text = "RESTING AT CAMPFIRE"
		"encounter":
			_state_badge.text = "ENCOUNTER!"
		_:
			_state_badge.text = GameData.get_location(GameState.current_location_index)["name"]

	if _obstacle_anim_timer > 0.0:
		var t := 1.0 - (_obstacle_anim_timer / 0.75)
		if _obstacle_anim_type == "jump":
			bob -= sin(t * PI) * 48.0
		elif _obstacle_anim_type == "dodge":
			base_x += sin(t * TAU) * 18.0
		else:
			tilt = sin(t * TAU) * 0.18

	_char_sprite.position = Vector2(base_x, base_y + bob)
	_char_sprite.rotation = tilt
	_char_sprite.modulate = Color(1, 1, 1, alpha)

	_weapon_sprite.position = _char_sprite.position + Vector2(78, 34 + bob * 0.3)
	_weapon_sprite.rotation = tilt + 0.15 * sin(_anim_time * 2.5)
	_weapon_sprite.modulate = Color(1, 1, 1, alpha)

	if _enemy_preview_sprite.visible:
		var enemy_x := w * 0.68
		if GameState.active_state == "hiding":
			enemy_x = w * 0.64 + sin(_anim_time * 1.4) * 32.0
		_enemy_preview_sprite.position = Vector2(enemy_x, h * 0.44 + sin(_anim_time * 3.0) * 4.0)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 2.0 or h <= 2.0:
		return

	var loc := GameData.get_location(GameState.current_location_index)
	var sky_top: Color = loc["sky_top"]
	var sky_bot: Color = loc["sky_bottom"]
	var hill_far: Color = loc["hill_far"]
	var hill_near: Color = loc["hill_near"]
	var ground_col: Color = loc["ground_color"]
	var accent: Color = loc["accent_color"]

	# 1. Sky gradient (smooth multi-band polygon)
	var sky_pts := PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.78), Vector2(0, h * 0.78)])
	var sky_cols := PackedColorArray([sky_top, sky_top, sky_bot, sky_bot])
	draw_polygon(sky_pts, sky_cols)

	# 2. Celestial sun/moon glow
	var orb_pos := Vector2(w * 0.80, h * 0.22)
	draw_circle(orb_pos, 46.0, Color(accent.r, accent.g, accent.b, 0.12))
	draw_circle(orb_pos, 24.0, Color(1.0, 0.96, 0.8, 0.30))

	# 3. Parallax distant mountains / hills
	_draw_hill_layer(w, h, 0.56, 34.0, _scroll_offset * 0.25, hill_far, 0.009)
	_draw_hill_layer(w, h, 0.67, 26.0, _scroll_offset * 0.55 + 110.0, hill_near, 0.013)

	# 4. Biome Waystone silhouette on horizon
	var ws_x := fmod(w * 0.85 - fmod(_scroll_offset * 0.4, w * 1.2) + w * 1.2, w * 1.2) - 40.0
	var ws_y := h * 0.66
	draw_colored_polygon(PackedVector2Array([
		Vector2(ws_x - 14, ws_y),
		Vector2(ws_x - 8, ws_y - 44),
		Vector2(ws_x, ws_y - 56),
		Vector2(ws_x + 8, ws_y - 44),
		Vector2(ws_x + 14, ws_y)
	]), Color(0.08, 0.12, 0.20, 0.65))
	draw_circle(Vector2(ws_x, ws_y - 34), 6.0, Color(accent.r, accent.g, accent.b, 0.65 + 0.25 * sin(_anim_time * 3.0)))

	# 5. Foreground ground & trail path
	draw_rect(Rect2(0, h * 0.74, w, h * 0.26), ground_col)
	draw_rect(Rect2(0, h * 0.81, w, 18.0), ground_col.lightened(0.18))
	# Stepping stones moving along path
	for i in range(9):
		var sx := fmod(float(i) * (w / 7.0) - fmod(_scroll_offset, w / 7.0) + w, w + 40.0) - 20.0
		draw_circle(Vector2(sx, h * 0.85), 5.0, ground_col.lightened(0.32))

	# 6. Ambient atmospheric particles (pollen / mist / embers / starlight)
	for m in _motes:
		var mx := fmod(float(m["x"]) * w + _anim_time * float(m["spd"]) * 120.0, w)
		var my := float(m["y"]) * h + sin(_anim_time * 1.5 + float(m["phase"])) * 8.0
		draw_circle(Vector2(mx, my), float(m["r"]), Color(accent.r, accent.g, accent.b, 0.45))

	# 7. Speed lines when jogging/sprinting while traveling
	if GameState.active_state == "traveling" and GameState.speed >= 6.0:
		for l in range(4):
			var ly := h * (0.48 + float(l) * 0.08)
			var lx := w * 0.14 - fmod(_anim_time * 240.0 + float(l) * 35.0, 90.0)
			draw_line(Vector2(lx, ly), Vector2(lx + 28.0, ly), Color(1, 1, 1, 0.32), 2.5)

	# 8. Obstacle prop on path when an obstacle encounter is pending
	if GameState.active_state == "encounter" and GameState.pending_encounter.get("kind", "") == "obstacle":
		var ox := w * 0.68
		var oy := h * 0.77
		draw_circle(Vector2(ox, oy - 12), 26.0, Color("#78350f"))
		draw_circle(Vector2(ox + 18, oy - 6), 18.0, Color("#92400e"))
		draw_rect(Rect2(ox - 34, oy - 18, 68, 20), Color("#451a03"))

	# 9. Hiding bush cover in front of character
	if GameState.active_state == "hiding":
		var bx := w * 0.25
		var by := h * 0.76
		draw_circle(Vector2(bx - 24, by - 12), 28.0, ground_col.lightened(0.15))
		draw_circle(Vector2(bx + 16, by - 16), 34.0, ground_col.lightened(0.22))
		draw_circle(Vector2(bx + 46, by - 10), 24.0, ground_col.lightened(0.12))

	# 10. Resting campfire glow
	if GameState.active_state == "resting":
		var fx := w * 0.50
		var fy := h * 0.77
		draw_circle(Vector2(fx, fy - 12), 28.0 + sin(_anim_time * 7.0) * 4.0, Color(1.0, 0.55, 0.1, 0.25))
		draw_colored_polygon(PackedVector2Array([
			Vector2(fx - 12, fy), Vector2(fx, fy - 28 - sin(_anim_time * 9.0) * 4.0), Vector2(fx + 12, fy)
		]), Color("#fb923c"))
		draw_colored_polygon(PackedVector2Array([
			Vector2(fx - 6, fy), Vector2(fx, fy - 16), Vector2(fx + 6, fy)
		]), Color("#fde047"))


func _draw_hill_layer(w: float, h: float, base_ratio: float, amp: float, phase: float, col: Color, freq: float) -> void:
	var pts := PackedVector2Array()
	var step := 28.0
	var x := 0.0
	while x <= w + step:
		var y := h * base_ratio - sin((x + phase) * freq) * amp - cos((x + phase) * freq * 0.5) * (amp * 0.5)
		pts.append(Vector2(x, y))
		x += step
	pts.append(Vector2(w + step, h))
	pts.append(Vector2(0, h))
	draw_polygon(pts, PackedColorArray([col]))
