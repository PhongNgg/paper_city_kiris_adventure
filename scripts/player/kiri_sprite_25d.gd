class_name KiriSprite25D
extends Node3D

## 2.5D Frame-by-Frame AnimatedSprite3D controller for Kiri using assets/textures/kiri_2d/.
## Uses real sprite animations (idle, run, velocity-mapped jump/fall, attack)
## with ground-anchored pivot, real 3D shadows, footstep sync, and double-jump flip.

signal footstep_triggered(world_pos: Vector3)

const FRAME_DIR: String = "res://assets/textures/animations/"
const WEAPON_FRAMES_MAP: Dictionary = {
	"staff": "res://resources/kiri_staff_frames.tres",
	"bow": "res://resources/kiri_bow_frames.tres",
	"shuriken": "res://resources/kiri_shuriken_frames.tres",
	"bomb": "res://resources/kiri_bomb_frames.tres"
}
const PIXEL_SIZE: float = 0.0068 # 226px character -> ~1.54m world height
const FOOT_OFFSET_PX: float = 117.0 # 256/2 - 11px bottomPad -> feet rest exactly at y = 0.0

var anim_pivot: Node3D
var flip_pivot: Node3D
var sprite: AnimatedSprite3D
var shield_sprite: Sprite3D
var _base_frames: SpriteFrames
var _weapon_frames_cache: Dictionary = {}

var _facing_dir: int = 1
var _last_run_frame: int = -1
var _idle_time: float = 0.0

# Spring damper for subtle landing / takeoff feel (anchored at feet)
var _squash: float = 0.0
var _squash_vel: float = 0.0
var _double_jump_spin: float = 0.0
var _hurt_timer: float = 0.0

# Attack state
var _attack_timer: float = 0.0
var _attack_duration: float = 0.26
var _attack_kind: int = -1
var _attack_combo: int = 0

var _shield_level: int = 1
var _shield_charges: int = 1
var _use_unarmed_anim: bool = true
var _active_weapon_id: String = ""


func _ready() -> void:
	_build_sprite_rig()


func _build_sprite_rig() -> void:
	# Ground-anchored pivot (y = 0.0 at boots)
	anim_pivot = Node3D.new()
	anim_pivot.name = "AnimPivot"
	add_child(anim_pivot)

	# Mid-body pivot for clean aerial double-jump somersault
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
	_base_frames = _build_sprite_frames()
	sprite.sprite_frames = _base_frames
	sprite.play("unarmed_idle")
	flip_pivot.add_child(sprite)

	# Upgraded shield visual overlay (Lv.3+)
	shield_sprite = Sprite3D.new()
	shield_sprite.name = "ActiveShieldSprite"
	shield_sprite.pixel_size = 0.0024
	shield_sprite.shaded = true
	shield_sprite.double_sided = true
	shield_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	shield_sprite.visible = false
	flip_pivot.add_child(shield_sprite)


func _build_sprite_frames() -> SpriteFrames:
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	_add_anim_frames(sf, "idle", 6.0, true, 4)
	_add_anim_frames(sf, "run", 10.5, true, 4)
	_add_anim_frames(sf, "jump", 10.0, false, 4)
	_add_anim_frames(sf, "attack", 16.0, false, 4)
	_add_anim_frames(sf, "unarmed_idle", 6.0, true, 4)
	_add_anim_frames(sf, "unarmed_run", 10.5, true, 4)
	_add_anim_frames(sf, "unarmed_jump", 10.0, false, 4)
	return sf


func _add_anim_frames(sf: SpriteFrames, anim_name: String, fps: float, loop: bool, count: int) -> void:
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, loop)
	for i in range(count):
		var path := "%s%s_%d.png" % [FRAME_DIR, anim_name, i]
		var tex := load(path) as Texture2D
		if tex:
			sf.add_frame(anim_name, tex)


func set_equipment(active_weapon: WeaponData, weapon_level: int, shield_level: int, shield_charges: int) -> void:
	_shield_level = shield_level
	_shield_charges = shield_charges
	var new_id := active_weapon.weapon_id if active_weapon != null else ""
	var clamped_lvl := clampi(weapon_level, 1, 5)
	_active_weapon_id = new_id
	_use_unarmed_anim = (active_weapon == null)

	var using_evolved_frames := false
	if sprite:
		var target_frames: SpriteFrames = _base_frames
		if not new_id.is_empty():
			var tres_path := ""
			if clamped_lvl >= 2:
				tres_path = "res://resources/kiri_%s_lv%d_frames.tres" % [new_id, clamped_lvl]
				using_evolved_frames = true
			elif WEAPON_FRAMES_MAP.has(new_id):
				tres_path = WEAPON_FRAMES_MAP[new_id]

			if not tres_path.is_empty() and ResourceLoader.exists(tres_path):
				if not _weapon_frames_cache.has(tres_path):
					_weapon_frames_cache[tres_path] = load(tres_path) as SpriteFrames
				var cached := _weapon_frames_cache[tres_path] as SpriteFrames
				if cached != null:
					target_frames = cached
		if sprite.sprite_frames != target_frames:
			sprite.sprite_frames = target_frames
			var start_anim := "unarmed_idle" if _use_unarmed_anim else "idle"
			if target_frames.has_animation(start_anim):
				sprite.play(start_anim)

	if shield_sprite:
		# Khi dùng bộ SpriteFrames tiến hóa (Lv.2–5), giáp & khiên đã được vẽ liền trên nhân vật
		if not using_evolved_frames and shield_charges > 0 and shield_level >= 3:
			var s_tex := WeaponData.load_equipment_texture("shield", shield_level)
			shield_sprite.texture = s_tex
			shield_sprite.visible = (s_tex != null)
		else:
			shield_sprite.visible = false


func trigger_jump(is_double_jump: bool) -> void:
	_squash = -0.14
	_squash_vel = 0.0
	if is_double_jump:
		_double_jump_spin = TAU


func trigger_land(impact_speed: float) -> void:
	_squash = clampf(impact_speed / 18.0, 0.08, 0.22)
	_squash_vel = 0.0


func trigger_attack(weapon_kind: int, duration: float = 0.26) -> void:
	_attack_kind = weapon_kind
	_attack_duration = maxf(0.20, duration)
	_attack_timer = _attack_duration
	_squash = -0.07
	_squash_vel = 0.0
	_attack_combo = (_attack_combo + 1) % 3

	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation("attack"):
		sprite.play("attack")
		sprite.frame = 0
		sprite.speed_scale = clampf(0.25 / _attack_duration, 0.85, 1.5)


func trigger_hurt() -> void:
	_hurt_timer = 0.22
	_squash = 0.16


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

	_facing_dir = facing_dir
	_idle_time += delta
	sprite.flip_h = (facing_dir < 0)

	# 1. Spring-damped squash/stretch + đứng thở & thở gấp khi đánh (neo tại bàn chân)
	var k := 160.0
	var d := 16.0
	_squash_vel += (-k * _squash - d * _squash_vel) * delta
	_squash += _squash_vel * delta

	_hurt_timer = maxf(0.0, _hurt_timer - delta)
	_attack_timer = maxf(0.0, _attack_timer - delta)

	var dir_f := float(facing_dir)
	var horiz_speed := absf(velocity.x)

	# Nhịp thở đều cố định cho mọi trạng thái (không tăng tốc khi đánh liên tiếp)
	var wave := sin(_idle_time * 3.4)
	var breath_y := wave * 0.030
	var breath_x := -wave * 0.016
	var lean_z := sin(_idle_time * 1.7) * 0.014
	var lunge_x := 0.0

	if _attack_timer > 0.0:
		var atk_t := 1.0 - (_attack_timer / _attack_duration)
		var strike := sin(atk_t * PI)
		lean_z = -0.09 * dir_f * strike
		lunge_x = 0.08 * dir_f * strike
	elif on_floor and horiz_speed > 0.35:
		lean_z = -0.055 * dir_f * clampf(horiz_speed / 7.8, 0.0, 1.0)

	anim_pivot.scale = Vector3(1.0 + _squash * 0.45 + breath_x, 1.0 - _squash * 0.55 + breath_y, 1.0)
	anim_pivot.rotation.z = lerpf(anim_pivot.rotation.z, lean_z, minf(1.0, 16.0 * delta))
	anim_pivot.position.x = lerpf(anim_pivot.position.x, lunge_x, minf(1.0, 18.0 * delta))

	# 2. Double-jump aerial front flip (centered at torso)
	if _double_jump_spin > 0.001:
		var step := minf(_double_jump_spin, delta * 24.0)
		_double_jump_spin -= step
		flip_pivot.rotation.z = _double_jump_spin * float(facing_dir)
	else:
		flip_pivot.rotation.z = lerpf(flip_pivot.rotation.z, 0.0, minf(1.0, 18.0 * delta))

	# 3. Hit-flash & i-frame visibility blink
	var base_tint := Color.WHITE
	if _hurt_timer > 0.08:
		base_tint = Color(1.8, 0.75, 0.75, 1.0)
	elif _shield_level >= 5 and _shield_charges > 0:
		base_tint = Color(1.04, 1.03, 0.98, 1.0)
	var blink_alpha := 0.35 if (invulnerable_timer > 0.0 and (int(_idle_time * 18.0) % 2 == 0)) else 1.0
	base_tint.a = blink_alpha
	sprite.modulate = base_tint

	if shield_sprite and shield_sprite.visible:
		shield_sprite.flip_h = (facing_dir < 0)
		shield_sprite.modulate = base_tint
		shield_sprite.position = Vector3(0.22 * dir_f, -0.22, -0.05)

	# 5. Core Animation State Selection (Attack > Airborne > Run > Idle)
	var sf := sprite.sprite_frames
	if sf == null:
		return

	if _attack_timer > 0.0 and sf.has_animation("attack"):
		if sprite.animation != "attack":
			sprite.play("attack")
		return

	var anim_prefix := "unarmed_" if _use_unarmed_anim else ""
	if not on_floor:
		var jump_anim := anim_prefix + "jump"
		if sf.has_animation(jump_anim):
			if sprite.animation != jump_anim:
				sprite.animation = jump_anim
				sprite.stop()
			# Velocity-mapped jump frames: takeoff -> rise -> apex -> fall
			if velocity.y > 4.5:
				sprite.frame = 0
			elif velocity.y > 0.5:
				sprite.frame = 1
			elif velocity.y > -5.5:
				sprite.frame = 2
			else:
				sprite.frame = 3
		elif sf.has_animation("run"):
			if sprite.animation != "run":
				sprite.animation = "run"
				sprite.stop()
			sprite.frame = mini(1, sf.get_frame_count("run") - 1)
		_last_run_frame = -1
	elif horiz_speed > 0.35:
		var run_anim := anim_prefix + "run"
		if not sf.has_animation(run_anim):
			run_anim = "run"
		if sprite.animation != run_anim or not sprite.is_playing():
			sprite.play(run_anim)
		var speed_ratio := clampf(horiz_speed / 7.8, 0.45, 1.35)
		sprite.speed_scale = speed_ratio * (0.68 if in_mud else 1.0)
		if sprite.frame != _last_run_frame:
			_last_run_frame = sprite.frame
			if sprite.frame == 1 or sprite.frame == 3:
				footstep_triggered.emit(global_position)
	else:
		var idle_anim := anim_prefix + "idle"
		if not sf.has_animation(idle_anim):
			idle_anim = "idle"
		if sprite.animation != idle_anim or not sprite.is_playing():
			sprite.play(idle_anim)
		sprite.speed_scale = 1.0
		_last_run_frame = -1
