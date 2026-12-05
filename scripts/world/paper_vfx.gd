class_name PaperVFX
extends Node

static func spawn_confetti(parent: Node, pos: Vector3, base_color: Color = Color(1.0, 0.78, 0.3, 1.0), count: int = 18) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var p := CPUParticles3D.new()
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = count
	p.lifetime = 0.75
	p.direction = Vector3(0, 1, 0)
	p.spread = 75.0
	p.initial_velocity_min = 3.5
	p.initial_velocity_max = 7.5
	p.gravity = Vector3(0, -18.0, 0)
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0

	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.18, 0.14)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = base_color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = mat
	p.mesh = mesh

	parent.add_child(p)
	p.global_position = pos
	parent.get_tree().create_timer(1.0).timeout.connect(func():
		if is_instance_valid(p):
			p.queue_free()
	)


static func spawn_damage_number(parent: Node, pos: Vector3, amount: int, color: Color = Color(1.0, 0.92, 0.28, 1.0)) -> void:
	if parent == null or not parent.is_inside_tree() or amount <= 0:
		return
	var lbl := Label3D.new()
	lbl.text = "-%d" % amount
	lbl.font_size = 38 if amount >= 40 else 30
	lbl.outline_size = 8
	lbl.outline_modulate = Color(0.08, 0.06, 0.1, 1.0)
	lbl.modulate = Color(1.0, 0.55, 0.2, 1.0) if amount >= 40 else color
	lbl.pixel_size = 0.0062
	lbl.shaded = false
	lbl.no_depth_test = true
	lbl.render_priority = 20
	lbl.scale = Vector3(0.55, 0.55, 0.55)

	parent.add_child(lbl)
	var drift_x := randf_range(-0.28, 0.28)
	lbl.global_position = Vector3(pos.x + drift_x * 0.3, pos.y, 0.25)

	var tw := lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position", lbl.global_position + Vector3(drift_x, 0.75, 0.0), 0.60).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector3(1.0, 1.0, 1.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.30).set_delay(0.36)
	tw.tween_property(lbl, "outline_modulate:a", 0.0, 0.30).set_delay(0.36)
	tw.chain().tween_callback(lbl.queue_free)
