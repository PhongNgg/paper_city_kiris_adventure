class_name PetOrigamiCrane
extends Node3D

## Hạc Giấy Đồng Hành (không hút xu, không tự đánh quái):
## - Dẫn chuyện & hướng dẫn cách đánh Boss ngay đầu màn (1 lần/màn)
## - Hướng dẫn nhặt vật phẩm/Hạc Giấy Vàng khi Kiri lại gần (1 lần/màn)
## - Hướng dẫn khi gặp quái khắc chế vũ khí (chỉ 1 lần/màn)

const CRANE_PORTRAIT: String = "res://assets/textures/companions/origami_crane/fly_0.png"

const CHAPTER_STORY_AND_BOSS_GUIDES: Array[String] = [
	"Công viên Ngoại ô đang bị xé rời! Cuối màn có Cá Sấu Thiết Giáp — nhảy né sóng đất khi nó dậm và đánh mạnh lúc nó choáng ánh vàng!",
	"Phố cổ Bìa cứng đã bị tơ nhện giăng kín! Nhện Chúa cuối màn hay nhảy lên trần lao xuống — né vòng đỏ rồi dùng Cung hoặc Phi Tiêu bắn hạ!",
	"Mực đen tràn khắp Cống ngầm! Quái Vật Bùn Giấy sẽ lặn rồi trồi lên dưới chân — di chuyển khỏi vòng xanh ngọc và tránh đứng lâu trong vũng bùn!",
	"Cầu vượt Đêm Neon đầy tia laser! Robot Carton cuối màn bắn laser cao-thấp xen kẽ — nhảy nhịp nhàng và dùng Bom hoặc Gậy phá giáp!",
	"Đỉnh Tháp Trung tâm đã ở ngay trước mắt! Kiến Trúc Sư hay dịch chuyển ra sau lưng tung quạt sao — lướt né rồi phản công khi hắn hở sườn!"
]

const BOSS_SHORT_TIPS: Array[String] = [
	"Mẹo Boss: Nhảy qua sóng dậm đất của Cá Sấu và dồn sát thương khi nó choáng ánh vàng!",
	"Mẹo Boss: Chú ý vòng cảnh báo đỏ khi Nhện Chúa nhảy lên trần lao xuống!",
	"Mẹo Boss: Quái Vật Bùn sẽ lặn dưới đất rồi trồi lên — đừng đứng yên tại chỗ!",
	"Mẹo Boss: Robot Carton bắn tia laser cao-thấp luân phiên, hãy nhảy nhịp nhàng để né!",
	"Mẹo Boss: Kiến Trúc Sư dịch chuyển ra sau lưng Kiri — quan sát vòng sao vàng và phản đòn!"
]

var _player: Node3D = null
var _sprite: AnimatedSprite3D = null
var _alert_badge: Label3D = null
var _time_acc: float = 0.0
var _hint_cooldown: float = 0.0
var _guide_target: Node3D = null
var _guide_focus_timer: float = 0.0

# Cờ đảm bảo mỗi loại hướng dẫn chỉ kích hoạt ĐÚNG 1 LẦN trong mỗi màn chơi
var _shown_start_guide: bool = false
var _shown_pickup_guide: bool = false
var _shown_counter_guide: bool = false
var _player_spawn_x: float = 0.0
var _has_player_moved: bool = false
var _combat_assist_cd: float = 1.6
var _guide_scan_cd: float = 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_build_origami_visual()


func _build_origami_visual() -> void:
	_sprite = SpriteHelper25D.create_animated_sprite({
		"fly": {"folder": "res://assets/textures/companions/origami_crane/", "prefix": "fly", "count": 4, "fps": 10.0, "loop": true},
		"glow": {"folder": "res://assets/textures/companions/origami_crane/", "prefix": "glow_pickup", "count": 4, "fps": 9.0, "loop": true}
	}, 0.0036, 0.0, "fly")
	_sprite.name = "CraneSprite"
	add_child(_sprite)

	_alert_badge = Label3D.new()
	_alert_badge.name = "GuideBadge"
	_alert_badge.text = "!"
	_alert_badge.font_size = 42
	_alert_badge.pixel_size = 0.0055
	_alert_badge.position = Vector3(0.0, 0.52, 0.08)
	_alert_badge.shaded = false
	_alert_badge.no_depth_test = true
	_alert_badge.modulate = Color(1.0, 0.90, 0.25, 1.0)
	_alert_badge.outline_size = 8
	_alert_badge.outline_modulate = Color(0.24, 0.08, 0.03, 1.0)
	_alert_badge.visible = false
	add_child(_alert_badge)


func deliver_level_start_guide(lvl: int, ch_idx: int) -> void:
	if _shown_start_guide:
		return
	_shown_start_guide = true
	var idx := clampi(ch_idx, 0, CHAPTER_STORY_AND_BOSS_GUIDES.size() - 1)
	var speaker := "Hạc Giấy · %s" % GameManager.CHAPTER_NAMES[idx]
	var msg: String = ""
	if GameManager.is_chase_level(lvl):
		msg = "Màn Rượt Đuổi %d/50! Sóng Giấy Cuốn đang ập tới sau lưng — chạy hết tốc lực, dùng lò xo và gom đủ 3 Hạc để hồi đầy máu!" % lvl
	elif lvl % 10 == 1:
		msg = CHAPTER_STORY_AND_BOSS_GUIDES[idx]
	else:
		msg = "Màn %d/50 — %s (Nhặt đủ 3 Hạc Giấy Vàng để hồi đầy máu ngay tức thì!)" % [lvl, BOSS_SHORT_TIPS[idx]]
	_speak(speaker, msg, null, 2.2)
	_hint_cooldown = 4.6


func _speak(speaker: String, msg: String, target: Node3D = null, focus_sec: float = 2.6) -> void:
	_guide_target = target
	_guide_focus_timer = focus_sec
	if _sprite and _sprite.sprite_frames and _sprite.sprite_frames.has_animation("glow"):
		_sprite.play("glow")
	if _alert_badge:
		_alert_badge.visible = true
	if get_parent():
		PaperVFX.spawn_confetti(get_parent(), global_position + Vector3(0.0, 0.2, 0.0), Color(1.0, 0.92, 0.35, 1.0), 8)
	AudioManager.play_sfx("crane_guide", -1.0, 0.04)
	GameManager.story_message_requested.emit(speaker, msg, CRANE_PORTRAIT)


func _process(delta: float) -> void:
	visible = true
	if _player == null or not is_instance_valid(_player):
		_player = GameManager.get_player()
		if _player == null:
			return
		_player_spawn_x = _player.global_position.x
		global_position = _player.global_position + Vector3(-1.1, 1.85, 0.2)

	var player_pos := _player.get_global_transform_interpolated().origin if _player.is_inside_tree() else _player.global_position
	if not _has_player_moved and absf(player_pos.x - _player_spawn_x) >= 1.2:
		_has_player_moved = true

	_time_acc += delta
	_hint_cooldown = maxf(0.0, _hint_cooldown - delta)

	var facing := 1
	if _player.get("facing_dir") != null:
		facing = int(_player.get("facing_dir"))

	var target_pos := player_pos + Vector3(-float(facing) * 1.15, 1.78 + sin(_time_acc * 4.2) * 0.16, 0.22)
	if _guide_focus_timer > 0.0:
		_guide_focus_timer -= delta
		if _guide_target != null and is_instance_valid(_guide_target):
			target_pos = _guide_target.global_position + Vector3(0.0, 1.35 + sin(_time_acc * 6.0) * 0.18, 0.25)
			facing = 1 if _guide_target.global_position.x >= global_position.x else -1
		if _alert_badge:
			_alert_badge.visible = true
			_alert_badge.position.y = 0.52 + sin(_time_acc * 9.0) * 0.06
		if _guide_focus_timer <= 0.0:
			_guide_target = null
			if _alert_badge:
				_alert_badge.visible = false
			if _sprite and _sprite.sprite_frames and _sprite.sprite_frames.has_animation("fly"):
				_sprite.play("fly")

	global_position = global_position.lerp(target_pos, clampf(delta * 6.5, 0.0, 1.0))
	scale.x = 1.0 if facing >= 0 else -1.0

	if GameManager.pet_crane_level >= 2 and _has_player_moved:
		_update_combat_assist(delta)

	if GameManager.boss_rush_mode or _hint_cooldown > 0.0 or not _has_player_moved:
		return
	if _shown_counter_guide and _shown_pickup_guide:
		return

	_guide_scan_cd -= delta
	if _guide_scan_cd > 0.0:
		return
	_guide_scan_cd = 0.20

	# 1. Hướng dẫn khi gặp quái khắc chế vũ khí (CHỈ 1 LẦN mỗi màn)
	if not _shown_counter_guide and _try_guide_counter_enemy():
		return

	# 2. Hướng dẫn nhặt vật phẩm / Hạc Giấy Vàng (CHỈ 1 LẦN mỗi màn)
	if not _shown_pickup_guide and _try_guide_pickup():
		return


func _try_guide_counter_enemy() -> bool:
	var best_enemy: Node3D = null
	var best_priority := -1
	var best_dist := 8.8

	for node in get_tree().get_nodes_in_group("stompable"):
		var e3d := node as Node3D
		if e3d == null or not is_instance_valid(e3d):
			continue
		if e3d.get("is_dead") == true:
			continue
		var dx := absf(e3d.global_position.x - _player.global_position.x)
		if dx > 8.8 or dx < 1.2:
			continue

		var prio := -1
		if e3d is EnemyShieldBearer:
			prio = 4
		elif e3d is EnemyPaperWasp:
			prio = 3
		elif e3d is EnemyTurretSniper:
			prio = 2
		elif e3d is EnemyPaperSlime:
			prio = 1
		if prio < 0:
			continue

		if prio > best_priority or (prio == best_priority and dx < best_dist):
			best_priority = prio
			best_dist = dx
			best_enemy = e3d

	if best_enemy == null:
		return false

	_shown_counter_guide = true
	_hint_cooldown = 5.0
	var tip := ""
	if best_enemy is EnemyShieldBearer:
		tip = "Lính Khiên Bìa chặn Kiếm & Phi Tiêu ở mặt trước! Hãy dùng Gậy, Bom, đòn Tụ lực hoặc nhảy ra sau lưng để phá khiên!"
	elif best_enemy is EnemyPaperWasp:
		tip = "Ong Giấy bay trên cao khắc chế đòn cận chiến! Đổi sang Cung hoặc Phi Tiêu để bắn hạ từ xa nhé!"
	elif best_enemy is EnemyTurretSniper:
		tip = "Ụ Pháo Giấy có tia ngắm đỏ rất xa! Dùng Cung, Phi Tiêu hoặc Bom ném từ xa để phá trước khi nó bắn!"
	elif best_enemy is EnemyPaperSlime:
		tip = "Slime Giấy sẽ tách đôi khi vỡ! Dùng Bom nổ diện rộng hoặc Gậy quét để hạ gọn cả đàn!"

	_speak("Hạc Giấy · Khắc Chế Vũ Khí", tip, best_enemy, 2.8)
	return true


func _try_guide_pickup() -> bool:
	var best_item: Node3D = null
	var best_dist := 7.6
	for node in get_tree().get_nodes_in_group("guide_pickup"):
		var n3d := node as Node3D
		if n3d == null or not is_instance_valid(n3d):
			continue
		var dx := absf(n3d.global_position.x - _player.global_position.x)
		if dx <= best_dist:
			best_dist = dx
			best_item = n3d

	if best_item == null:
		return false

	_shown_pickup_guide = true
	_hint_cooldown = 4.8
	var tip := "Phía trước có vật phẩm hữu ích! Hãy lại gần để nhặt lấy sức mạnh!"
	if best_item is OrigamiCraneCollectible:
		tip = "Kia có Hạc Giấy Vàng! Thu thập đủ 3 Hạc trong màn sẽ hồi đầy máu ngay tức thì cho Kiri!"
	elif best_item is TempPowerup:
		var kind := str(best_item.get("powerup_kind"))
		match kind:
			"paper_plane":
				tip = "Vật phẩm Máy Bay Giấy phía trước! Nhặt rồi giữ nút Nhảy trên không để lướt êm qua bẫy!"
			"gold_magnet":
				tip = "Vật phẩm Nam Châm Vàng phía trước! Lại gần nhặt để hút toàn bộ xu xung quanh!"
			"cardboard_bubble":
				tip = "Bong Bóng Bìa phía trước! Nhặt ngay để chặn 100% sát thương đòn đánh tiếp theo!"
	else:
		tip = "Có trang bị giấy phía trước kìa! Tiến lại gần để nhặt ngay nhé!"

	_speak("Hạc Giấy · Gợi Ý Vật Phẩm", tip, best_item, 2.6)
	return true


func _update_combat_assist(delta: float) -> void:
	_combat_assist_cd = maxf(0.0, _combat_assist_cd - delta)
	if _combat_assist_cd > 0.0 or _player == null:
		return
	var lvl := GameManager.pet_crane_level
	var max_range := 6.8 if lvl >= 3 else 5.8
	var assist_dmg := 22 if lvl >= 3 else 14
	var best_enemy: Node3D = null
	var best_dist := max_range
	for node in get_tree().get_nodes_in_group("stompable"):
		var e3d := node as Node3D
		if e3d == null or not is_instance_valid(e3d) or e3d.get("is_dead") == true:
			continue
		var d := _player.global_position.distance_to(e3d.global_position)
		if d <= best_dist:
			best_dist = d
			best_enemy = e3d
	if best_enemy == null or not best_enemy.has_method("take_damage"):
		return
	_combat_assist_cd = 1.5 if lvl >= 3 else 2.2
	_guide_target = best_enemy
	_guide_focus_timer = 0.45
	if _sprite and _sprite.sprite_frames and _sprite.sprite_frames.has_animation("glow"):
		_sprite.play("glow")
	var push_dir := 1.0 if best_enemy.global_position.x >= _player.global_position.x else -1.0
	best_enemy.take_damage(assist_dmg, Vector3(push_dir * 2.2, 1.5, 0.0))
	if get_parent():
		PaperVFX.spawn_confetti(get_parent(), best_enemy.global_position + Vector3(0.0, 0.6, 0.0), Color(1.0, 0.88, 0.35, 1.0), 8)
