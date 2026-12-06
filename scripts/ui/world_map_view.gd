class_name WorldMapView
extends Control

const MAP_TEX_PATH: String = "res://assets/textures/ui_paper/world_map_5_chapters_fhd.png"
const FOG_SHADER_PATH: String = "res://assets/shaders/world_map_fog.gdshader"

const CHAPTER_ANCHORS: Array[Vector2] = [
	Vector2(0.12, 0.62),
	Vector2(0.31, 0.46),
	Vector2(0.50, 0.60),
	Vector2(0.70, 0.42),
	Vector2(0.88, 0.52)
]

const CHAPTER_SHORT_NAMES: Array[String] = [
	"Ch.1 · Công Viên",
	"Ch.2 · Phố Cổ",
	"Ch.3 · Đầm Mực",
	"Ch.4 · Cầu Đêm",
	"Ch.5 · Tháp Giấy"
]

var _map_tex_rect: TextureRect = null
var _shader_mat: ShaderMaterial = null
var _path_drawer: Control = null
var _landmarks_layer: Control = null
var _kiri_marker: TextureRect = null
var _kiri_shadow: Panel = null
var _sparkles: CPUParticles2D = null
var _chapter_badges: Array[PanelContainer] = []

var _idle_frames: Array[Texture2D] = []
var _run_frames: Array[Texture2D] = []
var _anim_timer: float = 0.0
var _is_walking: bool = false
var _current_uv: Vector2 = CHAPTER_ANCHORS[0]
var _highest_completed: int = 0
var _unlocked_lvl: int = 1
var _advance_tween: Tween = null


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_layers()
	_load_kiri_frames()
	resized.connect(_layout_markers)
	call_deferred("_layout_markers")


func _build_layers() -> void:
	_map_tex_rect = TextureRect.new()
	_map_tex_rect.name = "MapTexture"
	_map_tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_map_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(MAP_TEX_PATH):
		_map_tex_rect.texture = load(MAP_TEX_PATH) as Texture2D

	if ResourceLoader.exists(FOG_SHADER_PATH):
		_shader_mat = ShaderMaterial.new()
		_shader_mat.shader = load(FOG_SHADER_PATH) as Shader
		_shader_mat.set_shader_parameter("reveal_x", 0.22)
		_shader_mat.set_shader_parameter("feather", 0.14)
		_shader_mat.set_shader_parameter("dark_amount", 0.68)
		_shader_mat.set_shader_parameter("edge_glow", 0.55)
		_map_tex_rect.material = _shader_mat
	add_child(_map_tex_rect)

	_path_drawer = Control.new()
	_path_drawer.name = "PathDrawer"
	_path_drawer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_path_drawer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path_drawer.draw.connect(_on_path_draw)
	add_child(_path_drawer)

	_landmarks_layer = Control.new()
	_landmarks_layer.name = "LandmarksLayer"
	_landmarks_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_landmarks_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_landmarks_layer)

	_chapter_badges.clear()
	for i in range(5):
		var badge := PanelContainer.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		PaperTopHudStyle.style_dark_pill(badge, 10.0, 4.0)
		var hb := HBoxContainer.new()
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 4)
		badge.add_child(hb)

		var lbl := Label.new()
		lbl.name = "Lbl"
		lbl.text = CHAPTER_SHORT_NAMES[i]
		PaperTopHudStyle.style_label(lbl, 12, PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 2)
		hb.add_child(lbl)

		_landmarks_layer.add_child(badge)
		_chapter_badges.append(badge)

	_kiri_shadow = Panel.new()
	_kiri_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kiri_shadow.size = Vector2(54, 14)
	var sh_sb := StyleBoxFlat.new()
	sh_sb.bg_color = Color(0.08, 0.03, 0.01, 0.55)
	sh_sb.set_corner_radius_all(8)
	_kiri_shadow.add_theme_stylebox_override("panel", sh_sb)
	add_child(_kiri_shadow)

	_sparkles = CPUParticles2D.new()
	_sparkles.emitting = false
	_sparkles.amount = 18
	_sparkles.lifetime = 0.55
	_sparkles.spread = 180.0
	_sparkles.initial_velocity_min = 30.0
	_sparkles.initial_velocity_max = 85.0
	_sparkles.gravity = Vector2(0, 60.0)
	_sparkles.scale_amount_min = 3.0
	_sparkles.scale_amount_max = 6.5
	_sparkles.color = Color(1.0, 0.88, 0.36, 1.0)
	add_child(_sparkles)

	_kiri_marker = TextureRect.new()
	_kiri_marker.name = "KiriPin"
	_kiri_marker.custom_minimum_size = Vector2(96, 64)
	_kiri_marker.size = Vector2(96, 64)
	_kiri_marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_kiri_marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_kiri_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_kiri_marker)


func _load_kiri_frames() -> void:
	_idle_frames.clear()
	_run_frames.clear()
	var wid := "sword"
	if not GameManager.equipped_weapons.is_empty():
		wid = GameManager.equipped_weapons[0]
	var lvl := GameManager.get_weapon_level(wid)
	var folder := "res://assets/textures/kiri_weapons/%s/lv%d/" % [wid, clampi(lvl, 1, 5)]
	for i in range(2):
		var p := "%sidle_%d.png" % [folder, i]
		if ResourceLoader.exists(p):
			_idle_frames.append(load(p) as Texture2D)
	for i in range(8):
		var p := "%srun_%d.png" % [folder, i]
		if ResourceLoader.exists(p):
			_run_frames.append(load(p) as Texture2D)
	if _kiri_marker and not _idle_frames.is_empty():
		_kiri_marker.texture = _idle_frames[0]


func get_level_uv(lvl: int) -> Vector2:
	var clamped := clampi(lvl, 1, 50)
	var t := (float(clamped - 1) / 49.0) * 4.0
	var seg := clampi(int(floor(t)), 0, 3)
	var frac := clampf(t - float(seg), 0.0, 1.0)
	var p := CHAPTER_ANCHORS[seg].lerp(CHAPTER_ANCHORS[seg + 1], frac)
	p.y -= sin(frac * PI) * 0.025
	return p


func _get_reveal_for_level(lvl: int, highest_done: int) -> float:
	if highest_done >= 50:
		return 1.25
	return get_level_uv(lvl).x + 0.08


func show_static_progress(unlocked_lvl: int, highest_completed: int) -> void:
	if _advance_tween and _advance_tween.is_valid():
		_advance_tween.kill()
	_is_walking = false
	_sparkles.emitting = false
	_unlocked_lvl = clampi(unlocked_lvl, 1, 50)
	_highest_completed = clampi(highest_completed, 0, 50)
	_current_uv = get_level_uv(_unlocked_lvl)
	_load_kiri_frames()
	if _shader_mat:
		_shader_mat.set_shader_parameter("reveal_x", _get_reveal_for_level(_unlocked_lvl, _highest_completed))
	_refresh_badge_states()
	_layout_markers()


func play_level_advance(from_lvl: int, to_lvl: int, duration: float = 2.0, on_finished: Callable = Callable()) -> void:
	if _advance_tween and _advance_tween.is_valid():
		_advance_tween.kill()
	_load_kiri_frames()
	var start_lvl := clampi(from_lvl, 1, 50)
	var end_lvl := clampi(to_lvl, 1, 50)
	_unlocked_lvl = end_lvl
	_highest_completed = clampi(GameManager.highest_completed_level, 0, 50)

	var from_uv := get_level_uv(start_lvl)
	var from_reveal := _get_reveal_for_level(start_lvl, maxi(0, start_lvl - 1))
	var to_reveal := _get_reveal_for_level(end_lvl, _highest_completed)

	_current_uv = from_uv
	_is_walking = true
	_sparkles.emitting = true
	if _shader_mat:
		_shader_mat.set_shader_parameter("reveal_x", from_reveal)
	_refresh_badge_states()
	_layout_markers()

	_advance_tween = create_tween()
	_advance_tween.set_parallel(true)
	_advance_tween.tween_method(
		func(t: float):
			var lvl_f := lerpf(float(start_lvl), float(end_lvl), t)
			var lower := clampi(int(floor(lvl_f)), 1, 50)
			var upper := clampi(lower + 1, 1, 50)
			var f := lvl_f - float(lower)
			_current_uv = get_level_uv(lower).lerp(get_level_uv(upper), f)
			_layout_markers(),
		0.0, 1.0, duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_advance_tween.tween_method(
		func(rx: float):
			if _shader_mat:
				_shader_mat.set_shader_parameter("reveal_x", rx),
		from_reveal, to_reveal, duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	_advance_tween.chain().tween_callback(func():
		_is_walking = false
		_sparkles.emitting = false
		if on_finished.is_valid():
			on_finished.call()
	)


func _refresh_badge_states() -> void:
	var active_ch := GameManager.get_chapter_for_level(_unlocked_lvl)
	for i in range(_chapter_badges.size()):
		var badge := _chapter_badges[i]
		var ch_num := i + 1
		var lbl := badge.find_child("Lbl", true, false) as Label
		var cleared := (_highest_completed >= ch_num * 10)
		var current := (ch_num == active_ch and not cleared)
		if cleared:
			PaperTopHudStyle.style_cream_badge(badge, 14.0, 5.0)
			if lbl:
				lbl.text = "%s ✓" % CHAPTER_SHORT_NAMES[i]
				PaperTopHudStyle.style_label(lbl, 12, PaperTopHudStyle.INK, Color(1, 1, 1, 0), 0)
			badge.modulate = Color.WHITE
		elif current:
			PaperTopHudStyle.style_dark_pill(badge, 14.0, 5.0)
			if lbl:
				lbl.text = CHAPTER_SHORT_NAMES[i]
				PaperTopHudStyle.style_label(lbl, 12, PaperTopHudStyle.GOLD_TEXT, PaperTopHudStyle.INK, 2)
			badge.modulate = Color.WHITE
		else:
			PaperTopHudStyle.style_dark_pill(badge, 14.0, 5.0)
			if lbl:
				lbl.text = CHAPTER_SHORT_NAMES[i]
				PaperTopHudStyle.style_label(lbl, 12, Color(0.92, 0.86, 0.76, 0.96), PaperTopHudStyle.INK, 2)
			badge.modulate = Color.WHITE
		badge.reset_size()


func _layout_markers() -> void:
	var sz := size
	if sz.x <= 10.0 or sz.y <= 10.0:
		return
	if _path_drawer:
		_path_drawer.queue_redraw()
	for i in range(_chapter_badges.size()):
		var b := _chapter_badges[i]
		var anchor := CHAPTER_ANCHORS[i] * sz
		var b_sz := b.get_combined_minimum_size()
		b.position = Vector2(
			clampf(anchor.x - b_sz.x * 0.5, 8.0, sz.x - b_sz.x - 8.0),
			clampf(anchor.y + 22.0, 8.0, sz.y - b_sz.y - 8.0)
		)
	var k_pos := _current_uv * sz
	if _kiri_shadow:
		_kiri_shadow.position = k_pos + Vector2(-27.0, -4.0)
	if _kiri_marker:
		var bob := sin(_anim_timer * (10.0 if _is_walking else 4.0)) * (3.0 if _is_walking else 2.5)
		_kiri_marker.position = k_pos + Vector2(-48.0, -60.0 + bob)
	if _sparkles:
		_sparkles.position = k_pos + Vector2(0.0, -24.0)


func _on_path_draw() -> void:
	if _path_drawer == null:
		return
	var sz := size
	if sz.x <= 10.0 or sz.y <= 10.0:
		return
	for lvl in range(1, 50):
		var a := get_level_uv(lvl) * sz
		var b := get_level_uv(lvl + 1) * sz
		var lit := (lvl <= _unlocked_lvl)
		var col := Color(0.98, 0.86, 0.44, 0.92) if lit else Color(0.32, 0.24, 0.18, 0.55)
		if lvl % 2 == 1:
			_path_drawer.draw_line(a, b, Color(0.16, 0.06, 0.02, 0.65), 5.0, true)
			_path_drawer.draw_line(a, b, col, 2.8, true)
	for i in range(5):
		var p := CHAPTER_ANCHORS[i] * sz
		var cleared := (_highest_completed >= (i + 1) * 10)
		var dot_col := Color(0.98, 0.82, 0.34, 1.0) if cleared else Color(0.95, 0.90, 0.80, 0.92)
		_path_drawer.draw_circle(p, 9.0, PaperTopHudStyle.INK)
		_path_drawer.draw_circle(p, 6.0, dot_col)


func _process(delta: float) -> void:
	_anim_timer += delta
	if _kiri_marker:
		var frames := _run_frames if (_is_walking and not _run_frames.is_empty()) else _idle_frames
		if not frames.is_empty():
			var fps := 13.0 if _is_walking else 4.2
			var idx := int(floor(_anim_timer * fps)) % frames.size()
			_kiri_marker.texture = frames[idx]
		var k_pos := _current_uv * size
		var bob := sin(_anim_timer * (10.0 if _is_walking else 4.0)) * (3.0 if _is_walking else 2.5)
		_kiri_marker.position = k_pos + Vector2(-48.0, -60.0 + bob)
