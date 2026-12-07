class_name PaperTopHudStyle
extends RefCounted

const UI_DIR: String = "res://assets/textures/ui/"

const INK: Color = Color(0.17, 0.07, 0.03, 1.0)
const CREAM_TEXT: Color = Color(1.0, 0.96, 0.86, 1.0)
const GOLD_TEXT: Color = Color(1.0, 0.91, 0.52, 1.0)
const SKY_TEXT: Color = Color(0.76, 0.96, 1.0, 1.0)
const JADE_TEXT: Color = Color(0.68, 1.0, 0.84, 1.0)

static var _tex_cache: Dictionary = {}
static var _img_cache: Dictionary = {}
static var _stylebox_cache: Dictionary = {}


static func clear_cache() -> void:
	_tex_cache.clear()
	_img_cache.clear()
	_stylebox_cache.clear()


static func load_tex(rel_path: String) -> Texture2D:
	if rel_path.is_empty():
		return null
	if _tex_cache.has(rel_path):
		return _tex_cache[rel_path] as Texture2D
	var full_path := rel_path if rel_path.begins_with("res://") else (UI_DIR + rel_path)
	if ResourceLoader.exists(full_path):
		var tex := load(full_path) as Texture2D
		_tex_cache[rel_path] = tex
		return tex
	return null


static func get_raw_image(rel_path: String) -> Image:
	if _img_cache.has(rel_path):
		return _img_cache[rel_path] as Image
	var base := load_tex(rel_path)
	if base == null:
		return null
	var img := base.get_image()
	if img == null:
		return null
	if img.is_compressed():
		img = img.duplicate() as Image
		img.decompress()
	_img_cache[rel_path] = img
	return img


static func load_scaled(rel_path: String, scale_factor: float = 1.0) -> Texture2D:
	if is_equal_approx(scale_factor, 1.0) or scale_factor <= 0.0:
		return load_tex(rel_path)
	var key := "%s@%.3f" % [rel_path, scale_factor]
	if _tex_cache.has(key):
		return _tex_cache[key] as Texture2D
	var img := get_raw_image(rel_path)
	if img == null:
		return load_tex(rel_path)
	var copy := img.duplicate() as Image
	var tw := maxi(8, int(round(float(copy.get_width()) * scale_factor)))
	var th := maxi(8, int(round(float(copy.get_height()) * scale_factor)))
	copy.resize(tw, th, Image.INTERPOLATE_BILINEAR)
	var out := ImageTexture.create_from_image(copy)
	_tex_cache[key] = out
	return out


static func load_cropped(cache_key: String, rel_path: String, region: Rect2i, scale_factor: float = 1.0) -> Texture2D:
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key] as Texture2D
	var img := get_raw_image(rel_path)
	if img == null:
		return load_tex(rel_path)
	var safe_reg := region.intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	if safe_reg.size.x <= 0 or safe_reg.size.y <= 0:
		return load_tex(rel_path)
	var cropped := img.get_region(safe_reg)
	if scale_factor > 0.0 and not is_equal_approx(scale_factor, 1.0):
		var tw := maxi(8, int(round(float(cropped.get_width()) * scale_factor)))
		var th := maxi(8, int(round(float(cropped.get_height()) * scale_factor)))
		cropped.resize(tw, th, Image.INTERPOLATE_BILINEAR)
	var out := ImageTexture.create_from_image(cropped)
	_tex_cache[cache_key] = out
	return out


static func load_symmetric(
	cache_key: String,
	rel_path: String,
	left_w: int,
	right_mirror_w: int,
	src_x: int,
	src_y: int,
	src_h: int,
	scale_factor: float = 1.0
) -> Texture2D:
	if _tex_cache.has(cache_key):
		return _tex_cache[cache_key] as Texture2D
	var img := get_raw_image(rel_path)
	if img == null:
		return load_tex(rel_path)
	var total_w := left_w + right_mirror_w
	var out_img := Image.create(total_w, src_h, false, img.get_format())
	out_img.blit_rect(img, Rect2i(src_x, src_y, left_w, src_h), Vector2i(0, 0))
	var right_part := img.get_region(Rect2i(src_x, src_y, right_mirror_w, src_h))
	right_part.flip_x()
	out_img.blit_rect(right_part, Rect2i(0, 0, right_mirror_w, src_h), Vector2i(left_w, 0))
	if scale_factor > 0.0 and not is_equal_approx(scale_factor, 1.0):
		var tw := maxi(8, int(round(float(out_img.get_width()) * scale_factor)))
		var th := maxi(8, int(round(float(out_img.get_height()) * scale_factor)))
		out_img.resize(tw, th, Image.INTERPOLATE_BILINEAR)
	var out := ImageTexture.create_from_image(out_img)
	_tex_cache[cache_key] = out
	return out


static func make_9slice_from_tex(
	tex: Texture2D,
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
	var sb_key := "9s:%d:%.1f:%.1f:%.1f:%.1f:%.1f:%.1f:%.1f:%.1f:%d" % [
		tex.get_instance_id() if tex != null else 0,
		ml, mr, mt, mb, pad_l, pad_r, pad_t, pad_b, modulate.to_rgba32()
	]
	if _stylebox_cache.has(sb_key):
		return _stylebox_cache[sb_key] as StyleBoxTexture
	var sb := StyleBoxTexture.new()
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
	_stylebox_cache[sb_key] = sb
	return sb


static func make_empty_stylebox(pad_l: float = 0.0, pad_r: float = 0.0, pad_t: float = 0.0, pad_b: float = 0.0) -> StyleBoxEmpty:
	var key := "emp:%.1f:%.1f:%.1f:%.1f" % [pad_l, pad_r, pad_t, pad_b]
	if _stylebox_cache.has(key):
		return _stylebox_cache[key] as StyleBoxEmpty
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = pad_l
	sb.content_margin_right = pad_r
	sb.content_margin_top = pad_t
	sb.content_margin_bottom = pad_b
	_stylebox_cache[key] = sb
	return sb


static func make_9slice(
	rel_path: String,
	ml: float,
	mr: float,
	mt: float,
	mb: float,
	pad_l: float,
	pad_r: float,
	pad_t: float,
	pad_b: float,
	modulate: Color = Color.WHITE,
	scale_factor: float = 1.0
) -> StyleBoxTexture:
	var tex := load_scaled(rel_path, scale_factor)
	return make_9slice_from_tex(tex, ml, mr, mt, mb, pad_l, pad_r, pad_t, pad_b, modulate)


static func style_top_bar_panel(panel: PanelContainer, pad_x: float = 0.0, pad_y: float = 0.0) -> void:
	if panel == null:
		return
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", make_empty_stylebox(pad_x, pad_x, pad_y, pad_y))


static func style_popup_frame(
	panel: PanelContainer,
	variant: String = "pause",
	pad_x: float = 24.0,
	pad_y: float = 22.0
) -> void:
	if panel == null:
		return
	match variant:
		"defeat":
			panel.add_theme_stylebox_override(
				"panel",
				make_9slice("popups/popup_defeat_frame.png", 34.0, 34.0, 34.0, 36.0, pad_x, pad_x, pad_y, pad_y, Color.WHITE, 0.58)
			)
		"dialogue":
			# Giữ nguyên nếp gấp góc bên phải của popup_dialogue_box.png (mr=46, pad_r rộng hơn)
			panel.add_theme_stylebox_override(
				"panel",
				make_9slice("popups/popup_dialogue_box.png", 20.0, 46.0, 20.0, 22.0, pad_x, pad_x + 26.0, pad_y, pad_y + 2.0, Color.WHITE, 0.54)
			)
		"tooltip":
			var tip_sym := load_symmetric("tooltip_sym", "popups/popup_tooltip_bubble.png", 116, 115, 8, 8, 211, 0.52)
			panel.add_theme_stylebox_override(
				"panel",
				make_9slice_from_tex(tip_sym, 18.0, 18.0, 16.0, 34.0, pad_x, pad_x, pad_y, pad_y + 18.0)
			)
		"reward_ribbon":
			panel.add_theme_stylebox_override(
				"panel",
				make_9slice("popups/popup_reward_ribbon.png", 38.0, 38.0, 14.0, 28.0, pad_x, pad_x, pad_y, pad_y + 10.0, Color.WHITE, 0.56)
			)
		_:
			panel.add_theme_stylebox_override(
				"panel",
				make_9slice("popups/popup_pause_frame.png", 30.0, 30.0, 30.0, 32.0, pad_x, pad_x, pad_y, pad_y, Color.WHITE, 0.50)
			)


static func style_cream_badge(panel: PanelContainer, pad_x: float = 15.0, pad_y: float = 7.0) -> void:
	if panel == null:
		return
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override(
		"panel",
		make_9slice("forge_kit/ui_board_cream.png", 14.0, 14.0, 12.0, 13.0, pad_x, pad_x, pad_y, pad_y + 1.0, Color.WHITE, 0.24)
	)


static func style_dark_pill(panel: PanelContainer, pad_x: float = 14.0, pad_y: float = 6.0) -> void:
	if panel == null:
		return
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override(
		"panel",
		make_9slice("forge_kit/ui_btn_price_pill.png", 12.0, 12.0, 10.0, 13.0, pad_x, pad_x, pad_y, pad_y + 2.0, Color(0.76, 0.72, 0.68, 0.96), 0.34)
	)


static func style_gold_badge(panel: PanelContainer, pad_x: float = 16.0, pad_y: float = 6.0) -> void:
	if panel == null:
		return
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override(
		"panel",
		make_9slice("buttons/btn_gold_special.png", 16.0, 16.0, 13.0, 16.0, pad_x, pad_x, pad_y, pad_y + 2.0, Color.WHITE, 0.24)
	)


static func get_touch_scale(viewport_node: Node) -> float:
	if viewport_node == null or not viewport_node.is_inside_tree():
		return 1.0
	var v := viewport_node.get_viewport()
	if v == null:
		return 1.0
	var vp := v.get_visible_rect().size
	var base := clampf(vp.y / 720.0, 0.90, 1.25)
	var dpi := DisplayServer.screen_get_dpi()
	if OS.has_feature("mobile") or dpi >= 280:
		base *= (1.12 if dpi >= 380 else 1.06)
	return clampf(base, 0.95, 1.28)


static func apply_safe_area(
	margin: MarginContainer,
	base_left: int = 24,
	base_top: int = 18,
	base_right: int = 24,
	base_bottom: int = 18,
	wide_extra_ratio: float = 0.0
) -> void:
	if margin == null:
		return
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win: Vector2i = DisplayServer.window_get_size()
	var vp_size := margin.get_viewport_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		vp_size = Vector2(1280.0, 720.0)
	var sx := vp_size.x / float(maxi(1, win.x))
	var sy := vp_size.y / float(maxi(1, win.y))
	var safe_left := int(round(float(maxi(0, safe.position.x)) * sx))
	var safe_top := int(round(float(maxi(0, safe.position.y)) * sy))
	var safe_right := int(round(float(maxi(0, win.x - safe.end.x)) * sx))
	var safe_bottom := int(round(float(maxi(0, win.y - safe.end.y)) * sy))
	var extra_wide := int(clampf((vp_size.x - 1280.0) * wide_extra_ratio, 0.0, 96.0))

	margin.add_theme_constant_override("margin_left", maxi(base_left, safe_left) + extra_wide)
	margin.add_theme_constant_override("margin_top", maxi(base_top, safe_top))
	margin.add_theme_constant_override("margin_right", maxi(base_right, safe_right) + extra_wide)
	margin.add_theme_constant_override("margin_bottom", maxi(base_bottom, safe_bottom))


static func style_button(btn: Button, variant: String = "blue", font_size: int = 18) -> void:
	if btn == null:
		return
	btn.custom_minimum_size.y = maxf(btn.custom_minimum_size.y, 48.0)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_constant_override("h_separation", 8)

	var tex_path := "buttons/btn_blue_secondary.png"
	match variant:
		"green", "primary":
			tex_path = "buttons/btn_green_primary.png"
		"red", "danger":
			tex_path = "buttons/btn_red_danger.png"
		"gold", "special":
			tex_path = "buttons/btn_gold_special.png"
		_:
			tex_path = "buttons/btn_blue_secondary.png"

	var n := make_9slice(tex_path, 18.0, 18.0, 15.0, 19.0, 18.0, 18.0, 8.0, 11.0, Color.WHITE, 0.28)
	var h := make_9slice(tex_path, 18.0, 18.0, 15.0, 19.0, 18.0, 18.0, 8.0, 11.0, Color(1.09, 1.07, 1.04, 1.0), 0.28)
	var p := make_9slice(tex_path, 18.0, 18.0, 15.0, 19.0, 18.0, 18.0, 10.0, 9.0, Color(0.84, 0.81, 0.78, 1.0), 0.28)
	var d := make_9slice(tex_path, 18.0, 18.0, 15.0, 19.0, 18.0, 18.0, 8.0, 11.0, Color(0.65, 0.62, 0.58, 0.82), 0.28)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("focus", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_color_override("font_color", CREAM_TEXT)
	btn.add_theme_color_override("font_hover_color", CREAM_TEXT)
	btn.add_theme_color_override("font_focus_color", CREAM_TEXT)
	btn.add_theme_color_override("font_pressed_color", CREAM_TEXT)
	btn.add_theme_color_override("font_disabled_color", Color(0.86, 0.80, 0.72, 0.72))
	btn.add_theme_color_override("font_outline_color", INK)
	btn.add_theme_constant_override("outline_size", 3)


static func bind_tex_btn_feedback(tb: TextureButton) -> void:
	if tb == null:
		return
	tb.mouse_entered.connect(func():
		if not tb.disabled:
			tb.modulate = Color(1.08, 1.05, 1.02, 1.0)
	)
	tb.mouse_exited.connect(func():
		tb.modulate = Color(0.72, 0.68, 0.64, 0.62) if tb.disabled else Color.WHITE
	)
	tb.button_down.connect(func():
		if not tb.disabled:
			tb.modulate = Color(0.84, 0.80, 0.76, 1.0)
	)
	tb.button_up.connect(func():
		tb.modulate = Color(0.72, 0.68, 0.64, 0.62) if tb.disabled else Color.WHITE
	)


static func make_icon_button(rel_path: String, min_size: Vector2 = Vector2(48, 48)) -> TextureButton:
	var tb := TextureButton.new()
	tb.custom_minimum_size = min_size
	tb.ignore_texture_size = true
	tb.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	tb.texture_normal = load_tex(rel_path)
	bind_tex_btn_feedback(tb)
	return tb


static func style_volume_slider(slider: HSlider) -> void:
	if slider == null:
		return
	var track_tex := load_symmetric("slider_track_sym", "buttons/ui_slider_track_knob.png", 124, 124, 8, 22, 88, 0.34)
	var knob_tex := load_cropped("slider_knob_gold", "buttons/ui_slider_track_knob.png", Rect2i(140, 8, 48, 115), 0.36)
	var fill_tex := load_scaled("hud/hud_hp_fill_green.png", 0.20)
	var track_sb := make_9slice_from_tex(track_tex, 12.0, 12.0, 8.0, 8.0, 6.0, 6.0, 8.0, 8.0)
	var fill_sb := make_9slice_from_tex(fill_tex, 8.0, 8.0, 5.0, 5.0, 0.0, 0.0, 0.0, 0.0)
	slider.add_theme_stylebox_override("slider", track_sb)
	slider.add_theme_stylebox_override("grabber_area", fill_sb)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_sb)
	if knob_tex:
		slider.add_theme_icon_override("grabber", knob_tex)
		slider.add_theme_icon_override("grabber_highlight", knob_tex)


static func build_hp_bar(
	min_width: float = 200.0,
	height: float = 40.0,
	use_red_fill: bool = false,
	font_size: int = 16
) -> Dictionary:
	var sc := clampf(height / 174.0, 0.18, 0.36)
	var frame_sb := make_9slice(
		"hud/hud_hp_bar_frame.png",
		43.0 * sc,
		40.0 * sc,
		46.0 * sc,
		56.0 * sc,
		43.0 * sc,
		40.0 * sc,
		46.0 * sc,
		56.0 * sc,
		Color.WHITE,
		sc
	)
	var wrap := PanelContainer.new()
	wrap.custom_minimum_size = Vector2(min_width, height)
	wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_theme_stylebox_override("panel", frame_sb)

	var bar := ProgressBar.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", make_empty_stylebox())
	set_hp_bar_fill(bar, use_red_fill)
	wrap.add_child(bar)

	var lbl := Label.new()
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	style_label(lbl, font_size, CREAM_TEXT, INK, 3)
	bar.add_child(lbl)

	return {"panel": wrap, "bar": bar, "label": lbl}


static func set_hp_bar_fill(bar: ProgressBar, use_red_fill: bool) -> void:
	if bar == null:
		return
	var fill_path := "hud/hud_hp_fill_red.png" if use_red_fill else "hud/hud_hp_fill_green.png"
	var fill_sb := make_9slice(fill_path, 8.0, 8.0, 4.0, 5.0, 0.0, 0.0, 0.0, 0.0, Color.WHITE, 0.22)
	bar.add_theme_stylebox_override("fill", fill_sb)


static func build_framed_portrait(box_size: Vector2 = Vector2(68, 70)) -> Dictionary:
	var root := Control.new()
	root.custom_minimum_size = box_size
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg := ColorRect.new()
	bg.anchor_left = 0.15
	bg.anchor_top = 0.16
	bg.anchor_right = 0.85
	bg.anchor_bottom = 0.84
	bg.color = Color(0.95, 0.89, 0.76, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)

	var portrait := TextureRect.new()
	portrait.anchor_left = 0.20
	portrait.anchor_top = 0.21
	portrait.anchor_right = 0.80
	portrait.anchor_bottom = 0.79
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(portrait)

	var frame := TextureRect.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.texture = load_tex("popups/popup_portrait_frame.png")
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(frame)

	return {"root": root, "portrait": portrait, "frame": frame}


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
	font_col: Color,
	existing_label: Label = null,
	font_size: int = 22
) -> Dictionary:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", make_empty_stylebox(4.0, 4.0, 2.0, 2.0))

	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 6)
	pill.add_child(hb)

	if not icon_file.is_empty():
		var ic := TextureRect.new()
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.custom_minimum_size = Vector2(30, 30)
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
