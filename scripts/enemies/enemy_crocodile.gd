extends CharacterBody3D

const FRAME_DIR: String = "res://assets/textures/enemies_2d/croc/"
const CHAPTER_FRAMES: Array[String] = [
	"",
	"res://resources/ch2_brick_croc_frames.tres",
	"res://resources/ch3_swamp_croc_frames.tres",
	"res://resources/ch4_cone_croc_frames.tres",
	"res://resources/ch5_origami_knight_frames.tres"
]

enum State { PATROL, WINDUP, LUNGE, RECOVER, STUNNED, KNOCK_SLIDE, DEAD }

@export var patrol_speed: float = 1.7
@export var chase_speed: float = 2.7
@export var lunge_speed: float = 6.6
@export var lunge_range: float = 3.4
@export var slide_speed: float = 7.5
@export var patrol_range: float = 3.5
@export var aggro_range: float = 5.4
@export var hp: int = 45
@export var contact_damage: int = 14
@export var lunge_damage: int = 22
@export var coin_drop: int = 5

@onready var anim_sprite: AnimatedSprite3D = get_node_or_null("AnimatedSprite3D")
@onready var col_shape: CollisionShape3D = get_node_or_null("CollisionShape3D")

var max_hp: int = 45
var state: State = State.PATROL
var dir: int = -1
var spawn_x: float = 0.0
var turn_cooldown: float = 0.0
var stun_timer: float = 0.0
var hurt_timer: float = 0.0
var _hit_flash_timer: float = 0.0
var attack_timer: float = 0.0
var state_timer: float = 0.0
var lunge_cooldown: float = 0.6
var gravity: float = 30.0
var _hp_bar: HealthBar3D = null

func _ready() -> void:
	add_to_group("stompable")
	spawn_x = global_position.x
	var lvl := GameManager.current_level
	var ch_idx := GameManager.get_current_chapter() - 1
	var hp_mult := GameManager.get_enemy_hp_mult(lvl)
	var dmg_mult := GameManager.get_enemy_dmg_mult(lvl)
	max_hp = int(round(float(maxi(hp, 45) + (lvl - 1) * 4) * hp_mult))
	hp = max_hp
	contact_damage = int(round(float(14 + ch_idx * 2) * dmg_mult))
	lunge_damage = int(round(float(22 + ch_idx * 3) * dmg_mult))
	if GameManager.is_endgame_level(lvl):
		patrol_speed *= 1.25
		lunge_speed *= 1.22
	_setup_animations()
	_hp_bar = HealthBar3D.attach(self, 1.48, 1.15, 0.12, Color(0.95, 0.28, 0.24, 1.0), false)
	_hp_bar.set_hp(hp, max_hp)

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
	var sf := SpriteHelper25D._frames_cache.get("croc_ch1") as SpriteFrames
	if sf == null:
		sf = SpriteFrames.new()
		if sf.has_animation("default"):
			sf.remove_animation("default")
		SpriteHelper25D.add_folder_anim(sf, "walk", FRAME_DIR, "walk", 4, 8.0, true)
		SpriteHelper25D.add_folder_anim(sf, "attack", FRAME_DIR, "attack", 4, 12.0, false)
		SpriteHelper25D.add_folder_anim(sf, "hurt", FRAME_DIR, "hurt", 4, 10.0, false)
		SpriteHelper25D.add_folder_anim(sf, "die", FRAME_DIR, "die", 4, 12.0, false)
		SpriteHelper25D._frames_cache["croc_ch1"] = sf
	anim_sprite.sprite_frames = sf
	anim_sprite.play("walk")

func _vfx_parent() -> Node:
	return get_parent() if get_parent() != null else (get_tree().current_scene if get_tree() != null else null)

func _physics_process(delta: float) -> void:
	global_position.z = 0.0
	velocity.z = 0.0
	if state == State.DEAD:
		return

	var player := GameManager.get_player()
	if state == State.PATROL and hurt_timer <= 0.0 and is_on_floor() and player != null and absf(player.global_position.x - global_position.x) > 22.0:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	hurt_timer = maxf(0.0, hurt_timer - delta)
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
		if _hit_flash_timer <= 0.0 and anim_sprite and state != State.WINDUP:
			anim_sprite.modulate = Color.WHITE
	attack_timer = maxf(0.0, attack_timer - delta)
	turn_cooldown = maxf(0.0, turn_cooldown - delta)
	lunge_cooldown = maxf(0.0, lunge_cooldown - delta)

	match state:
		State.PATROL:
			if anim_sprite and hurt_timer <= 0.0:
				anim_sprite.modulate = Color.WHITE
				anim_sprite.scale = Vector3.ONE
			var move_spd := patrol_speed
			# Soft territory bounds so croc patrols smoothly instead of slamming distant walls
			if global_position.x <= spawn_x - patrol_range and dir < 0:
				dir = 1
				turn_cooldown = 0.2
			elif global_position.x >= spawn_x + patrol_range and dir > 0:
				dir = -1
				turn_cooldown = 0.2
			else:
				# Aggro & telegraphed lunge bite toward player
				if player and absf(player.global_position.y - global_position.y) < 1.8:
					var dx := player.global_position.x - global_position.x
					if absf(dx) < lunge_range and lunge_cooldown <= 0.0 and is_on_floor():
						dir = 1 if dx >= 0.0 else -1
						state = State.WINDUP
						state_timer = 0.36
						velocity.x = 0.0
					elif absf(dx) < aggro_range and absf(dx) > 0.45:
						var target_dir := 1 if dx > 0.0 else -1
						var within_home := (target_dir > 0 and global_position.x < spawn_x + patrol_range) or (target_dir < 0 and global_position.x > spawn_x - patrol_range)
						if within_home:
							if dir != target_dir and turn_cooldown <= 0.0:
								dir = target_dir
								turn_cooldown = 0.25
							move_spd = chase_speed
			if state == State.PATROL:
				velocity.x = move_toward(velocity.x, dir * move_spd, 14.0 * delta)
		State.WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
			state_timer -= delta
			if anim_sprite and hurt_timer <= 0.0:
				anim_sprite.modulate = Color(1.45, 0.82, 0.48, 1.0)
				anim_sprite.scale = Vector3(1.12, 0.88, 1.0)
			if state_timer <= 0.0:
				state = State.LUNGE
				state_timer = 0.32
				attack_timer = 0.36
				velocity.x = dir * lunge_speed
				velocity.y = 3.4
				if anim_sprite:
					anim_sprite.modulate = Color.WHITE
					anim_sprite.scale = Vector3.ONE
				AudioManager.play_sfx("dash", -6.5)
				PaperVFX.spawn_confetti(get_parent(), global_position + Vector3(-dir * 0.4, 0.2, 0.0), Color(0.85, 0.72, 0.52, 1.0), 6)
				# Khi Cá Sấu còn < 50% máu ở Chương 3-5: tung thêm tia đá quét mặt đất lúc vồ!
				if hp <= int(max_hp * 0.5) and GameManager.get_current_chapter() >= 3:
					EnemyProjectile.spawn(
						get_parent(),
						global_position + Vector3(float(dir) * 0.85, 0.38, 0.0),
						Vector3(float(dir) * 7.8, 0.0, 0.0),
						maxi(10, contact_damage - 2),
						Color(0.95, 0.58, 0.26, 1.0),
						0.20,
						1.4,
						0.0,
						0.0,
						true
					)
		State.LUNGE:
			velocity.x = dir * lunge_speed
			state_timer -= delta
			if state_timer <= 0.0 or is_on_wall():
				state = State.RECOVER
				state_timer = 0.42
				lunge_cooldown = 1.65
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 15.0 * delta)
			state_timer -= delta
			if state_timer <= 0.0:
				state = State.PATROL
		State.STUNNED:
			velocity.x = move_toward(velocity.x, 0.0, 14.0 * delta)
			stun_timer -= delta
			if stun_timer <= 0.0:
				state = State.PATROL
		State.KNOCK_SLIDE:
			velocity.x = dir * slide_speed

	move_and_slide()

	# Clean wall bounce using actual wall normal + turn cooldown (prevents wall-jitter flip!)
	if (state == State.PATROL or state == State.KNOCK_SLIDE) and is_on_wall() and turn_cooldown <= 0.0:
		var wn := get_wall_normal()
		if absf(wn.x) > 0.5:
			dir = 1 if wn.x > 0.0 else -1
		else:
			dir *= -1
		turn_cooldown = 0.22
		velocity.x = dir * (slide_speed if state == State.KNOCK_SLIDE else patrol_speed)

	_update_anim_state()

	for i in get_slide_collision_count():
		var col := get_slide_collision(i)
		var other := col.get_collider()
		if other == null:
			continue
		if state == State.KNOCK_SLIDE and other.is_in_group("stompable") and other != self:
			if other.has_method("take_damage"):
				other.take_damage(GameManager.get_stomp_damage() + 12, Vector3(dir * 5.0, 3.0, 0.0))

	# Reliable contact damage check with Player (collider half-width 0.70 + player radius 0.38 = 1.08m)
	if state != State.STUNNED and state != State.KNOCK_SLIDE:
		if player:
			var dx := player.global_position.x - global_position.x
			var dy := (player.global_position.y + 0.7) - (global_position.y + 0.45)
			var is_stomping := (player.global_position.y > global_position.y + 0.65 and player.velocity.y < -1.0)
			if absf(dx) < 1.32 and absf(dy) < 1.05 and not is_stomping:
				attack_timer = 0.34
				SpriteHelper25D.play_safe(anim_sprite, "attack", true)
				var dmg := lunge_damage if state == State.LUNGE else contact_damage
				var kb_dir := 1.0 if dx >= 0.0 else -1.0
				player.take_damage(dmg, Vector3(kb_dir * 5.2, 5.0, 0.0))

func _update_anim_state() -> void:
	if anim_sprite == null:
		return
	anim_sprite.flip_h = (dir < 0)
	if hurt_timer > 0.0:
		SpriteHelper25D.play_safe(anim_sprite, "hurt")
	elif attack_timer > 0.0 or state == State.WINDUP or state == State.LUNGE:
		SpriteHelper25D.play_safe(anim_sprite, "attack")
	elif state == State.STUNNED:
		SpriteHelper25D.play_safe(anim_sprite, "hurt")
	elif state == State.KNOCK_SLIDE:
		SpriteHelper25D.play_safe(anim_sprite, "attack")
	else:
		SpriteHelper25D.play_safe(anim_sprite, "walk")

func on_stomped(player: Node3D) -> void:
	if state == State.DEAD:
		return
	if anim_sprite:
		anim_sprite.scale = Vector3.ONE
		anim_sprite.modulate = Color.WHITE
	match state:
		State.PATROL, State.WINDUP, State.LUNGE, State.RECOVER:
			var stomp_dmg := GameManager.get_stomp_damage()
			hp = max(0, hp - stomp_dmg)
			PaperVFX.spawn_damage_number(_vfx_parent(), global_position + Vector3(0.0, 1.35, 0.0), stomp_dmg)
			if _hp_bar:
				_hp_bar.set_hp(hp, max_hp)
			if hp <= 0:
				_die()
				return
			state = State.STUNNED
			stun_timer = 3.5
			hurt_timer = 0.35
		State.STUNNED:
			state = State.KNOCK_SLIDE
			dir = 1 if player.global_position.x < global_position.x else -1
		State.KNOCK_SLIDE:
			state = State.STUNNED
			stun_timer = 3.5

func take_damage(amount: int, knockback: Vector3 = Vector3.ZERO) -> void:
	if state == State.DEAD:
		return
	hp = max(0, hp - amount)
	AudioManager.play_sfx("hit", 0.0)
	PaperVFX.spawn_damage_number(_vfx_parent(), global_position + Vector3(0.0, 1.35, 0.0), amount)
	if _hp_bar:
		_hp_bar.set_hp(hp, max_hp)
	velocity += knockback
	hurt_timer = 0.28
	if anim_sprite:
		SpriteHelper25D.play_safe(anim_sprite, "hurt", true)
		anim_sprite.modulate = Color(2.0, 1.5, 1.5, 1.0)
		_hit_flash_timer = 0.10
	if hp <= 0:
		_die()

func _die() -> void:
	if state == State.DEAD:
		return
	state = State.DEAD
	AudioManager.play_sfx("enemy_die", 0.2)
	if col_shape:
		col_shape.set_deferred("disabled", true)
	GameManager.add_coin(coin_drop)
	PaperVFX.spawn_confetti(_vfx_parent(), global_position + Vector3(0, 0.5, 0), Color(0.3, 0.85, 0.45, 1.0), 16)
	if anim_sprite and anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation("die"):
		anim_sprite.play("die")
		get_tree().create_timer(0.36).timeout.connect(func():
			if is_instance_valid(self):
				queue_free()
		)
	else:
		queue_free()
