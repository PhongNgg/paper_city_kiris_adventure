class_name EnemyShieldBearer
extends CharacterBody3D

enum ShieldState { PATROL, BASH_WINDUP, SHIELD_BASH, RECOVER }

@export var patrol_range: float = 2.6
@export var move_speed: float = 1.5
@export var bash_speed: float = 7.2
@export var hp: int = 75
@export var contact_damage: int = 16
@export var coin_drop: int = 10

var max_hp: int = 75
var dir: int = -1
var spawn_x: float = 0.0
var gravity: float = 30.0
var is_dead: bool = false
var _shield_broken: bool = false
var _state: ShieldState = ShieldState.PATROL
var _state_timer: float = 0.0
var _bash_cooldown: float = 1.0
var _sprite: AnimatedSprite3D = null
var _hp_bar: HealthBar3D = null


func _ready() -> void:
	add_to_group("stompable")
	spawn_x = global_position.x
	var lvl := GameManager.current_level
	var hp_mult := GameManager.get_enemy_hp_mult(lvl)
	var dmg_mult := GameManager.get_enemy_dmg_mult(lvl)
	max_hp = int(round(float(65 + (lvl - 1) * 4) * hp_mult))
	hp = max_hp
	contact_damage = int(round(float(contact_damage) * dmg_mult))
	if GameManager.is_endgame_level(lvl):
		move_speed *= 1.25
	_build_visual()
	_hp_bar = HealthBar3D.attach(self, 1.55, 1.2, 0.12, Color(0.95, 0.62, 0.2, 1.0), false)
	_hp_bar.set_hp(hp, max_hp)


func _build_visual() -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.15, 1.2, 0.85)
	col.shape = shape
	col.position = Vector3(0.0, 0.6, 0.0)
	add_child(col)

	_sprite = SpriteHelper25D.create_animated_sprite({
		"walk": {"folder": "res://assets/textures/enemies_new/shield_bearer/", "prefix": "walk", "count": 4, "fps": 8.0, "loop": true},
		"guard": {"folder": "res://assets/textures/enemies_new/shield_bearer/", "prefix": "guard_bash_stagger", "count": 4, "fps": 10.0, "loop": false}
	}, 0.0062, 0.72, "walk")
	_sprite.name = "ShieldBearerSprite"
	add_child(_sprite)


func _physics_process(delta: float) -> void:
	global_position.z = 0.0
	velocity.z = 0.0
	if is_dead:
		return
	var player := GameManager.get_player()
	if _state == ShieldState.PATROL and is_on_floor() and player != null and absf(player.global_position.x - global_position.x) > 22.0:
		return
	if not is_on_floor():
		velocity.y -= gravity * delta

	_bash_cooldown = maxf(0.0, _bash_cooldown - delta)

	match _state:
		ShieldState.PATROL:
			if _sprite:
				_sprite.modulate = Color(1.0, 0.85, 0.78, 1.0) if _shield_broken else Color.WHITE
				if _sprite.animation != "walk":
					_sprite.play("walk")
			if player and absf(player.global_position.x - global_position.x) < 6.0:
				var dx_p := player.global_position.x - global_position.x
				dir = 1 if dx_p >= 0.0 else -1
				# Khi ở cự ly gần (< 4.3m) và còn khiên -> tụ lực húc khiên có cảnh báo rõ ràng!
				if not _shield_broken and absf(dx_p) < 4.3 and absf(player.global_position.y - global_position.y) < 1.6 and _bash_cooldown <= 0.0 and is_on_floor():
					_state = ShieldState.BASH_WINDUP
					_state_timer = 0.44
					velocity.x = 0.0
					AudioManager.play_sfx("boss_telegraph", -8.0)
					if _sprite:
						_sprite.play("guard")
			else:
				if global_position.x <= spawn_x - patrol_range:
					dir = 1
				elif global_position.x >= spawn_x + patrol_range:
					dir = -1
			if _state == ShieldState.PATROL:
				velocity.x = float(dir) * move_speed

		ShieldState.BASH_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
			_state_timer -= delta
			if _sprite:
				_sprite.modulate = Color(1.55, 1.15, 0.45, 1.0)
			if _state_timer <= 0.0:
				_state = ShieldState.SHIELD_BASH
				_state_timer = 0.38
				velocity.x = float(dir) * bash_speed
				AudioManager.play_sfx("dash", -5.0)
				PaperVFX.spawn_confetti(get_parent(), global_position + Vector3(-dir * 0.4, 0.3, 0.0), Color(0.95, 0.78, 0.38, 1.0), 8)

		ShieldState.SHIELD_BASH:
			velocity.x = float(dir) * bash_speed
			_state_timer -= delta
			if _sprite:
				_sprite.modulate = Color(1.25, 0.95, 0.72, 1.0)
			if _state_timer <= 0.0 or is_on_wall():
				_state = ShieldState.RECOVER
				_state_timer = 0.85
				_bash_cooldown = 2.4
				velocity.x = 0.0

		ShieldState.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 16.0 * delta)
			_state_timer -= delta
			if _sprite:
				_sprite.modulate = Color(0.88, 0.88, 0.96, 1.0)
			if _state_timer <= 0.0:
				_state = ShieldState.PATROL

	if _sprite:
		_sprite.flip_h = (dir < 0)
	move_and_slide()

	if player:
		var dx := player.global_position.x - global_position.x
		var dy := (player.global_position.y + 0.7) - (global_position.y + 0.6)
		var is_stomping := (player.global_position.y > global_position.y + 0.9 and player.velocity.y < -1.0)
		if absf(dx) < 1.18 and absf(dy) < 1.05 and not is_stomping:
			var kb_dir := 1.0 if dx >= 0.0 else -1.0
			var dmg := contact_damage + (6 if _state == ShieldState.SHIELD_BASH else 0)
			player.take_damage(dmg, Vector3(kb_dir * (7.8 if _state == ShieldState.SHIELD_BASH else 5.8), 5.2, 0.0))


func on_stomped(_player: Node3D) -> void:
	take_weapon_damage(GameManager.get_stomp_damage(), Vector3.ZERO, "stomp", false, true)


func take_weapon_damage(amount: int, knockback: Vector3, weapon_id: String, is_charged: bool, from_above: bool) -> void:
	if is_dead:
		return
	var player := GameManager.get_player() as Node3D
	var hitting_front := false
	if player and not from_above:
		var p_side := 1 if player.global_position.x >= global_position.x else -1
		hitting_front = (p_side == dir)

	# Trong pha RECOVER sau khi húc hụt, Kiri có thể đánh xuyên khiên!
	if not _shield_broken and _state != ShieldState.RECOVER and hitting_front and not is_charged and weapon_id in ["sword", "shuriken"]:
		AudioManager.play_sfx("shield_block", -4.0)
		PaperVFX.spawn_confetti(get_parent(), global_position + Vector3(float(dir) * 0.6, 0.7, 0.0), Color(0.65, 0.85, 1.0, 1.0), 8)
		velocity.x = -float(dir) * 2.5
		return

	if not _shield_broken and (weapon_id in ["staff", "bomb"] or is_charged):
		_shield_broken = true
		_state = ShieldState.RECOVER
		_state_timer = 0.75
		AudioManager.play_sfx("cracked_break", -3.5)
		PaperVFX.spawn_confetti(get_parent(), global_position + Vector3(float(dir) * 0.6, 0.7, 0.0), Color(0.95, 0.75, 0.35, 1.0), 16)

	take_damage(amount, knockback)


func take_damage(amount: int, knockback: Vector3 = Vector3.ZERO) -> void:
	if is_dead:
		return
	hp = max(0, hp - amount)
	AudioManager.play_sfx("hit", -5.0)
	PaperVFX.spawn_damage_number(get_parent(), global_position + Vector3(0.0, 1.4, 0.0), amount)
	if _hp_bar:
		_hp_bar.set_hp(hp, max_hp)
	velocity += knockback * 0.65
	if hp <= 0:
		is_dead = true
		AudioManager.play_sfx("enemy_die", -4.5)
		GameManager.add_coin(coin_drop)
		PaperVFX.spawn_confetti(get_parent(), global_position + Vector3(0.0, 0.6, 0.0), Color(0.85, 0.65, 0.38, 1.0), 18)
		queue_free()
