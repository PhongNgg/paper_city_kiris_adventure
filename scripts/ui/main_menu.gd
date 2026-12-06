extends Control

@export var upgradeable_weapons: Array[WeaponData] = []

@onready var safe_margin: MarginContainer = $SafeMargin
@onready var top_hud_panel: PanelContainer = $SafeMargin/MainVBox/TopHudPanel
@onready var brand_badge: PanelContainer = $SafeMargin/MainVBox/TopHudPanel/TopBar/BrandBadge
@onready var brand_icon: TextureRect = $SafeMargin/MainVBox/TopHudPanel/TopBar/BrandBadge/HBox/BrandIcon
@onready var game_title_lbl: Label = $SafeMargin/MainVBox/TopHudPanel/TopBar/BrandBadge/HBox/GameTitle
@onready var progress_badge: PanelContainer = $SafeMargin/MainVBox/TopHudPanel/TopBar/ProgressBadge
@onready var stage_icon: TextureRect = $SafeMargin/MainVBox/TopHudPanel/TopBar/ProgressBadge/HBox/StageIcon
@onready var progress_lbl: Label = $SafeMargin/MainVBox/TopHudPanel/TopBar/ProgressBadge/HBox/ProgressLabel
@onready var top_stats_box: HBoxContainer = $SafeMargin/MainVBox/TopHudPanel/TopBar/Stats

@onready var hero_preview: TextureRect = $SafeMargin/MainVBox/HBox/LeftCol/HeroPreview
@onready var jade_preview: TextureRect = $SafeMargin/MainVBox/HBox/LeftCol/JadeRow/JadePreview
@onready var chapter_title: Label = $SafeMargin/MainVBox/HBox/RightCol/ChapterHeader/ChapterTitle
@onready var level_grid: GridContainer = $SafeMargin/MainVBox/HBox/RightCol/LevelGrid

@onready var btn_upg_shield: Button = $SafeMargin/MainVBox/HBox/LeftCol/ShopBtns/BtnUpgShield
@onready var weapon_shop_list: VBoxContainer = $SafeMargin/MainVBox/HBox/LeftCol/ShopBtns/WeaponShopScroll/WeaponShopList
@onready var bottom_actions: HBoxContainer = $SafeMargin/MainVBox/HBox/RightCol/BottomActions
@onready var btn_watch_intro: Button = $SafeMargin/MainVBox/HBox/RightCol/BottomActions/BtnWatchIntro
@onready var btn_unlock_all: Button = $SafeMargin/MainVBox/HBox/RightCol/BottomActions/BtnUnlockAll

var selected_chapter: int = 1
var _catalog: Array[WeaponData] = []
var _btn_boss_rush: Button = null
var _chapter_btns: Array[Button] = []
var _coin_lbl: Label = null
var _shield_lbl: Label = null
var _jade_lbl: Label = null
var _cranes_lbl: Label = null


func _ready() -> void:
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

	_apply_top_hud_theme()

	_chapter_btns.clear()
	for i in range(5):
		var ch_btn := get_node_or_null("SafeMargin/MainVBox/HBox/RightCol/ChapterTabs/Ch%d" % (i + 1)) as Button
		if ch_btn:
			var ch_num := i + 1
			ch_btn.pressed.connect(func(): _select_chapter(ch_num))
			_chapter_btns.append(ch_btn)

	btn_upg_shield.pressed.connect(func():
		GameManager.upgrade_shield()
		_refresh_ui()
	)
	btn_watch_intro.pressed.connect(func():
		GameManager.current_level = 1
		GameManager.load_level_async("res://scenes/ui/story_intro.tscn")
	)
	btn_unlock_all.pressed.connect(func():
		GameManager.unlock_all_levels_for_test()
		_refresh_ui()
	)

	# Nút chế độ Đấu Trường 5 Boss (Boss Rush v1.1)
	if bottom_actions:
		_btn_boss_rush = Button.new()
		_btn_boss_rush.text = "Đấu Trường 5 Boss"
		_btn_boss_rush.modulate = Color(1.0, 0.72, 0.35, 1.0)
		_btn_boss_rush.pressed.connect(func(): GameManager.start_boss_rush())
		bottom_actions.add_child(_btn_boss_rush)

	_catalog = GameManager.load_all_weapons()
	selected_chapter = GameManager.get_current_chapter()
	_refresh_ui()


func _apply_safe_area() -> void:
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win: Vector2i = DisplayServer.window_get_size()
	if win.x <= 0 or win.y <= 0:
		return
	safe_margin.add_theme_constant_override("margin_left", maxi(24, safe.position.x))
	safe_margin.add_theme_constant_override("margin_top", maxi(20, safe.position.y))
	safe_margin.add_theme_constant_override("margin_right", maxi(24, win.x - safe.end.x))
	safe_margin.add_theme_constant_override("margin_bottom", maxi(20, win.y - safe.end.y))


func _apply_top_hud_theme() -> void:
	PaperTopHudStyle.style_top_bar_panel(top_hud_panel, 0.0, 0.0)
	PaperTopHudStyle.style_cream_badge(brand_badge, 15.0, 7.0)
	if brand_icon:
		brand_icon.texture = PaperTopHudStyle.load_tex("icon_crest.png")
	if game_title_lbl:
		PaperTopHudStyle.style_label(game_title_lbl, 16, PaperTopHudStyle.INK, Color(1, 1, 1, 0), 0)

	PaperTopHudStyle.style_dark_pill(progress_badge, 14.0, 6.0)
	if stage_icon:
		stage_icon.texture = PaperTopHudStyle.load_tex("icon_stage.png")
	if progress_lbl:
		PaperTopHudStyle.style_label(progress_lbl, 13, PaperTopHudStyle.CREAM_TEXT)

	if top_stats_box:
		var specs := [
			{"id": "coins", "icon": "icon_coin.png", "accent": Color(0.96, 0.78, 0.30, 1.0), "color": PaperTopHudStyle.GOLD_TEXT},
			{"id": "shield", "icon": "icon_shield.png", "accent": Color(0.42, 0.86, 0.98, 1.0), "color": PaperTopHudStyle.SKY_TEXT},
			{"id": "jade", "icon": "icon_jade.png", "accent": Color(0.32, 0.88, 0.62, 1.0), "color": PaperTopHudStyle.JADE_TEXT},
			{"id": "cranes", "icon": "icon_crane.png", "accent": Color(0.98, 0.80, 0.38, 1.0), "color": PaperTopHudStyle.GOLD_TEXT}
		]
		for spec in specs:
			var built := PaperTopHudStyle.build_stat_pill(spec["icon"], spec["accent"], spec["color"], null, 16)
			top_stats_box.add_child(built["panel"] as PanelContainer)
			var lbl := built["label"] as Label
			match spec["id"]:
				"coins": _coin_lbl = lbl
				"shield": _shield_lbl = lbl
				"jade": _jade_lbl = lbl
				"cranes": _cranes_lbl = lbl

	PaperTopHudStyle.style_label(chapter_title, 20, PaperTopHudStyle.GOLD_TEXT)


func _refresh_chapter_tab_styles() -> void:
	for i in range(_chapter_btns.size()):
		var active := ((i + 1) == selected_chapter)
		_chapter_btns[i].custom_minimum_size = Vector2(0, 42)
		PaperTopHudStyle.style_button(_chapter_btns[i], "red" if active else "cream", 13)


func _select_chapter(ch: int) -> void:
	selected_chapter = ch
	_refresh_ui()


func _refresh_ui() -> void:
	if _coin_lbl:
		_coin_lbl.text = "%d" % GameManager.coins
	if _shield_lbl:
		_shield_lbl.text = "Lv.%d" % GameManager.shield_level
	if _jade_lbl:
		_jade_lbl.text = "%d/5" % GameManager.jade_shards
	if _cranes_lbl:
		_cranes_lbl.text = "%d/150" % GameManager.get_total_cranes_collected()
	if progress_lbl:
		progress_lbl.text = "Ch.%d · Mở %d/%d" % [selected_chapter, GameManager.unlocked_level, GameManager.MAX_LEVELS]
	_refresh_chapter_tab_styles()

	var outfit_tex := WeaponData.load_equipment_texture("kiri_outfit", GameManager.shield_level)
	if outfit_tex:
		hero_preview.texture = outfit_tex

	if GameManager.jade_shards >= 5:
		jade_preview.texture = load("res://assets/textures/rendered/jade_complete.png")
	else:
		jade_preview.texture = load("res://assets/textures/rendered/jade_shards.png")

	var sc := GameManager.get_shield_upgrade_cost()
	btn_upg_shield.expand_icon = true
	btn_upg_shield.icon = WeaponData.load_equipment_texture("shield", GameManager.shield_level)
	btn_upg_shield.text = "Khiên Lv.%d (MAX)" % GameManager.shield_level if sc < 0 else "Nâng Khiên Lv.%d (%d Xu)" % [GameManager.shield_level + 1, sc]
	btn_upg_shield.disabled = (sc < 0 or GameManager.coins < sc)

	if _btn_boss_rush:
		var rush_unlocked := GameManager.unlocked_level >= GameManager.MAX_LEVELS or GameManager.jade_shards >= 5
		_btn_boss_rush.disabled = not rush_unlocked
		if GameManager.best_boss_rush_time > 0.0:
			_btn_boss_rush.text = "5 Boss (%.0fs)" % GameManager.best_boss_rush_time
		else:
			_btn_boss_rush.text = "Đấu Trường 5 Boss"

	_refresh_weapon_shop()

	chapter_title.text = GameManager.CHAPTER_NAMES[selected_chapter - 1]

	for child in level_grid.get_children():
		child.queue_free()

	var start_lvl := (selected_chapter - 1) * 10 + 1
	for i in range(10):
		var lvl_num := start_lvl + i
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(118, 68)
		var is_major := (lvl_num % 10 == 0)
		var is_chase := (lvl_num % 10 == 5)
		var best_c := GameManager.get_level_cranes_best(lvl_num)
		var crane_tag := " ★".repeat(best_c)
		if is_major:
			btn.text = "Màn %d%s\n[BOSS KHỦNG]" % [lvl_num, crane_tag]
			btn.modulate = Color(1.0, 0.72, 0.35, 1.0)
		elif is_chase:
			btn.text = "Màn %d%s\n[RƯỢT ĐUỔI]" % [lvl_num, crane_tag]
			btn.modulate = Color(0.55, 0.92, 1.0, 1.0)
		else:
			btn.text = "Màn %d%s" % [lvl_num, crane_tag]
		btn.disabled = (lvl_num > GameManager.unlocked_level)
		btn.pressed.connect(func(): GameManager.start_level(lvl_num))
		level_grid.add_child(btn)


func _refresh_weapon_shop() -> void:
	if weapon_shop_list == null:
		return
	for child in weapon_shop_list.get_children():
		child.queue_free()

	for w in _catalog:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)

		var wid := w.weapon_id
		var lvl := GameManager.get_weapon_level(wid)
		var unlocked := GameManager.is_weapon_unlocked(wid)
		var equipped := GameManager.is_weapon_equipped(wid)

		var icon_rect := TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(30, 30)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture = w.get_equipment_texture(lvl)
		row.add_child(icon_rect)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s Lv.%d" % [w.weapon_name, lvl] if unlocked else w.weapon_name
		row.add_child(lbl)

		if not unlocked:
			var cost := GameManager.get_weapon_unlock_cost(wid)
			var btn_buy := Button.new()
			btn_buy.text = "Mở khóa (%d Xu)" % cost if cost > 0 else "Nhận ở Màn 1"
			btn_buy.disabled = (cost <= 0 or GameManager.coins < cost)
			var w_ref := w
			btn_buy.pressed.connect(func():
				if GameManager.buy_weapon(w_ref, cost):
					_refresh_ui()
			)
			row.add_child(btn_buy)
		else:
			var btn_eq := Button.new()
			if equipped:
				var slot_num := GameManager.equipped_weapons.find(wid) + 1
				btn_eq.text = "Đang dùng [S%d]" % slot_num
				btn_eq.modulate = Color(0.55, 1.0, 0.65, 1.0)
				btn_eq.disabled = (GameManager.equipped_weapons.size() <= 1)
			else:
				btn_eq.text = "Lắp Slot"
			btn_eq.pressed.connect(func():
				GameManager.toggle_equip_weapon(wid)
				_refresh_ui()
			)
			row.add_child(btn_eq)

			var upg_cost := w.get_upgrade_cost(lvl)
			var btn_upg := Button.new()
			btn_upg.text = "MAX" if upg_cost < 0 else "Lv.%d (%d)" % [lvl + 1, upg_cost]
			btn_upg.disabled = (upg_cost < 0 or GameManager.coins < upg_cost)
			var w_ref2 := w
			btn_upg.pressed.connect(func():
				if GameManager.upgrade_weapon(w_ref2):
					_refresh_ui()
			)
			row.add_child(btn_upg)

		weapon_shop_list.add_child(row)

	# Đồng hành mặc định: Hạc Giấy Dẫn Đường (không hút xu) & Phù Hiệu Khiên
	var pet_row := HBoxContainer.new()
	var pet_lbl := Label.new()
	pet_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pet_lbl.text = "Hạc Giấy Dẫn Đường (Đồng hành · Dẫn chuyện & Mẹo Boss)"
	pet_lbl.modulate = Color(1.0, 0.92, 0.65, 1.0)
	pet_row.add_child(pet_lbl)
	weapon_shop_list.add_child(pet_row)

	var charm_hdr := Label.new()
	charm_hdr.text = "Phù Hiệu Khiên (%d/%d)" % [GameManager.equipped_charms.size(), GameManager.MAX_CHARMS]
	charm_hdr.modulate = Color(1.0, 0.86, 0.42, 1.0)
	weapon_shop_list.add_child(charm_hdr)

	for c in GameManager.CHARM_CATALOG:
		var cid: String = str(c["id"])
		var crow := HBoxContainer.new()
		var clbl := Label.new()
		clbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clbl.text = str(c["name"])
		crow.add_child(clbl)

		var cbtn := Button.new()
		if not GameManager.is_charm_unlocked(cid):
			var ccost: int = int(c["cost"])
			cbtn.text = "Mua (%d)" % ccost
			cbtn.disabled = (GameManager.coins < ccost)
			cbtn.pressed.connect(func():
				if GameManager.buy_charm(cid):
					_refresh_ui()
			)
		else:
			if GameManager.is_charm_equipped(cid):
				cbtn.text = "Đang gắn"
				cbtn.modulate = Color(0.55, 1.0, 0.65, 1.0)
			else:
				cbtn.text = "Gắn"
			cbtn.pressed.connect(func():
				GameManager.toggle_equip_charm(cid)
				_refresh_ui()
			)
		crow.add_child(cbtn)
		weapon_shop_list.add_child(crow)
