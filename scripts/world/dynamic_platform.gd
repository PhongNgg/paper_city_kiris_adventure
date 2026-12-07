class_name DynamicPlatform
extends Node3D

enum Kind { SPRING_AWNING, CRUMBLE_BRIDGE, WIND_FAN, CHASE_WAVE }

const THEMED_BASE: String = "res://assets/textures/obstacles/themed"

const CHAPTER_CONFETTI_COLORS: Array[Color] = [
	Color(0.84, 0.68, 0.42, 1.0),
	Color(0.82, 0.45, 0.30, 1.0),
	Color(0.24, 0.68, 0.65, 1.0),
	Color(0.95, 0.52, 0.22, 1.0),
	Color(0.92, 0.76, 0.38, 1.0)
]

const CHAPTER_WIND_COLORS: Array[Color] = [
	Color(0.75, 0.96, 1.0, 0.24),
	Color(1.0, 0.93, 0.78, 0.24),
	Color(0.35, 0.96, 0.92, 0.26),
	Color(0.38, 0.95, 1.0, 0.28),
	Color(1.0, 0.90, 0.52, 0.26)
]

const CHAPTER_WAVE_COLORS: Array[Color] = [
	Color(0.94, 0.46, 0.26, 0.88),
	Color(0.84, 0.32, 0.24, 0.88),
	Color(0.08, 0.22, 0.25, 0.92),
	Color(0.96, 0.44, 0.16, 0.88),
	Color(0.68, 0.18, 0.30, 0.90)
]

const CHAPTER_WAVE_EMISSION: Array[Color] = [
	Color(1.0, 0.56, 0.24, 1.0),
	Color(0.96, 0.44, 0.26, 1.0),
	Color(0.16, 0.86, 0.82, 1.0),
	Color(0.38, 0.95, 1.0, 1.0),
	Color(0.95, 0.78, 0.32, 1.0)
]

@export var kind: Kind = Kind.SPRING_AWNING
@export var chapter_index: int = 0
@export var spring_power: float = 15.6
@export var chase_speed: float = 4.6

var _crumble_state: int = 0 # 0: intact, 1: shaking, 2: collapsed
var _crumble_timer: float = 0.0
var _crumble_body: StaticBody3D = null
var _crumble_visual: Node3D = null
var _crumble_col: CollisionShape3D = null
var _spring_visual: Sprite3D = null
var _spring_bounce_t: float = 0.0
var _wind_visual: Sprite3D = null
var _wind_ribbons: Array[MeshInstance3D] = []
var _wave_damage_cd: float = 0.0
var _t: float = 0.0


func _get_themed_tex(tex_name: String) -> Texture2D:
	var ch := clampi(chapter_index + 1, 1, 5)
	var path := "%s/ch%d/%s.png" % [THEMED_BASE, ch, tex_name]
	return SpriteHelper25D.load_cached_tex(path)


func _vfx_parent() -> Node:
	return get_parent() if get_parent() != null else (get_tree().current_scene if get_tree() != null else null)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	match kind:
		Kind.SPRING_AWNING:
			_setup_spring()
		Kind.CRUMBLE_BRIDGE:
			_setup_crumble()
		Kind.WIND_FAN:
			_setup_wind_fan()
		Kind.CHASE_WAVE:
			_setup_chase_wave()


func _setup_spring() -> void:
	var ch_i := clampi(chapter_index, 0, 4)
	var tex := _get_themed_tex("spring")
	if tex:
		var sp := Sprite3D.new()
		sp.texture = tex
		sp.pixel_size = 1.95 / 364.0
		sp.shaded = true
		sp.double_sided = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.visibility_range_end = 28.0
		sp.position = Vector3(0.0, 0.42, 0.04)
		add_child(sp)
		_spring_visual = sp
	else:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(1.8, 0.34, 1.0)
		mesh.mesh = box
		add_child(mesh)

	var area := Area3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.85, 0.65, 1.0)
	col.shape = shape
	col.position = Vector3(0.0, 0.32, 0.0)
	area.add_child(col)
	area.body_entered.connect(func(body: Node3D):
		if body and body.is_in_group("player") and body.has_method("bounce_from_spring"):
			body.bounce_from_spring(spring_power)
			_spring_bounce_t = 0.42
			PaperVFX.spawn_confetti(_vfx_parent(), global_position + Vector3(0.0, 0.45, 0.0), CHAPTER_CONFETTI_COLORS[ch_i], 10)
	)
	add_child(area)


func _setup_crumble() -> void:
	_crumble_body = StaticBody3D.new()
	_crumble_col = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.4, 0.42, 1.05)
	_crumble_col.shape = shape
	_crumble_body.add_child(_crumble_col)

	var visual_root := Node3D.new()
	var tex := _get_themed_tex("crumble")
	if tex:
		var sp := Sprite3D.new()
		sp.texture = tex
		sp.pixel_size = 2.55 / 492.0
		sp.shaded = true
		sp.double_sided = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.visibility_range_end = 28.0
		sp.position = Vector3(0.0, -0.02, -0.02)
		visual_root.add_child(sp)
	else:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(2.4, 0.42, 1.05)
		mesh.mesh = box
		visual_root.add_child(mesh)

	# Giá đỡ mảnh (cọc gỗ/thép hoặc dây treo mảnh theo chương) để cầu mủn không lơ lửng vô lý
	var ch_i := clampi(chapter_index, 0, 4)
	var hang_top := (ch_i == 2 or ch_i == 4)
	var sup_tex := _get_themed_tex("support")
	if sup_tex:
		var y_h := maxf(0.8, position.y)
		for side: float in [-0.88, 0.88]:
			var sup := Sprite3D.new()
			sup.texture = sup_tex
			sup.pixel_size = 0.0036
			sup.shaded = true
			sup.double_sided = true
			sup.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sup.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			sup.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sup.visibility_range_end = 28.0
			sup.modulate = Color(0.84, 0.82, 0.82, 1.0)
			if not hang_top:
				var post_h := maxf(0.6, y_h - 0.14)
				sup.scale.y = post_h / (374.0 * sup.pixel_size)
				sup.position = Vector3(side, -y_h + post_h * 0.5, -0.32)
			else:
				var chain_h := 3.6
				sup.scale.y = chain_h / (372.0 * sup.pixel_size)
				sup.position = Vector3(side, 0.08 + chain_h * 0.5, -0.28)
			visual_root.add_child(sup)

	_crumble_body.add_child(visual_root)
	_crumble_visual = visual_root
	add_child(_crumble_body)

	var trigger := Area3D.new()
	var tcol := CollisionShape3D.new()
	var tshape := BoxShape3D.new()
	tshape.size = Vector3(2.3, 0.45, 1.0)
	tcol.shape = tshape
	tcol.position = Vector3(0.0, 0.32, 0.0)
	trigger.add_child(tcol)
	trigger.body_entered.connect(func(body: Node3D):
		if _crumble_state == 0 and body and body.is_in_group("player"):
			_crumble_state = 1
			_crumble_timer = 0.8
	)
	add_child(trigger)


func _setup_wind_fan() -> void:
	var ch_i := clampi(chapter_index, 0, 4)
	var tex := _get_themed_tex("wind")
	if tex:
		var sp := Sprite3D.new()
		sp.texture = tex
		sp.pixel_size = 1.68 / 364.0
		sp.shaded = true
		sp.double_sided = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sp.visibility_range_end = 28.0
		sp.position = Vector3(0.0, 0.56, 0.02)
		add_child(sp)
		_wind_visual = sp

	var wind_col := CHAPTER_WIND_COLORS[ch_i]
	var stream := MeshInstance3D.new()
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stream.visibility_range_end = 28.0
	var s_box := BoxMesh.new()
	s_box.size = Vector3(1.35, 4.4, 0.25)
	stream.mesh = s_box
	stream.position = Vector3(0.0, 2.55, -0.14)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = wind_col
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stream.material_override = smat
	add_child(stream)

	# 3 dải gió giấy cuộn bay lên giúp người chơi nhận biết tức thì luồng gió nâng
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(wind_col.r, wind_col.g, wind_col.b, 0.62)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var rbox := BoxMesh.new()
	rbox.size = Vector3(0.88, 0.14, 0.12)
	for i in range(3):
		var rib := MeshInstance3D.new()
		rib.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rib.visibility_range_end = 28.0
		rib.mesh = rbox
		rib.material_override = rmat
		rib.position = Vector3(sin(float(i) * 2.1) * 0.18, 1.0 + float(i) * 1.35, -0.06)
		add_child(rib)
		_wind_ribbons.append(rib)

	var area := Area3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.65, 4.8, 1.0)
	col.shape = shape
	col.position = Vector3(0.0, 2.4, 0.0)
	area.add_child(col)
	area.body_entered.connect(func(body: Node3D):
		if body and body.is_in_group("player") and body.has_method("set_in_wind"):
			body.set_in_wind(true)
	)
	area.body_exited.connect(func(body: Node3D):
		if body and body.is_in_group("player") and body.has_method("set_in_wind"):
			body.set_in_wind(false)
	)
	add_child(area)


func _setup_chase_wave() -> void:
	var ch_i := clampi(chapter_index, 0, 4)
	var wall := MeshInstance3D.new()
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var box := BoxMesh.new()
	box.size = Vector3(2.2, 8.5, 1.6)
	wall.mesh = box
	wall.position = Vector3(0.0, 4.0, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = CHAPTER_WAVE_COLORS[ch_i]
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wall.material_override = mat
	add_child(wall)


func _process(delta: float) -> void:
	var player := GameManager.get_player()
	if kind == Kind.SPRING_AWNING or kind == Kind.WIND_FAN:
		if player != null and _spring_bounce_t <= 0.0 and absf(player.global_position.x - global_position.x) > 18.0:
			return
	_t += delta
	if kind == Kind.SPRING_AWNING:
		if _spring_visual:
			if _spring_bounce_t > 0.0:
				_spring_bounce_t = maxf(0.0, _spring_bounce_t - delta)
				var p := 1.0 - (_spring_bounce_t / 0.42)
				var osc := sin(p * PI * 3.0) * exp(-p * 3.8)
				_spring_visual.scale = Vector3(1.0 + osc * 0.22, 1.0 - osc * 0.34, 1.0)
			else:
				_spring_visual.scale = Vector3(1.0, 1.0 + sin(_t * 3.2) * 0.025, 1.0)
	elif kind == Kind.WIND_FAN:
		if _wind_visual:
			_wind_visual.scale = Vector3(1.0 + sin(_t * 6.5) * 0.025, 1.0 + cos(_t * 6.5) * 0.03, 1.0)
		for i in range(_wind_ribbons.size()):
			var rib := _wind_ribbons[i]
			var cycle := fmod(_t * 1.9 + float(i) * 0.333, 1.0)
			rib.position.y = 0.95 + cycle * 3.75
			rib.position.x = sin(_t * 5.2 + float(i) * 2.0) * 0.22
			var fade_scale := sin(cycle * PI)
			rib.scale = Vector3(0.65 + fade_scale * 0.5, 1.0, 1.0)
	elif kind == Kind.CRUMBLE_BRIDGE:
		if _crumble_state == 0:
			return
		var ch_i := clampi(chapter_index, 0, 4)
		if _crumble_state == 1:
			_crumble_timer -= delta
			if _crumble_visual:
				_crumble_visual.position.x = sin(_t * 48.0) * 0.08
				_crumble_visual.rotation.z = sin(_t * 36.0) * 0.045
			if _crumble_timer <= 0.0:
				_crumble_state = 2
				_crumble_timer = 3.2
				if _crumble_visual:
					_crumble_visual.visible = false
					_crumble_visual.position.x = 0.0
					_crumble_visual.rotation.z = 0.0
				if _crumble_col:
					_crumble_col.set_deferred("disabled", true)
				AudioManager.play_sfx("crumble", -4.5)
				PaperVFX.spawn_confetti(_vfx_parent(), global_position, CHAPTER_CONFETTI_COLORS[ch_i], 14)
		elif _crumble_state == 2:
			_crumble_timer -= delta
			if _crumble_timer <= 0.0:
				_crumble_state = 0
				if _crumble_visual:
					_crumble_visual.visible = true
				if _crumble_col:
					_crumble_col.set_deferred("disabled", false)
	elif kind == Kind.CHASE_WAVE:
		_wave_damage_cd = maxf(0.0, _wave_damage_cd - delta)
		if global_position.x < 211.0:
			global_position.x += chase_speed * delta
		if player:
			# Bám theo vừa tầm nếu Kiri chạy vượt quá xa, tạo kịch tính nhưng vẫn công bằng
			if player.global_position.x - global_position.x > 14.0 and global_position.x < 210.0:
				global_position.x = player.global_position.x - 14.0
			if player.global_position.x <= global_position.x + 1.2 and _wave_damage_cd <= 0.0:
				_wave_damage_cd = 1.1
				player.take_damage(18, Vector3(8.5, 6.5, 0.0))
