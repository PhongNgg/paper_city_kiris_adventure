extends CanvasLayer

@export var upgradeable_weapons: Array[WeaponData] = []

@onready var safe_margin: MarginContainer = $SafeMargin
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

@onready var btn_attack: TouchScreenButton = $SafeMargin/Root/BottomRight/BtnAttack
@onready var btn_swap: TouchScreenButton = $SafeMargin/Root/BottomRight/BtnSwap
@onready var slot1_btn: Button = $SafeMargin/Root/BottomRight/WeaponSlots/Slot1
@onready var slot2_btn: Button = $SafeMargin/Root/BottomRight/WeaponSlots/Slot2

var _catalog: Array[WeaponData] = []
var _story_timer: float = 0.0
var _cranes_label: Label = null
var _powerup_label: Label = null


func _ready() -> void:
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)

	# Thêm nhãn Hạc Giấy & Power-up gọn trên TopBar (0 nút cảm ứng thêm!)
	if stats_box:
		_cranes_label = Label.new()
		_cranes_label.modulate = Color(1.0, 0.88, 0.35, 1.0)
		stats_box.add_child(_cranes_label)

		_powerup_label = Label.new()
		_powerup_label.modulate = Color(0.48, 0.94, 1.0, 1.0)
		_powerup_label.visible = false
		stats_box.add_child(_powerup_label)

	GameManager.coins_changed.connect(_on_coins_changed)
	GameManager.player_hp_changed.connect(_on_player_hp_changed)
	GameManager.hearts_changed.connect(_on_hearts_changed)
	GameManager.shield_changed.connect(_on_shield_changed)
	GameManager.jade_shards_changed.connect(_on_jade_changed)
	GameManager.weapons_changed.connect(_on_weapons_changed)
	GameManager.upgrades_changed.connect(_refresh_shop_buttons)
	GameManager.charms_changed.connect(_refresh_shop_buttons)
	GameManager.boss_hp_changed.connect(_on_boss_hp_changed)
	GameManager.story_message_requested.connect(_show_story)
	GameManager.level_victory.connect(_on_level_victory)
	GameManager.cranes_changed.connect(_on_cranes_changed)
	GameManager.powerup_changed.connect(_on_powerup_changed)

	btn_menu.pressed.connect(func(): GameManager.load_level_async("res://scenes/ui/main_menu.tscn"))
	story_banner.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			story_banner.visible = false
	)
	slot1_btn.pressed.connect(func(): GameManager.select_weapon_slot(0))
	slot2_btn.pressed.connect(func(): GameManager.select_weapon_slot(1))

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
	coins_label.text = "XU: %d" % total
	_refresh_shop_buttons()


func _on_player_hp_changed(current_hp: int, max_hp: int) -> void:
	if hp_label:
		hp_label.text = "MÁU: %d/%d" % [current_hp, max_hp]


func _on_hearts_changed(hearts: int, max_hearts: int) -> void:
	if hearts_label:
		hearts_label.text = "TIM: %s%s" % ["♥".repeat(hearts), "♡".repeat(maxi(0, max_hearts - hearts))]


func _on_shield_changed(charges: int, max_charges: int, shield_lvl: int) -> void:
	shield_label.text = "GIÁP Lv.%d (%d/%d)" % [shield_lvl, charges, max_charges]


func _on_jade_changed(total: int) -> void:
	jade_label.text = "NGỌC: %d/5" % total


func _on_cranes_changed(in_level: int, _total_all: int) -> void:
	if _cranes_label:
		_cranes_label.text = "HẠC: %d/3" % in_level


func _on_powerup_changed(active_label: String) -> void:
	if _powerup_label:
		_powerup_label.text = active_label
		_powerup_label.visible = not active_label.is_empty()


func _on_weapons_changed(weapons: Array, active_index: int) -> void:
	var active_w: WeaponData = weapons[active_index] if (active_index >= 0 and active_index < weapons.size()) else null
	var out_of_ammo := (active_w != null and active_w.max_ammo > 0 and active_w.current_ammo <= 0)
	btn_attack.modulate.a = 0.35 if (weapons.is_empty() or out_of_ammo) else 1.0
	if btn_swap:
		btn_swap.modulate.a = 0.35 if weapons.size() <= 1 else 0.95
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
		btn.modulate = Color(1, 0.85, 0.3, 1) if idx == active_idx else Color(1, 1, 1, 0.85)


func _on_boss_hp_changed(current_hp: int, max_hp: int, boss_name: String) -> void:
	boss_bar.visible = current_hp > 0
	boss_bar.max_value = max_hp
	boss_bar.value = current_hp
	boss_label.text = boss_name


func _on_level_victory(reward_coins: int, dropped_jade: bool, _next_path: String) -> void:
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

	# Mục v1.1 trong Shop: Thú cưng Hạc Giấy & 6 Phù Hiệu Giấy (tối đa 2 ô)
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
	charm_hdr.text = "— Phù Hiệu Giấy (Trang bị %d/2) —" % GameManager.equipped_charms.size()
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
