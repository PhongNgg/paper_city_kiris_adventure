extends CharacterBody3D

enum BossState { PATROL, TELEGRAPH, CHARGE, LEAP_SLAM, VOLLEY_CAST, METEOR_CAST, RECOVER, DEAD }
enum BossAttack { CHARGE, LEAP_SLAM, VOLLEY, METEOR_RAIN }

@export var boss_name: String = "Cá Sấu Đuôi Gai"
@export var max_hp: int = 350
@export var charge_speed: float = 9.8
@export var contact_damage: int = 20
@export var heavy_damage: int = 32
@export var projectile_damage: int = 16
@export var arena_min_x: float = 216.0
@export var arena_max_x: float = 232.6
@export var coin_reward: int = 60
@export var is_major_boss: bool = false
@export var intro_line: String = "Không ai được bước qua vạch kẻ của quận này!"
@export var next_level_path: String = ""
@export var portrait_path: String = "res://assets/textures/bosses_2d/boss_ch1_croc/idle.png"

@onready var anim_sprite: AnimatedSprite3D = get_node_or_null("AnimatedSprite3D")
@onready var col_shape: CollisionShape3D = get_node_or_null("CollisionShape3D")

var hp: int
var state: BossState = BossState.PATROL
var next_attack: BossAttack = BossAttack.CHARGE
var dir: int = -1
var state_timer: float = 1.2
var gravity: float = 30.0
var battle_active: bool = false
var enraged: bool = false
var _attack_cycle: int = 0
var _leap_launched: bool = false
var _charges_left: int = 1
var _anim_time: float = 0.0
var _hp_bar: HealthBar3D = null

func _ready() -> void:
	hp = max_hp
	add_to_group("stompable")
	if anim_sprite and anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation("idle"):
		anim_sprite.play("idle")
	_hp_bar = HealthBar3D.attach(self, 2.65, 2.1, 0.16, Color(0.95, 0.58, 0.16, 1.0), false)
	_hp_bar.set_hp(hp, max_hp)

func sync_hp_bar() -> void:
	if _hp_bar:
		_hp_bar.set_hp(hp, max_hp)

func set_boss_frames(frames: SpriteFrames, new_portrait: String = "") -> void:
	if not new_portrait.is_empty():
		portrait_path = new_portrait
	if anim_sprite and frames:
		anim_sprite.sprite_frames = frames
		if frames.has_animation("idle"):
			anim_sprite.play("idle")

func activate_boss() -> void:
	if battle_active:
		return
	battle_active = true
	GameManager.boss_hp_changed.emit(hp, max_hp, boss_name)
	AudioManager.play_boss_bgm()
	var p_path := portrait_path
	if p_path.is_empty() and anim_sprite and anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation("idle"):
		var tex := anim_sprite.sprite_frames.get_frame_texture("idle", 0)
		if tex:
			p_path = tex.resource_path
	GameManager.story_message_requested.emit(boss_name, intro_line, p_path)

func _play_anim(anim_name: String) -> void:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return
	if anim_sprite.sprite_frames.has_animation(anim_name) and anim_sprite.animation != anim_name:
		anim_sprite.play(anim_name)

func _physics_process(delta: float) -> void:
	global_position.z = 0.0
	velocity.z = 0.0
	if state == BossState.DEAD:
		return

	_anim_time += delta
	if not is_on_floor():
		velocity.y -= gravity * delta

	if not battle_active:
		_play_anim("idle")
		move_and_slide()
		return

	var player := get_tree().get_first_node_in_group("player") as CharacterBody3D
	state_timer -= delta
	match state:
		BossState.PATROL:
			# Chủ động áp sát Kiri thay vì đi tuần bị động
			var chase_spd := 3.5 if enraged else 2.6
			if player:
				var dx_p := player.global_position.x - global_position.x
				if absf(dx_p) > 2.2:
					dir = 1 if dx_p > 0.0 else -1
			if global_position.x <= arena_min_x + 0.3:
				dir = 1
			elif global_position.x >= arena_max_x - 0.3:
				dir = -1
			velocity.x = move_toward(velocity.x, dir * chase_spd, 16.0 * delta)
			_play_anim("idle")
			if anim_sprite:
				anim_sprite.modulate = Color(1.16, 0.88, 0.88, 1.0) if enraged else Color.WHITE
			if state_timer <= 0.0:
				_face_player(player)
				next_attack = _pick_next_attack()
				state = BossState.TELEGRAPH
				state_timer = 0.42 if enraged else 0.58
		BossState.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
			_face_player(player)
			_play_anim("attack")
			if anim_sprite:
				match next_attack:
					BossAttack.CHARGE:
						anim_sprite.modulate = Color(1.65, 0.45, 0.42, 1.0)
					BossAttack.LEAP_SLAM:
						anim_sprite.modulate = Color(1.55, 1.05, 0.32, 1.0)
					BossAttack.VOLLEY:
						anim_sprite.modulate = Color(1.38, 0.62, 1.6, 1.0)
					BossAttack.METEOR_RAIN:
						anim_sprite.modulate = Color(0.55, 1.35, 1.65, 1.0)
			if state_timer <= 0.0:
				if anim_sprite:
					anim_sprite.modulate = Color.WHITE
				match next_attack:
					BossAttack.CHARGE:
						state = BossState.CHARGE
						_charges_left = 2 if (enraged or is_major_boss) else 1
						state_timer = 1.6
					BossAttack.LEAP_SLAM:
						state = BossState.LEAP_SLAM
						_leap_launched = false
						state_timer = 2.2
					BossAttack.VOLLEY:
						state = BossState.VOLLEY_CAST
						_fire_boss_volley(player)
						state_timer = 0.50 if enraged else 0.68
					BossAttack.METEOR_RAIN:
						state = BossState.METEOR_CAST
						_spawn_sky_barrage(player)
						state_timer = 0.55 if enraged else 0.72
		BossState.CHARGE:
			var spd := charge_speed * (1.22 if enraged else 1.0)
			velocity.x = move_toward(velocity.x, dir * spd, 28.0 * delta)
			_play_anim("attack")
			var hit_edge := is_on_wall() or (dir < 0 and global_position.x <= arena_min_x + 0.15) or (dir > 0 and global_position.x >= arena_max_x - 0.15)
			if hit_edge or state_timer <= 0.0:
				PaperVFX.spawn_confetti(get_tree().current_scene, global_position + Vector3(0.0, 0.9, 0.0), Color(0.98, 0.68, 0.32, 1.0), 12)
				_charges_left -= 1
				if _charges_left > 0:
					# Không bị choáng — xoay người húc bồi pha 2 ngay!
					_face_player(player)
					if hit_edge:
						dir = 1 if global_position.x <= arena_min_x + 1.0 else -1
					state_timer = 1.4
				else:
					velocity.x = 0.0
					_face_player(player)
					state = BossState.RECOVER
					state_timer = 0.40 if enraged else 0.58
		BossState.LEAP_SLAM:
			_play_anim("attack")
			if not _leap_launched:
				_leap_launched = true
				var target_x := clampf(player.global_position.x if player else global_position.x + dir * 4.5, arena_min_x + 1.0, arena_max_x - 1.0)
				var dx := target_x - global_position.x
				velocity.x = clampf(dx * 1.0, -8.5, 8.5)
				velocity.y = 14.2 if enraged else 13.0
			elif is_on_floor() and velocity.y <= 0.0:
				velocity.x = 0.0
				_spawn_slam_shockwaves()
				state = BossState.RECOVER
				state_timer = 0.42 if enraged else 0.62
			elif state_timer <= 0.0:
				state = BossState.PATROL
				state_timer = 0.9
		BossState.VOLLEY_CAST, BossState.METEOR_CAST:
			velocity.x = move_toward(velocity.x, 0.0, 16.0 * delta)
			_play_anim("attack")
			if state_timer <= 0.0:
				state = BossState.PATROL
				state_timer = 0.85 if enraged else 1.15
		BossState.RECOVER:
			# Nhịp hồi ngắn sau chiêu (Boss vẫn chủ động phòng thủ, không bao giờ bị choáng đứng im)
			velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
			_play_anim("idle")
			if anim_sprite:
				anim_sprite.modulate = Color(1.16, 0.88, 0.88, 1.0) if enraged else Color.WHITE
			if state_timer <= 0.0:
				state = BossState.PATROL
				state_timer = 0.85 if enraged else 1.15

	if anim_sprite:
		anim_sprite.flip_h = (dir < 0)

	move_and_slide()
	global_position.x = clampf(global_position.x, arena_min_x, arena_max_x)

	# Reliable contact damage check with Player (Boss không còn trạng thái Stunned)
	if player:
		var dx := player.global_position.x - global_position.x
		var dy := (player.global_position.y + 0.7) - (global_position.y + 0.85)
		var is_stomping := (player.global_position.y > global_position.y + 1.25 and player.velocity.y < -1.0)
		if absf(dx) < 1.88 and absf(dy) < 1.35 and not is_stomping:
			var dmg := heavy_damage if state in [BossState.CHARGE, BossState.LEAP_SLAM] else contact_damage
			var kb_dir := 1.0 if dx >= 0.0 else -1.0
			player.take_damage(dmg, Vector3(kb_dir * 6.5, 5.8, 0.0))

func _face_player(player: Node3D) -> void:
	if player:
		dir = 1 if player.global_position.x >= global_position.x else -1

func _pick_next_attack() -> BossAttack:
	var idx := _attack_cycle % 4
	_attack_cycle += 1
	match idx:
		0:
			return BossAttack.CHARGE
		1:
			return BossAttack.LEAP_SLAM
		2:
			return BossAttack.VOLLEY
		_:
			return BossAttack.METEOR_RAIN

func _spawn_slam_shockwaves() -> void:
	var wave_spd := 9.8 if enraged else 8.2
	PaperVFX.spawn_confetti(get_tree().current_scene, global_position + Vector3(0.0, 0.25, 0.0), Color(1.0, 0.65, 0.25, 1.0), 20)
	for side in [-1, 1]:
		EnemyProjectile.spawn(
			get_tree().current_scene,
			Vector3(global_position.x + float(side) * 0.9, 0.35, 0.0),
			Vector3(float(side) * wave_spd, 0.0, 0.0),
			projectile_damage,
			Color(1.0, 0.55, 0.22, 1.0),
			0.28,
			2.4,
			0.0,
			0.0,
			true
		)

func _fire_boss_volley(player: Node3D) -> void:
	var shot_count := 4 if (enraged or is_major_boss) else 3
	var base_spd := 9.2 if enraged else 7.8
	var origin := global_position + Vector3(float(dir) * 0.95, 1.05, 0.0)
	for i in range(shot_count):
		var vy := -0.3 + float(i) * 1.25
		var vx := float(dir) * (base_spd + float(i) * 0.65)
		if player and i == 0:
			var to_p := (player.global_position + Vector3(0.0, 0.55, 0.0) - origin).normalized()
			vx = to_p.x * base_spd
			vy = to_p.y * base_spd
		EnemyProjectile.spawn(
			get_tree().current_scene,
			origin,
			Vector3(vx, vy, 0.0),
			projectile_damage,
			Color(0.95, 0.35, 0.85, 1.0),
			0.24,
			2.8,
			0.16 if i > 0 else 0.0,
			0.0,
			false
		)

func _spawn_sky_barrage(player: Node3D) -> void:
	var count := 5 if (enraged or is_major_boss) else 4
	var center_x := clampf(player.global_position.x if player else 224.0, arena_min_x + 2.5, arena_max_x - 2.5)
	PaperVFX.spawn_confetti(get_tree().current_scene, global_position + Vector3(0.0, 1.8, 0.0), Color(0.35, 0.85, 1.0, 1.0), 16)
	for i in range(count):
		var offset_x := (float(i) - float(count - 1) * 0.5) * 2.55
		var drop_x := clampf(center_x + offset_x, arena_min_x + 0.8, arena_max_x - 0.8)
		EnemyProjectile.spawn(
			get_tree().current_scene,
			Vector3(drop_x, 7.2 + float(i % 2) * 0.8, 0.0),
			Vector3(0.0, -5.8 if enraged else -4.8, 0.0),
			projectile_damage,
			Color(0.32, 0.88, 1.0, 1.0),
			0.25,
			2.6,
			0.12,
			0.0,
			false
		)

func on_stomped(_player: Node3D) -> void:
	if state == BossState.DEAD:
		return
	take_damage(GameManager.get_stomp_damage())

func take_damage(amount: int, _knockback: Vector3 = Vector3.ZERO) -> void:
	if state == BossState.DEAD:
		return
	if not battle_active:
		activate_boss()
	hp = max(0, hp - amount)
	PaperVFX.spawn_damage_number(get_tree().current_scene, global_position + Vector3(0.0, 2.25, 0.0), amount)
	sync_hp_bar()
	GameManager.boss_hp_changed.emit(hp, max_hp, boss_name)
	if not enraged and hp > 0 and hp <= int(max_hp * 0.5):
		enraged = true
		PaperVFX.spawn_confetti(get_tree().current_scene, global_position + Vector3(0, 1.1, 0), Color(1.0, 0.25, 0.25, 1.0), 24)
	if anim_sprite:
		anim_sprite.modulate = Color(2.2, 2.2, 2.2, 1.0)
		get_tree().create_timer(0.08).timeout.connect(func():
			if is_instance_valid(anim_sprite) and state != BossState.DEAD:
				anim_sprite.modulate = Color.WHITE
		)
	if hp <= 0:
		state = BossState.DEAD
		if col_shape:
			col_shape.set_deferred("disabled", true)
		PaperVFX.spawn_confetti(get_tree().current_scene, global_position + Vector3(0, 1.0, 0), Color(1.0, 0.45, 0.25, 1.0), 32)
		GameManager.on_boss_defeated(coin_reward, is_major_boss, next_level_path)
		if not GameManager.boss_rush_mode:
			AudioManager.play_stage_bgm()
		if anim_sprite and anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation("die"):
			anim_sprite.modulate = Color.WHITE
			anim_sprite.play("die")
			get_tree().create_timer(0.48).timeout.connect(func():
				if is_instance_valid(self):
					queue_free()
			)
		else:
			queue_free()
