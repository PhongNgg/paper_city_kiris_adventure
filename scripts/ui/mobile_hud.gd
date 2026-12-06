extends CanvasLayer

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var top_hud_panel: PanelContainer = $SafeMargin/Root/TopHudPanel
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
@onready var btn_next_level: Button = $SafeMargin/Root/UpgradeShopPanel/VBox/Footer/BtnNextLevel

@onready var bottom_left: Control = $SafeMargin/Root/BottomLeft
@onready var bottom_right: Control = $SafeMargin/Root/BottomRight
@onready var btn_jump_left: TouchScreenButton = $SafeMargin/Root/BottomLeft/BtnJumpLeft
@onready var btn_left: TouchScreenButton = $SafeMargin/Root/BottomLeft/BtnLeft
@onready var btn_right: TouchScreenButton = $SafeMargin/Root/BottomLeft/BtnRight
@onready var btn_jump: TouchScreenButton = $SafeMargin/Root/BottomRight/BtnJump
@onready var btn_attack: TouchScreenButton = $SafeMargin/Root/BottomRight/BtnAttack
@onready var btn_swap: TouchScreenButton = $SafeMargin/Root/BottomRight/BtnSwap

var _story_timer: float = 0.0
var _cranes_label: Label = null
var _powerup_label: Label = null
var _powerup_pill: PanelContainer = null
var _heart_icons: Array[TextureRect] = []
var _tex_heart_full: Texture2D = null
var _tex_heart_empty: Texture2D = null
var _attack_weapon_icon: TextureRect = null
var _attack_ribbon_lbl: Label = null
var _victory_was_boss_rush: bool = false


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
	GameManager.boss_hp_changed.connect(_on_boss_hp_changed)
	GameManager.story_message_requested.connect(_show_story)
	GameManager.level_victory.connect(_on_level_victory)
	GameManager.cranes_changed.connect(_on_cranes_changed)
	GameManager.powerup_changed.connect(_on_powerup_changed)

	btn_menu.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -5.0)
		GameManager.go_to_paper_forge()
	)
	story_banner.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			story_banner.visible = false
	)

	btn_next_level.pressed.connect(func():
		AudioManager.play_sfx("ui_click", -4.0)
		if _victory_was_boss_rush:
			GameManager.go_to_paper_forge()
		else:
			GameManager.go_to_world_map_transition()
	)

	_on_coins_changed(GameManager.get_display_coins())
	_on_hearts_changed(GameManager.player_hearts, GameManager.MAX_HEARTS)
	_on_jade_changed(GameManager.jade_shards)
	_on_cranes_changed(GameManager.current_level_cranes, GameManager.get_total_cranes_collected())
	_on_weapons_changed(GameManager.weapons, GameManager.active_weapon_index)

	boss_banner.visible = false
	story_banner.visible = false
	victory_panel.visible = false


func _load_ui_tex(fname: String) -> Texture2D:
	return PaperTopHudStyle.load_tex(fname)


func _wrap_hearts_pill(lbl: Label) -> PanelContainer:
	var built := PaperTopHudStyle.build_stat_pill("", PaperTopHudStyle.CREAM_TEXT, lbl, 18)
	var pill := built["panel"] as PanelContainer
	var hb := built["hbox"] as HBoxContainer
	hb.add_theme_constant_override("separation", 6)
	if lbl:
		lbl.visible = false
	_tex_heart_full = _load_ui_tex("icon_heart.png")
	_tex_heart_empty = _load_ui_tex("icon_heart_empty.png")
	_heart_icons.clear()
	for _i in range(GameManager.MAX_HEARTS):
		var hic := TextureRect.new()
		hic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hic.custom_minimum_size = Vector2(30, 30)
		hic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		hic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hic.texture = _tex_heart_full
		hb.add_child(hic)
		_heart_icons.append(hic)
	return pill


func _apply_papercraft_hud_theme() -> void:
	var ink := PaperTopHudStyle.INK

	PaperTopHudStyle.style_top_bar_panel(top_hud_panel, 0.0, 0.0)
	if top_hud_panel:
		top_hud_panel.offset_bottom = 54.0

	if btn_menu:
		btn_menu.icon = _load_ui_tex("icon_map.png")
		btn_menu.text = "Lò Rèn"
		btn_menu.expand_icon = true
		btn_menu.custom_minimum_size = Vector2(142, 48)
		PaperTopHudStyle.style_button(btn_menu, "cream", 17)

	if stats_box:
		stats_box.add_theme_constant_override("separation", 20)
		var pills: Array[PanelContainer] = []
		pills.append(PaperTopHudStyle.build_stat_pill("icon_coin.png", PaperTopHudStyle.GOLD_TEXT, coins_label, 22)["panel"] as PanelContainer)
		pills.append(_wrap_hearts_pill(hearts_label))
		pills.append(PaperTopHudStyle.build_stat_pill("icon_jade.png", PaperTopHudStyle.JADE_TEXT, jade_label, 22)["panel"] as PanelContainer)

		_cranes_label = Label.new()
		pills.append(PaperTopHudStyle.build_stat_pill("icon_crane.png", PaperTopHudStyle.GOLD_TEXT, _cranes_label, 22)["panel"] as PanelContainer)

		_powerup_label = Label.new()
		var p_built := PaperTopHudStyle.build_stat_pill("icon_powerup.png", Color(0.76, 0.98, 1.0, 1.0), _powerup_label, 18)
		_powerup_pill = p_built["panel"] as PanelContainer
		_powerup_pill.visible = false
		pills.append(_powerup_pill)

		for p in pills:
			stats_box.add_child(p)

	if boss_banner:
		PaperTopHudStyle.style_top_bar_panel(boss_banner, 0.0, 0.0)
		boss_banner.offset_left = -280.0
		boss_banner.offset_right = 280.0
		boss_banner.offset_top = 58.0
		boss_banner.offset_bottom = 100.0
	if boss_icon:
		boss_icon.texture = _load_ui_tex("icon_boss.png")
		boss_icon.custom_minimum_size = Vector2(34, 34)
	if boss_bar:
		boss_bar.custom_minimum_size.y = 38.0
		boss_bar.add_theme_stylebox_override(
			"background",
			PaperTopHudStyle.make_9slice("tophud_boss_frame_9slice.png", 20.0, 20.0, 11.0, 11.0, 5.0, 5.0, 4.0, 4.0)
		)
		boss_bar.add_theme_stylebox_override(
			"fill",
			PaperTopHudStyle.make_9slice("tophud_boss_fill_9slice.png", 12.0, 12.0, 8.0, 8.0, 0.0, 0.0, 0.0, 0.0)
		)
	if boss_label:
		PaperTopHudStyle.style_label(boss_label, 17, PaperTopHudStyle.CREAM_TEXT, ink, 3)

	if story_banner:
		PaperTopHudStyle.style_cream_badge(story_banner, 18.0, 12.0)
		story_banner.mouse_filter = Control.MOUSE_FILTER_STOP
		story_banner.offset_left = -330.0
		story_banner.offset_right = 330.0
		story_banner.offset_top = 62.0
		story_banner.offset_bottom = 158.0
		if story_speaker:
			PaperTopHudStyle.style_label(story_speaker, 18, Color(0.58, 0.18, 0.12, 1.0), Color(1, 1, 1, 0), 0)
		if story_text:
			PaperTopHudStyle.style_label(story_text, 17, ink, Color(1, 1, 1, 0), 0)

	if victory_panel:
		victory_panel.add_theme_stylebox_override(
			"panel",
			PaperTopHudStyle.make_9slice("tophud_bar_9slice.png", 24.0, 24.0, 20.0, 22.0, 24.0, 24.0, 20.0, 20.0)
		)
		victory_panel.offset_left = -310.0
		victory_panel.offset_right = 310.0
		victory_panel.offset_top = -135.0
		victory_panel.offset_bottom = 135.0
	if victory_summary:
		PaperTopHudStyle.style_label(victory_summary, 22, PaperTopHudStyle.GOLD_TEXT, ink, 4)
		victory_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if btn_next_level:
		btn_next_level.custom_minimum_size = Vector2(280, 58)
		btn_next_level.text = "TIẾP TỤC →"
		PaperTopHudStyle.style_button(btn_next_level, "red", 21)


func _apply_touch_btn(btn: TouchScreenButton, normal_file: String, pressed_file: String, pos: Vector2, sc: Vector2, alpha: float = 0.96, hide_lbl: bool = true) -> void:
	if btn == null:
		return
	var t_norm := _load_ui_tex(normal_file)
	var t_press := _load_ui_tex(pressed_file)
	if t_norm:
		btn.texture_normal = t_norm
		var cs := CircleShape2D.new()
		cs.radius = t_norm.get_size().x * 0.48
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
		_attack_ribbon_lbl.position = Vector2(40, 137) if is_pressed else Vector2(40, 135)


func _setup_papercraft_touch_buttons() -> void:
	if btn_attack:
		_attack_weapon_icon = TextureRect.new()
		_attack_weapon_icon.name = "ActiveWeaponIcon"
		_attack_weapon_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_attack_weapon_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_attack_weapon_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		btn_attack.add_child(_attack_weapon_icon)

		_attack_ribbon_lbl = btn_attack.get_node_or_null("Lbl") as Label
		if _attack_ribbon_lbl:
			_attack_ribbon_lbl.size = Vector2(100, 28)
			_attack_ribbon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_attack_ribbon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_attack_ribbon_lbl.add_theme_font_size_override("font_size", 19)
			_attack_ribbon_lbl.add_theme_color_override("font_color", Color(0.17, 0.07, 0.03, 1.0))
			_attack_ribbon_lbl.text = "ĐÁNH"

		_set_attack_pressed_visual(false)
		btn_attack.pressed.connect(func(): _set_attack_pressed_visual(true))
		btn_attack.released.connect(func(): _set_attack_pressed_visual(false))

	_layout_touch_controls()


func _layout_touch_controls() -> void:
	var k := PaperTopHudStyle.get_touch_scale(self)
	var vp := get_viewport().get_visible_rect().size if get_viewport() else Vector2(1280.0, 720.0)
	var extra_wide_x := clampf((vp.x - 1280.0) * 0.22, 0.0, 96.0)
	var edge_inset_x := 64.0 + extra_wide_x
	var edge_inset_bottom := 48.0

	if bottom_left:
		var bl_w := 304.0 * k
		var bl_h := 288.0 * k
		bottom_left.offset_left = edge_inset_x
		bottom_left.offset_right = edge_inset_x + bl_w
		bottom_left.offset_bottom = -edge_inset_bottom
		bottom_left.offset_top = -(edge_inset_bottom + bl_h)

	if bottom_right:
		var br_w := 356.0 * k
		var br_h := 314.0 * k
		bottom_right.offset_right = -edge_inset_x
		bottom_right.offset_left = -(edge_inset_x + br_w)
		bottom_right.offset_bottom = -edge_inset_bottom
		bottom_right.offset_top = -(edge_inset_bottom + br_h)

	_apply_touch_btn(btn_jump_left, "btn_jump.png", "btn_jump_pressed.png", Vector2(88, 6) * k, Vector2(0.76, 0.76) * k, 0.96)
	_apply_touch_btn(btn_left, "btn_left.png", "btn_left_pressed.png", Vector2(0, 148) * k, Vector2(0.84, 0.84) * k, 0.96)
	_apply_touch_btn(btn_right, "btn_right.png", "btn_right_pressed.png", Vector2(162, 148) * k, Vector2(0.84, 0.84) * k, 0.96)
	_apply_touch_btn(btn_swap, "btn_swap.png", "btn_swap_pressed.png", Vector2(124, 34) * k, Vector2(0.62, 0.62) * k, 0.96)
	_apply_touch_btn(btn_jump, "btn_jump.png", "btn_jump_pressed.png", Vector2(42, 178) * k, Vector2(0.82, 0.82) * k, 0.96)
	_apply_touch_btn(btn_attack, "btn_attack.png", "btn_attack_pressed.png", Vector2(176, 48) * k, Vector2(0.96, 0.96) * k, 1.0, false)


func _process(delta: float) -> void:
	if story_banner.visible:
		_story_timer -= delta
		if _story_timer <= 0.0:
			story_banner.visible = false


func _apply_safe_area() -> void:
	PaperTopHudStyle.apply_safe_area(safe_margin, 24, 18, 24, 18, 0.0)
	_layout_touch_controls()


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
		var top_y := 108.0 if boss_banner.visible else 62.0
		story_banner.offset_top = top_y
		story_banner.offset_bottom = top_y + 96.0


func _on_level_victory(reward_coins: int, dropped_jade: bool, next_path: String) -> void:
	AudioManager.play_sfx("victory", -2.5)
	_victory_was_boss_rush = (next_path == "boss_rush")
	var jade_msg := "\n+1 MẢNH NGỌC BỘI!" if dropped_jade else ""
	var crane_msg := " | Hạc Giấy: %d/3" % GameManager.current_level_cranes
	var coin_msg := "+%d Xu đã lưu kho" % reward_coins if reward_coins > 0 else "Đã giữ kỷ lục Xu màn này"
	if _victory_was_boss_rush:
		victory_summary.text = "VÔ ĐỊCH ĐẤU TRƯỜNG 5 BOSS!\n%s · Tổng Xu: %d" % [coin_msg, GameManager.coins]
		if btn_next_level:
			btn_next_level.text = "VỀ LÒ RÈN →"
	else:
		victory_summary.text = "HOÀN THÀNH MÀN %d!\n%s%s%s\nTổng Xu: %d" % [GameManager.current_level, coin_msg, crane_msg, jade_msg, GameManager.coins]
		if btn_next_level:
			btn_next_level.text = "BẢN ĐỒ & LÒ RÈN →"
	victory_panel.visible = true
