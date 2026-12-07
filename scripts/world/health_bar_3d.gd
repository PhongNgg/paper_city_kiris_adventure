class_name HealthBar3D
extends Node3D

var bar_width: float = 1.1
var bar_height: float = 0.13
var is_player_bar: bool = false
var base_color: Color = Color(0.92, 0.25, 0.25, 1.0)

var _bg_mesh: MeshInstance3D
var _fill_mesh: MeshInstance3D
var _fill_mat: StandardMaterial3D

static var _shared_border_mat: StandardMaterial3D = null
static var _shared_bg_mat: StandardMaterial3D = null
static var _fill_mat_cache: Dictionary = {}
static var _quad_cache: Dictionary = {}


static func clear_cache() -> void:
	_shared_border_mat = null
	_shared_bg_mat = null
	_fill_mat_cache.clear()
	_quad_cache.clear()


static func _get_quad(w: float, h: float) -> QuadMesh:
	var key := "%.3fx%.3f" % [w, h]
	if _quad_cache.has(key):
		return _quad_cache[key] as QuadMesh
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	_quad_cache[key] = q
	return q


static func _ensure_shared_mats() -> void:
	if _shared_border_mat == null:
		_shared_border_mat = StandardMaterial3D.new()
		_shared_border_mat.albedo_color = Color(0.08, 0.09, 0.12, 1.0)
		_shared_border_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if _shared_bg_mat == null:
		_shared_bg_mat = StandardMaterial3D.new()
		_shared_bg_mat.albedo_color = Color(0.22, 0.12, 0.14, 1.0)
		_shared_bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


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
	_ensure_shared_mats()
	var vis_end := 0.0 if is_player_bar else 26.0

	# Outer dark frame
	var border := MeshInstance3D.new()
	border.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	border.visibility_range_end = vis_end
	border.mesh = _get_quad(bar_width + 0.08, bar_height + 0.07)
	border.material_override = _shared_border_mat
	add_child(border)

	# Dark red/gray missing-HP background
	_bg_mesh = MeshInstance3D.new()
	_bg_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bg_mesh.visibility_range_end = vis_end
	_bg_mesh.mesh = _get_quad(bar_width, bar_height)
	_bg_mesh.material_override = _shared_bg_mat
	_bg_mesh.position.z = 0.01
	add_child(_bg_mesh)

	# Foreground HP fill
	_fill_mesh = MeshInstance3D.new()
	_fill_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fill_mesh.visibility_range_end = vis_end
	_fill_mesh.mesh = _get_quad(bar_width, bar_height)
	if is_player_bar:
		_fill_mat = StandardMaterial3D.new()
		_fill_mat.albedo_color = base_color
		_fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		var ckey := base_color.to_html(false)
		if _fill_mat_cache.has(ckey):
			_fill_mat = _fill_mat_cache[ckey] as StandardMaterial3D
		else:
			_fill_mat = StandardMaterial3D.new()
			_fill_mat.albedo_color = base_color
			_fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_fill_mat_cache[ckey] = _fill_mat
	_fill_mesh.material_override = _fill_mat
	_fill_mesh.position.z = 0.02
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
