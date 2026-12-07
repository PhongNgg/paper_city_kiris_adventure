extends CharacterBody3D

## Hệ thống Boss 5 Chương phân hóa rõ nét (tham khảo Hollow Knight, Shovel Knight, Cuphead, Kirby):
## - 3 Pha leo thang (Phase 1 -> Phase 2 Enraged -> Phase 3 Overdrive) + nhịp suy yếu STAGGERED nhận 1.4x sát thương
## - Mỗi Boss Chương sở hữu chiêu thức đặc trưng riêng + cảnh báo mặt đất & âm thanh rõ ràng

enum BossState {
	PATROL,
	TELEGRAPH,
	CHARGE,
	LEAP_SLAM,
	VOLLEY_CAST,
	METEOR_CAST,
	WEB_AMBUSH,
	SUBMERGE_ERUPT,
	LASER_SWEEP,
	TELEPORT_BLINK,
	STAGGERED,
	RECOVER,
	DEAD
}

enum BossAttack {
	CHARGE,
	LEAP_SLAM,
	VOLLEY,
	METEOR_RAIN,
	WEB_AMBUSH,
	SUBMERGE_ERUPT,
	LASER_SWEEP,
	TELEPORT_BLINK
}

const SLIME_SCRIPT = preload("res://scripts/enemies/enemy_paper_slime.gd")

@export var boss_name: String = "Cá Sấu Đuôi Gai"
@export var boss_chapter_index: int = 0
@export var max_hp: int = 350
@export var charge_speed: float = 10.2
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
var _prev_attack: int = -1
var dir: int = -1
var state_timer: float = 1.1
var gravity: float = 30.0
var battle_active: bool = false
var phase: int = 1 # 1 (>65%), 2 (30-65%), 3 (<=30% Major Boss)
var _attacks_since_stagger: int = 0
var _leap_launched: bool = false
var _charges_left: int = 1
var _burst_shots_left: int = 0
var _burst_timer: float = 0.0
var _sub_phase: int = 0
var _target_x: float = 224.0
var _anim_time: float = 0.0
var _flash_timer: float = 0.0
var _invuln_submerged: bool = false
var _hp_bar: HealthBar3D = null
var _spawned_minions: Array[Node] = []


func _ready() -> void:
	hp = max_hp
	add_to_group("stompable")
	if anim_sprite and anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation("idle"):
		anim_sprite.play("idle")
	_hp_bar = HealthBar3D.attach(self, 2.65, 2.1, 0.16, Color(0.95, 0.58, 0.16, 1.0), false)
	_hp_bar.set_hp(hp, max_hp)


func _spawn_parent() -> Node:
	return get_parent() if get_parent() != null else get_tree().current_scene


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
	AudioManager.play_sfx("boss_roar", 2.0, 0.04)


func _play_anim(anim_name: String) -> void:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return
	if anim_sprite.sprite_frames.has_animation(anim_name) and anim_sprite.animation != anim_name:
		anim_sprite.play(anim_name)


func _spawn_warning_marker(x_pos: float, col: Color, duration: float = 0.65, width: float = 1.65) -> void:
	var parent := _spawn_parent()
	if parent == null:
		return
	var marker := MeshInstance3D.new()
	marker.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m_key := "warn_cyl_%.2f" % width
	var cyl := EnemyProjectile._box_mesh_cache.get(m_key) as CylinderMesh
	if cyl == null:
		cyl = CylinderMesh.new()
		cyl.top_radius = width * 0.5
		cyl.bottom_radius = width * 0.5
		cyl.height = 0.06
		cyl.radial_segments = 12
		cyl.rings = 0
		EnemyProjectile._box_mesh_cache[m_key] = cyl
	marker.mesh = cyl
	var mat_key := "warn_mat_" + col.to_html(false)
	var mat := EnemyProjectile._mat_cache.get(mat_key) as StandardMaterial3D
	if mat == null:
		mat = StandardMaterial3D.new()
		mat.albedo_color = Color(col.r, col.g, col.b, 0.65).lightened(0.15)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		EnemyProjectile._mat_cache[mat_key] = mat
	marker.material_override = mat
	marker.position = Vector3(clampf(x_pos, arena_min_x + 0.6, arena_max_x - 0.6), 0.05, 0.0)
	parent.add_child(marker)
	var tw := marker.create_tween()
	tw.tween_property(marker, "scale", Vector3(1.18, 1.0, 1.18), duration * 0.5)
	tw.tween_property(marker, "scale", Vector3(0.2, 1.0, 0.2), duration * 0.5)
	tw.tween_callback(marker.queue_free)


func _physics_process(delta: float) -> void:
	global_position.z = 0.0
	velocity.z = 0.0
	if state == BossState.DEAD:
		return

	var player := GameManager.get_player()
	if not battle_active:
		if is_on_floor() and player != null and absf(player.global_position.x - global_position.x) > 26.0:
			return
		if not is_on_floor():
			velocity.y -= gravity * delta
		_play_anim("idle")
		move_and_slide()
		return

	_anim_time += delta
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and anim_sprite:
			anim_sprite.modulate = _get_phase_tint()
	if not is_on_floor() and state != BossState.WEB_AMBUSH and state != BossState.TELEPORT_BLINK:
		velocity.y -= gravity * delta

	state_timer -= delta

	match state:
		BossState.PATROL:
			var chase_spd := 2.7 + float(phase - 1) * 0.75
			if player:
				var dx_p := player.global_position.x - global_position.x
				if absf(dx_p) > 2.2:
					dir = 1 if dx_p > 0.0 else -1
			if global_position.x <= arena_min_x + 0.35:
				dir = 1
			elif global_position.x >= arena_max_x - 0.35:
				dir = -1
			velocity.x = move_toward(velocity.x, dir * chase_spd, 16.0 * delta)
			_play_anim("idle")
			if anim_sprite:
				anim_sprite.modulate = _get_phase_tint()
			if state_timer <= 0.0:
				_face_player(player)
				next_attack = _pick_next_attack(player)
				state = BossState.TELEGRAPH
				state_timer = 0.54 if phase == 1 else (0.42 if phase == 2 else 0.35)
				if next_attack in [BossAttack.CHARGE, BossAttack.LEAP_SLAM, BossAttack.SUBMERGE_ERUPT]:
					AudioManager.play_sfx("boss_growl", 1.2, 0.06)
				else:
					AudioManager.play_sfx("boss_telegraph", 0.5, 0.05)
				if player and next_attack in [BossAttack.LEAP_SLAM, BossAttack.SUBMERGE_ERUPT, BossAttack.WEB_AMBUSH]:
					_spawn_warning_marker(player.global_position.x, Color(1.0, 0.32, 0.26, 1.0), state_timer + 0.25, 2.2)

		BossState.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
			_face_player(player)
			_play_anim("attack")
			if anim_sprite:
				var pulse := 1.0 + sin(_anim_time * 32.0) * 0.12
				anim_sprite.modulate = _get_attack_telegraph_color(next_attack) * pulse
			if state_timer <= 0.0:
				if anim_sprite:
					anim_sprite.modulate = _get_phase_tint()
				_start_attack_state(next_attack, player)

		BossState.CHARGE:
			var spd := charge_speed * (1.0 + float(phase - 1) * 0.16)
			velocity.x = move_toward(velocity.x, dir * spd, 30.0 * delta)
			_play_anim("attack")
			var hit_edge := is_on_wall() or (dir < 0 and global_position.x <= arena_min_x + 0.15) or (dir > 0 and global_position.x >= arena_max_x - 0.15)
			if hit_edge or state_timer <= 0.0:
				AudioManager.play_sfx("boss_slam", 2.2, 0.05)
				PaperVFX.spawn_confetti(_spawn_parent(), global_position + Vector3(0.0, 0.9, 0.0), Color(0.98, 0.68, 0.32, 1.0), 14)
				# Ch.1 Cá Sấu / Ch.4 Robot húc tường rung rơi mảnh đá/tia điện từ trên xuống!
				if hit_edge and (boss_chapter_index == 0 or boss_chapter_index == 3) and phase >= 2:
					_spawn_sky_barrage(player)
				_charges_left -= 1
				if _charges_left > 0:
					_face_player(player)
					if hit_edge:
						dir = 1 if global_position.x <= arena_min_x + 1.0 else -1
					AudioManager.play_sfx("boss_attack", 1.5, 0.06)
					state_timer = 1.35
				else:
					velocity.x = 0.0
					_face_player(player)
					_enter_post_attack(hit_edge)

		BossState.LEAP_SLAM:
			_play_anim("attack")
			if not _leap_launched:
				_leap_launched = true
				_target_x = clampf(player.global_position.x if player else global_position.x + dir * 4.5, arena_min_x + 1.0, arena_max_x - 1.0)
				var dx := _target_x - global_position.x
				velocity.x = clampf(dx * 1.1, -9.2, 9.2)
				velocity.y = 14.4 if phase >= 2 else 13.0
				AudioManager.play_sfx("boss_jump", 1.2, 0.05)
			elif is_on_floor() and not _is_standing_on_player(player) and velocity.y <= 0.0:
				velocity.x = 0.0
				AudioManager.play_sfx("boss_slam", 2.5, 0.05)
				_spawn_slam_shockwaves()
				_apply_slam_impact_to_player(player)
				if phase >= 2 and boss_chapter_index == 0:
					_fire_boss_volley(player)
				_enter_post_attack(false)
			elif state_timer <= 0.0:
				_enter_post_attack(false)

		BossState.VOLLEY_CAST, BossState.METEOR_CAST:
			velocity.x = move_toward(velocity.x, 0.0, 16.0 * delta)
			_play_anim("attack")
			if state_timer <= 0.0:
				_enter_post_attack(false)

		BossState.WEB_AMBUSH:
			# Ch.2 Nhện Chúa: nhảy lên cao -> khóa vị trí Kiri -> lao thẳng xuống tỏa tơ!
			_play_anim("attack")
			if _sub_phase == 0:
				velocity.x = 0.0
				velocity.y = 13.5
				if global_position.y >= 5.6 or state_timer <= 0.0:
					_sub_phase = 1
					state_timer = 0.52 if phase >= 2 else 0.68
					_target_x = clampf(player.global_position.x if player else 224.0, arena_min_x + 1.4, arena_max_x - 1.4)
					global_position.x = _target_x
					reset_physics_interpolation()
					velocity = Vector3.ZERO
					for off in [-2.2, 0.0, 2.2]:
						_spawn_warning_marker(_target_x + off, Color(0.96, 0.35, 0.65, 1.0), state_timer + 0.1, 1.6)
					AudioManager.play_sfx("boss_telegraph", -4.0)
			elif _sub_phase == 1:
				velocity = Vector3.ZERO
				if state_timer <= 0.0:
					_sub_phase = 2
					velocity.y = -18.5
					AudioManager.play_sfx("boss_attack", 1.6, 0.05)
					state_timer = 1.0
			else:
				velocity.y -= gravity * delta
				if (is_on_floor() and not _is_standing_on_player(player)) or state_timer <= 0.0:
					velocity = Vector3.ZERO
					AudioManager.play_sfx("boss_slam", 2.2, 0.05)
					_spawn_slam_shockwaves()
					_apply_slam_impact_to_player(player)
					_fire_boss_volley(player)
					_enter_post_attack(false)

		BossState.SUBMERGE_ERUPT:
			# Ch.3 Quái Vật Bùn Giấy: lặn xuống vũng mực đen, di chuyển dưới chân Kiri rồi trồi lên nổ sóng bùn!
			if _sub_phase == 0:
				_invuln_submerged = true
				if anim_sprite:
					anim_sprite.modulate = Color(0.18, 0.45, 0.48, 0.35)
					anim_sprite.scale = Vector3(1.25, 0.38, 1.0)
				if player:
					var dx := player.global_position.x - global_position.x
					velocity.x = clampf(dx * 2.8, -8.0, 8.0)
				if state_timer <= 0.0:
					_sub_phase = 1
					velocity.x = 0.0
					state_timer = 0.38
					_spawn_warning_marker(global_position.x, Color(0.18, 0.92, 0.88, 1.0), 0.42, 2.6)
					AudioManager.play_sfx("boss_telegraph", -4.0)
			else:
				velocity.x = 0.0
				if state_timer <= 0.0:
					_invuln_submerged = false
					if anim_sprite:
						anim_sprite.modulate = _get_phase_tint()
						anim_sprite.scale = Vector3(1.18, 1.18, 1.0) if is_major_boss else Vector3.ONE
					velocity.y = 8.5
					AudioManager.play_sfx("boss_slam", 2.2, 0.05)
					AudioManager.play_sfx("boss_roar", 1.0, 0.08)
					_spawn_slam_shockwaves()
					_fire_boss_volley(player)
					if phase >= 2:
						_try_spawn_sludge_minion()
					_enter_post_attack(false)

		BossState.LASER_SWEEP:
			# Ch.4 Robot Carton: loạt tia laser cao/thấp liên hoàn buộc Kiri nhảy xen kẽ!
			velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
			_face_player(player)
			_play_anim("attack")
			_burst_timer -= delta
			if _burst_shots_left > 0 and _burst_timer <= 0.0:
				_burst_shots_left -= 1
				_burst_timer = 0.24 if phase >= 2 else 0.30
				var is_high := (_burst_shots_left % 2 == 1)
				var y_off := 1.75 if is_high else 0.52
				var origin := global_position + Vector3(float(dir) * 1.0, y_off, 0.0)
				var spd := 12.2 + float(phase - 1) * 1.3
				AudioManager.play_sfx("boss_shoot", -4.0)
				EnemyProjectile.spawn(
					_spawn_parent(),
					origin,
					Vector3(float(dir) * spd, 0.0, 0.0),
					projectile_damage,
					Color(0.28, 0.96, 1.0, 1.0) if is_high else Color(1.0, 0.45, 0.16, 1.0),
					0.24,
					2.4,
					0.0,
					0.0,
					true
				)
			if _burst_shots_left <= 0 and state_timer <= 0.0:
				_enter_post_attack(false)

		BossState.TELEPORT_BLINK:
			# Ch.5 Kiến Trúc Sư: gấp giấy dịch chuyển tức thời sang phía bên kia Kiri + phóng vòng sao vàng!
			if _sub_phase == 0:
				velocity = Vector3.ZERO
				if anim_sprite:
					anim_sprite.modulate = Color(1.0, 0.88, 0.38, 0.25)
				if state_timer <= 0.0:
					var side := -1.0 if (player and player.global_position.x > 224.0) else 1.0
					var dest_x := clampf((player.global_position.x if player else 224.0) + side * 4.2, arena_min_x + 1.2, arena_max_x - 1.2)
					global_position.x = dest_x
					global_position.y = 1.0
					reset_physics_interpolation()
					_face_player(player)
					if anim_sprite:
						anim_sprite.modulate = _get_phase_tint()
					PaperVFX.spawn_confetti(_spawn_parent(), global_position + Vector3(0.0, 1.2, 0.0), Color(1.0, 0.84, 0.32, 1.0), 18)
					AudioManager.play_sfx("dash", -3.0)
					_fire_boss_volley(player)
					if phase >= 2:
						_spawn_sky_barrage(player)
					_sub_phase = 1
					state_timer = 0.48
			else:
				velocity.x = 0.0
				if state_timer <= 0.0:
					_enter_post_attack(false)

		BossState.STAGGERED:
			# Nhịp hở phản công (tham khảo Hollow Knight): Boss thở dốc ánh vàng, nhận 1.4x sát thương!
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			_play_anim("idle")
			if anim_sprite:
				var glow := 1.15 + sin(_anim_time * 18.0) * 0.20
				anim_sprite.modulate = Color(1.25 * glow, 1.12 * glow, 0.65, 1.0)
			if state_timer <= 0.0:
				if anim_sprite:
					anim_sprite.modulate = _get_phase_tint()
				state = BossState.PATROL
				state_timer = 0.72

		BossState.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
			_play_anim("idle")
			if anim_sprite:
				anim_sprite.modulate = _get_phase_tint()
			if state_timer <= 0.0:
				state = BossState.PATROL
				state_timer = 0.78 if phase == 1 else (0.58 if phase == 2 else 0.42)

	if anim_sprite:
		anim_sprite.flip_h = (dir < 0)

	move_and_slide()
	global_position.x = clampf(global_position.x, arena_min_x, arena_max_x)

	# Va chạm với Kiri (khi Boss không đang lặn/dịch chuyển hoặc choáng)
	if player and not _invuln_submerged and state != BossState.TELEPORT_BLINK:
		var dx := player.global_position.x - global_position.x
		var dy := (player.global_position.y + 0.7) - (global_position.y + 0.85)
		var standing_on_player := _is_standing_on_player(player)
		var boss_crushing_top := standing_on_player or (
			absf(dx) < 1.95
			and global_position.y > player.global_position.y + 0.35
			and (global_position.y - player.global_position.y) < 2.65
		)
		if boss_crushing_top:
			# Chống lỗi Boss đứng kẹt trên đầu Kiri: đẩy Kiri trượt ra xa, gây sát thương và cho Boss rơi xuống đất
			var arena_mid := (arena_min_x + arena_max_x) * 0.5
			var kb_dir := (1.0 if dx > 0.0 else -1.0) if absf(dx) > 0.15 else (1.0 if global_position.x < arena_mid else -1.0)
			AudioManager.play_sfx("boss_slam", 1.8, 0.05)
			player.take_damage(heavy_damage, Vector3(kb_dir * 11.5, 5.8, 0.0))
			# Kể cả khi Kiri đang bất tử (invulnerable), vẫn tách ngang để Boss không bao giờ đứng lên đầu Kiri
			if player is CharacterBody3D:
				(player as CharacterBody3D).velocity.x = kb_dir * 11.5
			player.global_position.x = clampf(player.global_position.x + kb_dir * 1.15, arena_min_x + 0.5, arena_max_x - 0.5)
			velocity.y = minf(velocity.y, -5.0)
		elif state != BossState.STAGGERED:
			var is_stomping := (player.global_position.y > global_position.y + 1.25 and player.velocity.y < -1.0)
			if absf(dx) < 1.85 and absf(dy) < 1.35 and not is_stomping:
				var dmg := heavy_damage if state in [BossState.CHARGE, BossState.LEAP_SLAM, BossState.WEB_AMBUSH] else contact_damage
				var kb_dir := 1.0 if dx >= 0.0 else -1.0
				AudioManager.play_sfx("boss_attack", 1.4, 0.06)
				player.take_damage(dmg, Vector3(kb_dir * 6.5, 5.8, 0.0))


func _is_standing_on_player(player: Node3D) -> bool:
	if player == null:
		return false
	for i in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		if col and col.get_collider() == player and col.get_normal().y > 0.35:
			return true
	return false


func _apply_slam_impact_to_player(player: Node3D) -> void:
	if player == null:
		return
	var dx := player.global_position.x - global_position.x
	if absf(dx) <= 3.6 and player.global_position.y <= global_position.y + 2.4:
		var arena_mid := (arena_min_x + arena_max_x) * 0.5
		var kb_dir := (1.0 if dx > 0.0 else -1.0) if absf(dx) > 0.15 else (1.0 if global_position.x < arena_mid else -1.0)
		player.take_damage(heavy_damage, Vector3(kb_dir * 11.5, 6.2, 0.0))
		if player is CharacterBody3D:
			(player as CharacterBody3D).velocity.x = kb_dir * 11.5


func _start_attack_state(atk: BossAttack, player: Node3D) -> void:
	_sub_phase = 0
	match atk:
		BossAttack.CHARGE:
			state = BossState.CHARGE
			_charges_left = 3 if (phase >= 3 and boss_chapter_index == 0) else (2 if (phase >= 2 or is_major_boss) else 1)
			AudioManager.play_sfx("boss_attack", 1.8, 0.06)
			state_timer = 1.55
		BossAttack.LEAP_SLAM:
			state = BossState.LEAP_SLAM
			_leap_launched = false
			state_timer = 2.1
		BossAttack.VOLLEY:
			state = BossState.VOLLEY_CAST
			AudioManager.play_sfx("boss_attack", 1.0, 0.06)
			_fire_boss_volley(player)
			state_timer = 0.45 if phase >= 2 else 0.62
		BossAttack.METEOR_RAIN:
			state = BossState.METEOR_CAST
			AudioManager.play_sfx("boss_growl", 1.2, 0.06)
			_spawn_sky_barrage(player)
			state_timer = 0.50 if phase >= 2 else 0.68
		BossAttack.WEB_AMBUSH:
			state = BossState.WEB_AMBUSH
			AudioManager.play_sfx("boss_jump", 1.0, 0.05)
			state_timer = 0.52
		BossAttack.SUBMERGE_ERUPT:
			state = BossState.SUBMERGE_ERUPT
			state_timer = 0.85 if phase >= 2 else 1.05
		BossAttack.LASER_SWEEP:
			state = BossState.LASER_SWEEP
			_burst_shots_left = 4 if phase >= 2 else 3
			_burst_timer = 0.05
			state_timer = 1.35
		BossAttack.TELEPORT_BLINK:
			state = BossState.TELEPORT_BLINK
			state_timer = 0.34
			PaperVFX.spawn_confetti(_spawn_parent(), global_position + Vector3(0.0, 1.1, 0.0), Color(1.0, 0.84, 0.32, 1.0), 14)


func _enter_post_attack(force_stagger: bool) -> void:
	_attacks_since_stagger += 1
	if force_stagger or _attacks_since_stagger >= (3 if phase >= 2 else 4):
		_attacks_since_stagger = 0
		state = BossState.STAGGERED
		state_timer = 1.25 if phase <= 2 else 1.05
	else:
		state = BossState.RECOVER
		state_timer = 0.55 if phase == 1 else (0.38 if phase == 2 else 0.30)


func _get_phase_tint() -> Color:
	if phase >= 3:
		return Color(1.24, 0.78, 0.78, 1.0)
	if phase == 2:
		return Color(1.14, 0.90, 0.88, 1.0)
	return Color.WHITE


func _get_attack_telegraph_color(atk: BossAttack) -> Color:
	match atk:
		BossAttack.CHARGE: return Color(1.65, 0.45, 0.42, 1.0)
		BossAttack.LEAP_SLAM: return Color(1.55, 1.05, 0.32, 1.0)
		BossAttack.VOLLEY: return Color(1.38, 0.62, 1.6, 1.0)
		BossAttack.METEOR_RAIN: return Color(0.55, 1.35, 1.65, 1.0)
		BossAttack.WEB_AMBUSH: return Color(1.55, 0.48, 1.05, 1.0)
		BossAttack.SUBMERGE_ERUPT: return Color(0.32, 1.50, 1.42, 1.0)
		BossAttack.LASER_SWEEP: return Color(0.42, 1.55, 1.70, 1.0)
		BossAttack.TELEPORT_BLINK: return Color(1.65, 1.40, 0.45, 1.0)
	return Color(1.5, 0.6, 0.4, 1.0)


func _face_player(player: Node3D) -> void:
	if player:
		dir = 1 if player.global_position.x >= global_position.x else -1


func _pick_next_attack(player: Node3D) -> BossAttack:
	# Mỗi Boss Chương có bộ kỹ năng riêng + phản ứng theo khoảng cách tới Kiri, không lặp 2 chiêu giống nhau liên tiếp
	var pool: Array[int] = []
	match boss_chapter_index:
		0: # Ch1 Cá Sấu Thiết Giáp: càn lướt + dậm sóng đất + bắn đá vòng cung
			pool = [BossAttack.CHARGE, BossAttack.LEAP_SLAM, BossAttack.VOLLEY, BossAttack.METEOR_RAIN]
		1: # Ch2 Nhện Chúa: phục kích từ trần + bắn tơ làm chậm + lao nhanh
			pool = [BossAttack.WEB_AMBUSH, BossAttack.VOLLEY, BossAttack.CHARGE, BossAttack.METEOR_RAIN]
		2: # Ch3 Quái Vật Bùn Giấy: lặn mực đen trồi lên + mưa bùn + dậm sóng độc
			pool = [BossAttack.SUBMERGE_ERUPT, BossAttack.VOLLEY, BossAttack.LEAP_SLAM, BossAttack.METEOR_RAIN]
		3: # Ch4 Robot Carton: loạt tia laser cao/thấp + phản lực húc + mưa tên lửa
			pool = [BossAttack.LASER_SWEEP, BossAttack.CHARGE, BossAttack.METEOR_RAIN, BossAttack.LEAP_SLAM]
		_: # Ch5 Kiến Trúc Sư: dịch chuyển origami + vòng sao vàng + mưa giáo + lướt chéo
			pool = [BossAttack.TELEPORT_BLINK, BossAttack.VOLLEY, BossAttack.METEOR_RAIN, BossAttack.CHARGE, BossAttack.LEAP_SLAM]

	# Ưu tiên phản ứng theo khoảng cách thực tế tới Kiri
	if player:
		var dist := absf(player.global_position.x - global_position.x)
		if dist < 3.4:
			var close_pref := BossAttack.LEAP_SLAM
			if boss_chapter_index == 1: close_pref = BossAttack.WEB_AMBUSH
			elif boss_chapter_index == 2: close_pref = BossAttack.SUBMERGE_ERUPT
			elif boss_chapter_index == 4: close_pref = BossAttack.TELEPORT_BLINK
			if int(close_pref) != _prev_attack and randf() < 0.58:
				_prev_attack = int(close_pref)
				return close_pref
		elif dist > 7.5:
			var far_pref := BossAttack.CHARGE
			if boss_chapter_index == 3: far_pref = BossAttack.LASER_SWEEP
			elif boss_chapter_index == 4: far_pref = BossAttack.TELEPORT_BLINK
			if int(far_pref) != _prev_attack and randf() < 0.55:
				_prev_attack = int(far_pref)
				return far_pref

	var candidates: Array[int] = []
	for a in pool:
		if a != _prev_attack:
			candidates.append(a)
	if candidates.is_empty():
		candidates = pool
	var chosen: int = candidates[randi() % candidates.size()]
	_prev_attack = chosen
	return chosen as BossAttack


func _try_spawn_sludge_minion() -> void:
	# Giới hạn tối đa 1 slime con sống cùng lúc để đấu trường không bị rối
	var alive: Array[Node] = []
	for m in _spawned_minions:
		if is_instance_valid(m):
			alive.append(m)
	_spawned_minions = alive
	if _spawned_minions.size() >= 1:
		return
	var parent := _spawn_parent()
	if parent == null:
		return
	var mini := CharacterBody3D.new()
	mini.set_script(SLIME_SCRIPT)
	mini.set("is_mini", true)
	mini.position = Vector3(clampf(global_position.x + float(dir) * 1.4, arena_min_x + 1.0, arena_max_x - 1.0), 1.0, 0.0)
	parent.add_child(mini)
	_spawned_minions.append(mini)


func _spawn_slam_shockwaves() -> void:
	var wave_spd := 9.8 if phase >= 2 else 8.2
	var col := Color(1.0, 0.55, 0.22, 1.0)
	if boss_chapter_index == 2: col = Color(0.18, 0.92, 0.88, 1.0)
	elif boss_chapter_index == 3: col = Color(0.32, 0.95, 1.0, 1.0)
	elif boss_chapter_index == 4: col = Color(1.0, 0.84, 0.32, 1.0)
	PaperVFX.spawn_confetti(_spawn_parent(), global_position + Vector3(0.0, 0.25, 0.0), col, 20)
	for side in [-1, 1]:
		EnemyProjectile.spawn(
			_spawn_parent(),
			Vector3(global_position.x + float(side) * 0.9, 0.35, 0.0),
			Vector3(float(side) * wave_spd, 0.0, 0.0),
			projectile_damage,
			col,
			0.28,
			2.4,
			0.0,
			0.8 if boss_chapter_index == 2 else 0.0,
			true
		)


func _fire_boss_volley(player: Node3D) -> void:
	AudioManager.play_sfx("boss_shoot", -3.5)
	var origin := global_position + Vector3(float(dir) * 0.95, 1.08, 0.0)
	var parent := _spawn_parent()

	if boss_chapter_index == 4:
		# Ch.5 Kiến Trúc Sư: Quạt 5 phi đao sao origami mạ vàng tỏa góc hình học
		var count := 5 if phase >= 2 else 4
		for i in range(count):
			var ang := lerpf(-0.42, 0.65, float(i) / float(maxi(1, count - 1)))
			var spd := 9.6 if phase >= 2 else 8.2
			EnemyProjectile.spawn(
				parent, origin,
				Vector3(float(dir) * cos(ang) * spd, sin(ang) * spd, 0.0),
				projectile_damage, Color(1.0, 0.84, 0.32, 1.0), 0.25, 2.8, 0.0, 0.0, false
			)
		return

	var shot_count := 4 if (phase >= 2 or is_major_boss) else 3
	var base_spd := 9.2 if phase >= 2 else 7.8
	var is_slowing := (boss_chapter_index == 1 or boss_chapter_index == 2)
	var shot_col := Color(0.95, 0.35, 0.85, 1.0)
	if boss_chapter_index == 0: shot_col = Color(0.96, 0.66, 0.28, 1.0)
	elif boss_chapter_index == 2: shot_col = Color(0.16, 0.88, 0.85, 1.0)
	elif boss_chapter_index == 3: shot_col = Color(0.32, 0.95, 1.0, 1.0)

	for i in range(shot_count):
		var vy := (2.6 + float(i) * 1.4) if boss_chapter_index == 2 else (-0.25 + float(i) * 1.25)
		var vx := float(dir) * (base_spd + float(i) * 0.65)
		if player and i == 0 and boss_chapter_index != 2:
			var to_p := (player.global_position + Vector3(0.0, 0.55, 0.0) - origin).normalized()
			vx = to_p.x * base_spd
			vy = to_p.y * base_spd
		EnemyProjectile.spawn(
			parent,
			origin,
			Vector3(vx, vy, 0.0),
			projectile_damage,
			shot_col,
			0.24,
			2.8,
			0.42 if boss_chapter_index == 2 else (0.16 if i > 0 else 0.0),
			1.0 if is_slowing else 0.0,
			false
		)


func _spawn_sky_barrage(player: Node3D) -> void:
	AudioManager.play_sfx("boss_shoot", -3.5)
	var count := 6 if phase >= 3 else (5 if (phase >= 2 or is_major_boss) else 4)
	var center_x := clampf(player.global_position.x if player else 224.0, arena_min_x + 2.5, arena_max_x - 2.5)
	var drop_col := Color(0.32, 0.88, 1.0, 1.0)
	if boss_chapter_index == 0: drop_col = Color(0.96, 0.62, 0.28, 1.0)
	elif boss_chapter_index == 1: drop_col = Color(0.94, 0.42, 0.78, 1.0)
	elif boss_chapter_index == 2: drop_col = Color(0.18, 0.92, 0.88, 1.0)
	elif boss_chapter_index == 4: drop_col = Color(1.0, 0.86, 0.34, 1.0)

	PaperVFX.spawn_confetti(_spawn_parent(), global_position + Vector3(0.0, 1.8, 0.0), drop_col, 16)
	for i in range(count):
		var offset_x := (float(i) - float(count - 1) * 0.5) * 2.55
		var drop_x := clampf(center_x + offset_x, arena_min_x + 0.8, arena_max_x - 0.8)
		_spawn_warning_marker(drop_x, drop_col, 0.65, 1.35)
		EnemyProjectile.spawn(
			_spawn_parent(),
			Vector3(drop_x, 7.2 + float(i % 2) * 0.8, 0.0),
			Vector3(0.0, -6.2 if phase >= 2 else -5.0, 0.0),
			projectile_damage,
			drop_col,
			0.25,
			2.6,
			0.12,
			0.0,
			false
		)


func on_stomped(_player: Node3D) -> void:
	if state == BossState.DEAD or _invuln_submerged:
		return
	take_damage(GameManager.get_stomp_damage())


func take_damage(amount: int, _knockback: Vector3 = Vector3.ZERO) -> void:
	if state == BossState.DEAD or _invuln_submerged:
		return
	if not battle_active:
		activate_boss()
	var mult := 1.4 if state == BossState.STAGGERED else 1.0
	var final_dmg := maxi(1, int(round(float(amount) * mult)))
	hp = max(0, hp - final_dmg)
	AudioManager.play_sfx("hit", -4.5)
	PaperVFX.spawn_damage_number(_spawn_parent(), global_position + Vector3(0.0, 2.25, 0.0), final_dmg)
	sync_hp_bar()
	GameManager.boss_hp_changed.emit(hp, max_hp, boss_name)

	# Chuyển Pha 2 (<= 65% HP) và Pha 3 (<= 30% HP với Boss Khủng)
	if phase == 1 and hp > 0 and hp <= int(max_hp * 0.65):
		phase = 2
		AudioManager.set_boss_phase(2)
		AudioManager.play_sfx("boss_roar", 2.4, 0.04)
		PaperVFX.spawn_confetti(_spawn_parent(), global_position + Vector3(0, 1.2, 0), Color(1.0, 0.35, 0.25, 1.0), 26)
	elif phase == 2 and is_major_boss and hp > 0 and hp <= int(max_hp * 0.30):
		phase = 3
		AudioManager.set_boss_phase(3)
		AudioManager.play_sfx("boss_roar", 2.8, 0.03)
		PaperVFX.spawn_confetti(_spawn_parent(), global_position + Vector3(0, 1.3, 0), Color(1.0, 0.82, 0.22, 1.0), 34)

	if anim_sprite:
		anim_sprite.modulate = Color(2.2, 2.2, 2.2, 1.0)
		_flash_timer = 0.08
	if hp <= 0:
		state = BossState.DEAD
		_invuln_submerged = false
		for m in _spawned_minions:
			if is_instance_valid(m):
				m.queue_free()
		_spawned_minions.clear()
		if col_shape:
			col_shape.set_deferred("disabled", true)
		AudioManager.play_sfx("boss_defeat", -2.0)
		PaperVFX.spawn_confetti(_spawn_parent(), global_position + Vector3(0, 1.0, 0), Color(1.0, 0.45, 0.25, 1.0), 36)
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
