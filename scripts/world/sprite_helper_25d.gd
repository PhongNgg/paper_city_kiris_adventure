class_name SpriteHelper25D
extends RefCounted

static func create_animated_sprite(anim_specs: Dictionary, pixel_size: float = 0.0052, y_offset: float = 0.65, default_anim: String = "") -> AnimatedSprite3D:
	var spr := AnimatedSprite3D.new()
	spr.pixel_size = pixel_size
	spr.position = Vector3(0.0, y_offset, 0.0)
	spr.centered = true
	spr.shaded = true
	spr.double_sided = true
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")

	var first_anim := ""
	for anim_name in anim_specs.keys():
		var cfg: Dictionary = anim_specs[anim_name]
		var folder: String = cfg.get("folder", "")
		var prefix: String = cfg.get("prefix", anim_name)
		var count: int = int(cfg.get("count", 4))
		var fps: float = float(cfg.get("fps", 8.0))
		var loop: bool = bool(cfg.get("loop", true))
		add_folder_anim(sf, anim_name, folder, prefix, count, fps, loop)
		if first_anim.is_empty():
			first_anim = anim_name

	spr.sprite_frames = sf
	var play_name := default_anim if (not default_anim.is_empty() and sf.has_animation(default_anim)) else first_anim
	if not play_name.is_empty() and sf.get_frame_count(play_name) > 0:
		spr.play(play_name)
	return spr


static func create_static_sprite(tex_path: String, pixel_size: float = 0.0046, y_offset: float = 0.0) -> Sprite3D:
	var spr := Sprite3D.new()
	spr.pixel_size = pixel_size
	spr.position = Vector3(0.0, y_offset, 0.0)
	spr.centered = true
	spr.shaded = true
	spr.double_sided = true
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if ResourceLoader.exists(tex_path):
		spr.texture = load(tex_path) as Texture2D
	return spr


static func add_folder_anim(sf: SpriteFrames, anim_name: String, folder: String, prefix: String, count: int, fps: float, loop: bool) -> void:
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, loop)
	for i in range(count):
		var p := "%s%s_%d.png" % [folder, prefix, i]
		if ResourceLoader.exists(p):
			var tex := load(p) as Texture2D
			if tex:
				sf.add_frame(anim_name, tex)


static func play_safe(anim_sprite: AnimatedSprite3D, anim_name: String, force_restart: bool = false) -> void:
	if anim_sprite == null or anim_sprite.sprite_frames == null:
		return
	var target := anim_name
	if not anim_sprite.sprite_frames.has_animation(target):
		target = "attack" if (anim_name == "attack" and anim_sprite.sprite_frames.has_animation("attack")) else "walk"
	if not anim_sprite.sprite_frames.has_animation(target):
		return
	if force_restart or anim_sprite.animation != target or not anim_sprite.is_playing():
		anim_sprite.play(target)
