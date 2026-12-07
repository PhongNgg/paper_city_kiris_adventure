class_name EnemyProjectile
extends Area3D

var velocity: Vector3 = Vector3.ZERO
var damage: int = 1
var lifetime: float = 3.0
var gravity_scale: float = 0.0
var slow_duration: float = 0.0
var hit_color: Color = Color(1.0, 0.45, 0.25, 1.0)
var spin_speed: float = 7.0

var _mesh_node: MeshInstance3D

static var _shape_cache: Dictionary = {}
static var _sphere_mesh_cache: Dictionary = {}
static var _box_mesh_cache: Dictionary = {}
static var _mat_cache: Dictionary = {}


static func clear_cache() -> void:
	_shape_cache.clear()
	_sphere_mesh_cache.clear()
	_box_mesh_cache.clear()
	_mat_cache.clear()


static func prewarm() -> void:
	_get_shared_shape(0.20)
	_get_shared_mesh(0.20, false)
	_get_shared_mesh(0.20, true)
	_get_shared_mat(Color(1.0, 0.82, 0.24, 1.0))


static func _get_shared_shape(radius: float) -> SphereShape3D:
	var key := int(round(radius * 100.0))
	if _shape_cache.has(key):
		return _shape_cache[key] as SphereShape3D
	var shape := SphereShape3D.new()
	shape.radius = radius
	_shape_cache[key] = shape
	return shape


static func _get_shared_mesh(radius: float, is_shockwave: bool) -> Mesh:
	var key := int(round(radius * 100.0))
	if is_shockwave:
		if _box_mesh_cache.has(key):
			return _box_mesh_cache[key] as BoxMesh
		var box := BoxMesh.new()
		box.size = Vector3(radius * 2.2, radius * 1.4, 0.35)
		_box_mesh_cache[key] = box
		return box
	if _sphere_mesh_cache.has(key):
		return _sphere_mesh_cache[key] as SphereMesh
	var sph := SphereMesh.new()
	sph.radius = radius
	sph.height = radius * 2.0
	sph.radial_segments = 8
	sph.rings = 4
	_sphere_mesh_cache[key] = sph
	return sph


static func _get_shared_mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html(false)
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color.lightened(0.14)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_cache[key] = mat
	return mat


static func spawn(
	parent: Node,
	pos: Vector3,
	vel: Vector3,
	dmg: int = 1,
	color: Color = Color(0.95, 0.35, 0.25, 1.0),
	radius: float = 0.24,
	life: float = 2.8,
	grav: float = 0.0,
	slow_sec: float = 0.0,
	is_shockwave: bool = false
) -> EnemyProjectile:
	if parent == null:
		return null
	var proj := EnemyProjectile.new()
	proj.velocity = Vector3(vel.x, vel.y, 0.0)
	proj.damage = dmg
	proj.lifetime = life
	proj.gravity_scale = grav
	proj.slow_duration = slow_sec
	proj.hit_color = color
	proj.spin_speed = 0.0 if is_shockwave else 8.0

	var col := CollisionShape3D.new()
	col.shape = _get_shared_shape(radius)
	proj.add_child(col)

	var mi := MeshInstance3D.new()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.mesh = _get_shared_mesh(radius, is_shockwave)
	mi.material_override = _get_shared_mat(color)
	proj.add_child(mi)
	proj._mesh_node = mi

	parent.add_child(proj)
	proj.global_position = Vector3(pos.x, pos.y, 0.0)
	proj.reset_physics_interpolation()
	return proj

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	if gravity_scale > 0.0:
		velocity.y -= 24.0 * gravity_scale * delta
	global_position += velocity * delta
	global_position.z = 0.0
	if _mesh_node and spin_speed != 0.0:
		_mesh_node.rotate_z(spin_speed * delta)

func _on_body_entered(body: Node3D) -> void:
	if body == null or body.is_in_group("stompable") or not is_inside_tree():
		return
	var tree := get_tree()
	var hit_pos := global_position
	if body.is_in_group("player"):
		if body.has_method("take_damage"):
			body.take_damage(damage)
		if slow_duration > 0.0 and body.has_method("set_in_mud") and tree != null:
			body.set_in_mud(true)
			var target_body := body
			tree.create_timer(slow_duration).timeout.connect(func():
				if is_instance_valid(target_body) and target_body.has_method("set_in_mud"):
					target_body.set_in_mud(false)
			)
		var vfx_p: Node = get_parent() if get_parent() != null else (tree.current_scene if tree != null else null)
		if is_inside_tree() and vfx_p != null:
			PaperVFX.spawn_confetti(vfx_p, hit_pos, hit_color, 8)
		queue_free()
	elif body is StaticBody3D:
		var vfx_p: Node = get_parent() if get_parent() != null else (tree.current_scene if tree != null else null)
		if spin_speed != 0.0 and vfx_p != null:
			PaperVFX.spawn_confetti(vfx_p, hit_pos, hit_color, 6)
			queue_free()
