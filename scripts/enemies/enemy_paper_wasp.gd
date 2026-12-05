class_name EnemyPaperWasp
extends CharacterBody3D

@export var patrol_width: float = 3.2
@export var hover_speed: float = 1.7
@export var hp: int = 32
@export var contact_damage: int = 12
@export var coin_drop: int = 7

var max_hp: int = 32
var origin_pos: Vector3 = Vector3.ZERO
var _t: float = 0.0
var is_dead: bool = false
var _hp_bar: HealthBar3D = null


func _ready() -> void:
	add_to_group("stompable")
	origin_pos = global_position
	var lvl := GameManager.current_level
	max_hp = 28 + (lvl - 1) * 2
	hp = max_hp
	_build_visual()
	_hp_bar = HealthBar3D.attach(self, 0.82, 0.95, 0.11, Color(1.0, 0.82, 0.18, 1.0), false)
	_hp_bar.set_hp(hp, max_hp)


func _build_visual() -> void:
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.48
	col.shape = sph
	add_child(col)

	var spr := SpriteHelper25D.create_animated_sprite({
		"fly": {"folder": "res://assets/textures/enemies_new/paper_wasp/", "prefix": "fly_sting", "count": 4, "fps": 12.0, "loop": true}
	}, 0.0048, 0.0, "fly")
	spr.name = "PaperWaspSprite"
	add_child(spr)


func _physics_process(delta: float) -> void:
	global_position.z = 0.0
	if is_dead:
		return
	_t += delta
	var target_x := origin_pos.x + sin(_t * hover_speed) * patrol_width
	var target_y := origin_pos.y + sin(_t * hover_speed * 2.1) * 0.55

	var player := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if player and absf(player.global_position.x - global_position.x) < 5.0 and player.global_position.y < global_position.y:
		target_x = lerpf(target_x, player.global_position.x, 0.35)
		target_y = lerpf(target_y, player.global_position.y + 1.05, 0.30)

	global_position.x = move_toward(global_position.x, target_x, 3.2 * delta)
	global_position.y = move_toward(global_position.y, target_y, 2.7 * delta)

	if player:
		var dx := player.global_position.x - global_position.x
		var dy := (player.global_position.y + 0.7) - global_position.y
		var is_stomping := (player.global_position.y > global_position.y + 0.35 and player.velocity.y < -1.0)
		if absf(dx) < 0.95 and absf(dy) < 0.95 and not is_stomping:
			var kb_dir := 1.0 if dx >= 0.0 else -1.0
			player.take_damage(contact_damage, Vector3(kb_dir * 4.5, 4.5, 0.0))


func on_stomped(_player: Node3D) -> void:
	take_damage(GameManager.get_stomp_damage())


func take_damage(amount: int, _knockback: Vector3 = Vector3.ZERO) -> void:
	if is_dead:
		return
	hp = max(0, hp - amount)
	PaperVFX.spawn_damage_number(get_tree().current_scene, global_position + Vector3(0.0, 0.75, 0.0), amount)
	if _hp_bar:
		_hp_bar.set_hp(hp, max_hp)
	if hp <= 0:
		is_dead = true
		GameManager.add_coin(coin_drop)
		PaperVFX.spawn_confetti(get_tree().current_scene, global_position, Color(1.0, 0.82, 0.18, 1.0), 14)
		queue_free()
