extends RefCounted
class_name UiTheme
## Shared modern 2D non-pixel-art styling helpers for Trailbound's mobile-first UI.

const BG_DEEP := Color("#0b1120")
const BG_CARD := Color("#131c31")
const BG_CARD_ALT := Color("#1a2642")
const BORDER_SUBTLE := Color("#2a3b5f")
const TEXT_PRIMARY := Color("#f8fafc")
const TEXT_MUTED := Color("#94a3b8")
const ACCENT_CYAN := Color("#22d3ee")
const ACCENT_EMERALD := Color("#34d399")
const ACCENT_AMBER := Color("#fbbf24")
const ACCENT_CORAL := Color("#fb7185")
const ACCENT_VIOLET := Color("#a855f7")


static func make_panel_style(bg: Color = BG_CARD, border: Color = BORDER_SUBTLE, radius: int = 16, border_w: int = 2, pad: int = 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	sb.shadow_color = Color(0, 0, 0, 0.28)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb


static func make_button_style(fill: Color, border: Color, radius: int = 12, pad_v: int = 10, pad_h: int = 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	return sb


static func style_button(btn: Button, base_color: Color, text_color: Color = TEXT_PRIMARY, radius: int = 12) -> void:
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", text_color)
	btn.add_theme_color_override("font_pressed_color", text_color)
	btn.add_theme_color_override("font_disabled_color", Color("#64748b"))
	btn.add_theme_stylebox_override("normal", make_button_style(base_color, base_color.lightened(0.25), radius))
	btn.add_theme_stylebox_override("hover", make_button_style(base_color.lightened(0.1), base_color.lightened(0.35), radius))
	btn.add_theme_stylebox_override("pressed", make_button_style(base_color.darkened(0.15), base_color.lightened(0.2), radius))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color("#1e293b"), Color("#334155"), radius))


static func style_progress_bar(bar: ProgressBar, fill_color: Color, bg_color: Color = Color("#0f172a"), radius: int = 8) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_color
	bg.set_corner_radius_all(radius)
	bg.border_color = Color("#334155")
	bg.set_border_width_all(1)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(radius)

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)


static func make_label(text: String, size: int = 16, color: Color = TEXT_PRIMARY, bold: bool = false, wrap: bool = true) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	if bold:
		lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.35))
		lbl.add_theme_constant_override("outline_size", 2)
	if wrap:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return lbl


static func make_card(bg: Color = BG_CARD, border: Color = BORDER_SUBTLE, pad: int = 14) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", make_panel_style(bg, border, 16, 2, pad))
	return panel


static func load_svg_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


static func get_character_svg_path(char_id: String, stage: int) -> String:
	return "res://assets/svg/characters/%s_stage_%d.svg" % [char_id, clampi(stage, 0, 4)]


static func get_enemy_svg_path(sprite_id: String) -> String:
	return "res://assets/svg/enemies/%s.svg" % sprite_id


static func get_weapon_svg_path(weapon_id: String) -> String:
	return "res://assets/svg/weapons/%s.svg" % weapon_id
