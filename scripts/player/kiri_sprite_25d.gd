class_name KiriSprite25D
extends Node3D

## 2.5D Frame-by-Frame AnimatedSprite3D controller for Kiri (v1.2 Smooth Edition).
## Loads normalized 384x256 (172px locked body height) animations for all 5 weapons x Lv.1-Lv.5:
## 8-frame silky Run (14 FPS), 2-frame Idle, 2-frame Jump/Fall, 4-frame Attack, plus Pogo/Charge/Dash/DoubleJump.

signal footstep_triggered(world_pos: Vector3)

const KIRI_WEAPONS_DIR: String = "res://assets/textures/kiri_weapons/"
const KIRI_SKILLS_DIR: String = "res://assets/textures/kiri_skills/"
const PIXEL_SIZE: float = 0.0086 # 174px uniform body height -> ~1.50m world height
const FOOT_OFFSET_PX: float = 106.0 # 256/2 - 22px baseline pad -> boots rest cleanly at y = 0.0

var anim_pivot: Node3D
var flip_pivot: Node3D
var sprite: AnimatedSprite3D
var _base_frames: SpriteFrames
static var _weapon_frames_cache: Dictionary = {}


static func clear_cache() -> void:
	_weapon_frames_cache.clear()

var _last_run_frame: int = -1
var _idle_time: float = 0.0

# Spring damper for subtle landing / takeoff feel (anchored at feet)
var _squash: float = 0.0
var _squash_vel: float = 0.0
var _double_jump_spin: float = 0.0
var _hurt_timer: float = 0.0
var _defeat_mode: bool = false
var _defeat_t: float = 0.0
var _victory_mode: bool = false
var _victory_t: float = 0.0

# Attack & skill state
var _attack_timer: float = 0.0
var _attack_duration: float = 0.26
var _attack_kind: int = -1
var _skill_anim: String = ""
var _skill_timer: float = 0.0

var _shield_level: int = 1
var _shield_charges: int = 1


func _ready() -> void:
	_build_sprite_rig()


func _build_sprite_rig() -> void:
	anim_pivot = Node3D.new()
	anim_pivot.name = "AnimPivot"
	add_child(anim_pivot)

	flip_pivot = Node3D.new()
	flip_pivot.name = "FlipPivot"
	flip_pivot.position = Vector3(0.0, FOOT_OFFSET_PX * PIXEL_SIZE, 0.0)
	anim_pivot.add_child(flip_pivot)

	sprite = AnimatedSprite3D.new()
	sprite.name = "KiriAnimatedSprite"
	sprite.pixel_size = PIXEL_SIZE
	sprite.centered = true
	sprite.shaded = true
	sprite.double_sided = true
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var active_w := GameManager.get_active_weapon()
	var init_id := active_w.weapon_id if active_w != null else "sword"
	var init_lvl := clampi(GameManager.get_weapon_level(init_id), 1, 5)
	var init_key := "%s_lv%d" % [init_id, init_lvl]
	if not _weapon_frames_cache.has(init_key):
		_weapon_frames_cache[init_key] = _build_weapon_sprite_frames(init_id, init_lvl)
	_base_frames = _weapon_frames_cache[init_key] as SpriteFrames
	sprite.sprite_frames = _base_frames
	sprite.play("idle")
	flip_pivot.add_child(sprite)


func _build_weapon_sprite_frames(weapon_id: String, level: int) -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	var folder := "%s%s/lv%d/" % [KIRI_WEAPONS_DIR, weapon_id, clampi(level, 1, 5)]
	SpriteHelper25D.add_folder_anim(sf, "run", folder, "run", 8, 14.5, true)
	SpriteHelper25D.add_folder_anim(sf, "idle", folder, "idle", 2, 4.5, true)
	SpriteHelper25D.add_folder_anim(sf, "jump", folder, "jump", 2, 8.0, false)
	var atk_count := 6 if SpriteHelper25D.load_cached_tex(folder + "attack_5.png") != null else 4
	SpriteHelper25D.add_folder_anim(sf, "attack", folder, "attack", atk_count, 22.0, false)

	# 4 contextual skill animations
	SpriteHelper25D.add_folder_anim(sf, "pogo", KIRI_SKILLS_DIR + "pogo/", "pogo", 4, 14.0, false)
	SpriteHelper25D.add_folder_anim(sf, "charge", KIRI_SKILLS_DIR + "charge/", "charge", 4, 12.0, false)
	SpriteHelper25D.add_folder_anim(sf, "paper_dash", KIRI_SKILLS_DIR + "paper_dash/", "paper_dash", 4, 16.0, false)
	SpriteHelper25D.add_folder_anim(sf, "double_jump", folder, "double_jump", 2, 10.0, false)
	return sf


func set_equipment(active_weapon: WeaponData, weapon_level: int, shield_level: int, shield_charges: int) -> void:
	_shield_level = shield_level
	_shield_charges = shield_charges
	var new_id := active_weapon.weapon_id if active_weapon != null else "sword"
	var clamped_lvl := clampi(weapon_level, 1, 5)

	if sprite:
		var cache_key := "%s_lv%d" % [new_id, clamped_lvl]
		if not _weapon_frames_cache.has(cache_key):
			_weapon_frames_cache[cache_key] = _build_weapon_sprite_frames(new_id, clamped_lvl)
		var target_frames := _weapon_frames_cache[cache_key] as SpriteFrames
		if target_frames != null and sprite.sprite_frames != target_frames:
			sprite.sprite_frames = target_frames
			if target_frames.has_animation("idle"):
				sprite.play("idle")


func trigger_jump(is_double_jump: bool) -> void:
	_squash = -0.14
	_squash_vel = 0.0
	if is_double_jump:
		_double_jump_spin = TAU
		trigger_skill("double_jump", 0.32)


func trigger_skill(skill_name: String, duration: float = 0.28) -> void:
	_skill_anim = skill_name
	_skill_timer = maxf(0.14, duration)
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation(skill_name):
		sprite.play(skill_name)
		sprite.frame = 0
		sprite.speed_scale = 1.0


func trigger_land(impact_speed: float) -> void:
	_squash = clampf(impact_speed / 18.0, 0.08, 0.22)
	_squash_vel = 0.0


func trigger_attack(weapon_kind: int, duration: float = 0.22) -> void:
	_attack_kind = weapon_kind
	_attack_duration = maxf(0.16, duration)
	_attack_timer = _attack_duration
	_squash = -0.07
	_squash_vel = 0.0

	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("attack"):
		sprite.play("attack")
		sprite.frame = 0
		sprite.speed_scale = clampf(0.22 / _attack_duration, 1.0, 1.8)


func trigger_hurt() -> void:
	_hurt_timer = 0.22
	_squash = 0.16


func trigger_defeat() -> void:
	_defeat_mode = true
	_defeat_t = 0.0
	_victory_mode = false
	_squash = 0.26
	_squash_vel = 0.0


func trigger_victory() -> void:
	_victory_mode = true
	_victory_t = 0.0
	_defeat_mode = false
	_double_jump_spin = TAU
	_squash = -0.18
	_squash_vel = 0.0


func update_animation(
	delta: float,
	velocity: Vector3,
	facing_dir: int,
	on_floor: bool,
	in_mud: bool,
	invulnerable_timer: float
) -> void:
	if sprite == null:
		return

	_idle_time += delta
	sprite.flip_h = (facing_dir < 0)

	if _defeat_mode:
		_defeat_t += delta
		var fall_p := clampf(_defeat_t / 0.42, 0.0, 1.0)
		var ease_p := 1.0 - pow(1.0 - fall_p, 3.0)
		flip_pivot.rotation.z = -float(facing_dir) * PI * 0.48 * ease_p
		anim_pivot.scale = Vector3(1.0 + 0.12 * ease_p, lerpf(1.0, 0.80, ease_p), 1.0)
		anim_pivot.position.y = lerpf(0.0, -0.30, ease_p)
		sprite.modulate = Color(1.0, 1.0, 1.0, 1.0).lerp(Color(0.72, 0.54, 0.54, 0.92), ease_p)
		if sprite.sprite_frames and sprite.sprite_frames.has_animation("jump"):
			sprite.animation = "jump"
			sprite.stop()
			sprite.frame = sprite.sprite_frames.get_frame_count("jump") - 1
		return

	if _victory_mode:
		_victory_t += delta
		if _double_jump_spin > 0.001:
			var vstep := minf(_double_jump_spin, delta * 20.0)
			_double_jump_spin -= vstep
			flip_pivot.rotation.z = _double_jump_spin * float(facing_dir)
		else:
			flip_pivot.rotation.z = sin(_victory_t * 5.2) * 0.08
		var hop := absf(sin(_victory_t * 6.0))
		anim_pivot.position.y = hop * 0.24
		anim_pivot.scale = Vector3(1.0 - hop * 0.06, 1.0 + hop * 0.08, 1.0)
		sprite.modulate = Color(1.12, 1.07, 0.94, 1.0)
		if sprite.sprite_frames:
			if hop > 0.45 and sprite.sprite_frames.has_animation("double_jump"):
				if sprite.animation != "double_jump":
					sprite.play("double_jump")
			elif sprite.sprite_frames.has_animation("idle"):
				if sprite.animation != "idle":
					sprite.play("idle")
		return

	var k := 160.0
	var d := 16.0
	_squash_vel += (-k * _squash - d * _squash_vel) * delta
	_squash += _squash_vel * delta

	_hurt_timer = maxf(0.0, _hurt_timer - delta)
	_attack_timer = maxf(0.0, _attack_timer - delta)
	_skill_timer = maxf(0.0, _skill_timer - delta)

	var dir_f := float(facing_dir)
	var horiz_speed := absf(velocity.x)

	var wave := sin(_idle_time * 3.4)
	var breath_y := wave * 0.022
	var breath_x := -wave * 0.012
	var lean_z := 0.0
	var lunge_x := 0.0

	if _attack_timer > 0.0:
		var atk_t := 1.0 - (_attack_timer / _attack_duration)
		var strike := sin(atk_t * PI)
		lean_z = -0.07 * dir_f * strike
		lunge_x = 0.04 * dir_f * strike if _attack_kind == WeaponData.WeaponKind.MELEE_STAFF else 0.07 * dir_f * strike
	elif on_floor and horiz_speed > 0.35:
		lean_z = -0.04 * dir_f * clampf(horiz_speed / 5.8, 0.0, 1.0)

	anim_pivot.scale = Vector3(1.0 + _squash * 0.40 + breath_x, 1.0 - _squash * 0.50 + breath_y, 1.0)
	anim_pivot.rotation.z = lerpf(anim_pivot.rotation.z, lean_z, minf(1.0, 16.0 * delta))
	anim_pivot.position.x = lerpf(anim_pivot.position.x, lunge_x, minf(1.0, 18.0 * delta))
	anim_pivot.position.y = lerpf(anim_pivot.position.y, 0.0, minf(1.0, 20.0 * delta))

	if _double_jump_spin > 0.001:
		var step := minf(_double_jump_spin, delta * 24.0)
		_double_jump_spin -= step
		flip_pivot.rotation.z = _double_jump_spin * float(facing_dir)
	else:
		flip_pivot.rotation.z = lerpf(flip_pivot.rotation.z, 0.0, minf(1.0, 18.0 * delta))

	var base_tint := Color.WHITE
	if _hurt_timer > 0.08:
		base_tint = Color(1.8, 0.75, 0.75, 1.0)
	elif _shield_level >= 5 and _shield_charges > 0:
		base_tint = Color(1.04, 1.03, 0.98, 1.0)
	var blink_alpha := 0.35 if (invulnerable_timer > 0.0 and (int(_idle_time * 18.0) % 2 == 0)) else 1.0
	base_tint.a = blink_alpha
	sprite.modulate = base_tint

	var sf := sprite.sprite_frames
	if sf == null:
		return

	if _skill_timer > 0.0 and not _skill_anim.is_empty() and sf.has_animation(_skill_anim):
		if sprite.animation != _skill_anim:
			sprite.play(_skill_anim)
		return

	if _attack_timer > 0.0 and sf.has_animation("attack"):
		if sprite.animation != "attack":
			sprite.play("attack")
		return

	if not on_floor:
		if sf.has_animation("jump") and sf.get_frame_count("jump") > 0:
			if sprite.animation != "jump":
				sprite.animation = "jump"
				sprite.stop()
			var max_idx := sf.get_frame_count("jump") - 1
			sprite.frame = 0 if velocity.y >= 0.0 else max_idx
		_last_run_frame = -1
	elif horiz_speed > 0.35:
		if sprite.animation != "run" or not sprite.is_playing():
			sprite.play("run")
		var speed_ratio := clampf(horiz_speed / 5.8, 0.70, 1.35)
		sprite.speed_scale = speed_ratio * (0.68 if in_mud else 1.0)
		if sprite.frame != _last_run_frame:
			_last_run_frame = sprite.frame
			if sprite.frame == 0 or sprite.frame == 4:
				footstep_triggered.emit(global_position)
	else:
		if sprite.animation != "idle" or not sprite.is_playing():
			sprite.play("idle")
		sprite.speed_scale = 1.0
		_last_run_frame = -1
