class_name EnemyPaperSlime
extends CharacterBody3D

@export var is_mini: bool = false
@export var hp: int = 50
@export var contact_damage: int = 12
@export var coin_drop: int = 6

var max_hp: int = 50
var dir: int = -1
var gravity: float = 30.0
var hop_timer: float = 1.1
var is_dead: bool = false
var _hp_bar: HealthBar3D = null


func _ready() -> void:
	add_to_group("stompable")
	var lvl := GameManager.current_level
	max_hp = (20 + lvl) if is_mini else (46 + lvl * 3)
	hp = max_hp
	_build_visual()
	_hp_bar = HealthBar3D.attach(self, 0.95 if is_mini else 1.25, 0.85 if is_mini else 1.1, 0.11, Color(0.35, 0.88, 0.56, 1.0), false)
	_hp_bar.set_hp(hp, max_hp)


func _build_visual() -> void:
	var s := 0.62 if is_mini else 1.0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0 * s, 0.78 * s, 0.75 * s)
	col.shape = shape
	col.position = Vector3(0.0, 0.39 * s, 0.0)
	add_child(col)

	var spr := SpriteHelper25D.create_animated_sprite({
		"bounce": {"folder": "res://assets/textures/enemies_new/splitting_slime/", "prefix": "move_split", "count": 4, "fps": 7.0, "loop": true}
	}, 0.0050 * s, 0.50 * s, "bounce")
	spr.name = "PaperSlimeSprite"
	add_child(spr)


func _physics_process(delta: float) -> void:
	global_position.z = 0.0
	velocity.z = 0.0
	if is_dead:
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.x = move_toward(velocity.x, 0.0, 11.0 * delta)
		hop_timer -= delta
		if hop_timer <= 0.0:
			var player := get_tree().get_first_node_in_group("player") as Node3D
			if player:
				dir = 1 if player.global_position.x >= global_position.x else -1
			velocity.x = float(dir) * (3.0 if is_mini else 2.3)
			velocity.y = 7.2 if is_mini else 6.2
			hop_timer = 1.05 if is_mini else 1.45

	move_and_slide()

	var p := get_tree().get_first_node_in_group("player") as CharacterBody3D
	if p:
		var dx := p.global_position.x - global_position.x
		var dy := (p.global_position.y + 0.7) - (global_position.y + 0.4)
		var is_stomping := (p.global_position.y > global_position.y + 0.55 and p.velocity.y < -1.0)
		if absf(dx) < (0.85 if is_mini else 1.05) and absf(dy) < 0.85 and not is_stomping:
			var kb_dir := 1.0 if dx >= 0.0 else -1.0
			p.take_damage(contact_damage, Vector3(kb_dir * 4.2, 4.5, 0.0))


func on_stomped(_player: Node3D) -> void:
	take_damage(GameManager.get_stomp_damage())


func take_damage(amount: int, knockback: Vector3 = Vector3.ZERO) -> void:
	if is_dead:
		return
	hp = max(0, hp - amount)
	PaperVFX.spawn_damage_number(get_tree().current_scene, global_position + Vector3(0.0, 1.0, 0.0), amount)
	if _hp_bar:
		_hp_bar.set_hp(hp, max_hp)
	velocity += knockback * 0.6
	if hp <= 0:
		is_dead = true
		GameManager.add_coin(coin_drop)
		PaperVFX.spawn_confetti(get_tree().current_scene, global_position + Vector3(0.0, 0.4, 0.0), Color(0.35, 0.88, 0.56, 1.0), 14)
		if not is_mini and get_parent():
			for side in [-1, 1]:
				var mini := CharacterBody3D.new()
				mini.set_script(get_script())
				mini.set("is_mini", true)
				mini.position = position + Vector3(float(side) * 0.6, 0.4, 0.0)
				get_parent().call_deferred("add_child", mini)
		queue_free()
