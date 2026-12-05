class_name AnimatedBgProp
extends Node3D

@export_enum("swaying_tree_lamp", "festival_banner") var prop_type: String = "swaying_tree_lamp"


func _ready() -> void:
	var prefix := "sway" if prop_type == "swaying_tree_lamp" else "wave"
	var spr := SpriteHelper25D.create_animated_sprite({
		"loop": {"folder": "res://assets/textures/bg_animated/%s/" % prop_type, "prefix": prefix, "count": 4, "fps": 5.5, "loop": true}
	}, 0.011, 1.65, "loop")
	add_child(spr)
