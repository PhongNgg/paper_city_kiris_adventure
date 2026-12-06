extends CanvasLayer

const UI_DIR: String = "res://assets/textures/ui_paper/"

@export var upgradeable_weapons: Array[WeaponData] = []

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var top_hud_panel: PanelContainer = $SafeMargin/Root/TopHudPanel
@onready var top_bar: HBoxContainer = $SafeMargin/Root/TopHudPanel/TopBar
@onready var btn_menu: Button = $SafeMargin/Root/TopHudPanel/TopBar/BtnMenu
@onready var stats_box: HBoxContainer = $SafeMargin/Root/TopHudPanel/TopBar/Stats
@onready var coins_label: Label = $SafeMargin/Root/TopHudPanel/TopBar/Stats/CoinsLabel
@onready var hearts_label: Label = $SafeMargin/Root/TopHudPanel/TopBar/Stats/HeartsLabel
@onready var jade_label: Label = $SafeMargin/Root/TopHudPanel/TopBar/Stats/JadeLabel
@onready var boss_banner: PanelContainer = $SafeMargin/Root/BossBanner
@onready var boss_icon: TextureRect = $SafeMargin/Root/BossBanner/HBox/BossIcon
@onready var boss_bar: ProgressBar = $SafeMargin/Root/BossBanner/HBox/BossBar
@onready var boss_label: Label = $SafeMargin/Root/BossBanner/HBox/BossBar/BossLabel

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

var _catalog: Array[WeaponData] = []
var _story_timer: float = 0.0
var _cranes_label: Label = null
var _powerup_label: Label = null
var _powerup_pill: PanelContainer = null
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
	GameManager.hearts_changed.connect(_on_hearts_changed)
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

	btn_upg_shield.pressed.connect(func(): GameManager.upgrade_shield())
	btn_next_level.pressed.connect(func():
		GameManager.start_level(mini(GameManager.current_level + 1, GameManager.MAX_LEVELS))
	)
	btn_replay.pressed.connect(func(): get_tree().reload_current_scene())

	_catalog = GameManager.load_all_weapons()

	_on_coins_changed(GameManager.coins)
	_on_hearts_changed(GameManager.player_hearts, GameManager.MAX_HEARTS)
	_on_jade_changed(GameManager.jade_shards)
	_on_cranes_changed(GameManager.current_level_cranes, GameManager.get_total_cranes_collected())
	_on_weapons_changed(GameManager.weapons, GameManager.active_weapon_index)

	boss_banner.visible = false
	story_banner.visible = false
	victory_panel.visible = false


func _load_ui_tex(fname: String) -> Texture2D:
	return PaperTopHudStyle.load_tex(fname)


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


func _wrap_hearts_pill(lbl: Label) -> PanelContainer:
	var built := PaperTopHudStyle.build_stat_pill("", Color(0.95, 0.34, 0.45, 1.0), PaperTopHudStyle.CREAM_TEXT, lbl, 12)
	var pill := built["panel"] as PanelContainer
	var hb := built["hbox"] as HBoxContainer
	hb.add_theme_constant_override("separation", 5)
	if lbl:
		lbl.visible = false
	_tex_heart_full = _load_ui_tex("icon_heart.png")
	_tex_heart_empty = _load_ui_tex("icon_heart_empty.png")
	_heart_icons.clear()
	for _i in range(GameManager.MAX_HEARTS):
		var hic := TextureRect.new()
		hic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hic.custom_minimum_size = Vector2(24, 24)
		hic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hic.texture = _tex_heart_full
		hb.add_child(hic)
		_heart_icons.append(hic)
	return pill


func _apply_papercraft_hud_theme() -> void:
	var ink := PaperTopHudStyle.INK
	var cream_border := Color(0.92, 0.78, 0.54, 1.0)

	PaperTopHudStyle.style_top_bar_panel(top_hud_panel, 0.0, 0.0)

	if btn_menu:
		btn_menu.icon = _load_ui_tex("icon_map.png")
		btn_menu.expand_icon = true
		btn_menu.custom_minimum_size = Vector2(114, 38)
		PaperTopHudStyle.style_button(btn_menu, "cream", 14)

	if stats_box:
		stats_box.add_theme_constant_override("separation", 18)
		var pills: Array[PanelContainer] = []
		pills.append(PaperTopHudStyle.build_stat_pill("icon_coin.png", Color(0.96, 0.78, 0.30, 1.0), PaperTopHudStyle.GOLD_TEXT, coins_label, 17)["panel"] as PanelContainer)
		pills.append(_wrap_hearts_pill(hearts_label))
		pills.append(PaperTopHudStyle.build_stat_pill("icon_jade.png", Color(0.32, 0.88, 0.62, 1.0), PaperTopHudStyle.JADE_TEXT, jade_label, 17)["panel"] as PanelContainer)

		_cranes_label = Label.new()
		pills.append(PaperTopHudStyle.build_stat_pill("icon_crane.png", Color(0.98, 0.80, 0.38, 1.0), PaperTopHudStyle.GOLD_TEXT, _cranes_label, 17)["panel"] as PanelContainer)

		_powerup_label = Label.new()
		var p_built := PaperTopHudStyle.build_stat_pill("icon_powerup.png", Color(0.45, 0.92, 1.0, 1.0), Color(0.76, 0.98, 1.0, 1.0), _powerup_label, 15)
		_powerup_pill = p_built["panel"] as PanelContainer
		_powerup_pill.visible = false
		pills.append(_powerup_pill)

		for p in pills:
			stats_box.add_child(p)

	# Thanh máu Boss Top-Center + StoryBanner + UpgradeShopPanel & 2 ô vũ khí đồng bộ phong cách giấy
	if boss_banner:
		PaperTopHudStyle.style_top_bar_panel(boss_banner, 0.0, 0.0)
	if boss_icon:
		boss_icon.texture = _load_ui_tex("icon_boss.png")
	if boss_bar:
		boss_bar.add_theme_stylebox_override(
			"background",
			PaperTopHudStyle.make_9slice("tophud_boss_frame_9slice.png", 20.0, 20.0, 11.0, 11.0, 5.0, 5.0, 4.0, 4.0)
		)
		boss_bar.add_theme_stylebox_override(
			"fill",
			PaperTopHudStyle.make_9slice("tophud_boss_fill_9slice.png", 12.0, 12.0, 8.0, 8.0, 0.0, 0.0, 0.0, 0.0)
		)
	if boss_label:
		PaperTopHudStyle.style_label(boss_label, 14, PaperTopHudStyle.CREAM_TEXT, ink, 3)

	if story_banner:
		PaperTopHudStyle.style_cream_badge(story_banner, 16.0, 10.0)
		story_banner.mouse_filter = Control.MOUSE_FILTER_STOP
		if story_speaker:
			story_speaker.add_theme_color_override("font_color", Color(0.58, 0.18, 0.12, 1.0))
		if story_text:
			story_text.add_theme_color_override("font_color", ink)

	if victory_panel:
		victory_panel.add_theme_stylebox_override("panel", _make_paper_box(Color(0.22, 0.14, 0.11, 0.96), cream_border, 16, 3, 16, 14))


func _apply_touch_btn(btn: TouchScreenButton, normal_file: String, pressed_file: String, pos: Vector2, sc: Vector2, alpha: float = 0.96, hide_lbl: bool = true) -> void:
	if btn == null:
		return
	var t_norm := _load_ui_tex(normal_file)
	var t_press := _load_ui_tex(pressed_file)
	if t_norm:
		btn.texture_normal = t_norm
		var cs := CircleShape2D.new()
		cs.radius = t_norm.get_size().x * 0.46
		btn.shape_centered = true
		btn.shape = cs
	if t_press:
		btn.texture_pressed = t_press
	btn.position = pos
	btn.scale = sc
	btn.modulate = Color(1, 1, 1, alpha)
	if hide_lbl:
		var lbl := btn.get_node_or_null("Lbl") as Label
		if lbl:
			lbl.visible = false


func _set_attack_pressed_visual(is_pressed: bool) -> void:
	if _attack_weapon_icon:
		_attack_weapon_icon.position = Vector2(49, 47) if is_pressed else Vector2(46, 40)
		_attack_weapon_icon.size = Vector2(82, 82) if is_pressed else Vector2(88, 88)
		_attack_weapon_icon.modulate = Color(0.92, 0.88, 0.84, 1.0) if is_pressed else Color.WHITE
	if _attack_ribbon_lbl:
		_attack_ribbon_lbl.position = Vector2(42, 138) if is_pressed else Vector2(42, 136)


func _setup_papercraft_touch_buttons() -> void:
	# Bố cục 2 ngón cái: Jump phụ bên trái + Đánh tâm ngay đường cảnh chính + Swap ở góc 10h sau Đánh
	_apply_touch_btn(btn_jump_left, "btn_jump.png", "btn_jump_pressed.png", Vector2(82, 14), Vector2(0.66, 0.66), 0.96)
	_apply_touch_btn(btn_left, "btn_left.png", "btn_left_pressed.png", Vector2(12, 126), Vector2(0.70, 0.70), 0.96)
	_apply_touch_btn(btn_right, "btn_right.png", "btn_right_pressed.png", Vector2(146, 126), Vector2(0.70, 0.70), 0.96)
	_apply_touch_btn(btn_swap, "btn_swap.png", "btn_swap_pressed.png", Vector2(121, 39), Vector2(0.50, 0.50), 0.96)
	_apply_touch_btn(btn_jump, "btn_jump.png", "btn_jump_pressed.png", Vector2(56, 152), Vector2(0.68, 0.68), 0.96)
	_apply_touch_btn(btn_attack, "btn_attack.png", "btn_attack_pressed.png", Vector2(160, 48), Vector2(0.80, 0.80), 1.0, false)

	if btn_attack:
		# Hình ảnh vũ khí Kiri đang cầm hiển thị trực tiếp ngay trên nút Đánh!
		_attack_weapon_icon = TextureRect.new()
		_attack_weapon_icon.name = "ActiveWeaponIcon"
		_attack_weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_attack_weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_attack_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		btn_attack.add_child(_attack_weapon_icon)

		_attack_ribbon_lbl = btn_attack.get_node_or_null("Lbl") as Label
		if _attack_ribbon_lbl:
			_attack_ribbon_lbl.size = Vector2(96, 26)
			_attack_ribbon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_attack_ribbon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_attack_ribbon_lbl.add_theme_font_size_override("font_size", 17)
			_attack_ribbon_lbl.add_theme_color_override("font_color", Color(0.17, 0.07, 0.03, 1.0))
			_attack_ribbon_lbl.text = "ĐÁNH"

		_set_attack_pressed_visual(false)
		btn_attack.pressed.connect(func(): _set_attack_pressed_visual(true))
		btn_attack.released.connect(func(): _set_attack_pressed_visual(false))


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
	_story_timer = 5.4


func _on_coins_changed(total: int) -> void:
	coins_label.text = "%d" % total
	_refresh_shop_buttons()


func _on_hearts_changed(hearts: int, max_hearts: int) -> void:
	if hearts_label:
		hearts_label.text = "%s%s" % ["♥".repeat(hearts), "♡".repeat(maxi(0, max_hearts - hearts))]
	for i in range(_heart_icons.size()):
		_heart_icons[i].texture = _tex_heart_full if i < hearts else _tex_heart_empty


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


func _on_boss_hp_changed(current_hp: int, max_hp: int, boss_name: String) -> void:
	boss_banner.visible = current_hp > 0
	boss_bar.max_value = max_hp
	boss_bar.value = current_hp
	boss_label.text = "%s  (%d / %d)" % [boss_name, current_hp, max_hp]
	if story_banner:
		var top_y := 98.0 if boss_banner.visible else 56.0
		story_banner.offset_top = top_y
		story_banner.offset_bottom = top_y + 76.0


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

	# Đồng hành mặc định: Hạc Giấy Dẫn Đường (không hút xu) & Phù Hiệu Khiên
	var pet_row := HBoxContainer.new()
	var pet_lbl := Label.new()
	pet_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pet_lbl.text = "Hạc Giấy Dẫn Đường (Đồng hành mặc định · Dẫn chuyện & Mẹo Boss)"
	pet_lbl.modulate = Color(1.0, 0.92, 0.65, 1.0)
	pet_row.add_child(pet_lbl)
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
