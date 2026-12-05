extends Area3D

var dir: int = 1
var speed: float = 16.0
var damage: int = 15
var max_range: float = 8.5
var knockback_speed: float = 3.0
var aoe_radius: float = 0.0
var is_bomb: bool = false
var spin_speed: float = 0.0
var velocity: Vector3 = Vector3.ZERO
var travelled_dist: float = 0.0
var life_timer: float = 2.5
var _exploded: bool = false

@onready var sprite: Sprite3D = get_node_or_null("Sprite3D")

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func setup(direction: int, weapon: WeaponData, scaled_damage: int) -> void:
	dir = direction
	speed = weapon.range_or_speed
	damage = scaled_damage
	max_range = weapon.max_range
	knockback_speed = weapon.knockback_speed
	aoe_radius = weapon.aoe_radius
	is_bomb = (weapon.kind == WeaponData.WeaponKind.THROW_BOMB)
	if is_bomb:
		# Quỹ đạo parabol vượt tường thấp (~6.5m)
		velocity = Vector3(dir * speed, 7.6, 0.0)
		spin_speed = -9.0 * float(dir)
	elif weapon.kind == WeaponData.WeaponKind.RANGED_BOW:
		# Bắn thẳng ngang không bay chếch lên trời
		velocity = Vector3(dir * speed, 0.0, 0.0)
		spin_speed = 0.0
	else:
		# Phi tiêu bay thẳng ngang 16 m/s, tầm 8.5m
		velocity = Vector3(dir * speed, 0.0, 0.0)
		spin_speed = -18.0 * float(dir)

	if sprite:
		var lvl := GameManager.get_weapon_level(weapon.weapon_id)
		sprite.texture = weapon.get_equipment_texture(lvl)
		sprite.flip_h = (dir < 0)

func _physics_process(delta: float) -> void:
	global_position.z = 0.0
	if is_bomb:
		velocity.y -= 22.0 * delta
	var step := velocity * delta
	global_position += step
	travelled_dist += absf(step.x)
	if sprite and absf(spin_speed) > 0.01:
		sprite.rotation.z += spin_speed * delta
	life_timer -= delta
	if life_timer <= 0.0 or travelled_dist >= max_range:
		if is_bomb:
			_explode_aoe()
		else:
			queue_free()

func _on_body_entered(body: Node3D) -> void:
	if body == null or body.is_in_group("player"):
		return
	if is_bomb:
		_explode_aoe()
		return
	if body.has_method("take_damage"):
		body.take_damage(damage, Vector3(dir * knockback_speed, 2.0, 0.0))
	queue_free()

func _explode_aoe() -> void:
	if _exploded:
		return
	_exploded = true
	var radius := aoe_radius if aoe_radius > 0.0 else 2.4
	if is_inside_tree() and get_tree() != null:
		PaperVFX.spawn_confetti(get_tree().current_scene, global_position + Vector3(0, 0.2, 0), Color(1.0, 0.45, 0.18, 1.0), 18)
		for enemy in get_tree().get_nodes_in_group("stompable"):
			var e3d := enemy as Node3D
			if e3d == null or not e3d.has_method("take_damage"):
				continue
			var dist := Vector2(e3d.global_position.x - global_position.x, (e3d.global_position.y + 0.5) - global_position.y).length()
			if dist <= radius:
				var kb_dir := 1.0 if e3d.global_position.x >= global_position.x else -1.0
				e3d.take_damage(damage, Vector3(kb_dir * knockback_speed, 4.0, 0.0))
	queue_free()
