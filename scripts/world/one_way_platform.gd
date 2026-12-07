class_name OneWayPlatform
extends StaticBody3D

## Bục nâng một chiều (nhảy xuyên mượt từ dưới lên và đứng vững trên mặt bục, tham khảo Mario / Rayman / Yoshi).

@export var half_height: float = 0.22

var _col: CollisionShape3D = null
var _player: CharacterBody3D = null


func _ready() -> void:
	for child in get_children():
		if child is CollisionShape3D:
			_col = child as CollisionShape3D
			break


func _physics_process(_delta: float) -> void:
	if _col == null:
		return
	var player := GameManager.get_player()
	if player == null:
		return
	if absf(player.global_position.x - global_position.x) > 5.5:
		return
	var top_y := global_position.y + half_height
	var foot_y := player.global_position.y
	# Chỉ kích hoạt va chạm khi chân Kiri đã vượt lên gần/trên mặt bục và không đang bật mạnh từ dưới lên
	var next_disabled := not ((foot_y >= top_y - 0.16) and (player.velocity.y <= 0.65))
	if _col.disabled != next_disabled:
		_col.disabled = next_disabled
