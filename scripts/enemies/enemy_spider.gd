extends CharacterBody3D

const FRAME_DIR: String = "res://assets/textures/enemies_2d/spider/"
const CHAPTER_FRAMES: Array[String] = [
	"",
	"res://resources/ch2_roof_spider_frames.tres",
	"res://resources/ch3_ink_spider_frames.tres",
	"res://resources/ch4_drone_spider_frames.tres",
	"res://resources/ch5_clock_spider_frames.tres"
]

enum SpiderState { BOB, DIVE_TELEGRAPH, DIVE, DIVE_HOLD, RETRACT, SPIT_TELEGRAPH }

@export var drop_distance: float = 3.2
@export var cycle_speed: float = 1.3
@export var phase_offset: float = 0.0
@export var dive_speed: float = 8.2
@export var retract_speed: float = 3.2
@export var spit_range: float = 6.2
@export var hp: int = 35
@export var contact_damage: int = 12
@export var dive_damage: int = 18
@export var spit_damage: int = 10
@export var coin_drop: int = 6

@onready var anim_sprite: AnimatedSprite3D = get_node_or_null("AnimatedSprite3D")
@onready var col_shape: CollisionShape3D = get_node_or_null("CollisionShape3D")

var max_hp: int = 35
var origin_y: float
var time_acc: float = 0.0
var hurt_timer: float = 0.0
var state: SpiderState = SpiderState.BOB
var state_timer: float = 0.0
var dive_cooldown: float = 1.0
var spit_cooldown: float = 1.8
var is_dead: bool = false
var _silk_mesh: MeshInstance3D
var _hp_bar: HealthBar3D = null

func _ready() -> void:
	add_to_group("stompable")
	origin_y = global_position.y
	time_acc = phase_offset
	var lvl := GameManager.current_level
	var ch_idx := GameManager.get_current_chapter() - 1
	var hp_mult := GameManager.get_enemy_hp_mult(lvl)
	var dmg_mult := GameManager.get_enemy_dmg_mult(lvl)
	max_hp = int(round(float(maxi(hp, 35) + (lvl - 1) * 3) * hp_mult))
	hp = max_hp
	contact_damage = int(round(float(12 + ch_idx * 2) * dmg_mult))
	dive_damage = int(round(float(18 + ch_idx * 2) * dmg_mult))
	spit_damage = int(round(float(10 + ch_idx * 2) * dmg_mult))
	_setup_animations()
	_setup_silk_thread()
	_hp_bar = HealthBar3D.attach(self, 0.88, 1.0, 0.11, Color(0.95, 0.34, 0.22, 1.0), false)
	_hp_bar.set_hp(hp, max_hp)

func _setup_silk_thread() -> void:
	_silk_mesh = MeshInstance3D.new()
	_silk_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_silk_mesh.visibility_range_end = 28.0
	var box := BoxMesh.new()
	box.size = Vector3(0.035, 1.0, 0.035)
	_silk_mesh.mesh = box
	_silk_mesh.material_override = EnemyProjectile._get_shared_mat(Color(0.92, 0.94, 0.98, 1.0))
	add_child(_silk_mesh)

func _setup_animations() -> void:
	if anim_sprite == null:
		return
	var ch_idx := clampi(GameManager.get_current_chapter() - 1, 0, CHAPTER_FRAMES.size() - 1)
	if ch_idx > 0 and not CHAPTER_FRAMES[ch_idx].is_empty():
		var ch_key := "res_sf:" + CHAPTER_FRAMES[ch_idx]
		var ch_sf := SpriteHelper25D._frames_cache.get(ch_key) as SpriteFrames
		if ch_sf == null:
			ch_sf = load(CHAPTER_FRAMES[ch_idx]) as SpriteFrames
			if ch_sf:
				SpriteHelper25D._frames_cache[ch_key] = ch_sf
		if ch_sf:
			anim_sprite.sprite_frames = ch_sf
			SpriteHelper25D.play_safe(anim_sprite, "walk")
			return
	var sf := SpriteHelper25D._frames_cache.get("spider_ch1") as SpriteFrames
	if sf == null:
		sf = SpriteFrames.new()
		if sf.has_animation("default"):
			sf.remove_animation("default")
		SpriteHelper25D.add_folder_anim(sf, "walk", FRAME_DIR, "walk", 4, 9.0, true)
		SpriteHelper25D.add_folder_anim(sf, "attack", FRAME_DIR, "attack", 4, 12.0, true)
		SpriteHelper25D.add_folder_anim(sf, "hurt", FRAME_DIR, "hurt", 4, 12.0, false)
		SpriteHelper25D.add_folder_anim(sf, "die", FRAME_DIR, "die", 4, 12.0, false)
		SpriteHelper25D._frames_cache["spider_ch1"] = sf
	anim_sprite.sprite_frames = sf
	anim_sprite.play("walk")

func _vfx_parent() -> Node:
	return get_parent() if get_parent() != null else (get_tree().current_scene if get_tree() != null else null)

func _physics_process(delta: float) -> void:
	global_position.z = 0.0
	if is_dead:
		return
	var player := GameManager.get_player()
	if state == SpiderState.BOB and hurt_timer <= 0.0 and player != null and absf(player.global_position.x - global_position.x) > 22.0:
		return
	hurt_timer = maxf(0.0, hurt_timer - delta)
	dive_cooldown = maxf(0.0, dive_cooldown - delta)
	spit_cooldown = maxf(0.0, spit_cooldown - delta)

	var min_y := origin_y - drop_distance

	match state:
		SpiderState.BOB:
			time_acc += delta * cycle_speed
			var t := (sin(time_acc) + 1.0) * 0.5
			global_position.y = origin_y - t * (drop_distance * 0.65)
			if anim_sprite and hurt_timer <= 0.0:
				anim_sprite.modulate = Color.WHITE
			if player:
				var dx := absf(player.global_position.x - global_position.x)
				if dx < 2.2 and dive_cooldown <= 0.0 and global_position.y > min_y + 1.0:
					state = SpiderState.DIVE_TELEGRAPH
					state_timer = 0.26
				elif dx >= 2.2 and dx < spit_range and spit_cooldown <= 0.0:
					state = SpiderState.SPIT_TELEGRAPH
					state_timer = 0.34
		SpiderState.DIVE_TELEGRAPH:
			state_timer -= delta
			if anim_sprite and hurt_timer <= 0.0:
				anim_sprite.modulate = Color(1.5, 0.75, 0.75, 1.0)
			if state_timer <= 0.0:
				state = SpiderState.DIVE
				if anim_sprite:
					anim_sprite.modulate = Color.WHITE
		SpiderState.DIVE:
			global_position.y = move_toward(global_position.y, min_y, dive_speed * delta)
			if global_position.y <= min_y + 0.02:
				state = SpiderState.DIVE_HOLD
				state_timer = 0.42
				dive_cooldown = 2.2
		SpiderState.DIVE_HOLD:
			state_timer -= delta
			if state_timer <= 0.0:
				state = SpiderState.RETRACT
		SpiderState.RETRACT:
			global_position.y = move_toward(global_position.y, origin_y - 0.3, retract_speed * delta)
			if global_position.y >= origin_y - 0.35:
				state = SpiderState.BOB
		SpiderState.SPIT_TELEGRAPH:
			state_timer -= delta
			if anim_sprite and hurt_timer <= 0.0:
				anim_sprite.modulate = Color(0.85, 1.25, 1.5, 1.0)
			if state_timer <= 0.0:
				if anim_sprite:
					anim_sprite.modulate = Color.WHITE
				_spit_web_glob(player)
				spit_cooldown = 2.6
				state = SpiderState.BOB

	# Update silk thread connecting ceiling to spider
	if _silk_mesh:
		var thread_len := maxf(0.2, (origin_y + 2.2) - global_position.y)
		_silk_mesh.scale.y = thread_len
		_silk_mesh.position = Vector3(0.0, thread_len * 0.5, -0.05)

	if anim_sprite:
		if player:
			anim_sprite.flip_h = (player.global_position.x < global_position.x)
		if hurt_timer > 0.0:
			SpriteHelper25D.play_safe(anim_sprite, "hurt")
		elif state in [SpiderState.DIVE_TELEGRAPH, SpiderState.DIVE, SpiderState.DIVE_HOLD, SpiderState.SPIT_TELEGRAPH]:
			SpriteHelper25D.play_safe(anim_sprite, "attack")
		else:
			SpriteHelper25D.play_safe(anim_sprite, "walk")

	# Damage player on contact (collider half-width 0.50 + player radius 0.38 = 0.88m)
	if player and hurt_timer <= 0.0:
		var player_center_y := player.global_position.y + 0.7
		var dx := player.global_position.x - global_position.x
		var dy := player_center_y - global_position.y
		var is_stomping := (player.global_position.y > global_position.y + 0.38 and player.velocity.y < -1.0)
		if absf(dx) < 1.15 and absf(dy) < 1.15 and not is_stomping:
			var dmg := dive_damage if state in [SpiderState.DIVE, SpiderState.DIVE_HOLD] else contact_damage
			var kb_dir := 1.0 if dx >= 0.0 else -1.0
			player.take_damage(dmg, Vector3(kb_dir * 4.8, 4.8, 0.0))

func _spit_web_glob(player: Node3D) -> void:
	if player == null:
		return
	var target := player.global_position + Vector3(0.0, 0.65, 0.0)
	var to_target := (target - global_position).normalized()
	var vel := Vector3(to_target.x * 6.8, to_target.y * 6.8 + 0.8, 0.0)
	EnemyProjectile.spawn(
		_vfx_parent(),
		global_position + Vector3(signf(to_target.x) * 0.35, -0.1, 0.0),
		vel,
		spit_damage,
		Color(0.86, 0.94, 1.0, 1.0),
		0.22,
		2.4,
		0.22,
		0.85,
		false
	)

func on_stomped(_player: Node3D) -> void:
	take_damage(GameManager.get_stomp_damage())

func take_damage(amount: int, _knockback: Vector3 = Vector3.ZERO) -> void:
	if is_dead:
		return
	hp = max(0, hp - amount)
	PaperVFX.spawn_damage_number(_vfx_parent(), global_position + Vector3(0.0, 0.85, 0.0), amount)
	if _hp_bar:
		_hp_bar.set_hp(hp, max_hp)
	hurt_timer = 0.28
	if anim_sprite:
		SpriteHelper25D.play_safe(anim_sprite, "hurt", true)
		anim_sprite.modulate = Color(2.0, 1.5, 1.5, 1.0)
		get_tree().create_timer(0.1).timeout.connect(func():
			if is_instance_valid(anim_sprite):
				anim_sprite.modulate = Color.WHITE
		)
	if hp <= 0:
		is_dead = true
		if col_shape:
			col_shape.set_deferred("disabled", true)
		GameManager.add_coin(coin_drop)
		PaperVFX.spawn_confetti(_vfx_parent(), global_position, Color(0.45, 0.55, 0.7, 1.0), 14)
		if anim_sprite and anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation("die"):
			anim_sprite.play("die")
			get_tree().create_timer(0.36).timeout.connect(func():
				if is_instance_valid(self):
					queue_free()
			)
		else:
			queue_free()
