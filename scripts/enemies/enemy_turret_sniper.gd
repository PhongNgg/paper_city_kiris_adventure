class_name EnemyTurretSniper
extends CharacterBody3D

@export var fire_range: float = 11.5
@export var hp: int = 52
@export var shot_damage: int = 16
@export var coin_drop: int = 9

var max_hp: int = 52
var cooldown: float = 1.6
var telegraph_timer: float = 0.0
var is_dead: bool = false
var _aim_dir: int = -1
var _body_mesh: MeshInstance3D = null
var _hp_bar: HealthBar3D = null


func _ready() -> void:
	add_to_group("stompable")
	var lvl := GameManager.current_level
	max_hp = 46 + (lvl - 1) * 3
	hp = max_hp
	_build_visual()
	_hp_bar = HealthBar3D.attach(self, 1.4, 1.05, 0.11, Color(0.95, 0.32, 0.55, 1.0), false)
	_hp_bar.set_hp(hp, max_hp)


func _build_visual() -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, 1.05, 0.8)
	col.shape = shape
	col.position = Vector3(0.0, 0.52, 0.0)
	add_child(col)

	var spr := SpriteHelper25D.create_animated_sprite({
		"fire": {"folder": "res://assets/textures/enemies_new/sniper_turret/", "prefix": "aim_fire", "count": 4, "fps": 6.0, "loop": true}
	}, 0.0054, 0.58, "fire")
	spr.name = "TurretSprite"
	add_child(spr)


func _physics_process(delta: float) -> void:
	global_position.z = 0.0
	if is_dead:
		return
	var player := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if player == null:
		return

	var dx := player.global_position.x - global_position.x
	if absf(dx) > fire_range:
		return
	_aim_dir = 1 if dx >= 0.0 else -1

	if telegraph_timer > 0.0:
		telegraph_timer -= delta
		if _body_mesh and _body_mesh.material_override is StandardMaterial3D:
			(_body_mesh.material_override as StandardMaterial3D).albedo_color = Color(1.0, 0.35, 0.42, 1.0)
		if telegraph_timer <= 0.0:
			if _body_mesh and _body_mesh.material_override is StandardMaterial3D:
				(_body_mesh.material_override as StandardMaterial3D).albedo_color = Color(0.58, 0.28, 0.68, 1.0)
			EnemyProjectile.spawn(
				get_tree().current_scene,
				global_position + Vector3(float(_aim_dir) * 0.65, 0.6, 0.0),
				Vector3(float(_aim_dir) * 11.2, 0.0, 0.0),
				shot_damage,
				Color(1.0, 0.38, 0.52, 1.0),
				0.22,
				2.4,
				0.0,
				0.0,
				false
			)
			cooldown = 2.4
	else:
		cooldown -= delta
		if cooldown <= 0.0:
			telegraph_timer = 0.70


func on_stomped(_player: Node3D) -> void:
	take_damage(GameManager.get_stomp_damage())


func take_damage(amount: int, _knockback: Vector3 = Vector3.ZERO) -> void:
	if is_dead:
		return
	hp = max(0, hp - amount)
	PaperVFX.spawn_damage_number(get_tree().current_scene, global_position + Vector3(0.0, 1.3, 0.0), amount)
	if _hp_bar:
		_hp_bar.set_hp(hp, max_hp)
	if hp <= 0:
		is_dead = true
		GameManager.add_coin(coin_drop)
		PaperVFX.spawn_confetti(get_tree().current_scene, global_position + Vector3(0.0, 0.5, 0.0), Color(0.95, 0.32, 0.55, 1.0), 16)
		queue_free()
