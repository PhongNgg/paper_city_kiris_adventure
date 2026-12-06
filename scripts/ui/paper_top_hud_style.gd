class_name PaperTopHudStyle
extends RefCounted

const UI_DIR: String = "res://assets/textures/ui_paper/"

const INK: Color = Color(0.17, 0.07, 0.03, 1.0)
const CREAM_TEXT: Color = Color(1.0, 0.96, 0.86, 1.0)
const GOLD_TEXT: Color = Color(1.0, 0.91, 0.52, 1.0)
const SKY_TEXT: Color = Color(0.76, 0.96, 1.0, 1.0)
const JADE_TEXT: Color = Color(0.68, 1.0, 0.84, 1.0)
const HP_TEXT: Color = Color(1.0, 0.92, 0.86, 1.0)

static var _tex_cache: Dictionary = {}


static func load_tex(fname: String) -> Texture2D:
	if fname.is_empty():
		return null
	if _tex_cache.has(fname):
		return _tex_cache[fname] as Texture2D
	var p := UI_DIR + fname
	if ResourceLoader.exists(p):
		var tex := load(p) as Texture2D
		_tex_cache[fname] = tex
		return tex
	return null


static func make_9slice(
	fname: String,
	ml: float,
	mr: float,
	mt: float,
	mb: float,
	pad_l: float,
	pad_r: float,
	pad_t: float,
	pad_b: float,
	modulate: Color = Color.WHITE
) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	var tex := load_tex(fname)
	if tex != null:
		sb.texture = tex
	sb.texture_margin_left = ml
	sb.texture_margin_right = mr
	sb.texture_margin_top = mt
	sb.texture_margin_bottom = mb
	sb.content_margin_left = pad_l
	sb.content_margin_right = pad_r
	sb.content_margin_top = pad_t
	sb.content_margin_bottom = pad_b
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.modulate_color = modulate
	return sb


static func style_top_bar_panel(panel: PanelContainer, pad_x: float = 0.0, pad_y: float = 0.0) -> void:
	if panel == null:
		return
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	panel.add_theme_stylebox_override("panel", sb)


static func style_cream_badge(panel: PanelContainer, pad_x: float = 15.0, pad_y: float = 7.0) -> void:
	if panel == null:
		return
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override(
		"panel",
		make_9slice("tophud_pill_cream_9slice.png", 14.0, 14.0, 12.0, 14.0, pad_x - 1.0, pad_x, pad_y, pad_y + 2.0)
	)


static func style_dark_pill(panel: PanelContainer, pad_x: float = 14.0, pad_y: float = 6.0) -> void:
	if panel == null:
		return
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override(
		"panel",
		make_9slice("tophud_pill_dark_9slice.png", 14.0, 14.0, 12.0, 14.0, pad_x - 1.0, pad_x + 1.0, pad_y, pad_y + 2.0)
	)


static func style_button(btn: Button, variant: String = "cream", font_size: int = 14) -> void:
	if btn == null:
		return
	btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, 38.0)
	btn.add_theme_font_size_override("font_size", font_size)
	if variant == "red":
		var n := make_9slice("tophud_btn_red_9slice.png", 14.0, 14.0, 12.0, 14.0, 15.0, 15.0, 7.0, 9.0)
		var h := make_9slice("tophud_btn_red_9slice.png", 14.0, 14.0, 12.0, 14.0, 15.0, 15.0, 7.0, 9.0, Color(1.12, 1.08, 1.05, 1.0))
		var p := make_9slice("tophud_btn_red_9slice.png", 14.0, 14.0, 12.0, 14.0, 15.0, 15.0, 8.0, 8.0, Color(0.84, 0.80, 0.78, 1.0))
		var d := make_9slice("tophud_btn_red_9slice.png", 14.0, 14.0, 12.0, 14.0, 15.0, 15.0, 7.0, 9.0, Color(0.65, 0.60, 0.58, 0.85))
		btn.add_theme_stylebox_override("normal", n)
		btn.add_theme_stylebox_override("hover", h)
		btn.add_theme_stylebox_override("focus", h)
		btn.add_theme_stylebox_override("pressed", p)
		btn.add_theme_stylebox_override("disabled", d)
		btn.add_theme_color_override("font_color", CREAM_TEXT)
		btn.add_theme_color_override("font_hover_color", CREAM_TEXT)
		btn.add_theme_color_override("font_focus_color", CREAM_TEXT)
		btn.add_theme_color_override("font_pressed_color", CREAM_TEXT)
		btn.add_theme_color_override("font_disabled_color", Color(0.86, 0.78, 0.68, 0.75))
		btn.add_theme_color_override("font_outline_color", INK)
		btn.add_theme_constant_override("outline_size", 3)
	else:
		var n := make_9slice("tophud_btn_cream_9slice.png", 14.0, 14.0, 12.0, 14.0, 15.0, 15.0, 7.0, 9.0)
		var h := make_9slice("tophud_btn_cream_hover_9slice.png", 14.0, 14.0, 12.0, 14.0, 15.0, 15.0, 7.0, 9.0)
		var p := make_9slice("tophud_btn_cream_pressed_9slice.png", 14.0, 14.0, 12.0, 14.0, 15.0, 15.0, 8.0, 8.0)
		var d := make_9slice("tophud_btn_cream_9slice.png", 14.0, 14.0, 12.0, 14.0, 15.0, 15.0, 7.0, 9.0, Color(0.68, 0.62, 0.54, 0.85))
		btn.add_theme_stylebox_override("normal", n)
		btn.add_theme_stylebox_override("hover", h)
		btn.add_theme_stylebox_override("focus", h)
		btn.add_theme_stylebox_override("pressed", p)
		btn.add_theme_stylebox_override("disabled", d)
		btn.add_theme_color_override("font_color", INK)
		btn.add_theme_color_override("font_hover_color", INK)
		btn.add_theme_color_override("font_focus_color", INK)
		btn.add_theme_color_override("font_pressed_color", INK)
		btn.add_theme_color_override("font_disabled_color", Color(0.28, 0.16, 0.10, 0.65))
		btn.add_theme_constant_override("outline_size", 0)


static func style_label(lbl: Label, font_size: int, font_col: Color, outline_col: Color = INK, outline_sz: int = 3) -> void:
	if lbl == null:
		return
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", font_col)
	lbl.add_theme_color_override("font_outline_color", outline_col)
	lbl.add_theme_constant_override("outline_size", outline_sz)
	if outline_sz > 0:
		lbl.add_theme_color_override("font_shadow_color", Color(0.11, 0.04, 0.02, 0.78))
		lbl.add_theme_constant_override("shadow_offset_x", 0)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
		lbl.add_theme_constant_override("shadow_outline_size", 2)


static func build_stat_pill(
	icon_file: String,
	_accent_col: Color,
	font_col: Color,
	existing_label: Label = null,
	font_size: int = 17
) -> Dictionary:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var empty_sb := StyleBoxEmpty.new()
	empty_sb.content_margin_left = 4.0
	empty_sb.content_margin_right = 4.0
	empty_sb.content_margin_top = 2.0
	empty_sb.content_margin_bottom = 2.0
	pill.add_theme_stylebox_override("panel", empty_sb)

	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 6)
	pill.add_child(hb)

	if not icon_file.is_empty():
		var ic := TextureRect.new()
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.custom_minimum_size = Vector2(26, 26)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = load_tex(icon_file)
		hb.add_child(ic)

	var lbl: Label = existing_label
	if lbl == null:
		lbl = Label.new()
	elif lbl.get_parent() != null:
		lbl.get_parent().remove_child(lbl)
	style_label(lbl, font_size, font_col, INK, 5)
	hb.add_child(lbl)

	return {"panel": pill, "label": lbl, "hbox": hb}


static func make_step_pip(color: Color, width: float = 16.0, height: float = 10.0) -> PanelContainer:
	var pip := PanelContainer.new()
	pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pip.custom_minimum_size = Vector2(width, height)
	pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.border_color = INK
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(5)
	pip.add_theme_stylebox_override("panel", sb)
	return pip
