extends CanvasLayer

const UI_DIR: String = "res://assets/textures/ui_paper/"

@export var upgradeable_weapons: Array[WeaponData] = []

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var top_bar: HBoxContainer = $SafeMargin/Root/TopBar
@onready var stats_box: HBoxContainer = $SafeMargin/Root/TopBar/Stats
@onready var coins_label: Label = $SafeMargin/Root/TopBar/Stats/CoinsLabel
@onready var hp_label: Label = $SafeMargin/Root/TopBar/Stats/HpLabel
@onready var hearts_label: Label = $SafeMargin/Root/TopBar/Stats/HeartsLabel
@onready var shield_label: Label = $SafeMargin/Root/TopBar/Stats/ShieldLabel
@onready var jade_label: Label = $SafeMargin/Root/TopBar/Stats/JadeLabel
@onready var btn_menu: Button = $SafeMargin/Root/TopBar/BtnMenu
@onready var boss_bar: ProgressBar = $SafeMargin/Root/TopBar/BossBar
@onready var boss_label: Label = $SafeMargin/Root/TopBar/BossBar/BossLabel

@onready var story_banner: PanelContainer = $SafeMargin/Root/StoryBanner
@onready var story_portrait: TextureRect = $SafeMargin/Root/StoryBanner/HBox/Portrait
@onready var story_speaker: Label = $SafeMargin/Root/StoryBanner/HBox/VBox/Speaker
@onready var story_text: Label = $SafeMargin/Root/StoryBanner/HBox/VBox/Message

@onready var victory_panel: PanelContainer = $SafeMargin/Root/UpgradeShopPanel
@onready var victory_summary: Label = $SafeMargin/Root/UpgradeShopPanel/VBox/Summary
@onready var btn_upg_shield: Button = $SafeMargin/Root/UpgradeShopPanel/VBox/BtnUpgShield
@onready var weapon_list: VBoxContainer = $SafeMargin/Root/UpgradeShopPanel/VBox/WeaponScroll/WeaponList
@onready var btn_next_level: Button = $SafeMargin/Root/UpgradeShopPanel/VBox/Footer/BtnNextLevel
@onready var btn_replay: Button = $SafeMargin/Root/UpgradeShopPanel/VBox/Footer/BtnReplay

@onready var btn_jump_left: TouchScreenButton = $SafeMargin/Root/BottomLeft/BtnJumpLeft
@onready var btn_left: TouchScreenButton = $SafeMargin/Root/BottomLeft/BtnLeft
@onready var btn_right: TouchScreenButton = $SafeMargin/Root/BottomLeft/BtnRight
@onready var btn_jump: TouchScreenButton = $SafeMargin/Root/BottomRight/BtnJump
@onready var btn_attack: TouchScreenButton = $SafeMargin/Root/BottomRight/BtnAttack
@onready var btn_swap: TouchScreenButton = $SafeMargin/Root/BottomRight/BtnSwap
@onready var slot1_btn: Button = $SafeMargin/Root/BottomRight/WeaponSlots/Slot1
@onready var slot2_btn: Button = $SafeMargin/Root/BottomRight/WeaponSlots/Slot2

var _catalog: Array[WeaponData] = []
var _story_timer: float = 0.0
var _cranes_label: Label = null
var _powerup_label: Label = null
var _powerup_pill: PanelContainer = null
var _hp_mini_bar: ProgressBar = null
var _heart_icons: Array[TextureRect] = []
var _tex_heart_full: Texture2D = null
var _tex_heart_empty: Texture2D = null
var _attack_weapon_icon: TextureRect = null
var _attack_ribbon_lbl: Label = null


func _ready() -> void:
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

	_apply_papercraft_hud_theme()
	_setup_papercraft_touch_buttons()

	GameManager.coins_changed.connect(_on_coins_changed)
	GameManager.player_hp_changed.connect(_on_player_hp_changed)
	GameManager.hearts_changed.connect(_on_hearts_changed)
	GameManager.shield_changed.connect(_on_shield_changed)
	GameManager.jade_shards_changed.connect(_on_jade_changed)
	GameManager.weapons_changed.connect(_on_weapons_changed)
	GameManager.upgrades_changed.connect(_on_upgrades_changed)
	GameManager.charms_changed.connect(_refresh_shop_buttons)
	GameManager.boss_hp_changed.connect(_on_boss_hp_changed)
	GameManager.story_message_requested.connect(_show_story)
	GameManager.level_victory.connect(_on_level_victory)
	GameManager.cranes_changed.connect(_on_cranes_changed)
	GameManager.powerup_changed.connect(_on_powerup_changed)

	btn_menu.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0)
		GameManager.load_level_async("res://scenes/ui/main_menu.tscn")
	)
	story_banner.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			story_banner.visible = false
	)
	slot1_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.5)
		GameManager.select_weapon_slot(0)
	)
	slot2_btn.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.5)
		GameManager.select_weapon_slot(1)
	)

	btn_upg_shield.pressed.connect(func(): GameManager.upgrade_shield())
	btn_next_level.pressed.connect(func():
		GameManager.start_level(mini(GameManager.current_level + 1, GameManager.MAX_LEVELS))
	)
	btn_replay.pressed.connect(func(): get_tree().reload_current_scene())

	_catalog = GameManager.load_all_weapons()

	_on_coins_changed(GameManager.coins)
	_on_player_hp_changed(GameManager.player_hp, GameManager.get_max_player_hp())
	_on_hearts_changed(GameManager.player_hearts, GameManager.MAX_HEARTS)
	_on_shield_changed(GameManager.shield_charges, GameManager.get_max_shield_charges(), GameManager.shield_level)
	_on_jade_changed(GameManager.jade_shards)
	_on_cranes_changed(GameManager.current_level_cranes, GameManager.get_total_cranes_collected())
	_on_weapons_changed(GameManager.weapons, GameManager.active_weapon_index)

	boss_bar.visible = false
	story_banner.visible = false
	victory_panel.visible = false


func _load_ui_tex(fname: String) -> Texture2D:
	var p := UI_DIR + fname
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null


func _make_paper_box(bg: Color, border: Color, corner: int = 10, border_w: int = 2, pad_x: int = 10, pad_y: int = 5) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(corner)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = Color(0.11, 0.04, 0.02, 0.42)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 2)
	return sb


func _style_paper_button(btn: Button, bg: Color, hover_bg: Color, border: Color, font_col: Color) -> void:
	if btn == null:
		return
	btn.add_theme_stylebox_override("normal", _make_paper_box(bg, border, 10, 2, 10, 5))
	btn.add_theme_stylebox_override("hover", _make_paper_box(hover_bg, border, 10, 2, 10, 5))
	btn.add_theme_stylebox_override("pressed", _make_paper_box(bg.darkened(0.14), border, 10, 2, 10, 5))
	btn.add_theme_stylebox_override("disabled", _make_paper_box(bg.darkened(0.35), border.darkened(0.3), 10, 2, 10, 5))
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", font_col)
	btn.add_theme_color_override("font_pressed_color", font_col)


func _wrap_stat_pill(lbl: Label, icon_file: String, border_col: Color, font_col: Color, add_hp_bar: bool = false, is_hearts: bool = false) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override("panel", _make_paper_box(Color(0.20, 0.12, 0.09, 0.90), border_col, 11, 2, 9, 4))

	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 6)
	pill.add_child(hb)

	if not icon_file.is_empty():
		var ic := TextureRect.new()
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.custom_minimum_size = Vector2(22, 22)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = _load_ui_tex(icon_file)
		hb.add_child(ic)

	if is_hearts:
		_tex_heart_full = _load_ui_tex("icon_heart.png")
		_tex_heart_empty = _load_ui_tex("icon_heart_empty.png")
		_heart_icons.clear()
		for _i in range(GameManager.MAX_HEARTS):
			var hic := TextureRect.new()
			hic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hic.custom_minimum_size = Vector2(20, 20)
			hic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			hic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			hic.texture = _tex_heart_full
			hb.add_child(hic)
			_heart_icons.append(hic)
		if lbl:
			lbl.visible = false
	elif add_hp_bar:
		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 2)
		hb.add_child(vb)

		_hp_mini_bar = ProgressBar.new()
		_hp_mini_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_hp_mini_bar.custom_minimum_size = Vector2(78, 9)
		_hp_mini_bar.show_percentage = false
		_hp_mini_bar.add_theme_stylebox_override("background", _make_paper_box(Color(0.14, 0.06, 0.05, 0.95), Color(0.17, 0.07, 0.03, 1.0), 4, 1, 0, 0))
		_hp_mini_bar.add_theme_stylebox_override("fill", _make_paper_box(Color(0.92, 0.25, 0.22, 1.0), Color(1.0, 0.65, 0.52, 1.0), 4, 1, 0, 0))
		vb.add_child(_hp_mini_bar)

		if lbl:
			if lbl.get_parent() != null:
				lbl.get_parent().remove_child(lbl)
			vb.add_child(lbl)
			lbl.add_theme_font_size_override("font_size", 12)
			lbl.add_theme_color_override("font_color", font_col)
			lbl.add_theme_color_override("font_outline_color", Color(0.14, 0.05, 0.02, 1.0))
			lbl.add_theme_constant_override("outline_size", 3)
	else:
		if lbl:
			if lbl.get_parent() != null:
				lbl.get_parent().remove_child(lbl)
			hb.add_child(lbl)
			lbl.add_theme_font_size_override("font_size", 14)
			lbl.add_theme_color_override("font_color", font_col)
			lbl.add_theme_color_override("font_outline_color", Color(0.14, 0.05, 0.02, 1.0))
			lbl.add_theme_constant_override("outline_size", 3)

	return pill


func _apply_papercraft_hud_theme() -> void:
	var ink := Color(0.17, 0.07, 0.03, 1.0)
	var cream_border := Color(0.92, 0.78, 0.54, 1.0)

	# Nút Bản đồ phong cách giấy thủ công + icon bản đồ gấp
	if btn_menu:
		btn_menu.icon = _load_ui_tex("icon_map.png")
		btn_menu.expand_icon = true
		btn_menu.custom_minimum_size = Vector2(104, 38)
		_style_paper_button(btn_menu, Color(0.95, 0.85, 0.66, 0.96), Color(1.0, 0.92, 0.75, 1.0), ink, ink)

	# Bọc từng chỉ số trên TopBar thành thẻ huy hiệu giấy có icon minh họa riêng
	if stats_box:
		stats_box.add_theme_constant_override("separation", 8)
		var pills: Array[PanelContainer] = []
		pills.append(_wrap_stat_pill(coins_label, "icon_coin.png", Color(0.96, 0.78, 0.34, 1.0), Color(1.0, 0.92, 0.55, 1.0)))
		pills.append(_wrap_stat_pill(hp_label, "icon_hp.png", Color(0.94, 0.44, 0.36, 1.0), Color(1.0, 0.93, 0.86, 1.0), true, false))
		pills.append(_wrap_stat_pill(hearts_label, "", Color(0.92, 0.36, 0.44, 1.0), Color(1.0, 0.88, 0.90, 1.0), false, true))
		pills.append(_wrap_stat_pill(shield_label, "icon_shield.png", Color(0.50, 0.86, 0.96, 1.0), Color(0.84, 0.96, 1.0, 1.0)))
		pills.append(_wrap_stat_pill(jade_label, "icon_jade.png", Color(0.32, 0.86, 0.64, 1.0), Color(0.76, 1.0, 0.88, 1.0)))

		_cranes_label = Label.new()
		_cranes_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pills.append(_wrap_stat_pill(_cranes_label, "icon_crane.png", Color(0.96, 0.80, 0.42, 1.0), Color(1.0, 0.93, 0.66, 1.0)))

		_powerup_label = Label.new()
		_powerup_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_powerup_pill = _wrap_stat_pill(_powerup_label, "", Color(0.45, 0.92, 1.0, 1.0), Color(0.72, 0.98, 1.0, 1.0))
		_powerup_pill.visible = false
		pills.append(_powerup_pill)

		for p in pills:
			stats_box.add_child(p)

	# Thanh máu Boss, StoryBanner, UpgradeShopPanel & 2 ô vũ khí đồng bộ phong cách giấy
	if boss_bar:
		boss_bar.add_theme_stylebox_override("background", _make_paper_box(Color(0.18, 0.08, 0.07, 0.94), cream_border, 9, 2, 0, 0))
		boss_bar.add_theme_stylebox_override("fill", _make_paper_box(Color(0.86, 0.20, 0.22, 1.0), Color(1.0, 0.82, 0.42, 1.0), 8, 1, 0, 0))
	if boss_label:
		boss_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84, 1.0))
		boss_label.add_theme_color_override("font_outline_color", ink)
		boss_label.add_theme_constant_override("outline_size", 3)

	if story_banner:
		story_banner.add_theme_stylebox_override("panel", _make_paper_box(Color(0.96, 0.88, 0.72, 0.96), ink, 14, 3, 14, 10))
		if story_speaker:
			story_speaker.add_theme_color_override("font_color", Color(0.58, 0.18, 0.12, 1.0))
		if story_text:
			story_text.add_theme_color_override("font_color", ink)

	if victory_panel:
		victory_panel.add_theme_stylebox_override("panel", _make_paper_box(Color(0.22, 0.14, 0.11, 0.96), cream_border, 16, 3, 16, 14))

	_style_paper_button(slot1_btn, Color(0.24, 0.15, 0.11, 0.92), Color(0.32, 0.20, 0.14, 0.96), cream_border, Color(1.0, 0.95, 0.84, 1.0))
	_style_paper_button(slot2_btn, Color(0.24, 0.15, 0.11, 0.92), Color(0.32, 0.20, 0.14, 0.96), cream_border, Color(1.0, 0.95, 0.84, 1.0))


func _setup_papercraft_touch_buttons() -> void:
	# Gán bộ nút bấm vẽ tay phong cách cắt giấy Paper City (160x160 & 180x180)
	var t_left := _load_ui_tex("btn_left.png")
	var t_right := _load_ui_tex("btn_right.png")
	var t_jump := _load_ui_tex("btn_jump.png")
	var t_swap := _load_ui_tex("btn_swap.png")
	var t_attack := _load_ui_tex("btn_attack.png")

	if btn_left and t_left:
		btn_left.texture_normal = t_left
		btn_left.modulate = Color(1, 1, 1, 0.96)
		btn_left.scale = Vector2(0.64, 0.64)
		var l := btn_left.get_node_or_null("Lbl") as Label
		if l: l.visible = false

	if btn_right and t_right:
		btn_right.texture_normal = t_right
		btn_right.modulate = Color(1, 1, 1, 0.96)
		btn_right.scale = Vector2(0.64, 0.64)
		var l := btn_right.get_node_or_null("Lbl") as Label
		if l: l.visible = false

	if btn_jump_left and t_jump:
		btn_jump_left.texture_normal = t_jump
		btn_jump_left.modulate = Color(1, 1, 1, 0.96)
		btn_jump_left.scale = Vector2(0.64, 0.64)
		var l := btn_jump_left.get_node_or_null("Lbl") as Label
		if l: l.visible = false

	if btn_jump and t_jump:
		btn_jump.texture_normal = t_jump
		btn_jump.modulate = Color(1, 1, 1, 0.96)
		btn_jump.scale = Vector2(0.66, 0.66)
		var l := btn_jump.get_node_or_null("Lbl") as Label
		if l: l.visible = false

	if btn_swap and t_swap:
		btn_swap.texture_normal = t_swap
		btn_swap.modulate = Color(1, 1, 1, 0.96)
		btn_swap.scale = Vector2(0.44, 0.44)
		var l := btn_swap.get_node_or_null("Lbl") as Label
		if l: l.visible = false

	if btn_attack and t_attack:
		btn_attack.texture_normal = t_attack
		btn_attack.modulate = Color(1, 1, 1, 1.0)
		btn_attack.position = Vector2(134, 62)
		btn_attack.scale = Vector2(0.74, 0.74)

		# Hình ảnh vũ khí Kiri đang cầm hiển thị trực tiếp ngay trên nút Đánh!
		_attack_weapon_icon = TextureRect.new()
		_attack_weapon_icon.name = "ActiveWeaponIcon"
		_attack_weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_attack_weapon_icon.position = Vector2(46, 40)
		_attack_weapon_icon.size = Vector2(88, 88)
		_attack_weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_attack_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		btn_attack.add_child(_attack_weapon_icon)

		_attack_ribbon_lbl = btn_attack.get_node_or_null("Lbl") as Label
		if _attack_ribbon_lbl:
			_attack_ribbon_lbl.position = Vector2(42, 136)
			_attack_ribbon_lbl.size = Vector2(96, 26)
			_attack_ribbon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_attack_ribbon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_attack_ribbon_lbl.add_theme_font_size_override("font_size", 17)
			_attack_ribbon_lbl.add_theme_color_override("font_color", Color(0.17, 0.07, 0.03, 1.0))
			_attack_ribbon_lbl.text = "ĐÁNH"


func _process(delta: float) -> void:
	if story_banner.visible:
		_story_timer -= delta
		if _story_timer <= 0.0:
			story_banner.visible = false


func _apply_safe_area() -> void:
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win: Vector2i = DisplayServer.window_get_size()
	if win.x <= 0 or win.y <= 0:
		return
	var left_pad := maxi(20, safe.position.x)
	var top_pad := maxi(16, safe.position.y)
	var right_pad := maxi(20, win.x - safe.end.x)
	var bottom_pad := maxi(20, win.y - safe.end.y)
	safe_margin.add_theme_constant_override("margin_left", left_pad)
	safe_margin.add_theme_constant_override("margin_top", top_pad)
	safe_margin.add_theme_constant_override("margin_right", right_pad)
	safe_margin.add_theme_constant_override("margin_bottom", bottom_pad)


func _show_story(speaker: String, msg: String, portrait_path: String = "") -> void:
	story_speaker.text = speaker
	story_text.text = msg
	if not portrait_path.is_empty() and ResourceLoader.exists(portrait_path):
		story_portrait.texture = load(portrait_path)
		story_portrait.visible = true
	else:
		story_portrait.visible = false
	story_banner.visible = true
	_story_timer = 4.5


func _on_coins_changed(total: int) -> void:
	coins_label.text = "%d" % total
	_refresh_shop_buttons()


func _on_player_hp_changed(current_hp: int, max_hp: int) -> void:
	if hp_label:
		hp_label.text = "%d/%d" % [current_hp, max_hp]
	if _hp_mini_bar:
		_hp_mini_bar.max_value = maxf(1.0, float(max_hp))
		_hp_mini_bar.value = float(current_hp)


func _on_hearts_changed(hearts: int, max_hearts: int) -> void:
	if hearts_label:
		hearts_label.text = "%s%s" % ["♥".repeat(hearts), "♡".repeat(maxi(0, max_hearts - hearts))]
	for i in range(_heart_icons.size()):
		_heart_icons[i].texture = _tex_heart_full if i < hearts else _tex_heart_empty


func _on_shield_changed(charges: int, max_charges: int, shield_lvl: int) -> void:
	shield_label.text = "Lv.%d (%d/%d)" % [shield_lvl, charges, max_charges]


func _on_jade_changed(total: int) -> void:
	jade_label.text = "%d/5" % total


func _on_cranes_changed(in_level: int, _total_all: int) -> void:
	if _cranes_label:
		_cranes_label.text = "%d/3" % in_level


func _on_powerup_changed(active_label: String) -> void:
	if _powerup_label:
		_powerup_label.text = active_label
	if _powerup_pill:
		_powerup_pill.visible = not active_label.is_empty()


func _on_upgrades_changed() -> void:
	_refresh_shop_buttons()
	_on_weapons_changed(GameManager.weapons, GameManager.active_weapon_index)


func _on_weapons_changed(weapons: Array, active_index: int) -> void:
	var active_w: WeaponData = weapons[active_index] if (active_index >= 0 and active_index < weapons.size()) else null
	var out_of_ammo := (active_w != null and active_w.max_ammo > 0 and active_w.current_ammo <= 0)
	btn_attack.modulate.a = 0.42 if (weapons.is_empty() or out_of_ammo) else 1.0
	if btn_swap:
		btn_swap.modulate.a = 0.40 if weapons.size() <= 1 else 0.96

	# Cập nhật hình ảnh vũ khí đang cầm ngay trên nút Đánh
	if _attack_weapon_icon:
		if active_w != null:
			var lvl := GameManager.get_weapon_level(active_w.weapon_id)
			_attack_weapon_icon.texture = active_w.get_equipment_texture(lvl)
			_attack_weapon_icon.visible = true
		else:
			_attack_weapon_icon.texture = null
			_attack_weapon_icon.visible = false
	if _attack_ribbon_lbl:
		if active_w != null:
			var lvl := GameManager.get_weapon_level(active_w.weapon_id)
			var max_a := active_w.get_max_ammo(lvl)
			_attack_ribbon_lbl.text = "ĐÁNH" if max_a <= 0 else "ĐÁNH · %d" % active_w.current_ammo
		else:
			_attack_ribbon_lbl.text = "ĐÁNH"

	_update_slot_btn(slot1_btn, weapons, 0, active_index)
	_update_slot_btn(slot2_btn, weapons, 1, active_index)


func _update_slot_btn(btn: Button, weapons: Array, idx: int, active_idx: int) -> void:
	btn.expand_icon = true
	if idx >= weapons.size():
		btn.text = "Trống"
		btn.icon = null
		btn.disabled = true
		btn.modulate = Color(1, 1, 1, 0.45)
	else:
		var w: WeaponData = weapons[idx]
		var lvl := GameManager.get_weapon_level(w.weapon_id)
		var max_a := w.get_max_ammo(lvl)
		var ammo_str := "" if max_a <= 0 else " (%d/%d)" % [w.current_ammo, max_a]
		btn.text = "%s Lv.%d%s" % [w.weapon_name, lvl, ammo_str]
		btn.icon = w.get_equipment_texture(lvl)
		btn.disabled = false
		var is_active := (idx == active_idx)
		var border := Color(1.0, 0.84, 0.32, 1.0) if is_active else Color(0.75, 0.62, 0.44, 0.85)
		var bg := Color(0.38, 0.22, 0.14, 0.96) if is_active else Color(0.20, 0.12, 0.09, 0.88)
		_style_paper_button(btn, bg, bg.lightened(0.12), border, Color(1.0, 0.95, 0.84, 1.0))
		btn.modulate = Color(1, 1, 1, 1)


func _on_boss_hp_changed(current_hp: int, max_hp: int, boss_name: String) -> void:
	boss_bar.visible = current_hp > 0
	boss_bar.max_value = max_hp
	boss_bar.value = current_hp
	boss_label.text = boss_name


func _on_level_victory(reward_coins: int, dropped_jade: bool, _next_path: String) -> void:
	AudioManager.play_sfx("victory", -2.5)
	var jade_msg := " | +1 MẢNH NGỌC BỘI!" if dropped_jade else ""
	var crane_msg := " | Hạc Giấy: %d/3" % GameManager.current_level_cranes
	victory_summary.text = "THẮNG BOSS! +%d Xu%s%s (Tổng Xu: %d)" % [reward_coins, jade_msg, crane_msg, GameManager.coins]
	victory_panel.visible = true
	_refresh_shop_buttons()


func _refresh_shop_buttons() -> void:
	if not is_node_ready():
		return
	var sc := GameManager.get_shield_upgrade_cost()
	btn_upg_shield.expand_icon = true
	btn_upg_shield.icon = WeaponData.load_equipment_texture("shield", GameManager.shield_level)
	btn_upg_shield.text = "Khiên Lv.%d (MAX)" % GameManager.shield_level if sc < 0 else "Nâng Khiên Lv.%d (%d Xu)" % [GameManager.shield_level + 1, sc]
	btn_upg_shield.disabled = (sc < 0 or GameManager.coins < sc)

	if weapon_list == null:
		return
	for child in weapon_list.get_children():
		child.queue_free()

	for w in _catalog:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var wid := w.weapon_id
		var lvl := GameManager.get_weapon_level(wid)
		var unlocked := GameManager.is_weapon_unlocked(wid)
		var equipped := GameManager.is_weapon_equipped(wid)

		var icon_rect := TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(36, 36)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture = w.get_equipment_texture(lvl)
		row.add_child(icon_rect)

		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.text = "%s (Lv.%d)" % [w.weapon_name, lvl] if unlocked else w.weapon_name
		row.add_child(name_lbl)

		if not unlocked:
			var unlock_cost := GameManager.get_weapon_unlock_cost(wid)
			var btn_buy := Button.new()
			btn_buy.text = "Mở khóa (%d Xu)" % unlock_cost if unlock_cost > 0 else "Nhận ở Màn 1"
			btn_buy.disabled = (unlock_cost <= 0 or GameManager.coins < unlock_cost)
			var w_ref := w
			btn_buy.pressed.connect(func():
				if GameManager.buy_weapon(w_ref, unlock_cost):
					GameManager.load_equipped_weapons_for_level(_catalog)
			)
			row.add_child(btn_buy)
		else:
			var btn_eq := Button.new()
			if equipped:
				var slot_num := GameManager.equipped_weapons.find(wid) + 1
				btn_eq.text = "Đang trang bị [S%d]" % slot_num
				btn_eq.modulate = Color(0.55, 1.0, 0.65, 1.0)
				btn_eq.disabled = (GameManager.equipped_weapons.size() <= 1)
			else:
				btn_eq.text = "Lắp vào Slot"
			btn_eq.pressed.connect(func(): GameManager.toggle_equip_weapon(wid))
			row.add_child(btn_eq)

			var upg_cost := w.get_upgrade_cost(lvl)
			var btn_upg := Button.new()
			btn_upg.text = "MAX" if upg_cost < 0 else "Nâng Lv.%d (%d Xu)" % [lvl + 1, upg_cost]
			btn_upg.disabled = (upg_cost < 0 or GameManager.coins < upg_cost)
			var w_ref2 := w
			btn_upg.pressed.connect(func(): GameManager.upgrade_weapon(w_ref2))
			row.add_child(btn_upg)

		weapon_list.add_child(row)

	# Mục trong Shop: Pet Chim Hạc Giấy & Phù Hiệu Khiên
	var pet_row := HBoxContainer.new()
	var pet_lbl := Label.new()
	pet_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pet_lbl.text = "Pet Chim Hạc Giấy (Lv.%d/3)" % GameManager.pet_crane_level
	pet_row.add_child(pet_lbl)
	var pet_cost := GameManager.get_pet_upgrade_cost()
	var btn_pet := Button.new()
	btn_pet.text = "MAX" if pet_cost < 0 else ("Mở Pet (%d Xu)" % pet_cost if GameManager.pet_crane_level == 0 else "Nâng Lv.%d (%d Xu)" % [GameManager.pet_crane_level + 1, pet_cost])
	btn_pet.disabled = (pet_cost < 0 or GameManager.coins < pet_cost)
	btn_pet.pressed.connect(func(): GameManager.upgrade_pet_crane())
	pet_row.add_child(btn_pet)
	weapon_list.add_child(pet_row)

	var charm_hdr := Label.new()
	charm_hdr.text = "— Phù Hiệu Khiên (Trang bị %d/%d) —" % [GameManager.equipped_charms.size(), GameManager.MAX_CHARMS]
	charm_hdr.modulate = Color(1.0, 0.86, 0.42, 1.0)
	weapon_list.add_child(charm_hdr)

	for c in GameManager.CHARM_CATALOG:
		var cid: String = str(c["id"])
		var crow := HBoxContainer.new()
		var clbl := Label.new()
		clbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clbl.text = "%s (%s)" % [str(c["name"]), str(c["desc"])]
		crow.add_child(clbl)

		var cbtn := Button.new()
		if not GameManager.is_charm_unlocked(cid):
			var ccost: int = int(c["cost"])
			cbtn.text = "Mua (%d Xu)" % ccost
			cbtn.disabled = (GameManager.coins < ccost)
			cbtn.pressed.connect(func(): GameManager.buy_charm(cid))
		else:
			if GameManager.is_charm_equipped(cid):
				cbtn.text = "Đang gắn"
				cbtn.modulate = Color(0.55, 1.0, 0.65, 1.0)
			else:
				cbtn.text = "Gắn Phù Hiệu"
			cbtn.pressed.connect(func(): GameManager.toggle_equip_charm(cid))
		crow.add_child(cbtn)
		weapon_list.add_child(crow)
