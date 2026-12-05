class_name Player3D
extends CharacterBody3D

@export_group("Di chuyển & Nhảy (Mobile 2.5D)")
@export var move_speed: float = 7.8
@export var ground_accel: float = 55.0
@export var ground_decel: float = 70.0
@export var air_accel: float = 38.0
@export var jump_velocity: float = 12.2
@export var double_jump_velocity: float = 11.4
@export var gravity_up: float = 28.0
@export var gravity_down: float = 44.8
@export var coyote_duration: float = 0.12
@export var jump_buffer_duration: float = 0.12

@export_group("Chiến đấu")
@export var projectile_scene: PackedScene

const KiriRigScript = preload("res://scripts/player/kiri_sprite_25d.gd")

@onready var visual_pivot: Node3D = $VisualPivot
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
var _was_on_floor: bool = true
var _prev_vy: float = 0.0
var _hp_bar: HealthBar3D = null


func _ready() -> void:
	add_to_group("player")
	if GameManager.checkpoint_position == Vector3.ZERO:
		GameManager.checkpoint_position = global_position
	GameManager.reset_player_vitals()

	GameManager.upgrades_changed.connect(_sync_rig_equipment)
	GameManager.weapons_changed.connect(_on_weapons_changed)
	GameManager.shield_changed.connect(_on_shield_changed)
	GameManager.player_hp_changed.connect(_on_player_hp_changed)

	if kiri_rig:
		kiri_rig.footstep_triggered.connect(_on_footstep)

	_hp_bar = HealthBar3D.attach(self, 1.82, 1.15, 0.13, Color(0.2, 0.85, 0.38, 1.0), true)
	_on_player_hp_changed(GameManager.player_hp, GameManager.get_max_player_hp())
	_sync_rig_equipment()


func _on_player_hp_changed(cur_hp: int, max_hp: int) -> void:
	if _hp_bar:
		_hp_bar.set_hp(cur_hp, max_hp)


func _on_weapons_changed(_weapons: Array, _active_index: int) -> void:
	_sync_rig_equipment()


func _on_shield_changed(_charges: int, _max_charges: int, _shield_level: int) -> void:
	_sync_rig_equipment()


func _sync_rig_equipment() -> void:
	var active_w := GameManager.get_active_weapon()
	# Tự động co giãn vùng va chạm MeleeArea theo tầm đánh của vũ khí cận chiến đang cầm (Kiếm 1.5m / Gậy 2.6m)
	if melee_area and active_w != null and (active_w.kind == WeaponData.WeaponKind.MELEE_SWORD or active_w.kind == WeaponData.WeaponKind.MELEE_STAFF):
		var col := melee_area.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if col and col.shape is BoxShape3D:
			var box := (col.shape as BoxShape3D).duplicate() as BoxShape3D
			box.size = Vector3(active_w.max_range, 1.5, 1.0)
			col.shape = box
			melee_area.position.x = active_w.max_range * 0.5 + 0.2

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

	_prev_vy = velocity.y
	_update_timers(delta)
	_handle_movement(delta)
	_handle_jump(delta)
	_handle_actions()
	move_and_slide()
	_check_stomp_on_enemies()
	_update_character_animation(delta)


func _update_timers(delta: float) -> void:
	if is_on_floor():
		coyote_timer = coyote_duration
		jumps_remaining = 2
	else:
		coyote_timer = max(0.0, coyote_timer - delta)

	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = jump_buffer_duration
	else:
		jump_buffer_timer = max(0.0, jump_buffer_timer - delta)

	attack_cooldown_timer = max(0.0, attack_cooldown_timer - delta)
	invulnerable_timer = max(0.0, invulnerable_timer - delta)

	if GameManager.shield_level >= 5 and GameManager.shield_charges < GameManager.get_max_shield_charges():
		var regen_limit := 33.75 if GameManager.jade_shards >= 3 else 45.0
		shield_regen_timer += delta
		if shield_regen_timer >= regen_limit:
			shield_regen_timer = 0.0
			GameManager.shield_charges += 1


func _handle_movement(delta: float) -> void:
	var input_x := Input.get_axis("move_left", "move_right")
	var jade_speed_mult := 1.1 if GameManager.jade_shards >= 1 else 1.0
	var mud_mult := 1.0
	if mud_zones_count > 0:
		mud_mult = 0.65 if GameManager.jade_shards >= 1 else 0.5
	var target_vx := input_x * move_speed * jade_speed_mult * mud_mult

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
	var mud_jump_mult := 0.65 if mud_zones_count > 0 else 1.0
	var jade_dj_mult := 1.12 if GameManager.jade_shards >= 4 else 1.0

	if jump_buffer_timer > 0.0:
		if coyote_timer > 0.0:
			velocity.y = jump_velocity * mud_jump_mult
			jumps_remaining = 1
			coyote_timer = 0.0
			jump_buffer_timer = 0.0
			if kiri_rig:
				kiri_rig.trigger_jump(false)
		elif jumps_remaining > 0:
			velocity.y = double_jump_velocity * mud_jump_mult * jade_dj_mult
			jumps_remaining = 0
			jump_buffer_timer = 0.0
			if kiri_rig:
				kiri_rig.trigger_jump(true)

	if Input.is_action_just_released("jump") and velocity.y > 0.0:
		velocity.y *= 0.5

	if not is_on_floor():
		var g := gravity_up if velocity.y > 0.0 else gravity_down
		velocity.y -= g * delta


func _update_character_animation(delta: float) -> void:
	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor:
		var impact := absf(_prev_vy)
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


func _handle_actions() -> void:
	if Input.is_action_just_pressed("swap_weapon"):
		GameManager.swap_weapon()

	if Input.is_action_just_pressed("attack") and attack_cooldown_timer <= 0.0:
		_perform_attack()


func _perform_attack() -> void:
	var w := GameManager.get_active_weapon()
	if w == null:
		return
	if not GameManager.consume_active_ammo(1):
		return
	attack_cooldown_timer = w.cooldown
	var dmg := w.get_damage(GameManager.get_weapon_level(w.weapon_id))

	if kiri_rig:
		kiri_rig.trigger_attack(w.kind, minf(0.32, w.cooldown))

	match w.kind:
		WeaponData.WeaponKind.MELEE_SWORD, WeaponData.WeaponKind.MELEE_STAFF:
			var kb := w.knockback_speed
			var reach := w.max_range
			var hit_targets: Dictionary = {}
			var my_center_y := global_position.y + 0.75
			for enemy in get_tree().get_nodes_in_group("stompable"):
				var enemy_3d := enemy as Node3D
				if enemy_3d == null or enemy_3d == self or not enemy_3d.has_method("take_damage"):
					continue
				var forward_dx: float = (enemy_3d.global_position.x - global_position.x) * float(facing_dir)
				var dy: float = absf((enemy_3d.global_position.y + 0.55) - my_center_y)
				if forward_dx >= -0.35 and forward_dx <= reach + 0.55 and dy <= 1.45:
					hit_targets[enemy_3d] = true
			for target in hit_targets.keys():
				target.take_damage(dmg, Vector3(facing_dir * kb, 2.5, 0.0))
			if w.kind == WeaponData.WeaponKind.MELEE_STAFF and not is_on_floor():
				velocity.y = max(velocity.y, 6.2)
		WeaponData.WeaponKind.RANGED_SHURIKEN, WeaponData.WeaponKind.RANGED_BOW, WeaponData.WeaponKind.THROW_BOMB:
			if projectile_scene:
				var proj := projectile_scene.instantiate()
				get_tree().current_scene.add_child(proj)
				var spawn_pos := muzzle.global_position
				if w.kind == WeaponData.WeaponKind.THROW_BOMB:
					spawn_pos.y += 0.25
				proj.global_position = spawn_pos
				proj.setup(facing_dir, w, dmg)


func _check_stomp_on_enemies() -> void:
	# Note: move_and_slide() zeroes velocity.y on floor/enemy contact, so check _prev_vy instead!
	if _prev_vy > 0.5 and velocity.y > 0.5:
		return
	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var collider := col.get_collider()
		if collider and collider.is_in_group("stompable") and col.get_normal().y > 0.6:
			if collider.has_method("on_stomped"):
				collider.on_stomped(self)
				velocity.y = jump_velocity * 0.85
				jumps_remaining = 1
				if kiri_rig:
					kiri_rig.trigger_jump(false)
				break


func take_damage(amount: int = 12, knockback: Vector3 = Vector3.ZERO) -> void:
	if invulnerable_timer > 0.0:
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
		PaperVFX.spawn_confetti(get_tree().current_scene, global_position + Vector3(0, 0.8, 0), Color(0.4, 0.82, 1.0, 1.0), 10)
	else:
		PaperVFX.spawn_confetti(get_tree().current_scene, global_position + Vector3(0, 0.8, 0), Color(0.95, 0.3, 0.25, 1.0), 12)

	GameManager.player_hp = max(0, GameManager.player_hp - final_dmg)
	if knockback != Vector3.ZERO:
		velocity.x = knockback.x
		velocity.y = maxf(velocity.y, knockback.y)
	else:
		velocity.y = 5.5

	if GameManager.player_hp <= 0:
		GameManager.player_hearts -= 1
		if GameManager.player_hearts > 0:
			_revive_in_place()
		else:
			_restart_level_from_start()


func _revive_in_place() -> void:
	global_position.y = maxf(global_position.y, 0.6)
	velocity = Vector3(0.0, 4.5, 0.0)
	invulnerable_timer = 2.0
	GameManager.reset_player_vitals()
	PaperVFX.spawn_confetti(get_tree().current_scene, global_position + Vector3(0, 0.9, 0), Color(1.0, 0.85, 0.3, 1.0), 18)


func _restart_level_from_start() -> void:
	GameManager.checkpoint_position = Vector3.ZERO
	GameManager.player_hearts = GameManager.MAX_HEARTS
	GameManager.reset_player_vitals()
	if get_tree():
		get_tree().call_deferred("reload_current_scene")


func respawn_at_checkpoint() -> void:
	velocity = Vector3.ZERO
	global_position = GameManager.checkpoint_position
	GameManager.reset_player_vitals()


func set_in_mud(entered: bool) -> void:
	mud_zones_count = max(0, mud_zones_count + (1 if entered else -1))
