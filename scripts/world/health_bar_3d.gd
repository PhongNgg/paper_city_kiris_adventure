class_name HealthBar3D
extends Node3D

var bar_width: float = 1.1
var bar_height: float = 0.13
var is_player_bar: bool = false
var base_color: Color = Color(0.92, 0.25, 0.25, 1.0)

var _bg_mesh: MeshInstance3D
var _fill_mesh: MeshInstance3D
var _fill_mat: StandardMaterial3D

static func attach(
	target: Node3D,
	y_offset: float = 1.5,
	width: float = 1.1,
	height: float = 0.13,
	color: Color = Color(0.92, 0.25, 0.25, 1.0),
	player_bar: bool = false
) -> HealthBar3D:
	if target == null:
		return null
	var hb := HealthBar3D.new()
	hb.name = "HealthBar3D"
	hb.bar_width = width
	hb.bar_height = height
	hb.base_color = color
	hb.is_player_bar = player_bar
	hb.position = Vector3(0.0, y_offset, 0.18)
	target.add_child(hb)
	return hb

func _ready() -> void:
	# Outer dark frame
	var border := MeshInstance3D.new()
	var border_quad := QuadMesh.new()
	border_quad.size = Vector2(bar_width + 0.08, bar_height + 0.07)
	var border_mat := StandardMaterial3D.new()
	border_mat.albedo_color = Color(0.08, 0.09, 0.12, 0.92)
	border_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	border_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	border_mat.no_depth_test = false
	border_mat.render_priority = 10
	border_quad.material = border_mat
	border.mesh = border_quad
	add_child(border)

	# Dark red/gray missing-HP background
	_bg_mesh = MeshInstance3D.new()
	var bg_quad := QuadMesh.new()
	bg_quad.size = Vector2(bar_width, bar_height)
	var bg_mat := StandardMaterial3D.new()
	bg_mat.albedo_color = Color(0.22, 0.12, 0.14, 0.95)
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg_mat.render_priority = 11
	bg_quad.material = bg_mat
	_bg_mesh.mesh = bg_quad
	_bg_mesh.position.z = 0.005
	add_child(_bg_mesh)

	# Foreground HP fill
	_fill_mesh = MeshInstance3D.new()
	var fill_quad := QuadMesh.new()
	fill_quad.size = Vector2(bar_width, bar_height)
	_fill_mat = StandardMaterial3D.new()
	_fill_mat.albedo_color = base_color
	_fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fill_mat.render_priority = 12
	fill_quad.material = _fill_mat
	_fill_mesh.mesh = fill_quad
	_fill_mesh.position.z = 0.01
	add_child(_fill_mesh)

func set_hp(current_hp: int, max_hp: int) -> void:
	if _fill_mesh == null or max_hp <= 0:
		return
	var ratio := clampf(float(current_hp) / float(max_hp), 0.0, 1.0)
	_fill_mesh.visible = (ratio > 0.001)
	_fill_mesh.scale.x = maxf(0.001, ratio)
	_fill_mesh.position.x = -(1.0 - ratio) * bar_width * 0.5
	if is_player_bar and _fill_mat:
		if ratio > 0.55:
			_fill_mat.albedo_color = Color(0.2, 0.85, 0.38, 1.0)
		elif ratio > 0.28:
			_fill_mat.albedo_color = Color(0.96, 0.76, 0.18, 1.0)
		else:
			_fill_mat.albedo_color = Color(0.95, 0.24, 0.24, 1.0)
