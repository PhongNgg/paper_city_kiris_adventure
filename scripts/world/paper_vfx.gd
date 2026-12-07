class_name PaperVFX
extends Node

const POOL_NODE_NAME: String = "_PaperVfxPool"
const MAX_CONFETTI_POOL: int = 10
const MAX_LABEL_POOL: int = 12

static var _shared_quad: QuadMesh = null
static var _shared_mat: StandardMaterial3D = null


static func clear_cache() -> void:
	_shared_quad = null
	_shared_mat = null


static func _get_shared_confetti_mesh() -> QuadMesh:
	if _shared_quad == null:
		_shared_mat = StandardMaterial3D.new()
		_shared_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shared_mat.vertex_color_use_as_albedo = true
		_shared_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_shared_quad = QuadMesh.new()
		_shared_quad.size = Vector2(0.18, 0.14)
		_shared_quad.material = _shared_mat
	return _shared_quad


static func _get_pool_root(parent: Node) -> Node3D:
	var pool := parent.get_node_or_null(POOL_NODE_NAME) as Node3D
	if pool == null:
		pool = Node3D.new()
		pool.name = POOL_NODE_NAME
		pool.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		parent.add_child(pool)
	return pool


static func _acquire_confetti(pool: Node3D, bucket_amount: int) -> CPUParticles3D:
	var particles_found := 0
	for child in pool.get_children():
		if child is CPUParticles3D:
			particles_found += 1
			var cp := child as CPUParticles3D
			if not cp.visible:
				if cp.amount != bucket_amount:
					cp.amount = bucket_amount
				return cp
	if particles_found >= MAX_CONFETTI_POOL:
		for child in pool.get_children():
			if child is CPUParticles3D:
				return child as CPUParticles3D
	var p := CPUParticles3D.new()
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = bucket_amount
	p.lifetime = 0.68
	p.direction = Vector3(0, 1, 0)
	p.spread = 75.0
	p.initial_velocity_min = 3.5
	p.initial_velocity_max = 7.5
	p.gravity = Vector3(0, -18.0, 0)
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.mesh = _get_shared_confetti_mesh()
	pool.add_child(p)
	return p


static func _acquire_label(pool: Node3D) -> Label3D:
	var labels_found := 0
	for child in pool.get_children():
		if child is Label3D:
			labels_found += 1
			var lb := child as Label3D
			if not lb.visible:
				return lb
	if labels_found >= MAX_LABEL_POOL:
		for child in pool.get_children():
			if child is Label3D:
				return child as Label3D
	var lbl := Label3D.new()
	lbl.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lbl.shaded = false
	lbl.no_depth_test = true
	lbl.outline_size = 8
	pool.add_child(lbl)
	return lbl


static func _kill_active_tween(node: Node) -> void:
	if node.has_meta("active_tw"):
		var wr := node.get_meta("active_tw") as WeakRef
		if wr != null:
			var old_tw := wr.get_ref() as Tween
			if old_tw != null and old_tw.is_valid():
				old_tw.kill()


static func spawn_confetti(parent: Node, pos: Vector3, base_color: Color = Color(1.0, 0.78, 0.3, 1.0), count: int = 18) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var pool := _get_pool_root(parent)
	var bucket := 10 if count <= 12 else (16 if count <= 20 else 24)
	var p := _acquire_confetti(pool, bucket)
	_kill_active_tween(p)
	p.color = base_color
	p.global_position = pos
	p.visible = true
	p.restart()
	p.emitting = true
	var tw := p.create_tween()
	p.set_meta("active_tw", weakref(tw))
	tw.tween_interval(0.75)
	tw.tween_property(p, "emitting", false, 0.0)
	tw.tween_property(p, "visible", false, 0.0)


static func spawn_damage_number(parent: Node, pos: Vector3, amount: int, color: Color = Color(1.0, 0.92, 0.28, 1.0)) -> void:
	if parent == null or not parent.is_inside_tree() or amount <= 0:
		return
	var pool := _get_pool_root(parent)
	var lbl := _acquire_label(pool)
	_kill_active_tween(lbl)

	lbl.text = "-%d" % amount
	lbl.font_size = 38 if amount >= 40 else 30
	lbl.outline_modulate = Color(0.08, 0.06, 0.1, 1.0)
	lbl.modulate = Color(1.0, 0.55, 0.2, 1.0) if amount >= 40 else color
	lbl.pixel_size = 0.0062
	lbl.render_priority = 20
	lbl.scale = Vector3(0.55, 0.55, 0.55)

	var drift_x := randf_range(-0.28, 0.28)
	var start_pos := Vector3(pos.x + drift_x * 0.3, pos.y, 0.25)
	lbl.global_position = start_pos
	lbl.visible = true

	var tw := lbl.create_tween()
	lbl.set_meta("active_tw", weakref(tw))
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position", start_pos + Vector3(drift_x, 0.75, 0.0), 0.60).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector3(1.0, 1.0, 1.0), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.30).set_delay(0.36)
	tw.tween_property(lbl, "outline_modulate:a", 0.0, 0.30).set_delay(0.36)
	tw.chain().tween_property(lbl, "visible", false, 0.0)


static func spawn_heal_text(parent: Node, pos: Vector3, text: String, color: Color = Color(0.35, 1.0, 0.56, 1.0)) -> void:
	if parent == null or not parent.is_inside_tree() or text.is_empty():
		return
	var pool := _get_pool_root(parent)
	var lbl := _acquire_label(pool)
	_kill_active_tween(lbl)

	lbl.text = text
	lbl.font_size = 38
	lbl.outline_modulate = Color(0.05, 0.16, 0.08, 1.0)
	lbl.modulate = color
	lbl.pixel_size = 0.0064
	lbl.render_priority = 22
	lbl.scale = Vector3(0.55, 0.55, 0.55)

	var start_pos := Vector3(pos.x, pos.y, 0.28)
	lbl.global_position = start_pos
	lbl.visible = true

	var tw := lbl.create_tween()
	lbl.set_meta("active_tw", weakref(tw))
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position", start_pos + Vector3(0.0, 0.95, 0.0), 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector3(1.08, 1.08, 1.08), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.35).set_delay(0.60)
	tw.tween_property(lbl, "outline_modulate:a", 0.0, 0.35).set_delay(0.60)
	tw.chain().tween_property(lbl, "visible", false, 0.0)
