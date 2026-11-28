extends RefCounted
class_name UiTheme
## Hand-painted "Enchanted Wilds" palette, card/button styles, and raster/vector asset loaders
## matching the Trailbound Visual Concept Board.

# Forest Emerald, Warm Parchment, Antique Gold & Walnut Wood Palette
const BG_DEEP := Color("#102721")          # Deep forest backdrop
const BG_HUD := Color("#16372e")           # HUD forest emerald panel
const BG_NAV_WOOD := Color("#3a2518")      # Warm walnut bottom navigation bar
const BG_CARD := Color("#f3ebd4")          # Warm parchment card
const BG_CARD_ALT := Color("#e8dcbb")      # Slightly richer parchment inset
const BG_CARD_DARK := Color("#193b32")     # Dark emerald showcase card (Title / Arena / HUD)

const BORDER_SUBTLE := Color("#b79352")    # Warm antique bronze-gold border
const BORDER_DARK := Color("#235042")      # Deep forest trim

const TEXT_PRIMARY := Color("#1d362c")     # Dark forest ink (high contrast on parchment)
const TEXT_MUTED := Color("#5b533f")       # Warm moss-brown secondary ink
const TEXT_LIGHT := Color("#fdf6e3")       # Warm cream text on dark emerald / walnut UI

const ACCENT_CYAN := Color("#2e7d5b")      # Enchanted forest green accent
const ACCENT_EMERALD := Color("#247a4f")   # Leaf emerald
const ACCENT_AMBER := Color("#d48a1f")     # Warm sunlit amber/gold
const ACCENT_GOLD := Color("#f4c24d")      # Bright golden highlight (for dark panels)
const ACCENT_CORAL := Color("#b83b3b")     # Crimson berry danger
const ACCENT_VIOLET := Color("#5a5096")    # Arcane plum/violet (XP & relics)
const ACCENT_SKY := Color("#5090d3")       # Crystal sky blue (stamina / frost)


static func make_panel_style(bg: Color = BG_CARD, border: Color = BORDER_SUBTLE, radius: int = 16, border_w: int = 2, pad: int = 14) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	sb.shadow_color = Color(0.04, 0.08, 0.06, 0.32)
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


static func style_button(btn: Button, base_color: Color, text_color: Color = TEXT_LIGHT, radius: int = 12) -> void:
	btn.add_theme_color_override("font_color", text_color)
	btn.add_theme_color_override("font_hover_color", text_color)
	btn.add_theme_color_override("font_pressed_color", text_color)
	btn.add_theme_color_override("font_disabled_color", Color("#9ca3af"))
	btn.add_theme_stylebox_override("normal", make_button_style(base_color, Color("#d4a656"), radius))
	btn.add_theme_stylebox_override("hover", make_button_style(base_color.lightened(0.08), Color("#f4c24d"), radius))
	btn.add_theme_stylebox_override("pressed", make_button_style(base_color.darkened(0.14), Color("#b7843d"), radius))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color("#4b5563"), Color("#6b7280"), radius))


static func style_progress_bar(bar: ProgressBar, fill_color: Color, bg_color: Color = Color("#122620"), radius: int = 8) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_color
	bg.set_corner_radius_all(radius)
	bg.border_color = Color("#b79352")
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
		var is_light := color.get_luminance() > 0.45
		lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.06, 0.65) if is_light else Color(1, 0.98, 0.92, 0.5))
		lbl.add_theme_constant_override("outline_size", 2)
	if wrap:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return lbl


static func make_card(bg: Color = BG_CARD, border: Color = BORDER_SUBTLE, pad: int = 14) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", make_panel_style(bg, border, 16, 2, pad))
	return panel


static func load_texture_safe(path: String) -> Texture2D:
	if path != "" and ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


static func load_svg_texture(path: String) -> Texture2D:
	return load_texture_safe(path)


static func get_character_svg_path(char_id: String, stage: int) -> String:
	var s := clampi(stage, 0, 4)
	var png_path := "res://assets/art/characters/%s_stage_%d.png" % [char_id, s]
	if ResourceLoader.exists(png_path):
		return png_path
	return "res://assets/svg/characters/%s_stage_%d.svg" % [char_id, s]


static func get_enemy_svg_path(sprite_id: String) -> String:
	var png_path := "res://assets/art/enemies/%s.png" % sprite_id
	if ResourceLoader.exists(png_path):
		return png_path
	return "res://assets/svg/enemies/%s.svg" % sprite_id


static func get_weapon_svg_path(weapon_id: String) -> String:
	var w := GameData.get_weapon(weapon_id)
	var sp := String(w.get("sprite_id", weapon_id))
	var png_path := "res://assets/art/weapons/%s.png" % sp
	if ResourceLoader.exists(png_path):
		return png_path
	return "res://assets/svg/weapons/%s.svg" % weapon_id


static func get_obstacle_texture(sprite_id: String) -> Texture2D:
	return load_texture_safe("res://assets/art/obstacles/%s.png" % sprite_id)


static func get_biome_bg_texture(loc_index: int) -> Texture2D:
	var loc := GameData.get_location(loc_index)
	return load_texture_safe(String(loc.get("bg_path", "")))


static func get_energy_cell_texture() -> Texture2D:
	var p := "res://assets/art/ui/energy_cell.png"
	return load_texture_safe(p if ResourceLoader.exists(p) else "res://assets/svg/ui/energy_cell.svg")


static func get_chest_texture(unlocked: bool) -> Texture2D:
	if unlocked:
		var p := "res://assets/art/ui/chest_normal.png"
		return load_texture_safe(p if ResourceLoader.exists(p) else "res://assets/svg/ui/chest_unlocked.svg")
	var lp := "res://assets/art/ui/chest_locked.png"
	return load_texture_safe(lp if ResourceLoader.exists(lp) else "res://assets/svg/ui/chest_locked.svg")


static func get_companion_owl_texture() -> Texture2D:
	return load_texture_safe("res://assets/art/ui/moss_owl.png")
