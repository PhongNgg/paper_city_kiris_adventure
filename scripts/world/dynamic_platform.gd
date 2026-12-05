class_name DynamicPlatform
extends Node3D

enum Kind { SPRING_AWNING, CRUMBLE_BRIDGE, WIND_FAN, CHASE_WAVE }

@export var kind: Kind = Kind.SPRING_AWNING
@export var spring_power: float = 19.5
@export var chase_speed: float = 4.6

var _crumble_state: int = 0 # 0: intact, 1: shaking, 2: collapsed
var _crumble_timer: float = 0.0
var _crumble_body: StaticBody3D = null
var _crumble_mesh: MeshInstance3D = null
var _crumble_col: CollisionShape3D = null
var _wave_damage_cd: float = 0.0
var _t: float = 0.0

static var _tex_cache: Dictionary = {}


static func _get_cardboard_tex(style: String, base_col: Color, accent_col: Color) -> ImageTexture:
	if _tex_cache.has(style):
		return _tex_cache[style] as ImageTexture

	var w := 128
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var border_col := Color(0.22, 0.14, 0.09, 1.0)
	var inner_hi := base_col.lightened(0.14)
	var inner_lo := base_col.darkened(0.14)

	for y in range(h):
		for x in range(w):
			# Viền mực tối 3px kiểu bìa carton cắt giấy
			if x < 3 or x >= w - 3 or y < 3 or y >= h - 3:
				img.set_pixel(x, y, border_col)
				continue
			if x < 5 or x >= w - 5 or y < 5 or y >= h - 5:
				img.set_pixel(x, y, inner_hi)
				continue

			var col := base_col
			if y % 6 == 0:
				col = inner_lo
			elif y % 6 == 1:
				col = inner_hi

			if style == "spring":
				if ((x + y) / 14) % 2 == 0 and y < 22:
					col = accent_col
				elif y >= 22 and y <= 24:
					col = border_col
			elif style == "crumble":
				if x >= 52 and x <= 76 and y < 20:
					col = accent_col
				elif absf(float(x - 64) - sin(float(y) * 0.25) * 8.0) < 1.6 and y >= 20:
					col = border_col
			elif style == "wind":
				if y >= 12 and y <= h - 12 and x >= 16 and x <= w - 16 and x % 12 < 4:
					col = accent_col

			img.set_pixel(x, y, col)

	var tex := ImageTexture.create_from_image(img)
	_tex_cache[style] = tex
	return tex


func _ready() -> void:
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
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.8, 0.34, 1.0)
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_cardboard_tex("spring", Color(0.84, 0.62, 0.38, 1.0), Color(0.95, 0.34, 0.24, 1.0))
	mat.roughness = 0.85
	mesh.material_override = mat
	add_child(mesh)

	var area := Area3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8, 0.55, 1.0)
	col.shape = shape
	col.position = Vector3(0.0, 0.22, 0.0)
	area.add_child(col)
	area.body_entered.connect(func(body: Node3D):
		if body and body.is_in_group("player") and body.has_method("bounce_from_spring"):
			body.bounce_from_spring(spring_power)
	)
	add_child(area)


func _setup_crumble() -> void:
	_crumble_body = StaticBody3D.new()
	_crumble_col = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.4, 0.42, 1.05)
	_crumble_col.shape = shape
	_crumble_body.add_child(_crumble_col)

	_crumble_mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.4, 0.42, 1.05)
	_crumble_mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_cardboard_tex("crumble", Color(0.78, 0.61, 0.42, 1.0), Color(0.92, 0.84, 0.64, 1.0))
	mat.roughness = 0.88
	_crumble_mesh.material_override = mat
	_crumble_body.add_child(_crumble_mesh)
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
	var base := MeshInstance3D.new()
	var base_box := BoxMesh.new()
	base_box.size = Vector3(1.6, 0.32, 0.9)
	base.mesh = base_box
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_cardboard_tex("wind", Color(0.32, 0.72, 0.80, 1.0), Color(0.16, 0.36, 0.44, 1.0))
	mat.roughness = 0.82
	base.material_override = mat
	add_child(base)

	var stream := MeshInstance3D.new()
	var s_box := BoxMesh.new()
	s_box.size = Vector3(1.3, 4.6, 0.4)
	stream.mesh = s_box
	stream.position = Vector3(0.0, 2.4, -0.1)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.55, 0.92, 1.0, 0.22)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stream.material_override = smat
	add_child(stream)

	var area := Area3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.6, 4.8, 1.0)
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
	var wall := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.2, 8.5, 1.6)
	wall.mesh = box
	wall.position = Vector3(0.0, 4.0, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.36, 0.22, 0.88)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.42, 0.18, 1.0)
	mat.emission_energy_multiplier = 0.65
	wall.material_override = mat
	add_child(wall)


func _process(delta: float) -> void:
	_t += delta
	if kind == Kind.CRUMBLE_BRIDGE:
		if _crumble_state == 1:
			_crumble_timer -= delta
			if _crumble_mesh:
				_crumble_mesh.position.x = sin(_t * 48.0) * 0.08
			if _crumble_timer <= 0.0:
				_crumble_state = 2
				_crumble_timer = 3.2
				if _crumble_mesh:
					_crumble_mesh.visible = false
					_crumble_mesh.position.x = 0.0
				if _crumble_col:
					_crumble_col.set_deferred("disabled", true)
				PaperVFX.spawn_confetti(get_tree().current_scene, global_position, Color(0.76, 0.62, 0.44, 1.0), 12)
		elif _crumble_state == 2:
			_crumble_timer -= delta
			if _crumble_timer <= 0.0:
				_crumble_state = 0
				if _crumble_mesh:
					_crumble_mesh.visible = true
				if _crumble_col:
					_crumble_col.set_deferred("disabled", false)
	elif kind == Kind.CHASE_WAVE:
		_wave_damage_cd = maxf(0.0, _wave_damage_cd - delta)
		if global_position.x < 211.0:
			global_position.x += chase_speed * delta
		var player := get_tree().get_first_node_in_group("player") as CharacterBody3D
		if player:
			# Bám theo vừa tầm nếu Kiri chạy vượt quá xa, tạo kịch tính nhưng vẫn công bằng
			if player.global_position.x - global_position.x > 14.0 and global_position.x < 210.0:
				global_position.x = player.global_position.x - 14.0
			if player.global_position.x <= global_position.x + 1.2 and _wave_damage_cd <= 0.0:
				_wave_damage_cd = 1.1
				player.take_damage(18, Vector3(8.5, 6.5, 0.0))
