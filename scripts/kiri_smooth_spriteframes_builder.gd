@tool
extends EditorScript
## Paper City: Kiri's Adventure — Auto-builder SpriteFrames mượt (8-frame Run 14 FPS)
## Cách dùng: Mở script này trong Godot 4 -> File -> Run (Ctrl+Shift+X)
## Tự động tạo 25 file .tres trong res://assets/spriteframes/kiri_<weapon>_lv<1..5>.tres

const WEAPONS := ["sword", "staff", "shuriken", "bow", "bomb"]

func _run() -> void:
	var out_dir := "res://assets/spriteframes"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	for weapon in WEAPONS:
		for lv in range(1, 6):
			var sf := SpriteFrames.new()
			var base := "res://assets/textures/kiri_weapons/%s/lv%d" % [weapon, lv]
			_add_anim(sf, "run", base, "run", 8, 14.0, true)
			_add_anim(sf, "idle", base, "idle", 2, 4.5, true)
			_add_anim(sf, "jump", base, "jump", 2, 8.0, false)
			_add_anim(sf, "attack", base, "attack", 4, 14.0, false)
			# Thêm 4 kỹ năng mới dùng chung
			_add_anim(sf, "pogo", "res://assets/textures/kiri_skills/pogo", "pogo", 4, 14.0, false)
			_add_anim(sf, "charge", "res://assets/textures/kiri_skills/charge", "charge", 4, 12.0, false)
			_add_anim(sf, "paper_dash", "res://assets/textures/kiri_skills/paper_dash", "paper_dash", 4, 16.0, false)
			_add_anim(sf, "double_jump", base, "double_jump", 2, 10.0, false)
			if sf.has_animation("default"):
				sf.remove_animation("default")
			var save_path := "%s/kiri_%s_lv%d.tres" % [out_dir, weapon, lv]
			ResourceSaver.save(sf, save_path)
	print("Da tao xong 25 SpriteFrames muot cho Kiri Lv.1-Lv.5!")

func _add_anim(sf: SpriteFrames, anim_name: String, folder: String, prefix: String, count: int, fps: float, loop: bool) -> void:
	if not sf.has_animation(anim_name):
		sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, loop)
	for i in range(count):
		var path := "%s/%s_%d.png" % [folder, prefix, i]
		if ResourceLoader.exists(path):
			sf.add_frame(anim_name, load(path))
