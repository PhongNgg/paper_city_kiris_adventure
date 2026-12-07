extends Area3D

enum ZoneType { SPIKES, MUD, CHECKPOINT, BOSS_TRIGGER }

@export var zone_type: ZoneType = ZoneType.SPIKES
@export var boss_node_path: NodePath

var _activated: bool = false
var _player_inside: Node3D = null

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _physics_process(_delta: float) -> void:
	if zone_type == ZoneType.SPIKES and is_instance_valid(_player_inside):
		if _is_stepping_on_spikes(_player_inside) and _player_inside.has_method("take_damage"):
			var spike_dmg := int(round(float(18 + (GameManager.get_current_chapter() - 1) * 2) * GameManager.get_enemy_dmg_mult()))
			_player_inside.take_damage(spike_dmg, Vector3(0.0, 6.2, 0.0))

func _is_stepping_on_spikes(body: Node3D) -> bool:
	# Chỉ tính sát thương khi chân Kiri thực sự nằm trong bề ngang chông và đang đi trên/đáp xuống chông
	var dx := absf(body.global_position.x - global_position.x)
	var foot_y := body.global_position.y
	if dx > 1.02:
		return false
	if foot_y > global_position.y + 0.62:
		return false
	var cb := body as CharacterBody3D
	if cb and cb.velocity.y > 2.5:
		return false
	return true

func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	match zone_type:
		ZoneType.SPIKES:
			_player_inside = body
			if _is_stepping_on_spikes(body) and body.has_method("take_damage"):
				var spike_dmg := int(round(float(18 + (GameManager.get_current_chapter() - 1) * 2) * GameManager.get_enemy_dmg_mult()))
				body.take_damage(spike_dmg, Vector3(0.0, 6.2, 0.0))
		ZoneType.MUD:
			if body.has_method("set_in_mud"):
				body.set_in_mud(true)
		ZoneType.CHECKPOINT:
			if not _activated:
				_activated = true
				GameManager.checkpoint_position = global_position + Vector3(0, 1.0, 0)
				if GameManager.is_endgame_level():
					GameManager.player_hp += 25
					GameManager.shield_charges = mini(GameManager.get_max_shield_charges(), GameManager.shield_charges + 1)
				else:
					GameManager.player_hp += 40
					GameManager.shield_charges = GameManager.get_max_shield_charges()
		ZoneType.BOSS_TRIGGER:
			if not _activated and not boss_node_path.is_empty():
				_activated = true
				var boss := get_node_or_null(boss_node_path)
				if boss and boss.has_method("activate_boss"):
					boss.activate_boss()

func _on_body_exited(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	if zone_type == ZoneType.SPIKES and body == _player_inside:
		_player_inside = null
	elif zone_type == ZoneType.MUD and body.has_method("set_in_mud"):
		body.set_in_mud(false)
