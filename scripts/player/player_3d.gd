class_name Player3D
extends CharacterBody3D

@export_group("Di chuyển & Nhảy (Mobile 2.5D)")
@export var move_speed: float = 5.8
@export var ground_accel: float = 36.0
@export var ground_decel: float = 46.0
@export var air_accel: float = 25.0
@export var jump_velocity: float = 12.2
@export var double_jump_velocity: float = 11.4
@export var gravity_up: float = 28.0
@export var gravity_down: float = 44.8
@export var coyote_duration: float = 0.12
@export var jump_buffer_duration: float = 0.12

@export_group("Kỹ năng ngữ cảnh v1.1")
@export var charge_threshold: float = 0.60
@export var dash_speed: float = 13.5
@export var dash_duration: float = 0.18
@export var dash_cooldown: float = 1.40
@export var double_tap_window: float = 0.26

@export_group("Chiến đấu")
@export var projectile_scene: PackedScene

const KiriRigScript = preload("res://scripts/player/kiri_sprite_25d.gd")

@onready var kiri_rig: KiriRigScript = $VisualPivot/KiriRig
@onready var combat_pivot: Node3D = $CombatPivot
@onready var melee_area: Area3D = $CombatPivot/MeleeArea
@onready var muzzle: Marker3D = $CombatPivot/Muzzle

var facing_dir: int = 1
var jumps_remaining: int = 2
var coyote_timer: float = 0.0
var jump_buffer_timer: float = 0.0
var attack_cooldown_timer: float = 0.0
var invulnerable_timer: float = 0.0
var shield_regen_timer: float = 0.0
var mud_zones_count: int = 0
var wind_updraft_count: int = 0
var _was_on_floor: bool = true
var _prev_vy: float = 0.0
var _hp_bar: HealthBar3D = null
var _melee_box: BoxShape3D = null
var _last_melee_range: float = -1.0

# Trạng thái kỹ năng v1.1 (0 nút cảm ứng thêm)
var _charge_hold_time: float = 0.0
var _charge_ready: bool = false
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_dir: int = 1
var _last_tap_dir: int = 0
var _last_tap_time: float = 0.0
var _is_defeated: bool = false
var _is_victorious: bool = false


func _ready() -> void:
	add_to_group("player")
	GameManager.current_player = self
	if GameManager.checkpoint_position == Vector3.ZERO:
		GameManager.checkpoint_position = global_position
	GameManager.reset_player_vitals()

	GameManager.upgrades_changed.connect(_sync_rig_equipment)
	GameManager.weapons_changed.connect(_on_weapons_changed)
	GameManager.shield_changed.connect(_on_shield_changed)
	GameManager.player_hp_changed.connect(_on_player_hp_changed)
	GameManager.level_victory.connect(_on_level_victory)

	if kiri_rig:
		kiri_rig.footstep_triggered.connect(_on_footstep)

	_hp_bar = HealthBar3D.attach(self, 1.82, 1.15, 0.13, Color(0.2, 0.85, 0.38, 1.0), true)
	_on_player_hp_changed(GameManager.player_hp, GameManager.get_max_player_hp())
	_sync_rig_equipment()


func _exit_tree() -> void:
	if GameManager.current_player == self:
		GameManager.current_player = null


func _spawn_parent() -> Node:
	if get_parent() != null:
		return get_parent()
	var tree := get_tree()
	return tree.current_scene if tree != null else null


func _on_player_hp_changed(cur_hp: int, max_hp: int) -> void:
	if _hp_bar:
		_hp_bar.set_hp(cur_hp, max_hp)


func _on_weapons_changed(_weapons: Array, _active_index: int) -> void:
	_sync_rig_equipment()


func _on_shield_changed(_charges: int, _max_charges: int, _shield_level: int) -> void:
	if kiri_rig == null:
		return
	var active_w := GameManager.get_active_weapon()
	var w_lvl := GameManager.get_weapon_level(active_w.weapon_id) if active_w != null else 1
	kiri_rig.set_equipment(active_w, w_lvl, GameManager.shield_level, GameManager.shield_charges)


func _sync_rig_equipment() -> void:
	var active_w := GameManager.get_active_weapon()
	if melee_area and active_w != null and (active_w.kind == WeaponData.WeaponKind.MELEE_SWORD or active_w.kind == WeaponData.WeaponKind.MELEE_STAFF):
		if not is_equal_approx(_last_melee_range, active_w.max_range):
			var col := melee_area.get_node_or_null("CollisionShape3D") as CollisionShape3D
			if col and col.shape is BoxShape3D:
				if _melee_box == null:
					_melee_box = (col.shape as BoxShape3D).duplicate() as BoxShape3D
					col.shape = _melee_box
				_melee_box.size = Vector3(active_w.max_range, 1.5, 1.0)
				melee_area.position.x = active_w.max_range * 0.5 + 0.2
				_last_melee_range = active_w.max_range

	if kiri_rig == null:
		return
	var w_lvl := GameManager.get_weapon_level(active_w.weapon_id) if active_w != null else 1
	kiri_rig.set_equipment(
		active_w,
		w_lvl,
		GameManager.shield_level,
		GameManager.shield_charges
	)


func _on_footstep(_world_pos: Vector3) -> void:
	pass


func _physics_process(delta: float) -> void:
	global_position.z = 0.0
	velocity.z = 0.0

	if _is_defeated:
		velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
		if not is_on_floor():
			velocity.y -= gravity_down * delta
		move_and_slide()
		_update_character_animation(delta)
		return

	if _is_victorious:
		velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
		if not is_on_floor():
			velocity.y -= gravity_down * delta
		move_and_slide()
		_update_character_animation(delta)
		return

	_prev_vy = velocity.y
	_update_timers(delta)
	_check_double_tap_dash()
	_handle_movement(delta)
	_handle_jump(delta)
	_handle_actions(delta)
	move_and_slide()
	_check_stomp_on_enemies()
	_update_character_animation(delta)


func _update_timers(delta: float) -> void:
	if is_on_floor():
		coyote_timer = coyote_duration
		jumps_remaining = 2
	else:
		coyote_timer = maxf(0.0, coyote_timer - delta)

	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = jump_buffer_duration
	else:
		jump_buffer_timer = maxf(0.0, jump_buffer_timer - delta)

	attack_cooldown_timer = maxf(0.0, attack_cooldown_timer - delta)
	invulnerable_timer = maxf(0.0, invulnerable_timer - delta)
	_dash_timer = maxf(0.0, _dash_timer - delta)
	_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)

	var can_regen_shield := (GameManager.shield_level >= 5 or GameManager.is_charm_equipped("iron_shield"))
	if can_regen_shield and GameManager.shield_charges < GameManager.get_max_shield_charges():
		var regen_limit := 33.75 if GameManager.jade_shards >= 3 else 45.0
		if GameManager.is_charm_equipped("iron_shield"):
			regen_limit *= 0.75
		shield_regen_timer += delta
		if shield_regen_timer >= regen_limit:
			shield_regen_timer = 0.0
			GameManager.shield_charges += 1


func is_dash_on_cooldown() -> bool:
	return _dash_cooldown_timer > 0.0


func _check_double_tap_dash() -> void:
	if _dash_cooldown_timer > 0.0 or _dash_timer > 0.0:
		return
	if Input.is_action_just_pressed("dash"):
		var move_dir := Input.get_axis("move_left", "move_right")
		var d := 1 if move_dir > 0.1 else (-1 if move_dir < -0.1 else facing_dir)
		_trigger_paper_dash(d if d != 0 else 1)
		_last_tap_dir = 0
		_last_tap_time = 0.0
		return
	var tap_dir := 0
	if Input.is_action_just_pressed("move_right"):
		tap_dir = 1
	elif Input.is_action_just_pressed("move_left"):
		tap_dir = -1
	if tap_dir == 0:
		return
	var now := float(Time.get_ticks_msec()) * 0.001
	if tap_dir == _last_tap_dir and (now - _last_tap_time) <= double_tap_window:
		_trigger_paper_dash(tap_dir)
		_last_tap_dir = 0
		_last_tap_time = 0.0
	else:
		_last_tap_dir = tap_dir
		_last_tap_time = now


func _trigger_paper_dash(dir_x: int) -> void:
	_dash_dir = dir_x
	_set_facing(dir_x)
	_dash_timer = dash_duration
	_dash_cooldown_timer = dash_cooldown
	invulnerable_timer = maxf(invulnerable_timer, 0.18)
	velocity.x = float(_dash_dir) * dash_speed
	velocity.y = maxf(velocity.y, 0.5)
	AudioManager.play_sfx("dash", -4.0)
	PaperVFX.spawn_confetti(_spawn_parent(), global_position + Vector3(0.0, 0.75, 0.0), Color(0.32, 0.92, 0.78, 1.0), 10)


func _handle_movement(delta: float) -> void:
	if _dash_timer > 0.0:
		velocity.x = float(_dash_dir) * dash_speed
		velocity.y = 0.0
		return

	var input_x := Input.get_axis("move_left", "move_right")
	var jade_speed_mult := 1.1 if GameManager.jade_shards >= 1 else 1.0
	var charm_speed_mult := 1.12 if GameManager.is_charm_equipped("wind_foot") else 1.0
	var mud_mult := 1.0
	if mud_zones_count > 0:
		mud_mult = 0.65 if GameManager.jade_shards >= 1 else 0.5
	var target_vx := input_x * move_speed * jade_speed_mult * charm_speed_mult * mud_mult

	var accel := ground_accel if is_on_floor() else air_accel
	if absf(input_x) < 0.05 and is_on_floor():
		accel = ground_decel

	velocity.x = move_toward(velocity.x, target_vx, accel * delta)

	if input_x > 0.1 and facing_dir != 1:
		_set_facing(1)
	elif input_x < -0.1 and facing_dir != -1:
		_set_facing(-1)


func _set_facing(new_dir: int) -> void:
	facing_dir = new_dir
	if combat_pivot:
		combat_pivot.rotation.y = 0.0 if facing_dir == 1 else PI


func _handle_jump(delta: float) -> void:
	if _dash_timer > 0.0:
		return

	var mud_jump_mult := 0.65 if mud_zones_count > 0 else 1.0
	var jade_dj_mult := 1.12 if GameManager.jade_shards >= 4 else 1.0

	if jump_buffer_timer > 0.0:
		if coyote_timer > 0.0:
			velocity.y = jump_velocity * mud_jump_mult
			jumps_remaining = 1
			coyote_timer = 0.0
			jump_buffer_timer = 0.0
			AudioManager.play_sfx("jump", -5.0)
			if kiri_rig:
				kiri_rig.trigger_jump(false)
		elif jumps_remaining > 0:
			velocity.y = double_jump_velocity * mud_jump_mult * jade_dj_mult
			jumps_remaining = 0
			jump_buffer_timer = 0.0
			AudioManager.play_sfx("double_jump", -5.0)
			if kiri_rig:
				kiri_rig.trigger_jump(true)

	if Input.is_action_just_released("jump") and velocity.y > 0.0:
		velocity.y *= 0.5

	# Quạt gió đẩy lên (Wind Updraft)
	if wind_updraft_count > 0:
		velocity.y = move_toward(velocity.y, 11.5, 42.0 * delta)
		jumps_remaining = maxi(jumps_remaining, 1)
		return

	if not is_on_floor():
		var g := gravity_up if velocity.y > 0.0 else gravity_down
		velocity.y -= g * delta


func _update_character_animation(delta: float) -> void:
	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor:
		var impact := absf(_prev_vy)
		if impact > 5.0:
			AudioManager.play_sfx("land", -9.0)
		if kiri_rig:
			kiri_rig.trigger_land(impact)
	_was_on_floor = on_floor

	if kiri_rig:
		kiri_rig.update_animation(
			delta,
			velocity,
			facing_dir,
			on_floor,
			mud_zones_count > 0,
			invulnerable_timer
		)


func _handle_actions(delta: float) -> void:
	if Input.is_action_just_pressed("swap_weapon"):
		GameManager.swap_weapon()

	# Giữ nút Đánh >= 0.6s để Tụ lực Vũ khí (không cần thêm nút cảm ứng)
	if Input.is_action_just_pressed("attack"):
		_charge_hold_time = 0.0
		_charge_ready = false
		if attack_cooldown_timer <= 0.0:
			_perform_attack(false)
	elif Input.is_action_pressed("attack"):
		_charge_hold_time += delta
		if not _charge_ready and _charge_hold_time >= charge_threshold:
			_charge_ready = true
			AudioManager.play_sfx("charge_ready", -4.0)
			if OS.has_feature("mobile"):
				Input.vibrate_handheld(15)
			PaperVFX.spawn_confetti(_spawn_parent(), global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.88, 0.32, 1.0), 8)
	elif Input.is_action_just_released("attack"):
		if _charge_ready:
			_perform_attack(true)
		_charge_hold_time = 0.0
		_charge_ready = false


func _perform_attack(is_charged: bool = false) -> void:
	var w := GameManager.get_active_weapon()
	if w == null:
		return
	if not GameManager.consume_active_ammo(1):
		return
	attack_cooldown_timer = w.cooldown * (1.25 if is_charged else 1.0)
	var dmg := w.get_damage(GameManager.get_weapon_level(w.weapon_id))
	if GameManager.is_charm_equipped("hawk_eye") and (w.kind == WeaponData.WeaponKind.RANGED_SHURIKEN or w.kind == WeaponData.WeaponKind.RANGED_BOW or w.kind == WeaponData.WeaponKind.THROW_BOMB):
		dmg = int(round(float(dmg) * 1.15))
	if is_charged:
		dmg = int(round(float(dmg) * 1.45))
		if OS.has_feature("mobile"):
			Input.vibrate_handheld(20)

	if kiri_rig:
		kiri_rig.trigger_attack(w.kind, minf(0.22, w.cooldown))
	var w_sfx := "sword"
	match w.kind:
		WeaponData.WeaponKind.MELEE_SWORD: w_sfx = "sword"
		WeaponData.WeaponKind.MELEE_STAFF: w_sfx = "staff"
		WeaponData.WeaponKind.RANGED_SHURIKEN: w_sfx = "shuriken"
		WeaponData.WeaponKind.RANGED_BOW: w_sfx = "bow"
		WeaponData.WeaponKind.THROW_BOMB: w_sfx = "bomb_throw"
	AudioManager.play_sfx(w_sfx, 1.8 if is_charged else 0.8, 0.07)

	match w.kind:
		WeaponData.WeaponKind.MELEE_SWORD, WeaponData.WeaponKind.MELEE_STAFF:
			# 1. Đòn Bổ Bật Nảy (Air Pogo Strike) khi đang trên không với Kiếm hoặc Gậy
			if not is_on_floor() and not is_charged and _try_air_pogo_strike(w, dmg):
				return

			var kb := w.knockback_speed * (1.45 if is_charged else 1.0)
			var reach := w.max_range * (1.35 if is_charged else 1.0)
			var hit_targets: Dictionary = {}
			var my_center_y := global_position.y + 0.75
			for enemy in get_tree().get_nodes_in_group("stompable"):
				var enemy_3d := enemy as Node3D
				if enemy_3d == null or enemy_3d == self or not enemy_3d.has_method("take_damage"):
					continue
				var dx_raw := enemy_3d.global_position.x - global_position.x
				var forward_dx: float = dx_raw * float(facing_dir)
				var dy: float = absf((enemy_3d.global_position.y + 0.55) - my_center_y)
				# Gậy Tụ lực xoay 360 độ trúng cả 2 phía!
				var in_range := (absf(dx_raw) <= reach + 0.35) if (is_charged and w.kind == WeaponData.WeaponKind.MELEE_STAFF) else (forward_dx >= -0.30 and forward_dx <= reach + 0.25)
				if in_range and dy <= 1.5:
					hit_targets[enemy_3d] = true

			for target in hit_targets.keys():
				var syn_mult := GameManager.consume_synergy_multiplier(target)
				var final_dmg := int(round(float(dmg) * syn_mult))
				var hit_dir := (1 if target.global_position.x >= global_position.x else -1) if is_charged else facing_dir
				if target.has_method("take_weapon_damage"):
					target.take_weapon_damage(final_dmg, Vector3(hit_dir * kb, 3.0, 0.0), w.weapon_id, is_charged, false)
				else:
					target.take_damage(final_dmg, Vector3(hit_dir * kb, 2.5, 0.0))

			# Phá Tường Bìa Nứt bằng đòn Tụ lực
			if is_charged:
				_damage_cracked_walls_in_range(reach + 1.2)
				var sp_parent := _spawn_parent()
				if w.kind == WeaponData.WeaponKind.MELEE_SWORD and projectile_scene and sp_parent != null:
					# Kiếm Tụ lực phóng Sóng Gió Cắt Giấy xuyên hàng
					var wave := projectile_scene.instantiate()
					sp_parent.add_child(wave)
					wave.global_position = muzzle.global_position
					wave.reset_physics_interpolation()
					wave.setup(facing_dir, w, dmg, true, false)
				elif w.kind == WeaponData.WeaponKind.MELEE_STAFF:
					PaperVFX.spawn_confetti(sp_parent, global_position + Vector3(0.0, 0.85, 0.0), Color(1.0, 0.78, 0.35, 1.0), 16)

			if w.kind == WeaponData.WeaponKind.MELEE_STAFF and not is_on_floor():
				velocity.y = maxf(velocity.y, 6.2)

		WeaponData.WeaponKind.RANGED_SHURIKEN:
			var sp_parent := _spawn_parent()
			if projectile_scene and sp_parent != null:
				if is_charged:
					# Phi Tiêu Tụ lực phóng quạt 3 chiếc
					for vy_off in [-1.8, 0.0, 1.8]:
						var proj := projectile_scene.instantiate()
						sp_parent.add_child(proj)
						proj.global_position = muzzle.global_position
						proj.reset_physics_interpolation()
						proj.setup(facing_dir, w, dmg, false, true, vy_off)
				else:
					var proj := projectile_scene.instantiate()
					sp_parent.add_child(proj)
					proj.global_position = muzzle.global_position
					proj.reset_physics_interpolation()
					proj.setup(facing_dir, w, dmg, false, true, 0.0)

		WeaponData.WeaponKind.RANGED_BOW:
			var sp_parent := _spawn_parent()
			if projectile_scene and sp_parent != null:
				var proj := projectile_scene.instantiate()
				sp_parent.add_child(proj)
				proj.global_position = muzzle.global_position
				proj.reset_physics_interpolation()
				proj.setup(facing_dir, w, dmg, is_charged, false, 0.0)

		WeaponData.WeaponKind.THROW_BOMB:
			var sp_parent := _spawn_parent()
			if projectile_scene and sp_parent != null:
				var proj := projectile_scene.instantiate()
				sp_parent.add_child(proj)
				var spawn_pos := muzzle.global_position
				spawn_pos.y += 0.25
				proj.global_position = spawn_pos
				proj.reset_physics_interpolation()
				proj.setup(facing_dir, w, dmg, is_charged, false, 0.0)


func _try_air_pogo_strike(w: WeaponData, dmg: int) -> bool:
	var pogo_hit := false
	var reach_x := maxf(1.4, w.max_range * 0.65)
	for enemy in get_tree().get_nodes_in_group("stompable"):
		var e3d := enemy as Node3D
		if e3d == null or e3d == self or not e3d.has_method("take_damage"):
			continue
		var dx := absf(e3d.global_position.x - global_position.x)
		var dy := global_position.y - e3d.global_position.y
		if dx <= reach_x and dy >= -0.35 and dy <= 2.35:
			var syn_mult := GameManager.consume_synergy_multiplier(e3d)
			var pogo_dmg := int(round(float(dmg) * 1.1 * syn_mult))
			if e3d.has_method("take_weapon_damage"):
				e3d.take_weapon_damage(pogo_dmg, Vector3(facing_dir * 3.0, -1.0, 0.0), w.weapon_id, false, true)
			else:
				e3d.take_damage(pogo_dmg, Vector3(facing_dir * 3.0, -1.0, 0.0))
			pogo_hit = true

	if pogo_hit:
		var pogo_mult := 0.86 * (1.20 if GameManager.is_charm_equipped("spring_pogo") else 1.0)
		velocity.y = maxf(velocity.y, minf(jump_velocity * 1.04, jump_velocity * pogo_mult))
		jumps_remaining = 1
		if kiri_rig:
			kiri_rig.trigger_jump(false)
		PaperVFX.spawn_confetti(_spawn_parent(), global_position + Vector3(0.0, -0.15, 0.0), Color(1.0, 0.86, 0.28, 1.0), 12)
	return pogo_hit


func _damage_cracked_walls_in_range(reach: float) -> void:
	for wall in get_tree().get_nodes_in_group("cracked_wall"):
		var w3d := wall as Node3D
		if w3d and absf(w3d.global_position.x - global_position.x) <= reach and absf(w3d.global_position.y - global_position.y) <= 2.2:
			if w3d.has_method("shatter"):
				w3d.shatter()


func _check_stomp_on_enemies() -> void:
	if _prev_vy > 0.5 and velocity.y > 0.5:
		return
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider and collider.is_in_group("stompable") and col.get_normal().y > 0.6:
			if collider.has_method("on_stomped"):
				collider.on_stomped(self)
				AudioManager.play_sfx("stomp", -3.5)
				velocity.y = jump_velocity * 0.85
				jumps_remaining = 1
				if kiri_rig:
					kiri_rig.trigger_jump(false)
				break


func take_damage(amount: int = 12, knockback: Vector3 = Vector3.ZERO) -> void:
	if invulnerable_timer > 0.0 or _is_defeated or _is_victorious:
		return

	# Vật phẩm Bong Bóng Bìa chặn 100% 1 đòn và đẩy lùi quái gần
	if GameManager.consume_bubble_shield():
		invulnerable_timer = 0.85
		PaperVFX.spawn_confetti(_spawn_parent(), global_position + Vector3(0.0, 0.9, 0.0), Color(0.55, 0.92, 1.0, 1.0), 18)
		for enemy in get_tree().get_nodes_in_group("stompable"):
			var e3d := enemy as Node3D
			if e3d and e3d != self and absf(e3d.global_position.x - global_position.x) <= 3.5 and e3d.has_method("take_damage"):
				var push_dir := 1.0 if e3d.global_position.x >= global_position.x else -1.0
				e3d.take_damage(10, Vector3(push_dir * 8.0, 4.0, 0.0))
		return

	invulnerable_timer = 0.95
	shield_regen_timer = 0.0
	if kiri_rig:
		kiri_rig.trigger_hurt()

	var final_dmg := maxi(1, amount)
	if GameManager.shield_charges > 0:
		GameManager.shield_charges = max(0, GameManager.shield_charges - 1)
		var dmg_mult := 0.35 if GameManager.shield_level >= 5 else 0.5
		final_dmg = maxi(1, int(ceil(float(final_dmg) * dmg_mult)))
		AudioManager.play_sfx("shield_block", -3.5)
		PaperVFX.spawn_confetti(_spawn_parent(), global_position + Vector3(0, 0.8, 0), Color(0.4, 0.82, 1.0, 1.0), 10)
	else:
		AudioManager.play_sfx("hurt", -3.0)
		PaperVFX.spawn_confetti(_spawn_parent(), global_position + Vector3(0, 0.8, 0), Color(0.95, 0.3, 0.25, 1.0), 12)

	GameManager.player_hp = max(0, GameManager.player_hp - final_dmg)
	if knockback != Vector3.ZERO:
		velocity.x = knockback.x
		velocity.y = maxf(velocity.y, knockback.y)
	else:
		velocity.y = 5.5

	if GameManager.player_hp <= 0:
		if GameManager.is_charm_equipped("paper_revival") and not GameManager.revive_charm_used_this_level:
			GameManager.revive_charm_used_this_level = true
			GameManager.player_hp = maxi(1, int(round(float(GameManager.get_max_player_hp()) * 0.65)))
			invulnerable_timer = 2.2
			AudioManager.play_sfx("heal", 1.2, 0.03)
			var sp_parent := _spawn_parent()
			if sp_parent != null:
				PaperVFX.spawn_confetti(sp_parent, global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.88, 0.34, 1.0), 22)
				PaperVFX.spawn_heal_text(sp_parent, global_position + Vector3(0.0, 1.8, 0.0), "HỒI SINH GIẤY!")
			return
		GameManager.record_player_heart_loss()
		GameManager.player_hearts -= 1
		if GameManager.player_hearts > 0:
			_revive_in_place()
		elif DisplayServer.get_name() == "headless":
			GameManager.restart_current_level()
		else:
			_trigger_defeat_sequence()


func _trigger_defeat_sequence() -> void:
	if _is_defeated:
		return
	_is_defeated = true
	invulnerable_timer = 99.0
	velocity = Vector3(-float(facing_dir) * 2.8, 5.2, 0.0)
	if kiri_rig:
		kiri_rig.trigger_defeat()
	PaperVFX.spawn_confetti(_spawn_parent(), global_position + Vector3(0.0, 0.85, 0.0), Color(0.96, 0.30, 0.24, 1.0), 16)
	var tree := get_tree()
	if tree != null:
		tree.create_timer(0.55).timeout.connect(func():
			if is_instance_valid(self) and _is_defeated:
				GameManager.player_defeated.emit()
		)
	else:
		GameManager.player_defeated.emit()


func _on_level_victory(_reward_coins: int, _dropped_jade: bool, _next_path: String) -> void:
	if _is_victorious or _is_defeated:
		return
	_is_victorious = true
	invulnerable_timer = 99.0
	velocity = Vector3(0.0, jump_velocity * 0.70, 0.0)
	if kiri_rig:
		kiri_rig.trigger_victory()
	var sp := _spawn_parent()
	if sp != null:
		PaperVFX.spawn_confetti(sp, global_position + Vector3(-0.35, 1.25, 0.0), Color(1.0, 0.86, 0.28, 1.0), 16)
		PaperVFX.spawn_confetti(sp, global_position + Vector3(0.35, 1.35, 0.0), Color(0.38, 0.96, 0.62, 1.0), 16)


func _revive_in_place() -> void:
	global_position.y = maxf(global_position.y, 0.6)
	velocity = Vector3(0.0, 4.5, 0.0)
	invulnerable_timer = 2.0
	GameManager.reset_player_vitals()
	PaperVFX.spawn_confetti(_spawn_parent(), global_position + Vector3(0, 0.9, 0), Color(1.0, 0.85, 0.3, 1.0), 18)


func set_in_mud(entered: bool) -> void:
	mud_zones_count = max(0, mud_zones_count + (1 if entered else -1))


func set_in_wind(entered: bool) -> void:
	wind_updraft_count = max(0, wind_updraft_count + (1 if entered else -1))


func bounce_from_spring(power: float = 15.6) -> void:
	velocity.y = maxf(velocity.y, power)
	jumps_remaining = 1
	AudioManager.play_sfx("spring", -3.5)
	if kiri_rig:
		kiri_rig.trigger_jump(false)
	PaperVFX.spawn_confetti(_spawn_parent(), global_position + Vector3(0.0, 0.1, 0.0), Color(1.0, 0.72, 0.3, 1.0), 10)
