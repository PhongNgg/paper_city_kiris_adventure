class_name EnemyPaperWasp
extends CharacterBody3D

enum WaspState { HOVER, TELEGRAPH, SWOOP_DIVE, RECOVER }

@export var patrol_width: float = 3.2
@export var hover_speed: float = 1.7
@export var hp: int = 32
@export var contact_damage: int = 12
@export var coin_drop: int = 7

var max_hp: int = 32
var origin_pos: Vector3 = Vector3.ZERO
var _t: float = 0.0
var is_dead: bool = false
var _state: WaspState = WaspState.HOVER
var _state_timer: float = 0.0
var _attack_cd: float = 1.6
var _swoop_target: Vector3 = Vector3.ZERO
var _will_shoot: bool = false
var _sprite: AnimatedSprite3D = null
var _hp_bar: HealthBar3D = null


func _ready() -> void:
	add_to_group("stompable")
	origin_pos = global_position
	var lvl := GameManager.current_level
	var hp_mult := GameManager.get_enemy_hp_mult(lvl)
	var dmg_mult := GameManager.get_enemy_dmg_mult(lvl)
	max_hp = int(round(float(28 + (lvl - 1) * 2) * hp_mult))
	hp = max_hp
	contact_damage = int(round(float(contact_damage) * dmg_mult))
	_build_visual()
	_hp_bar = HealthBar3D.attach(self, 0.82, 0.95, 0.11, Color(1.0, 0.82, 0.18, 1.0), false)
	_hp_bar.set_hp(hp, max_hp)


func _build_visual() -> void:
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.48
	col.shape = sph
	add_child(col)

	_sprite = SpriteHelper25D.create_animated_sprite({
		"fly": {"folder": "res://assets/textures/enemies_new/paper_wasp/", "prefix": "fly_sting", "count": 4, "fps": 12.0, "loop": true}
	}, 0.0048, 0.0, "fly")
	_sprite.name = "PaperWaspSprite"
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	global_position.z = 0.0
	if is_dead:
		return
	var player := GameManager.get_player()
	if _state == WaspState.HOVER and player != null and absf(player.global_position.x - global_position.x) > 22.0:
		return
	_t += delta
	_attack_cd = maxf(0.0, _attack_cd - delta)

	if _sprite and player:
		_sprite.flip_h = (player.global_position.x < global_position.x)

	match _state:
		WaspState.HOVER:
			if _sprite:
				_sprite.modulate = Color.WHITE
			var target_x := origin_pos.x + sin(_t * hover_speed) * patrol_width
			var target_y := origin_pos.y + sin(_t * hover_speed * 2.1) * 0.55
			global_position.x = move_toward(global_position.x, target_x, 3.4 * delta)
			global_position.y = move_toward(global_position.y, target_y, 2.8 * delta)
			if player and _attack_cd <= 0.0:
				var dx := absf(player.global_position.x - global_position.x)
				if dx < 6.4 and player.global_position.y < global_position.y + 0.5:
					_state = WaspState.TELEGRAPH
					_state_timer = 0.36
					_will_shoot = (dx >= 4.0)
					_swoop_target = Vector3(player.global_position.x, maxf(0.95, player.global_position.y + 0.65), 0.0)

		WaspState.TELEGRAPH:
			_state_timer -= delta
			global_position.y += 1.4 * delta # Nhấc nhẹ lên lấy đà bổ nhào / bắn gai
			if _sprite:
				_sprite.modulate = Color(1.6, 0.72, 0.45, 1.0)
			if _state_timer <= 0.0:
				if _sprite:
					_sprite.modulate = Color.WHITE
				if _will_shoot and player:
					var aim := (player.global_position + Vector3(0.0, 0.6, 0.0) - global_position).normalized()
					AudioManager.play_sfx("boss_shoot", -6.5)
					EnemyProjectile.spawn(
						get_parent(),
						global_position + Vector3(0.0, -0.2, 0.0),
						Vector3(aim.x * 8.6, aim.y * 8.6, 0.0),
						contact_damage,
						Color(1.0, 0.82, 0.24, 1.0),
						0.19,
						2.2,
						0.0,
						0.0,
						false
					)
					_state = WaspState.RECOVER
					_state_timer = 0.45
					_attack_cd = 2.4
				else:
					AudioManager.play_sfx("dash", -6.5)
					_state = WaspState.SWOOP_DIVE
					_state_timer = 0.55

		WaspState.SWOOP_DIVE:
			_state_timer -= delta
			global_position = global_position.move_toward(_swoop_target, 9.6 * delta)
			if global_position.distance_to(_swoop_target) < 0.28 or _state_timer <= 0.0:
				_state = WaspState.RECOVER
				_state_timer = 0.75
				_attack_cd = 2.6

		WaspState.RECOVER:
			_state_timer -= delta
			global_position.y = move_toward(global_position.y, origin_pos.y, 4.2 * delta)
			if _state_timer <= 0.0:
				_state = WaspState.HOVER

	if player:
		var dx := player.global_position.x - global_position.x
		var dy := (player.global_position.y + 0.7) - global_position.y
		var is_stomping := (player.global_position.y > global_position.y + 0.35 and player.velocity.y < -1.0)
		if absf(dx) < 0.92 and absf(dy) < 0.85 and not is_stomping:
			var kb_dir := 1.0 if dx >= 0.0 else -1.0
			player.take_damage(contact_damage, Vector3(kb_dir * 4.5, 4.5, 0.0))


func on_stomped(_player: Node3D) -> void:
	take_damage(GameManager.get_stomp_damage())


func take_damage(amount: int, _knockback: Vector3 = Vector3.ZERO) -> void:
	if is_dead:
		return
	hp = max(0, hp - amount)
	AudioManager.play_sfx("hit", -5.5)
	PaperVFX.spawn_damage_number(get_parent(), global_position + Vector3(0.0, 0.9, 0.0), amount)
	if _hp_bar:
		_hp_bar.set_hp(hp, max_hp)
	if hp <= 0:
		is_dead = true
		AudioManager.play_sfx("enemy_die", -5.0)
		GameManager.add_coin(coin_drop)
		PaperVFX.spawn_confetti(get_parent(), global_position, Color(1.0, 0.82, 0.25, 1.0), 14)
		queue_free()
