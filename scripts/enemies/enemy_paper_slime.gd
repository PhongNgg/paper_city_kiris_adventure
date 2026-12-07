class_name EnemyPaperSlime
extends CharacterBody3D

@export var is_mini: bool = false
@export var hp: int = 50
@export var contact_damage: int = 12
@export var coin_drop: int = 6
@export var patrol_range: float = 3.2
@export var aggro_range: float = 10.5

var max_hp: int = 50
var spawn_x: float = 0.0
var dir: int = -1
var gravity: float = 30.0
var hop_timer: float = 1.1
var _was_airborne: bool = false
var is_dead: bool = false
var _sprite: AnimatedSprite3D = null
var _hp_bar: HealthBar3D = null


func _ready() -> void:
	add_to_group("stompable")
	spawn_x = global_position.x
	var lvl := GameManager.current_level
	var hp_mult := GameManager.get_enemy_hp_mult(lvl)
	var dmg_mult := GameManager.get_enemy_dmg_mult(lvl)
	max_hp = int(round(float((20 + lvl) if is_mini else (46 + lvl * 3)) * hp_mult))
	hp = max_hp
	contact_damage = int(round(float(contact_damage) * dmg_mult))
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

	_sprite = SpriteHelper25D.create_animated_sprite({
		"bounce": {"folder": "res://assets/textures/enemies_new/splitting_slime/", "prefix": "move_split", "count": 4, "fps": 7.0, "loop": true}
	}, 0.0050 * s, 0.50 * s, "bounce")
	_sprite.name = "PaperSlimeSprite"
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	global_position.z = 0.0
	velocity.z = 0.0
	if is_dead:
		return
	var player := GameManager.get_player()
	if not is_mini and is_on_floor() and not _was_airborne and player != null and absf(player.global_position.x - global_position.x) > 22.0:
		return

	if not is_on_floor():
		_was_airborne = true
		velocity.y -= gravity * delta
		if _sprite:
			_sprite.scale = Vector3(0.92, 1.12, 1.0)
	else:
		# Khi Slime lớn đáp xuống gần Kiri, bắn 2 giọt bùn tầm ngắn sang hai bên!
		if _was_airborne:
			_was_airborne = false
			if not is_mini and player and absf(player.global_position.x - global_position.x) < 6.5:
				for side in [-1, 1]:
					EnemyProjectile.spawn(
						get_parent(),
						global_position + Vector3(float(side) * 0.45, 0.35, 0.0),
						Vector3(float(side) * 3.8, 3.6, 0.0),
						maxi(8, contact_damage - 2),
						Color(0.28, 0.88, 0.65, 1.0),
						0.16,
						1.25,
						0.48,
						0.6,
						false
					)
		velocity.x = move_toward(velocity.x, 0.0, 11.0 * delta)
		hop_timer -= delta
		# Nén người báo hiệu trước cú nhảy
		if _sprite:
			if hop_timer < 0.28:
				_sprite.scale = Vector3(1.22, 0.76, 1.0)
			else:
				_sprite.scale = Vector3.ONE
		if hop_timer <= 0.0:
			if player and absf(player.global_position.x - global_position.x) <= aggro_range:
				dir = 1 if player.global_position.x >= global_position.x else -1
			elif global_position.x <= spawn_x - patrol_range:
				dir = 1
			elif global_position.x >= spawn_x + patrol_range:
				dir = -1
			velocity.x = float(dir) * (3.2 if is_mini else 2.6)
			velocity.y = 7.4 if is_mini else 6.6
			hop_timer = 1.05 if is_mini else 1.55

	move_and_slide()

	if player:
		var dx := player.global_position.x - global_position.x
		var dy := (player.global_position.y + 0.7) - (global_position.y + 0.4)
		var is_stomping := (player.global_position.y > global_position.y + 0.55 and player.velocity.y < -1.0)
		if absf(dx) < (0.85 if is_mini else 1.05) and absf(dy) < 0.85 and not is_stomping:
			var kb_dir := 1.0 if dx >= 0.0 else -1.0
			player.take_damage(contact_damage, Vector3(kb_dir * 4.2, 4.5, 0.0))


func on_stomped(_player: Node3D) -> void:
	take_damage(GameManager.get_stomp_damage())


func take_damage(amount: int, knockback: Vector3 = Vector3.ZERO) -> void:
	if is_dead:
		return
	hp = max(0, hp - amount)
	AudioManager.play_sfx("hit", -5.5)
	PaperVFX.spawn_damage_number(get_parent(), global_position + Vector3(0.0, 1.0, 0.0), amount)
	if _hp_bar:
		_hp_bar.set_hp(hp, max_hp)
	velocity += knockback * 0.6
	if hp <= 0:
		is_dead = true
		AudioManager.play_sfx("enemy_die", -5.0)
		GameManager.add_coin(coin_drop)
		PaperVFX.spawn_confetti(get_parent(), global_position + Vector3(0.0, 0.4, 0.0), Color(0.35, 0.88, 0.56, 1.0), 14)
		if not is_mini and get_parent():
			for side in [-1, 1]:
				var mini := CharacterBody3D.new()
				mini.set_script(get_script())
				mini.set("is_mini", true)
				mini.position = position + Vector3(float(side) * 0.6, 0.4, 0.0)
				get_parent().call_deferred("add_child", mini)
		queue_free()
