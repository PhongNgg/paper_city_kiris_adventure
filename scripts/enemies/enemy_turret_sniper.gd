class_name EnemyTurretSniper
extends CharacterBody3D

@export var fire_range: float = 11.5
@export var hp: int = 52
@export var shot_damage: int = 16
@export var coin_drop: int = 9

var max_hp: int = 52
var cooldown: float = 1.5
var telegraph_timer: float = 0.0
var _burst_left: int = 0
var _burst_cd: float = 0.0
var is_dead: bool = false
var _aim_dir: int = -1
var _sprite: AnimatedSprite3D = null
var _laser_sight: MeshInstance3D = null
var _hp_bar: HealthBar3D = null


func _ready() -> void:
	add_to_group("stompable")
	var lvl := GameManager.current_level
	var hp_mult := GameManager.get_enemy_hp_mult(lvl)
	var dmg_mult := GameManager.get_enemy_dmg_mult(lvl)
	max_hp = int(round(float(46 + (lvl - 1) * 3) * hp_mult))
	hp = max_hp
	shot_damage = int(round(float(shot_damage) * dmg_mult))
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

	_sprite = SpriteHelper25D.create_animated_sprite({
		"fire": {"folder": "res://assets/textures/enemies_new/sniper_turret/", "prefix": "aim_fire", "count": 4, "fps": 6.0, "loop": true}
	}, 0.0054, 0.58, "fire")
	_sprite.name = "TurretSprite"
	add_child(_sprite)

	# Tia ngắm cảnh báo laser đỏ mảnh khi chuẩn bị bắn
	_laser_sight = MeshInstance3D.new()
	_laser_sight.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bar := BoxMesh.new()
	bar.size = Vector3(6.5, 0.05, 0.05)
	_laser_sight.mesh = bar
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(1.0, 0.25, 0.38, 0.68)
	lmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_laser_sight.material_override = lmat
	_laser_sight.visible = false
	add_child(_laser_sight)


func _physics_process(delta: float) -> void:
	global_position.z = 0.0
	if is_dead:
		return
	var player := GameManager.get_player()
	if player == null:
		return

	var dx := player.global_position.x - global_position.x
	if absf(dx) > fire_range:
		if _laser_sight:
			_laser_sight.visible = false
		return
	_aim_dir = 1 if dx >= 0.0 else -1
	if _sprite:
		_sprite.flip_h = (_aim_dir < 0)

	if _burst_left > 0:
		_burst_cd -= delta
		if _burst_cd <= 0.0:
			_burst_left -= 1
			_burst_cd = 0.22
			_fire_shot(player)
			if _burst_left <= 0:
				cooldown = 2.25
		return

	if telegraph_timer > 0.0:
		telegraph_timer -= delta
		if _sprite:
			_sprite.modulate = Color(1.65, 0.62, 0.72, 1.0)
		if _laser_sight:
			_laser_sight.visible = true
			_laser_sight.position = Vector3(float(_aim_dir) * 3.6, 0.62, 0.05)
		if telegraph_timer <= 0.0:
			if _sprite:
				_sprite.modulate = Color.WHITE
			if _laser_sight:
				_laser_sight.visible = false
			_burst_left = 3 if GameManager.is_endgame_level() else (2 if GameManager.get_current_chapter() >= 4 else 1)
			_burst_cd = 0.0
	else:
		cooldown -= delta
		if cooldown <= 0.0:
			telegraph_timer = 0.65
			AudioManager.play_sfx("boss_telegraph", -8.5)


func _fire_shot(player: Node3D) -> void:
	var origin := global_position + Vector3(float(_aim_dir) * 0.65, 0.62, 0.0)
	var vel := Vector3(float(_aim_dir) * 11.4, 0.0, 0.0)
	if player:
		var dy := clampf((player.global_position.y + 0.65) - origin.y, -2.0, 2.0)
		vel = Vector3(float(_aim_dir) * 11.2, dy * 1.45, 0.0).normalized() * 11.4
	AudioManager.play_sfx("boss_shoot", -5.5)
	EnemyProjectile.spawn(
		get_parent(),
		origin,
		vel,
		shot_damage,
		Color(1.0, 0.38, 0.52, 1.0),
		0.22,
		2.4,
		0.0,
		0.0,
		false
	)


func on_stomped(_player: Node3D) -> void:
	take_damage(GameManager.get_stomp_damage())


func take_damage(amount: int, _knockback: Vector3 = Vector3.ZERO) -> void:
	if is_dead:
		return
	hp = max(0, hp - amount)
	AudioManager.play_sfx("hit", -5.0)
	PaperVFX.spawn_damage_number(get_parent(), global_position + Vector3(0.0, 1.3, 0.0), amount)
	if _hp_bar:
		_hp_bar.set_hp(hp, max_hp)
	if hp <= 0:
		is_dead = true
		AudioManager.play_sfx("enemy_die", -4.5)
		GameManager.add_coin(coin_drop)
		PaperVFX.spawn_confetti(get_parent(), global_position + Vector3(0.0, 0.5, 0.0), Color(0.95, 0.32, 0.55, 1.0), 16)
		queue_free()
