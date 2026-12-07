class_name WorldMapView
extends Control

const MAP_TEX_PATH: String = "res://assets/textures/ui/world_map_5_chapters_fhd.png"
const FOG_SHADER_PATH: String = "res://resources/shaders/world_map_chapter_fog.gdshader"

const CHAPTER_ROAD_ANCHORS: Array[Vector2] = [
	Vector2(0.15, 0.785),
	Vector2(0.33, 0.556),
	Vector2(0.49, 0.468),
	Vector2(0.70, 0.577),
	Vector2(0.90, 0.838)
]

const CHAPTER_BADGE_ANCHORS: Array[Vector2] = [
	Vector2(0.15, 0.88),
	Vector2(0.34, 0.42),
	Vector2(0.51, 0.60),
	Vector2(0.70, 0.44),
	Vector2(0.88, 0.92)
]

const ROAD_POLYLINE: Array[Vector2] = [
	Vector2(0.15, 0.785),
	Vector2(0.22, 0.752),
	Vector2(0.28, 0.663),
	Vector2(0.33, 0.556),
	Vector2(0.40, 0.485),
	Vector2(0.49, 0.468),
	Vector2(0.58, 0.485),
	Vector2(0.65, 0.525),
	Vector2(0.70, 0.577),
	Vector2(0.74, 0.673),
	Vector2(0.80, 0.789),
	Vector2(0.86, 0.825),
	Vector2(0.90, 0.838)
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
var _current_uv: Vector2 = CHAPTER_ROAD_ANCHORS[0]
var _highest_completed: int = 0
var _unlocked_lvl: int = 1
var _advance_tween: Tween = null


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_layers()
	_load_kiri_frames()
	resized.connect(_layout_markers)
	visibility_changed.connect(_sync_process_state)
	_sync_process_state()
	call_deferred("_layout_markers")


func _sync_process_state() -> void:
	set_process(is_visible_in_tree())


func _build_layers() -> void:
	_map_tex_rect = TextureRect.new()
	_map_tex_rect.name = "MapTexture"
	_map_tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_tex_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_map_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_tex_rect.texture = SpriteHelper25D.load_cached_tex(MAP_TEX_PATH)

	if ResourceLoader.exists(FOG_SHADER_PATH):
		_shader_mat = ShaderMaterial.new()
		_shader_mat.shader = load(FOG_SHADER_PATH) as Shader
		_shader_mat.set_shader_parameter("unlocked_chapter", 1)
		_shader_mat.set_shader_parameter("current_chapter", 1)
		_shader_mat.set_shader_parameter("locked_brightness", 0.36)
		_shader_mat.set_shader_parameter("locked_desaturate", 0.55)
		_shader_mat.set_shader_parameter("edge_softness", 0.08)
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
		PaperTopHudStyle.style_dark_pill(badge, 14.0, 5.0)
		var hb := HBoxContainer.new()
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 4)
		badge.add_child(hb)

		var lbl := Label.new()
		lbl.name = "Lbl"
		lbl.text = CHAPTER_SHORT_NAMES[i]
		PaperTopHudStyle.style_label(lbl, 15, PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 2)
		hb.add_child(lbl)

		_landmarks_layer.add_child(badge)
		_chapter_badges.append(badge)

	_kiri_shadow = Panel.new()
	_kiri_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kiri_shadow.size = Vector2(56, 14)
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
	_kiri_marker.custom_minimum_size = Vector2(118, 78)
	_kiri_marker.size = Vector2(118, 78)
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
		var it := SpriteHelper25D.load_cached_tex("%sidle_%d.png" % [folder, i])
		if it:
			_idle_frames.append(it)
	for i in range(8):
		var rt := SpriteHelper25D.load_cached_tex("%srun_%d.png" % [folder, i])
		if rt:
			_run_frames.append(rt)
	if _kiri_marker and not _idle_frames.is_empty():
		_kiri_marker.texture = _idle_frames[0]


func get_level_uv(lvl: int) -> Vector2:
	var clamped := clampi(lvl, 1, 50)
	var t := clampf(float(clamped - 1) / 49.0, 0.0, 1.0)
	var max_seg := ROAD_POLYLINE.size() - 1
	var seg_f := t * float(max_seg)
	var idx := clampi(int(floor(seg_f)), 0, max_seg - 1)
	var frac := clampf(seg_f - float(idx), 0.0, 1.0)
	return ROAD_POLYLINE[idx].lerp(ROAD_POLYLINE[idx + 1], frac)


func show_static_progress(unlocked_lvl: int, highest_completed: int) -> void:
	if _advance_tween and _advance_tween.is_valid():
		_advance_tween.kill()
	_is_walking = false
	_sparkles.emitting = false
	_unlocked_lvl = clampi(unlocked_lvl, 1, 50)
	_highest_completed = clampi(highest_completed, 0, 50)
	_current_uv = get_level_uv(_unlocked_lvl)
	_load_kiri_frames()

	var ch := 5 if _highest_completed >= 50 else GameManager.get_chapter_for_level(_unlocked_lvl)
	if _shader_mat:
		_shader_mat.set_shader_parameter("unlocked_chapter", ch)
		_shader_mat.set_shader_parameter("current_chapter", ch)
		_shader_mat.set_shader_parameter("edge_softness", 0.08)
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

	var from_ch := GameManager.get_chapter_for_level(start_lvl)
	var to_ch := 5 if _highest_completed >= 50 else GameManager.get_chapter_for_level(end_lvl)
	var switched_ch := false

	_current_uv = get_level_uv(start_lvl)
	_is_walking = true
	_sparkles.emitting = true
	if _shader_mat:
		_shader_mat.set_shader_parameter("unlocked_chapter", from_ch)
		_shader_mat.set_shader_parameter("current_chapter", from_ch)
		_shader_mat.set_shader_parameter("edge_softness", 0.08)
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
			if not switched_ch and t >= 0.45 and _shader_mat:
				switched_ch = true
				_shader_mat.set_shader_parameter("unlocked_chapter", to_ch)
				_shader_mat.set_shader_parameter("current_chapter", to_ch)
			_layout_markers(),
		0.0, 1.0, duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_advance_tween.tween_method(
		func(s: float):
			if _shader_mat:
				_shader_mat.set_shader_parameter("edge_softness", s),
		0.13, 0.08, duration
	)

	_advance_tween.chain().tween_callback(func():
		_is_walking = false
		_sparkles.emitting = false
		if _shader_mat:
			_shader_mat.set_shader_parameter("unlocked_chapter", to_ch)
			_shader_mat.set_shader_parameter("current_chapter", to_ch)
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
			PaperTopHudStyle.style_cream_badge(badge, 16.0, 6.0)
			if lbl:
				lbl.text = "%s ✓" % CHAPTER_SHORT_NAMES[i]
				PaperTopHudStyle.style_label(lbl, 15, PaperTopHudStyle.INK, Color(1, 1, 1, 0), 0)
			badge.modulate = Color.WHITE
		elif current:
			PaperTopHudStyle.style_gold_badge(badge, 16.0, 6.0)
			if lbl:
				lbl.text = CHAPTER_SHORT_NAMES[i]
				PaperTopHudStyle.style_label(lbl, 15, PaperTopHudStyle.CREAM_TEXT, PaperTopHudStyle.INK, 3)
			badge.modulate = Color.WHITE
		else:
			PaperTopHudStyle.style_dark_pill(badge, 16.0, 6.0)
			if lbl:
				lbl.text = CHAPTER_SHORT_NAMES[i]
				PaperTopHudStyle.style_label(lbl, 15, Color(0.92, 0.86, 0.76, 0.96), PaperTopHudStyle.INK, 2)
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
		var anchor := CHAPTER_BADGE_ANCHORS[i] * sz
		var b_sz := b.get_combined_minimum_size()
		b.position = Vector2(
			clampf(anchor.x - b_sz.x * 0.5, 8.0, sz.x - b_sz.x - 8.0),
			clampf(anchor.y - b_sz.y * 0.5, 8.0, sz.y - b_sz.y - 8.0)
		)
	var k_pos := _current_uv * sz
	if _kiri_shadow:
		_kiri_shadow.position = k_pos + Vector2(-28.0, -4.0)
	if _kiri_marker:
		var bob := sin(_anim_timer * (10.0 if _is_walking else 4.0)) * (3.0 if _is_walking else 2.5)
		_kiri_marker.position = k_pos + Vector2(-59.0, -72.0 + bob)
	if _sparkles:
		_sparkles.position = k_pos + Vector2(0.0, -24.0)


func _on_path_draw() -> void:
	if _path_drawer == null:
		return
	var sz := size
	if sz.x <= 10.0 or sz.y <= 10.0:
		return
	var active_ch := GameManager.get_chapter_for_level(_unlocked_lvl)
	for i in range(5):
		var p := CHAPTER_ROAD_ANCHORS[i] * sz
		var cleared := (_highest_completed >= (i + 1) * 10)
		var is_cur := ((i + 1) == active_ch)
		var dot_col := Color(0.98, 0.82, 0.34, 1.0) if (cleared or is_cur) else Color(0.75, 0.70, 0.64, 0.90)
		_path_drawer.draw_circle(p, 9.0, PaperTopHudStyle.INK)
		_path_drawer.draw_circle(p, 6.0, dot_col)


func _process(delta: float) -> void:
	_anim_timer += delta
	if _kiri_marker:
		var frames := _run_frames if (_is_walking and not _run_frames.is_empty()) else _idle_frames
		if not frames.is_empty():
			var fps := 13.0 if _is_walking else 4.2
			var idx := int(floor(_anim_timer * fps)) % frames.size()
			var f_tex := frames[idx]
			if _kiri_marker.texture != f_tex:
				_kiri_marker.texture = f_tex
		var k_pos := _current_uv * size
		var bob := sin(_anim_timer * (10.0 if _is_walking else 4.0)) * (3.0 if _is_walking else 2.5)
		_kiri_marker.position = k_pos + Vector2(-59.0, -72.0 + bob)
