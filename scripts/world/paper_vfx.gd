class_name PaperVFX
extends Node

const POOL_NODE_NAME: String = "_PaperVfxPool"
const MAX_CONFETTI_POOL: int = 10
const MAX_LABEL_POOL: int = 12
const CONFETTI_AMOUNT: int = 16
const DAMAGE_FONT_SIZE: int = 34
const PREWARM_CONFETTI_COUNT: int = 6
const PREWARM_LABEL_COUNT: int = 8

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
	var host := parent
	if host.name == "DynamicLevelContent" and host.get_parent() != null:
		host = host.get_parent()
	var pool := host.get_node_or_null(POOL_NODE_NAME) as Node3D
	if pool == null:
		pool = Node3D.new()
		pool.name = POOL_NODE_NAME
		pool.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		host.add_child(pool)
	return pool


static func _create_confetti_node(pool: Node3D) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = CONFETTI_AMOUNT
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
	p.emitting = false
	p.visible = false
	pool.add_child(p)
	return p


static func _create_label_node(pool: Node3D) -> Label3D:
	var lbl := Label3D.new()
	lbl.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	lbl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lbl.shaded = false
	lbl.no_depth_test = true
	lbl.font_size = DAMAGE_FONT_SIZE
	lbl.outline_size = 8
	lbl.pixel_size = 0.0062
	lbl.visible = false
	pool.add_child(lbl)
	return lbl


## Pre-warms confetti CPUParticles3D & Label3D pools + compiles Vulkan Mobile shaders and
## rasterizes combat digits into the 3D font glyph atlas during level load (eliminates first-hit stutter).
static func prewarm(parent: Node, focus_pos: Vector3 = Vector3(3.5, 2.0, 0.0)) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var pool := _get_pool_root(parent)
	var confetti_count := 0
	var label_count := 0
	var first_confetti: CPUParticles3D = null
	var first_label: Label3D = null
	for child in pool.get_children():
		if child is CPUParticles3D:
			confetti_count += 1
			if first_confetti == null:
				first_confetti = child as CPUParticles3D
		elif child is Label3D:
			label_count += 1
			if first_label == null:
				first_label = child as Label3D
	while confetti_count < PREWARM_CONFETTI_COUNT:
		var cp := _create_confetti_node(pool)
		if first_confetti == null:
			first_confetti = cp
		confetti_count += 1
	while label_count < PREWARM_LABEL_COUNT:
		var lb := _create_label_node(pool)
		if first_label == null:
			first_label = lb
		label_count += 1

	# Render 1 sub-pixel invisible burst + digit string inside camera frustum for ~4 frames
	# so mobile GPU compiles both PSOs and caches 0-9 / - / + / ! glyphs before gameplay starts.
	if first_confetti != null and not first_confetti.visible:
		_kill_active_tween(first_confetti)
		first_confetti.color = Color(1.0, 1.0, 1.0, 1.0)
		first_confetti.global_position = Vector3(focus_pos.x, focus_pos.y, 0.0)
		first_confetti.scale = Vector3(0.001, 0.001, 0.001)
		first_confetti.visible = true
		first_confetti.restart()
		first_confetti.emitting = true
		var tw_c := first_confetti.create_tween()
		first_confetti.set_meta("active_tw", weakref(tw_c))
		tw_c.tween_interval(0.08)
		tw_c.tween_property(first_confetti, "emitting", false, 0.0)
		tw_c.tween_property(first_confetti, "visible", false, 0.0)
		tw_c.tween_property(first_confetti, "scale", Vector3.ONE, 0.0)

	if first_label != null and not first_label.visible:
		_kill_active_tween(first_label)
		first_label.text = "-0123456789+!%"
		first_label.modulate = Color(1.0, 1.0, 1.0, 0.01)
		first_label.outline_modulate = Color(0.08, 0.06, 0.1, 0.01)
		first_label.global_position = Vector3(focus_pos.x, focus_pos.y, 0.25)
		first_label.scale = Vector3(0.001, 0.001, 0.001)
		first_label.visible = true
		var tw_l := first_label.create_tween()
		first_label.set_meta("active_tw", weakref(tw_l))
		tw_l.tween_interval(0.08)
		tw_l.tween_property(first_label, "visible", false, 0.0)
		tw_l.tween_property(first_label, "scale", Vector3.ONE, 0.0)


static func _acquire_confetti(pool: Node3D) -> CPUParticles3D:
	var particles_found := 0
	for child in pool.get_children():
		if child is CPUParticles3D:
			particles_found += 1
			var cp := child as CPUParticles3D
			if not cp.visible:
				return cp
	if particles_found >= MAX_CONFETTI_POOL:
		for child in pool.get_children():
			if child is CPUParticles3D:
				return child as CPUParticles3D
	return _create_confetti_node(pool)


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
	return _create_label_node(pool)


static func _kill_active_tween(node: Node) -> void:
	if node.has_meta("active_tw"):
		var wr := node.get_meta("active_tw") as WeakRef
		if wr != null:
			var old_tw := wr.get_ref() as Tween
			if old_tw != null and old_tw.is_valid():
				old_tw.kill()


static func spawn_confetti(parent: Node, pos: Vector3, base_color: Color = Color(1.0, 0.78, 0.3, 1.0), _count: int = 18) -> void:
	if parent == null or not parent.is_inside_tree():
		return
	var pool := _get_pool_root(parent)
	var p := _acquire_confetti(pool)
	_kill_active_tween(p)
	p.scale = Vector3.ONE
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

	var is_heavy := amount >= 40
	var target_scale := Vector3(1.18, 1.18, 1.18) if is_heavy else Vector3.ONE
	lbl.text = "-%d" % amount
	lbl.outline_modulate = Color(0.08, 0.06, 0.1, 1.0)
	lbl.modulate = Color(1.0, 0.55, 0.2, 1.0) if is_heavy else color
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
	tw.tween_property(lbl, "scale", target_scale, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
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
	tw.tween_property(lbl, "scale", Vector3(1.16, 1.16, 1.16), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.35).set_delay(0.60)
	tw.tween_property(lbl, "outline_modulate:a", 0.0, 0.35).set_delay(0.60)
	tw.chain().tween_property(lbl, "visible", false, 0.0)
