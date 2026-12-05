class_name PetOrigamiCrane
extends Node3D

var _player: Node3D = null
var _wing_l: MeshInstance3D = null
var _wing_r: MeshInstance3D = null
var _body_mesh: MeshInstance3D = null
var _time_acc: float = 0.0
var _attack_cd: float = 1.6
var _secret_alert_cd: float = 0.0


func _ready() -> void:
	_build_origami_mesh()


func _build_origami_mesh() -> void:
	var spr := SpriteHelper25D.create_animated_sprite({
		"fly": {"folder": "res://assets/textures/companions/origami_crane/", "prefix": "fly", "count": 4, "fps": 10.0, "loop": true},
		"glow": {"folder": "res://assets/textures/companions/origami_crane/", "prefix": "glow_pickup", "count": 4, "fps": 8.0, "loop": true}
	}, 0.0036, 0.0, "fly")
	spr.name = "CraneSprite"
	add_child(spr)


func _process(delta: float) -> void:
	if GameManager.pet_crane_level <= 0:
		visible = false
		return
	visible = true

	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
		if _player == null:
			return
		global_position = _player.global_position + Vector3(-1.1, 1.85, 0.2)

	_time_acc += delta
	var facing := 1
	if _player.get("facing_dir") != null:
		facing = int(_player.get("facing_dir"))

	var hover_offset := Vector3(-float(facing) * 1.15, 1.75 + sin(_time_acc * 4.2) * 0.18, 0.22)
	var target_pos := _player.global_position + hover_offset
	global_position = global_position.lerp(target_pos, clampf(delta * 6.5, 0.0, 1.0))
	scale.x = 1.0 if facing >= 0 else -1.0

	# Vỗ cánh mềm mại
	var flap := sin(_time_acc * 11.0) * 0.55
	if _wing_l:
		_wing_l.rotation.x = flap
	if _wing_r:
		_wing_r.rotation.x = -flap

	# Phát sáng báo tường bìa nứt bí mật gần Kiri
	_secret_alert_cd = maxf(0.0, _secret_alert_cd - delta)
	if _secret_alert_cd <= 0.0:
		for wall in get_tree().get_nodes_in_group("cracked_wall"):
			var w3d := wall as Node3D
			if w3d and absf(w3d.global_position.x - global_position.x) <= 7.0:
				PaperVFX.spawn_confetti(get_tree().current_scene, global_position + Vector3(0.0, 0.25, 0.0), Color(1.0, 0.92, 0.35, 1.0), 6)
				_secret_alert_cd = 2.4
				break

	# Pet Lv.2+ tự mổ hỗ trợ quái gần mỗi 2.8s
	if GameManager.pet_crane_level >= 2:
		_attack_cd -= delta
		if _attack_cd <= 0.0:
			var best_enemy: Node3D = null
			var best_dist := 5.8
			for enemy in get_tree().get_nodes_in_group("stompable"):
				var e3d := enemy as Node3D
				if e3d == null or not e3d.has_method("take_damage"):
					continue
				var d := global_position.distance_to(e3d.global_position + Vector3(0.0, 0.6, 0.0))
				if d < best_dist:
					best_dist = d
					best_enemy = e3d
			if best_enemy:
				var dmg := 8 + GameManager.pet_crane_level * 4
				best_enemy.take_damage(dmg, Vector3(float(facing) * 2.0, 1.5, 0.0))
				PaperVFX.spawn_confetti(get_tree().current_scene, best_enemy.global_position + Vector3(0.0, 0.8, 0.0), Color(1.0, 0.88, 0.28, 1.0), 8)
				_attack_cd = 2.8 if GameManager.pet_crane_level == 2 else 2.1
