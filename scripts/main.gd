extends Control
## Master controller for Trailbound: handles Title, Story Intro/Skip,
## Character Selection, Persistent Mobile HUD, Tab Navigation, Modals, and BattleArena.

var _screen_title: Control
var _screen_intro: Control
var _screen_char_select: Control
var _screen_game: Control

# Title nodes
var _continue_btn: Button

# Intro nodes
var _intro_chapter_idx: int = 0
var _intro_title_lbl: Label
var _intro_body_lbl: Label
var _intro_next_btn: Button
var _intro_skipped: bool = false

# Top HUD nodes
var _hud_portrait: TextureRect
var _hud_name_lbl: Label
var _hud_cells_lbl: Label
var _hud_steps_lbl: Label
var _hud_stats_lbl: Label
var _hud_xp_lbl: Label
var _hud_xp_bar: ProgressBar
var _hud_stam_lbl: Label
var _hud_stam_bar: ProgressBar

# Tabs & Panels
var _journey_panel: JourneyPanel
var _profile_panel: SecondaryPanels.ProfilePanel
var _inventory_panel: SecondaryPanels.InventoryPanel
var _quests_panel: SecondaryPanels.QuestsPanel
var _dev_panel: SecondaryPanels.DevPanel
var _tab_buttons: Dictionary = {}

# Overlays & Modals
var _battle_arena: BattleArenaView
var _chest_overlay: ColorRect
var _chest_modal_lbl: Label
var _chest_unlock_btn: Button
var _active_modal_chest_uid: String = ""
var _queued_chest_data: Dictionary = {}

var _growth_overlay: ColorRect
var _growth_sprite: TextureRect
var _growth_title_lbl: Label
var _growth_body_lbl: Label
var _queued_growth_data: Dictionary = {}

var _codex_overlay: ColorRect
var _codex_body_lbl: Label

var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0


func _ready() -> void:
	_build_all_screens()
	_connect_signals()
	_refresh_start_screen()


func _connect_signals() -> void:
	GameState.state_changed.connect(_on_state_changed)
	GameState.resources_updated.connect(_refresh_hud)
	GameState.battle_requested.connect(_on_battle_requested)
	GameState.hiding_detected.connect(_on_hiding_detected)
	GameState.chest_discovered.connect(_on_chest_discovered)
	GameState.level_up_triggered.connect(_on_level_up_triggered)
	GameState.toast_requested.connect(show_toast)


func _build_all_screens() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = UiTheme.BG_DEEP
	add_child(bg)

	_build_title_screen()
	_build_intro_screen()
	_build_char_select_screen()
	_build_game_shell()
	_build_modals_and_toast()


# ==============================================================================
# 1. OPENING / TITLE SCREEN
# ==============================================================================

func _build_title_screen() -> void:
	_screen_title = CenterContainer.new()
	_screen_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen_title)

	var card := UiTheme.make_card(UiTheme.BG_CARD, UiTheme.BORDER_SUBTLE, 24)
	card.custom_minimum_size = Vector2(400, 0)
	_screen_title.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(148, 148)
	icon.texture = UiTheme.load_svg_texture(UiTheme.get_character_svg_path("thorne", 2))
	vb.add_child(icon)

	var title := UiTheme.make_label("TRAILBOUND", 38, UiTheme.TEXT_PRIMARY, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var subtitle := UiTheme.make_label("THE ENCHANTED WILDS", 15, UiTheme.ACCENT_AMBER, true)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(subtitle)

	var sub := UiTheme.make_label(
		"A 2D fantasy adventure where walking fuels your journey through enchanted wilds, ancient ruins, and mystical creatures.",
		15, UiTheme.TEXT_MUTED
	)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)

	_continue_btn = Button.new()
	_continue_btn.text = "Continue Journey"
	_continue_btn.custom_minimum_size = Vector2(0, 54)
	UiTheme.style_button(_continue_btn, Color("#247a4f"))
	_continue_btn.pressed.connect(_on_continue_journey_pressed)
	vb.add_child(_continue_btn)

	var new_btn := Button.new()
	new_btn.text = "Start New Journey"
	new_btn.custom_minimum_size = Vector2(0, 54)
	UiTheme.style_button(new_btn, Color("#3a5a40"))
	new_btn.pressed.connect(_on_new_journey_pressed)
	vb.add_child(new_btn)


func _refresh_start_screen() -> void:
	if GameState.has_active_save:
		_continue_btn.visible = true
		var ch := GameData.get_character(GameState.selected_character_id)
		var loc := GameData.get_location(GameState.current_location_index)
		_continue_btn.text = "Continue (%s — Lv %d, %s)" % [String(ch["name"]), GameState.level, String(loc["name"])]
	else:
		_continue_btn.visible = false
	_show_only_screen(_screen_title)


func _on_continue_journey_pressed() -> void:
	_show_only_screen(_screen_game)
	_switch_tab(GameState.active_tab if GameState.active_tab != "" else "journey")
	_refresh_all_game_ui()


func _on_new_journey_pressed() -> void:
	_intro_chapter_idx = 0
	_update_intro_view()
	_show_only_screen(_screen_intro)


# ==============================================================================
# 2. STORY INTRODUCTION + SKIP
# ==============================================================================

func _build_intro_screen() -> void:
	_screen_intro = CenterContainer.new()
	_screen_intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_intro.visible = false
	add_child(_screen_intro)

	var card := UiTheme.make_card(UiTheme.BG_CARD, UiTheme.ACCENT_AMBER, 24)
	card.custom_minimum_size = Vector2(410, 0)
	_screen_intro.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	card.add_child(vb)

	var badge := UiTheme.make_label("PROLOGUE — THE MERIDIAN CHRONICLE", 13, UiTheme.ACCENT_AMBER, true)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(badge)

	_intro_title_lbl = UiTheme.make_label("", 26, UiTheme.TEXT_PRIMARY, true)
	_intro_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_intro_title_lbl)

	_intro_body_lbl = UiTheme.make_label("", 17, UiTheme.TEXT_PRIMARY)
	_intro_body_lbl.custom_minimum_size = Vector2(360, 140)
	vb.add_child(_intro_body_lbl)

	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 12)
	vb.add_child(btns)

	var skip_btn := Button.new()
	skip_btn.text = "Skip Introduction"
	skip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip_btn.custom_minimum_size = Vector2(0, 48)
	UiTheme.style_button(skip_btn, Color("#334155"))
	skip_btn.pressed.connect(func(): _show_char_select(true))
	btns.add_child(skip_btn)

	_intro_next_btn = Button.new()
	_intro_next_btn.text = "Next Chapter"
	_intro_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_intro_next_btn.custom_minimum_size = Vector2(0, 48)
	UiTheme.style_button(_intro_next_btn, Color("#059669"))
	_intro_next_btn.pressed.connect(_on_intro_next_pressed)
	btns.add_child(_intro_next_btn)


func _update_intro_view() -> void:
	var ch: Dictionary = GameData.MAIN_STORY_CHAPTERS[_intro_chapter_idx]
	_intro_title_lbl.text = String(ch["title"])
	_intro_body_lbl.text = String(ch["text"])
	if _intro_chapter_idx >= GameData.MAIN_STORY_CHAPTERS.size() - 1:
		_intro_next_btn.text = "Choose Your Wayfarer"
	else:
		_intro_next_btn.text = "Next Chapter (%d/%d)" % [_intro_chapter_idx + 1, GameData.MAIN_STORY_CHAPTERS.size()]


func _on_intro_next_pressed() -> void:
	if _intro_chapter_idx < GameData.MAIN_STORY_CHAPTERS.size() - 1:
		_intro_chapter_idx += 1
		_update_intro_view()
	else:
		_show_char_select(false)


# ==============================================================================
# 3. CHARACTER SELECTION SCREEN
# ==============================================================================

func _build_char_select_screen() -> void:
	_screen_char_select = MarginContainer.new()
	_screen_char_select.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_char_select.add_theme_constant_override("margin_left", 18)
	_screen_char_select.add_theme_constant_override("margin_right", 18)
	_screen_char_select.add_theme_constant_override("margin_top", 20)
	_screen_char_select.add_theme_constant_override("margin_bottom", 20)
	_screen_char_select.visible = false
	add_child(_screen_char_select)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 12)
	_screen_char_select.add_child(outer)

	var hdr := UiTheme.make_label("Choose Your Wayfarer", 26, UiTheme.TEXT_LIGHT, true)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(hdr)

	var sub := UiTheme.make_label("All characters begin at Level 1 (Power 3, Speed 3, Stamina 100, Energy Cells 0, XP 0). Each has a unique ability and 5-stage evolution.", 14, Color("#d4e4dc"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(sub)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)

	for ch in GameData.CHARACTERS:
		var cid := String(ch["id"])
		var accent: Color = ch["accent_color"]
		var card := UiTheme.make_card(UiTheme.BG_CARD, UiTheme.BORDER_SUBTLE, 14)
		list.add_child(card)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 8)
		card.add_child(vb)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		vb.add_child(row)

		var portrait := TextureRect.new()
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.custom_minimum_size = Vector2(96, 96)
		portrait.texture = UiTheme.load_svg_texture(UiTheme.get_character_svg_path(cid, 0))
		row.add_child(portrait)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		row.add_child(info)

		info.add_child(UiTheme.make_label("%s — %s" % [String(ch["name"]), String(ch["title"])], 19, accent, true))
		info.add_child(UiTheme.make_label(String(ch["profile"]), 13, UiTheme.TEXT_PRIMARY))
		var ab: Dictionary = ch["ability"]
		info.add_child(UiTheme.make_label("Ability: %s [%s]\n%s" % [
			String(ab["name"]), String(ab["category_label"]), String(ab["description"])
		], 13, UiTheme.ACCENT_AMBER))

		var evo_row := HBoxContainer.new()
		evo_row.add_theme_constant_override("separation", 6)
		vb.add_child(evo_row)
		evo_row.add_child(UiTheme.make_label("Growth:", 12, UiTheme.TEXT_MUTED, false, false))
		for s in range(5):
			var st_tex := TextureRect.new()
			st_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			st_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			st_tex.custom_minimum_size = Vector2(40, 40)
			st_tex.texture = UiTheme.load_svg_texture(UiTheme.get_character_svg_path(cid, s))
			evo_row.add_child(st_tex)

		var pick_btn := Button.new()
		pick_btn.text = "Select %s" % String(ch["name"])
		pick_btn.custom_minimum_size = Vector2(0, 44)
		UiTheme.style_button(pick_btn, Color("#059669"))
		pick_btn.pressed.connect(_confirm_character.bind(cid))
		vb.add_child(pick_btn)


func _show_char_select(skipped_intro: bool) -> void:
	_intro_skipped = skipped_intro
	_show_only_screen(_screen_char_select)


func _confirm_character(char_id: String) -> void:
	GameState.new_game(char_id, -1, _intro_skipped)
	_show_only_screen(_screen_game)
	_switch_tab("journey")
	_refresh_all_game_ui()


# ==============================================================================
# 4. MAIN GAME SHELL (TOP HUD + SCROLLABLE TABS + BOTTOM NAV)
# ==============================================================================

func _build_game_shell() -> void:
	_screen_game = VBoxContainer.new()
	_screen_game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_game.add_theme_constant_override("separation", 0)
	_screen_game.visible = false
	add_child(_screen_game)

	var hud_margin := MarginContainer.new()
	hud_margin.add_theme_constant_override("margin_left", 12)
	hud_margin.add_theme_constant_override("margin_right", 12)
	hud_margin.add_theme_constant_override("margin_top", 10)
	hud_margin.add_theme_constant_override("margin_bottom", 8)
	_screen_game.add_child(hud_margin)

	var hud_card := UiTheme.make_card(UiTheme.BG_HUD, UiTheme.BORDER_SUBTLE, 10)
	hud_margin.add_child(hud_card)

	var hud_vb := VBoxContainer.new()
	hud_vb.add_theme_constant_override("separation", 6)
	hud_card.add_child(hud_vb)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 10)
	hud_vb.add_child(top_row)

	var portrait_frame := UiTheme.make_card(Color("#0d221c"), UiTheme.ACCENT_GOLD, 3)
	top_row.add_child(portrait_frame)
	_hud_portrait = TextureRect.new()
	_hud_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hud_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hud_portrait.custom_minimum_size = Vector2(48, 48)
	portrait_frame.add_child(_hud_portrait)

	var name_col := VBoxContainer.new()
	name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(name_col)
	_hud_name_lbl = UiTheme.make_label("", 15, UiTheme.TEXT_LIGHT, true)
	name_col.add_child(_hud_name_lbl)
	_hud_stats_lbl = UiTheme.make_label("", 12, Color("#cbe0d6"))
	name_col.add_child(_hud_stats_lbl)

	var res_col := VBoxContainer.new()
	res_col.alignment = BoxContainer.ALIGNMENT_END
	top_row.add_child(res_col)
	var cell_row := HBoxContainer.new()
	cell_row.alignment = BoxContainer.ALIGNMENT_END
	cell_row.add_theme_constant_override("separation", 4)
	res_col.add_child(cell_row)
	var cell_icon := TextureRect.new()
	cell_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cell_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cell_icon.custom_minimum_size = Vector2(20, 20)
	cell_icon.texture = UiTheme.get_energy_cell_texture()
	cell_row.add_child(cell_icon)
	_hud_cells_lbl = UiTheme.make_label("0/20", 14, UiTheme.ACCENT_GOLD, true, false)
	_hud_cells_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cell_row.add_child(_hud_cells_lbl)
	_hud_steps_lbl = UiTheme.make_label("Steps: 0", 12, Color("#a8d4f7"), false, false)
	_hud_steps_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	res_col.add_child(_hud_steps_lbl)

	var bars_row := HBoxContainer.new()
	bars_row.add_theme_constant_override("separation", 12)
	hud_vb.add_child(bars_row)

	var xp_box := VBoxContainer.new()
	xp_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars_row.add_child(xp_box)
	_hud_xp_lbl = UiTheme.make_label("XP: 0 / 100", 12, Color("#d4c5f9"), true)
	xp_box.add_child(_hud_xp_lbl)
	_hud_xp_bar = ProgressBar.new()
	_hud_xp_bar.max_value = 100.0
	_hud_xp_bar.show_percentage = false
	_hud_xp_bar.custom_minimum_size = Vector2(0, 10)
	UiTheme.style_progress_bar(_hud_xp_bar, Color("#8b7cd9"))
	xp_box.add_child(_hud_xp_bar)

	var stam_box := VBoxContainer.new()
	stam_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars_row.add_child(stam_box)
	_hud_stam_lbl = UiTheme.make_label("Stamina: 100%", 12, Color("#8ee3b6"), true)
	stam_box.add_child(_hud_stam_lbl)
	_hud_stam_bar = ProgressBar.new()
	_hud_stam_bar.max_value = 100.0
	_hud_stam_bar.show_percentage = false
	_hud_stam_bar.custom_minimum_size = Vector2(0, 10)
	UiTheme.style_progress_bar(_hud_stam_bar, Color("#4ade80"))
	stam_box.add_child(_hud_stam_bar)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_screen_game.add_child(scroll)

	var content_margin := MarginContainer.new()
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.add_theme_constant_override("margin_left", 12)
	content_margin.add_theme_constant_override("margin_right", 12)
	content_margin.add_theme_constant_override("margin_top", 4)
	content_margin.add_theme_constant_override("margin_bottom", 12)
	scroll.add_child(content_margin)

	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.add_child(stack)

	_journey_panel = JourneyPanel.new()
	stack.add_child(_journey_panel)

	_profile_panel = SecondaryPanels.ProfilePanel.new()
	_profile_panel.open_story_codex.connect(_open_story_codex)
	stack.add_child(_profile_panel)

	_inventory_panel = SecondaryPanels.InventoryPanel.new()
	stack.add_child(_inventory_panel)

	_quests_panel = SecondaryPanels.QuestsPanel.new()
	stack.add_child(_quests_panel)

	_dev_panel = SecondaryPanels.DevPanel.new()
	_dev_panel.reset_save_requested.connect(_on_reset_save_requested)
	stack.add_child(_dev_panel)

	var nav_bg := UiTheme.make_card(UiTheme.BG_NAV_WOOD, UiTheme.BORDER_SUBTLE, 8)
	_screen_game.add_child(nav_bg)
	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 6)
	nav_bg.add_child(nav_row)

	var tabs := [
		{"id": "journey", "label": "Journey"},
		{"id": "profile", "label": "Character"},
		{"id": "inventory", "label": "Inventory"},
		{"id": "quests", "label": "Quests"},
		{"id": "dev", "label": "Dev/Sim"}
	]
	for t in tabs:
		var tid := String(t["id"])
		var btn := Button.new()
		btn.text = String(t["label"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 48)
		UiTheme.style_button(btn, Color("#4e3322"))
		btn.pressed.connect(_switch_tab.bind(tid))
		nav_row.add_child(btn)
		_tab_buttons[tid] = btn


func _switch_tab(tab_id: String) -> void:
	GameState.active_tab = tab_id
	_journey_panel.visible = (tab_id == "journey")
	_profile_panel.visible = (tab_id == "profile")
	_inventory_panel.visible = (tab_id == "inventory")
	_quests_panel.visible = (tab_id == "quests")
	_dev_panel.visible = (tab_id == "dev")

	for tid in _tab_buttons.keys():
		var btn: Button = _tab_buttons[tid]
		UiTheme.style_button(btn, Color("#247a4f") if tid == tab_id else Color("#4e3322"))

	_refresh_all_game_ui()


# ==============================================================================
# 5. OVERLAYS, MODALS & BATTLE ARENA
# ==============================================================================

func _make_modal_overlay(border: Color) -> Array:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.04, 0.09, 0.78)
	backdrop.visible = false
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)

	var card := UiTheme.make_card(UiTheme.BG_CARD, border, 20)
	card.custom_minimum_size = Vector2(400, 0)
	center.add_child(card)
	return [backdrop, card]


func _build_modals_and_toast() -> void:
	var battle_scene := load("res://scenes/BattleArena.tscn") as PackedScene
	_battle_arena = battle_scene.instantiate() as BattleArenaView
	_battle_arena.visible = false
	_battle_arena.battle_finished.connect(_on_battle_finished)
	add_child(_battle_arena)

	# Chest Discovery Modal
	var ch_pair := _make_modal_overlay(UiTheme.ACCENT_AMBER)
	_chest_overlay = ch_pair[0]
	var ch_card: PanelContainer = ch_pair[1]
	var ch_vb := VBoxContainer.new()
	ch_vb.add_theme_constant_override("separation", 12)
	ch_card.add_child(ch_vb)

	var ch_icon := TextureRect.new()
	ch_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ch_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ch_icon.custom_minimum_size = Vector2(96, 96)
	ch_icon.texture = UiTheme.get_chest_texture(false)
	ch_vb.add_child(ch_icon)

	ch_vb.add_child(UiTheme.make_label("Special Locked Chest Discovered!", 20, UiTheme.ACCENT_AMBER, true))
	_chest_modal_lbl = UiTheme.make_label("", 15, UiTheme.TEXT_PRIMARY)
	ch_vb.add_child(_chest_modal_lbl)

	var ch_btns := HBoxContainer.new()
	ch_btns.add_theme_constant_override("separation", 10)
	ch_vb.add_child(ch_btns)

	_chest_unlock_btn = Button.new()
	_chest_unlock_btn.text = "Unlock Now (4 Cells)"
	_chest_unlock_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chest_unlock_btn.custom_minimum_size = Vector2(0, 46)
	UiTheme.style_button(_chest_unlock_btn, Color("#d97706"))
	_chest_unlock_btn.pressed.connect(_on_modal_unlock_chest)
	ch_btns.add_child(_chest_unlock_btn)

	var store_btn := Button.new()
	store_btn.text = "Store in Inventory"
	store_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	store_btn.custom_minimum_size = Vector2(0, 46)
	UiTheme.style_button(store_btn, Color("#334155"))
	store_btn.pressed.connect(func(): _chest_overlay.visible = false; show_toast("Locked chest stored in Inventory!", "info"))
	ch_btns.add_child(store_btn)

	# Level-Up & Character Growth Modal
	var gr_pair := _make_modal_overlay(UiTheme.ACCENT_EMERALD)
	_growth_overlay = gr_pair[0]
	var gr_card: PanelContainer = gr_pair[1]
	var gr_vb := VBoxContainer.new()
	gr_vb.add_theme_constant_override("separation", 10)
	gr_card.add_child(gr_vb)

	_growth_title_lbl = UiTheme.make_label("CHARACTER EVOLVED!", 22, UiTheme.ACCENT_EMERALD, true)
	_growth_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gr_vb.add_child(_growth_title_lbl)

	_growth_sprite = TextureRect.new()
	_growth_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_growth_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_growth_sprite.custom_minimum_size = Vector2(128, 128)
	gr_vb.add_child(_growth_sprite)

	_growth_body_lbl = UiTheme.make_label("", 15, UiTheme.TEXT_PRIMARY)
	gr_vb.add_child(_growth_body_lbl)

	var gr_ok := Button.new()
	gr_ok.text = "Continue Adventure"
	gr_ok.custom_minimum_size = Vector2(0, 46)
	UiTheme.style_button(gr_ok, Color("#059669"))
	gr_ok.pressed.connect(func(): _growth_overlay.visible = false)
	gr_vb.add_child(gr_ok)

	# Story Codex Modal
	var cx_pair := _make_modal_overlay(UiTheme.ACCENT_CYAN)
	_codex_overlay = cx_pair[0]
	var cx_card: PanelContainer = cx_pair[1]
	var cx_vb := VBoxContainer.new()
	cx_vb.add_theme_constant_override("separation", 10)
	cx_card.add_child(cx_vb)
	cx_vb.add_child(UiTheme.make_label("WAYFARER STORY CODEX", 20, UiTheme.ACCENT_CYAN, true))
	_codex_body_lbl = UiTheme.make_label("", 14, UiTheme.TEXT_PRIMARY)
	cx_vb.add_child(_codex_body_lbl)
	var cx_close := Button.new()
	cx_close.text = "Close Codex"
	cx_close.custom_minimum_size = Vector2(0, 44)
	UiTheme.style_button(cx_close, Color("#334155"))
	cx_close.pressed.connect(func(): _codex_overlay.visible = false)
	cx_vb.add_child(cx_close)

	# Toast banner
	_toast_panel = UiTheme.make_card(UiTheme.BG_HUD, UiTheme.ACCENT_GOLD, 10)
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_panel.offset_left = 20.0
	_toast_panel.offset_right = -20.0
	_toast_panel.offset_top = 14.0
	_toast_panel.offset_bottom = 60.0
	add_child(_toast_panel)
	_toast_lbl = UiTheme.make_label("", 14, UiTheme.TEXT_LIGHT, true)
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_panel.add_child(_toast_lbl)


func show_toast(message: String, kind: String = "info") -> void:
	if GameState._headless_test_mode:
		return
	var border := UiTheme.ACCENT_GOLD
	if kind == "success":
		border = Color("#4ade80")
	elif kind == "warning":
		border = Color("#fbbf24")
	_toast_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_HUD, border, 12, 2, 10))
	_toast_lbl.text = message
	_toast_panel.visible = true
	_toast_timer = 3.2


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false


# ==============================================================================
# 6. SIGNAL HANDLERS & REFRESH
# ==============================================================================

func _show_only_screen(target: Control) -> void:
	_screen_title.visible = (target == _screen_title)
	_screen_intro.visible = (target == _screen_intro)
	_screen_char_select.visible = (target == _screen_char_select)
	_screen_game.visible = (target == _screen_game)


func _on_state_changed() -> void:
	if GameState._headless_test_mode:
		return
	if _screen_game.visible:
		_refresh_all_game_ui()


func _refresh_all_game_ui() -> void:
	if not GameState.has_active_save or GameState._headless_test_mode:
		return
	_refresh_hud()
	_journey_panel.refresh()
	_profile_panel.refresh()
	_inventory_panel.refresh()
	_quests_panel.refresh()
	_dev_panel.refresh()


func _refresh_hud() -> void:
	if not GameState.has_active_save or _hud_portrait == null or GameState._headless_test_mode:
		return
	var ch := GameData.get_character(GameState.selected_character_id)
	var loc := GameData.get_location(GameState.current_location_index)
	var w := GameState.get_equipped_weapon()

	_hud_portrait.texture = UiTheme.load_svg_texture(UiTheme.get_character_svg_path(GameState.selected_character_id, GameState.growth_stage))
	_hud_name_lbl.text = "%s (Lv %d) — %s" % [String(ch["name"]), GameState.level, String(loc["name"])]

	var w_txt := String(w["name"]) if not w.is_empty() else "Unarmed"
	_hud_stats_lbl.text = "Pow %.2f | Spd %.0f | %s" % [GameState.power, GameState.speed, w_txt]

	_hud_cells_lbl.text = "Energy Cells: %d/20 (%d/100)" % [GameState.energy_cells, GameState.cell_step_accumulator]
	var sim_note := " [SIM:%d]" % GameState.simulated_steps_total if GameState.simulated_steps_total > 0 else ""
	_hud_steps_lbl.text = "Steps: %d%s" % [GameState.total_steps, sim_note]

	if GameState.level >= GameData.MAX_LEVEL:
		_hud_xp_lbl.text = "XP: MAX LEVEL (%d)" % GameState.xp
		_hud_xp_bar.max_value = 100.0
		_hud_xp_bar.value = 100.0
	else:
		var req := GameData.get_required_xp(GameState.level)
		_hud_xp_lbl.text = "XP: %d / %d (+%d/50 steps)" % [GameState.xp, req, GameState.xp_step_accumulator]
		_hud_xp_bar.max_value = float(req)
		_hud_xp_bar.value = minf(float(GameState.xp), float(req))

	_hud_stam_lbl.text = "Stamina: %d%%" % int(round(GameState.stamina))
	_hud_stam_bar.value = GameState.stamina


func _on_battle_requested(enemy_data: Dictionary, forced_by_detection: bool) -> void:
	if GameState._headless_test_mode:
		return
	_battle_arena.visible = true
	_battle_arena.start_battle(enemy_data, forced_by_detection)


func _on_hiding_detected(enemy_data: Dictionary) -> void:
	if GameState._headless_test_mode:
		return
	show_toast("Detected! %s found your hiding spot!" % String(enemy_data["name"]), "warning")
	_battle_arena.visible = true
	_battle_arena.start_battle(enemy_data, true)


func _on_battle_finished(_result: Dictionary) -> void:
	_refresh_all_game_ui()
	if not _queued_chest_data.is_empty():
		var cd := _queued_chest_data.duplicate(true)
		_queued_chest_data = {}
		_present_chest_modal(cd)
	if not _queued_growth_data.is_empty():
		var gd := _queued_growth_data.duplicate(true)
		_queued_growth_data = {}
		_present_growth_modal(int(gd["lvl"]), int(gd["stage"]), int(gd["loc"]))


func _on_chest_discovered(chest_data: Dictionary) -> void:
	if GameState._headless_test_mode:
		return
	if _battle_arena.visible:
		_queued_chest_data = chest_data.duplicate(true)
	else:
		_present_chest_modal(chest_data)


func _present_chest_modal(chest_data: Dictionary) -> void:
	_active_modal_chest_uid = String(chest_data["uid"])
	_chest_modal_lbl.text = "A sealed %s relic chest (Tier %d) appeared!\nUnlocking costs 4 Energy Cells (Current: %d/20)." % [
		String(chest_data["location_name"]), int(chest_data["tier"]), GameState.energy_cells
	]
	_chest_unlock_btn.disabled = GameState.energy_cells < GameData.CHEST_UNLOCK_COST
	_chest_overlay.visible = true


func _on_modal_unlock_chest() -> void:
	var res := GameState.unlock_chest(_active_modal_chest_uid)
	_chest_overlay.visible = false
	if bool(res["ok"]):
		var w: Dictionary = res["weapon"]
		show_toast("Unlocked %s (Power %d)!" % [String(w["name"]), int(w["power"])], "success")
	else:
		show_toast(String(res["reason"]), "warning")
	_refresh_all_game_ui()


func _on_level_up_triggered(new_level: int, new_stage: int, new_location_index: int) -> void:
	if GameState._headless_test_mode:
		return
	if _battle_arena.visible:
		_queued_growth_data = {"lvl": new_level, "stage": new_stage, "loc": new_location_index}
	else:
		_present_growth_modal(new_level, new_stage, new_location_index)


func _present_growth_modal(new_level: int, new_stage: int, new_location_index: int) -> void:
	var ch := GameData.get_character(GameState.selected_character_id)
	var st_info: Dictionary = ch["growth_stages"][clampi(new_stage, 0, 4)]
	var new_loc := GameData.get_location(new_location_index)

	_growth_title_lbl.text = "LEVEL %d — %s!" % [new_level, String(st_info["name"]).to_upper()]
	_growth_sprite.texture = UiTheme.load_svg_texture(UiTheme.get_character_svg_path(GameState.selected_character_id, new_stage))
	_growth_body_lbl.text = "%s evolved!\n• %s\n• Power +3 (now %.2f) | Speed +3 (now %.0f)\n• Slower stamina depletion\n• Next Destination: %s" % [
		String(ch["name"]),
		String(st_info["desc"]),
		GameState.power,
		GameState.speed,
		String(new_loc["name"]) if new_level < 5 else "Meridian Apex Complete!"
	]
	_growth_overlay.visible = true
	_refresh_all_game_ui()


func _open_story_codex() -> void:
	var parts: Array[String] = []
	for ch in GameData.MAIN_STORY_CHAPTERS:
		parts.append("[%s]\n%s" % [String(ch["title"]), String(ch["text"])])
	parts.append("\n[Realms Reached]")
	for i in range(GameState.highest_level_reached):
		if i < GameData.LOCATIONS.size():
			var loc := GameData.get_location(i)
			parts.append("• %s: %s" % [String(loc["name"]), String(loc["story_purpose"])])
	_codex_body_lbl.text = "\n\n".join(parts)
	_codex_overlay.visible = true


func _on_reset_save_requested() -> void:
	GameState.delete_save()
	_refresh_start_screen()
