class_name FarmHud
extends CanvasLayer

const HOTBAR_TOOLS: Array[Dictionary] = [
	{"id": "hoe", "label": "1 锄头", "has_qty": false},
	{"id": "water_can", "label": "2 水壶", "has_qty": false},
	{"id": "seed_wheat", "label": "3 小麦种", "has_qty": true},
	{"id": "seed_carrot", "label": "4 胡萝卜种", "has_qty": true},
	{"id": "seed_strawberry", "label": "5 草莓种", "has_qty": true},
	{"id": "wheat_feed", "label": "6 饲料", "has_qty": true},
	{"id": "rod", "label": "7 鱼竿", "has_qty": false},
	{"id": "pickaxe", "label": "8 铁镐", "has_qty": false},
]

var _world: FarmWorld
var _theme: Theme

var _day_lbl: Label
var _gold_lbl: Label
var _energy_bar: ProgressBar
var _energy_lbl: Label
var _toast_lbl: Label
var _toast_timer: float = 0.0

var _orders_btn: Button
var _tool_buttons: Array[Button] = []

var _fish_panel: PanelContainer
var _fish_lbl: Label
var _fish_bar: ProgressBar

var _modal_backdrop: ColorRect
var _modal_title: Label
var _modal_list: VBoxContainer
var _current_modal: String = ""

var _plot_tooltip: PanelContainer
var _plot_tooltip_lbl: Label

var _mm_rect: TextureRect
var _build_bar: PanelContainer
var _build_bar_lbl: Label
var _build_move_btn: Button
var _build_demolish_btn: Button


func _ready() -> void:
	layer = 5
	_build_theme()
	_build_ui()


func _build_theme() -> void:
	_theme = Theme.new()
	var ff := SpriteLoader.get_ui_font()
	if ff != null:
		_theme.default_font = ff
	_theme.default_font_size = 15


func _make_card_style(bg: Color = Color(0.97, 0.99, 1.0, 0.96), border: Color = Color(0.09, 0.16, 0.27), radius: int = 4, bw: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.shadow_color = Color(0.05, 0.12, 0.22, 0.28)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _style_button(btn: Button, bg: Color, hover: Color, text_col: Color = Color(0.08, 0.15, 0.25)) -> void:
	btn.add_theme_stylebox_override("normal", _make_card_style(bg, Color(0.09, 0.16, 0.27), 4, 3))
	btn.add_theme_stylebox_override("hover", _make_card_style(hover, Color(0.06, 0.12, 0.22), 4, 3))
	btn.add_theme_stylebox_override("pressed", _make_card_style(bg.darkened(0.08), Color(0.06, 0.12, 0.22), 4, 3))
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _theme
	add_child(root)

	# Top-Left Status Card
	var top_left := PanelContainer.new()
	top_left.position = Vector2(16, 14)
	top_left.add_theme_stylebox_override("panel", _make_card_style())
	root.add_child(top_left)

	var tl_box := VBoxContainer.new()
	tl_box.add_theme_constant_override("separation", 4)
	top_left.add_child(tl_box)

	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 16)
	tl_box.add_child(row1)

	_day_lbl = Label.new()
	_day_lbl.add_theme_font_size_override("font_size", 16)
	_day_lbl.add_theme_color_override("font_color", Color(0.30, 0.18, 0.08))
	row1.add_child(_day_lbl)

	_gold_lbl = Label.new()
	_gold_lbl.add_theme_font_size_override("font_size", 16)
	_gold_lbl.add_theme_color_override("font_color", Color(0.68, 0.42, 0.04))
	row1.add_child(_gold_lbl)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	tl_box.add_child(row2)

	_energy_lbl = Label.new()
	_energy_lbl.add_theme_font_size_override("font_size", 13)
	_energy_lbl.add_theme_color_override("font_color", Color(0.24, 0.36, 0.16))
	row2.add_child(_energy_lbl)

	_energy_bar = ProgressBar.new()
	_energy_bar.custom_minimum_size = Vector2(140, 14)
	_energy_bar.show_percentage = false
	_energy_bar.add_theme_stylebox_override("background", _make_card_style(Color(0.84, 0.80, 0.70), Color(0.55, 0.42, 0.25), 6, 1))
	_energy_bar.add_theme_stylebox_override("fill", _make_card_style(Color(0.36, 0.78, 0.30), Color(0.22, 0.56, 0.18), 6, 0))
	row2.add_child(_energy_bar)

	# Top-Right Action Buttons
	var top_right := HBoxContainer.new()
	top_right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_right.offset_left = -730
	top_right.offset_right = -16
	top_right.offset_top = 14
	top_right.offset_bottom = 58
	top_right.alignment = BoxContainer.ALIGNMENT_END
	top_right.add_theme_constant_override("separation", 8)
	root.add_child(top_right)

	_orders_btn = Button.new()
	_orders_btn.text = "订单板"
	_style_button(_orders_btn, Color(0.99, 0.88, 0.55), Color(1.0, 0.93, 0.68))
	_orders_btn.pressed.connect(func(): open_modal("orders"))
	top_right.add_child(_orders_btn)

	var ws_btn := Button.new()
	ws_btn.text = "生产工坊"
	_style_button(ws_btn, Color(0.99, 0.78, 0.54), Color(1.0, 0.86, 0.68))
	ws_btn.pressed.connect(func(): open_modal("workshop"))
	top_right.add_child(ws_btn)

	var build_btn := Button.new()
	build_btn.text = "建造"
	_style_button(build_btn, Color(0.70, 0.86, 0.99), Color(0.80, 0.92, 1.0))
	build_btn.pressed.connect(func(): open_modal("build"))
	top_right.add_child(build_btn)

	var shop_btn := Button.new()
	shop_btn.text = "农场商店"
	_style_button(shop_btn, Color(0.78, 0.94, 0.68), Color(0.86, 0.97, 0.78))
	shop_btn.pressed.connect(func(): open_modal("shop"))
	top_right.add_child(shop_btn)

	var bag_btn := Button.new()
	bag_btn.text = "仓库/出售"
	_style_button(bag_btn, Color(0.82, 0.92, 0.98), Color(0.90, 0.96, 1.0))
	bag_btn.pressed.connect(func(): open_modal("warehouse"))
	top_right.add_child(bag_btn)

	var sleep_btn := Button.new()
	sleep_btn.text = "睡觉 +1天"
	_style_button(sleep_btn, Color(0.96, 0.78, 0.74), Color(0.99, 0.86, 0.82))
	sleep_btn.pressed.connect(func():
		if _world:
			_world.trigger_sleep_next_day()
	)
	top_right.add_child(sleep_btn)

	var save_btn := Button.new()
	save_btn.text = "存档"
	_style_button(save_btn, Color(0.94, 0.90, 0.80), Color(0.98, 0.95, 0.88))
	save_btn.pressed.connect(func():
		if _world and _world.state.save_game():
			_show_toast("游戏进度已保存到本地！")
	)
	top_right.add_child(save_btn)

	# Toast Notification Pill
	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_lbl.offset_left = -280
	_toast_lbl.offset_right = 280
	_toast_lbl.offset_top = 74
	_toast_lbl.offset_bottom = 108
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 15)
	_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.97, 0.84))
	_toast_lbl.add_theme_color_override("font_outline_color", Color(0.18, 0.11, 0.05))
	_toast_lbl.add_theme_constant_override("outline_size", 5)
	_toast_lbl.text = "WASD 移动 | 1-7 切换工具 | 左键耕地/浇水/照料动物/海边长按蓄力钓鱼"
	root.add_child(_toast_lbl)

	# Fishing Gauge Overlay
	_fish_panel = PanelContainer.new()
	_fish_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_fish_panel.offset_left = -180
	_fish_panel.offset_right = 180
	_fish_panel.offset_top = -148
	_fish_panel.offset_bottom = -88
	_fish_panel.visible = false
	_fish_panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.12, 0.28, 0.42, 0.92), Color(0.65, 0.90, 0.96), 12, 2))
	root.add_child(_fish_panel)

	var fbox := VBoxContainer.new()
	fbox.add_theme_constant_override("separation", 4)
	_fish_panel.add_child(fbox)

	_fish_lbl = Label.new()
	_fish_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fish_lbl.add_theme_color_override("font_color", Color(0.95, 0.99, 1.0))
	fbox.add_child(_fish_lbl)

	_fish_bar = ProgressBar.new()
	_fish_bar.custom_minimum_size = Vector2(320, 16)
	_fish_bar.show_percentage = false
	_fish_bar.add_theme_stylebox_override("fill", _make_card_style(Color(0.24, 0.86, 0.78), Color(0.12, 0.60, 0.56), 6, 0))
	fbox.add_child(_fish_bar)

	# Bottom-Right Civ VI-style Archipelago Minimap (click to pan)
	var mm_panel := PanelContainer.new()
	mm_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	mm_panel.offset_left = -196
	mm_panel.offset_right = -16
	mm_panel.offset_top = -140
	mm_panel.offset_bottom = -16
	mm_panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.08, 0.16, 0.26, 0.96), Color(0.09, 0.16, 0.27), 5, 3))
	root.add_child(mm_panel)

	var mm_rect := TextureRect.new()
	_mm_rect = mm_rect
	mm_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mm_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mm_rect.stretch_mode = TextureRect.STRETCH_SCALE
	mm_rect.custom_minimum_size = Vector2(156, 100)
	mm_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	mm_rect.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and _world != null:
			var lpos: Vector2 = ev.position
			var gx := (lpos.x / maxf(1.0, mm_rect.size.x)) * float(IsoMath.MAP_W)
			var gy := (lpos.y / maxf(1.0, mm_rect.size.y)) * float(IsoMath.MAP_H)
			_world.pan_to_grid(gx, gy)
			_show_toast("镜头已移动至群岛坐标 (%d, %d) — 按 WASD 回到农夫" % [int(gx), int(gy)])
	)
	mm_panel.add_child(mm_rect)

	# Bottom Hotbar
	var hotbar_panel := PanelContainer.new()
	hotbar_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hotbar_panel.offset_left = -475
	hotbar_panel.offset_right = 475
	hotbar_panel.offset_top = -78
	hotbar_panel.offset_bottom = -12
	hotbar_panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.15, 0.22, 0.30, 0.96), Color(0.08, 0.11, 0.16), 4, 3))
	root.add_child(hotbar_panel)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 6)
	hotbar_panel.add_child(hbox)

	for t in HOTBAR_TOOLS:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(124, 44)
		btn.text = String(t["label"])
		var tid := String(t["id"])
		btn.icon = SpriteLoader.load_tool_icon(tid)
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		btn.pressed.connect(func(): _select_tool(tid))
		hbox.add_child(btn)
		_tool_buttons.append(btn)

	# Build-mode toolbar (above the hotbar)
	_build_bar = PanelContainer.new()
	_build_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_build_bar.offset_left = -420
	_build_bar.offset_right = 420
	_build_bar.offset_top = -142
	_build_bar.offset_bottom = -88
	_build_bar.visible = false
	_build_bar.add_theme_stylebox_override("panel", _make_card_style(Color(0.10, 0.24, 0.38, 0.95), Color(0.65, 0.90, 0.96), 6, 3))
	root.add_child(_build_bar)

	var bb := HBoxContainer.new()
	bb.add_theme_constant_override("separation", 8)
	_build_bar.add_child(bb)

	_build_bar_lbl = Label.new()
	_build_bar_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build_bar_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_build_bar_lbl.add_theme_color_override("font_color", Color(0.95, 0.99, 1.0))
	bb.add_child(_build_bar_lbl)

	var menu_btn := Button.new()
	menu_btn.text = "建筑列表"
	_style_button(menu_btn, Color(0.70, 0.86, 0.99), Color(0.80, 0.92, 1.0))
	menu_btn.pressed.connect(func(): open_modal("build"))
	bb.add_child(menu_btn)

	_build_move_btn = Button.new()
	_build_move_btn.text = "移动"
	_build_move_btn.pressed.connect(func():
		if _world:
			_world.set_build_demolish(false)
	)
	bb.add_child(_build_move_btn)

	_build_demolish_btn = Button.new()
	_build_demolish_btn.text = "拆除 (X)"
	_build_demolish_btn.pressed.connect(func():
		if _world:
			_world.set_build_demolish(true)
	)
	bb.add_child(_build_demolish_btn)

	var exit_btn := Button.new()
	exit_btn.text = "完成 (ESC)"
	_style_button(exit_btn, Color(0.96, 0.78, 0.74), Color(0.99, 0.86, 0.82))
	exit_btn.pressed.connect(func():
		if _world:
			_world.exit_build_mode()
	)
	bb.add_child(exit_btn)

	# Modal Backdrop & Card
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.08, 0.05, 0.03, 0.52)
	_modal_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_backdrop.visible = false
	root.add_child(_modal_backdrop)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -310
	card.offset_right = 310
	card.offset_top = -230
	card.offset_bottom = 230
	card.add_theme_stylebox_override("panel", _make_card_style(Color(0.99, 0.96, 0.89), Color(0.52, 0.30, 0.14), 16, 4))
	_modal_backdrop.add_child(card)

	var mbox := VBoxContainer.new()
	mbox.add_theme_constant_override("separation", 10)
	card.add_child(mbox)

	var mhead := HBoxContainer.new()
	mbox.add_child(mhead)

	_modal_title = Label.new()
	_modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_title.add_theme_font_size_override("font_size", 20)
	_modal_title.add_theme_color_override("font_color", Color(0.32, 0.17, 0.06))
	mhead.add_child(_modal_title)

	var close_btn := Button.new()
	close_btn.text = "关闭 (ESC)"
	_style_button(close_btn, Color(0.96, 0.78, 0.74), Color(0.99, 0.86, 0.82))
	close_btn.pressed.connect(close_modal)
	mhead.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mbox.add_child(scroll)

	_modal_list = VBoxContainer.new()
	_modal_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_modal_list)

	# Floating Plot Hover Tooltip (Hay Day style crop status card)
	_plot_tooltip = PanelContainer.new()
	_plot_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plot_tooltip.visible = false
	_plot_tooltip.add_theme_stylebox_override("panel", _make_card_style(Color(0.97, 0.99, 1.0, 0.96), Color(0.09, 0.16, 0.27), 6, 2))
	root.add_child(_plot_tooltip)

	_plot_tooltip_lbl = Label.new()
	_plot_tooltip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plot_tooltip_lbl.add_theme_font_size_override("font_size", 13)
	_plot_tooltip_lbl.add_theme_color_override("font_color", Color(0.10, 0.18, 0.28))
	_plot_tooltip.add_child(_plot_tooltip_lbl)


func bind_world(w: FarmWorld) -> void:
	_world = w
	_world.state_changed.connect(refresh_hud)
	_world.status_message.connect(_show_toast)
	_world.open_modal_requested.connect(open_modal)
	_world.build_mode_changed.connect(_on_build_mode_changed)
	_refresh_minimap()
	_on_build_mode_changed()
	refresh_hud()


func _refresh_minimap() -> void:
	var grid := _world.state.grid
	var mm_img := Image.create(IsoMath.MAP_W, IsoMath.MAP_H, false, Image.FORMAT_RGBA8)
	for my in range(IsoMath.MAP_H):
		for mx in range(IsoMath.MAP_W):
			var mc := Color(0.09, 0.56, 0.78)
			match grid.get_terrain(Vector2i(mx, my)):
				WorldGrid.Terrain.DEEP_WATER:
					mc = Color(0.07, 0.45, 0.68)
				WorldGrid.Terrain.BEACH:
					mc = Color(0.96, 0.85, 0.55)
				WorldGrid.Terrain.PIER:
					mc = Color(0.82, 0.58, 0.34)
				WorldGrid.Terrain.PATH:
					mc = Color(0.88, 0.80, 0.62)
				WorldGrid.Terrain.RANCH:
					mc = Color(0.42, 0.78, 0.38)
				WorldGrid.Terrain.GRASS:
					mc = Color(0.28, 0.74, 0.36)
			if grid.is_tilled(Vector2i(mx, my)):
				mc = Color(0.55, 0.36, 0.22)
			mm_img.set_pixel(mx, my, mc)
	for obj in grid.objects.values():
		var cat := String(PlaceableCatalog.get_def(String(obj["def_id"])).get("category", ""))
		var oc := Color(0.86, 0.30, 0.24) if cat == "building" else (Color(0.62, 0.62, 0.66) if cat == "ore" else Color(0.14, 0.48, 0.22))
		var r := grid.object_rect(obj)
		for oy in range(int(r.position.y), int(r.end.y)):
			for ox in range(int(r.position.x), int(r.end.x)):
				if grid.in_bounds(Vector2i(ox, oy)):
					mm_img.set_pixel(ox, oy, oc)
	_mm_rect.texture = ImageTexture.create_from_image(mm_img)


func _on_build_mode_changed() -> void:
	if _world == null:
		return
	_build_bar.visible = _world.build_mode
	if not _world.build_mode:
		_refresh_minimap()
		return
	var active := _world.get_build_active_def()
	if _world.build_demolish:
		_build_bar_lbl.text = "拆除：点击鸡舍/牛棚等可拆除建筑（返还 50% 金币）"
	elif _world.build_move_uid != 0:
		_build_bar_lbl.text = "移动 %s：左键放下 · ESC 取消" % String(PlaceableCatalog.get_def(active)["name"])
	elif active != "":
		var def := PlaceableCatalog.get_def(active)
		_build_bar_lbl.text = "放置 %s（%dG）：绿色可放 · 左键确认 · ESC 取消" % [String(def["name"]), int(def["price"])]
	else:
		_build_bar_lbl.text = "建造模式：点击建筑搬起移动 · X 拆除 · ESC 退出"
	_style_button(_build_move_btn, Color(1.0, 0.88, 0.42) if not _world.build_demolish else Color(0.95, 0.89, 0.76), Color(1.0, 0.92, 0.56))
	_style_button(_build_demolish_btn, Color(1.0, 0.62, 0.55) if _world.build_demolish else Color(0.95, 0.89, 0.76), Color(1.0, 0.75, 0.68))
	_refresh_minimap()


func _process(dt: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= dt
		if _toast_timer <= 0.0:
			_toast_lbl.text = "WASD 移动 | 1-8 工具栏 | 按住左键拖拽连续耕种/收获 | E 登船出海 | 建造：摆放与移动建筑"

	if _plot_tooltip != null and _world != null and _current_modal == "":
		var pinfo := _world.get_hover_plot_info()
		if pinfo.is_empty():
			_plot_tooltip.visible = false
		else:
			_plot_tooltip.visible = true
			var cid := String(pinfo.get("crop_id", ""))
			var water_txt := "[已浇水]" if bool(pinfo.get("watered", false)) else "[需浇水]"
			if cid == "":
				_plot_tooltip_lbl.text = "已开垦耕地（空）\n%s · 选中种子左键/拖拽播种" % water_txt
			else:
				var crop := ItemCatalog.get_crop_info(cid)
				var req_days := maxi(1, int(crop.get("days", 1)))
				var grown := int(pinfo.get("days_grown", 0))
				var st_val := int(pinfo.get("stage", 0))
				var regrow_txt := " · 可多茬连收" if int(crop.get("regrow_days", 0)) > 0 else ""
				if st_val >= 3:
					_plot_tooltip_lbl.text = "[已成熟] %s%s\n左键或按住拖拽收获（可爆银/金星！）" % [String(crop["name"]), regrow_txt]
				else:
					var rem := maxi(1, req_days - grown)
					_plot_tooltip_lbl.text = "%s（进度 %d/%d 天%s）\n%s · 还需 %d 天成熟" % [String(crop["name"]), grown, req_days, regrow_txt, water_txt, rem]
			var mpos := get_viewport().get_mouse_position()
			_plot_tooltip.position = mpos + Vector2(18.0, 18.0)
	elif _plot_tooltip != null:
		_plot_tooltip.visible = false


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ek := event as InputEventKey
	if not ek.pressed or ek.echo:
		return
	if ek.keycode == KEY_ESCAPE and _current_modal != "":
		close_modal()
		return
	var num_map := {
		KEY_1: 0, KEY_2: 1, KEY_3: 2, KEY_4: 3, KEY_5: 4, KEY_6: 5, KEY_7: 6, KEY_8: 7,
	}
	if num_map.has(ek.keycode):
		var idx: int = num_map[ek.keycode]
		_select_tool(String(HOTBAR_TOOLS[idx]["id"]))


func _select_tool(tool_id: String) -> void:
	if _world == null:
		return
	_world.state.selected_tool = tool_id
	_world.on_tool_switched(tool_id)
	refresh_hud()


func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_timer = 3.2


func refresh_hud() -> void:
	if _world == null:
		return
	var st := _world.state
	var w_badge := "雨天" if st.weather == "rainy" else "晴天"
	_day_lbl.text = "第 %d 天 · %s · %s" % [st.day, st.get_clock_text(), w_badge]
	_gold_lbl.text = "金币 %dG · Lv.%d" % [st.gold, st.level]
	_energy_lbl.text = "体力 %d/%d" % [st.energy, st.max_energy]
	_energy_bar.max_value = st.max_energy
	_energy_bar.value = st.energy

	var ready_orders := 0
	for i in range(st.orders.size()):
		if st.can_fulfill_order(i):
			ready_orders += 1
	_orders_btn.text = "订单板 (%d可交)" % ready_orders if ready_orders > 0 else "订单板"

	for i in range(HOTBAR_TOOLS.size()):
		var cfg := HOTBAR_TOOLS[i]
		var tid := String(cfg["id"])
		var btn := _tool_buttons[i]
		if bool(cfg["has_qty"]):
			btn.text = "%s (%d)" % [String(cfg["label"]), st.get_item_count(tid)]
		else:
			btn.text = String(cfg["label"])
		if st.selected_tool == tid:
			_style_button(btn, Color(1.0, 0.88, 0.42), Color(1.0, 0.92, 0.56))
		else:
			_style_button(btn, Color(0.95, 0.89, 0.76), Color(0.99, 0.94, 0.84))

	if _world.fishing_phase == "charging":
		_fish_panel.visible = true
		_fish_lbl.text = "松开鼠标左键抛竿！（蓄力越满越容易遇到稀有海鱼）"
		_fish_bar.value = _world.fishing_charge * 100.0
	elif _world.fishing_phase == "bite":
		_fish_panel.visible = true
		_fish_lbl.text = "鱼儿咬钩啦！立刻点击左键或按空格收竿！"
		_fish_bar.value = (_world.fishing_bite_timer / 2.0) * 100.0
	elif _world.fishing_phase == "reeling":
		_fish_panel.visible = true
		_fish_lbl.text = "持续按住鼠标左键或空格把鱼拉上岸！"
		_fish_bar.value = _world.fishing_reel_progress * 100.0
	else:
		_fish_panel.visible = false

	if _current_modal != "":
		_rebuild_modal_body()


func open_modal(modal_name: String) -> void:
	_current_modal = modal_name
	_modal_backdrop.visible = true
	if _world:
		_world.input_blocked = true
	_rebuild_modal_body()


func close_modal() -> void:
	_current_modal = ""
	_modal_backdrop.visible = false
	if _world:
		_world.input_blocked = false


func _rebuild_modal_body() -> void:
	if _world == null:
		return
	for ch in _modal_list.get_children():
		ch.queue_free()

	var st := _world.state
	if _current_modal == "build":
		_modal_title.text = "海岛建造（按格子摆放建筑）"
		var hint := Label.new()
		hint.text = "选择建筑后在地图上摆放：绿色格子可放，红色格子被占用或地形不符。已有建筑可在建造模式中点击搬动。"
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_color_override("font_color", Color(0.45, 0.30, 0.18))
		_modal_list.add_child(hint)
		_add_shop_row("移动 / 拆除已有建筑", "进入建造模式", func():
			close_modal()
			_world.enter_build_mode("")
		)
		for def_id in PlaceableCatalog.BUILD_MENU:
			var def := PlaceableCatalog.get_def(def_id)
			var size: Vector2i = def["size"]
			var owned := st.grid.count_of(def_id)
			var unique := bool(def["unique"])
			var title := "%s（占地 %d×%d · 已有 %d）\n%s" % [String(def["name"]), size.x, size.y, owned, String(def.get("desc", ""))]
			var did := def_id
			if unique and owned > 0:
				var uid := int(st.grid.objects_of(def_id)[0]["uid"])
				_add_shop_row(title, "搬动", func():
					close_modal()
					_world.begin_move_object(uid)
				)
			else:
				_add_shop_row(title, "%dG" % int(def["price"]), func():
					if not st.can_afford_building(did):
						_show_toast("金币不足，需要 %dG" % int(PlaceableCatalog.get_def(did)["price"]))
						return
					close_modal()
					_world.enter_build_mode(did)
				)
		return

	if _current_modal == "workshop":
		_modal_title.text = "海岛生产工坊（熔炉冶炼 & 农产品深加工）"
		for i in range(ItemCatalog.RECIPES.size()):
			var rec: Dictionary = ItemCatalog.RECIPES[i]
			var panel := PanelContainer.new()
			panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.96, 0.98, 1.0), Color(0.18, 0.34, 0.50), 8, 2))
			_modal_list.add_child(panel)

			var h := HBoxContainer.new()
			panel.add_child(h)

			var req_parts: Array[String] = []
			var reqs: Dictionary = rec["reqs"]
			for rk in reqs.keys():
				var info := ItemCatalog.get_item_info(String(rk))
				req_parts.append("%s %d/%d" % [String(info["name"]), st.get_item_count(String(rk)), int(reqs[rk])])
			var out_info := ItemCatalog.get_item_info(String(rec["out_id"]))
			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.text = "%s（售价 %dG）\n所需原料：%s" % [String(rec["name"]), int(out_info["sell_price"]), " + ".join(req_parts)]
			lbl.add_theme_color_override("font_color", Color(0.10, 0.18, 0.28))
			h.add_child(lbl)

			var can_do := st.can_craft_recipe(i)
			var btn := Button.new()
			btn.text = "开始生产" if can_do else "原料不足"
			btn.disabled = not can_do
			_style_button(btn, Color(0.46, 0.88, 0.72) if can_do else Color(0.84, 0.86, 0.88), Color(0.58, 0.94, 0.80))
			var ridx := i
			btn.pressed.connect(func():
				var res := st.craft_recipe(ridx)
				_show_toast(String(res["msg"]))
				_world.notify_external_state_change()
			)
			h.add_child(btn)
		return

	if _current_modal == "orders":
		_modal_title.text = "海岛农场订单板（享 1.35 倍高价奖励）"
		for i in range(st.orders.size()):
			var ord_d: Dictionary = st.orders[i]
			var panel := PanelContainer.new()
			panel.add_theme_stylebox_override("panel", _make_card_style(Color(0.97, 0.92, 0.82), Color(0.68, 0.46, 0.25), 10, 2))
			_modal_list.add_child(panel)

			var h := HBoxContainer.new()
			panel.add_child(h)

			var req_parts: Array[String] = []
			var reqs: Dictionary = ord_d["reqs"]
			for k in reqs.keys():
				var info := ItemCatalog.get_item_info(String(k))
				var need := int(reqs[k])
				var have := st.get_item_count(String(k))
				req_parts.append("%s %d/%d" % [String(info["name"]), have, need])

			var info_lbl := Label.new()
			info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info_lbl.text = "%s\n需求：%s\n奖励：%dG + %d EXP" % [String(ord_d["customer"]), "，".join(req_parts), int(ord_d["gold"]), int(ord_d["xp"])]
			info_lbl.add_theme_color_override("font_color", Color(0.28, 0.16, 0.08))
			h.add_child(info_lbl)

			var can_do := st.can_fulfill_order(i)
			var deliver := Button.new()
			deliver.text = "交付订单" if can_do else "货品不足"
			deliver.disabled = not can_do
			_style_button(deliver, Color(0.66, 0.90, 0.56) if can_do else Color(0.84, 0.80, 0.74), Color(0.76, 0.95, 0.66))
			var idx_copy := i
			deliver.pressed.connect(func():
				var res := st.fulfill_order(idx_copy)
				_show_toast(String(res["msg"]))
				_world.notify_external_state_change()
			)
			h.add_child(deliver)

	elif _current_modal == "shop":
		_modal_title.text = "农场补给与牲畜商店"
		var shop_items := ["seed_wheat", "seed_carrot", "seed_strawberry", "wheat_feed"]
		for sid in shop_items:
			var info := ItemCatalog.get_item_info(sid)
			_add_shop_row("%s（库存 %d）" % [String(info["name"]), st.get_item_count(sid)], "%dG" % int(info["buy_price"]), func():
				var res := st.buy_item(sid, 1)
				_show_toast(String(res["msg"]))
				_world.notify_external_state_change()
			)
		_add_shop_row("磨制干草饲料（消耗 2 小麦 -> 得 2 饲料）", "免费制作", func():
			var res := st.craft_feed()
			_show_toast(String(res["msg"]))
			_world.notify_external_state_change()
		)
		for kind in ["chicken", "cow"]:
			var cfg: Dictionary = ItemCatalog.ANIMAL_TYPES[kind]
			_add_shop_row("购买 %s（每日喂食产 %s）" % [String(cfg["name"]), String(cfg["produce_name"])], "%dG" % int(cfg["price"]), func():
				var res := st.buy_animal(kind)
				_show_toast(String(res["msg"]))
				_world.notify_external_state_change()
			)

	elif _current_modal == "warehouse":
		_modal_title.text = "农场仓库与直卖集市"
		var has_any := false
		for item_id in ItemCatalog.get_all_sellables():
			var cnt := st.get_item_count(item_id)
			if cnt <= 0:
				continue
			has_any = true
			var info := ItemCatalog.get_item_info(item_id)
			var unit_p := int(info["sell_price"])
			var row := PanelContainer.new()
			row.add_theme_stylebox_override("panel", _make_card_style(Color(0.97, 0.92, 0.82), Color(0.68, 0.46, 0.25), 10, 2))
			_modal_list.add_child(row)

			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 8)
			row.add_child(h)

			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.text = "%s x%d  （单价 %dG）" % [String(info["name"]), cnt, unit_p]
			lbl.add_theme_color_override("font_color", Color(0.28, 0.16, 0.08))
			h.add_child(lbl)

			var b1 := Button.new()
			b1.text = "卖 1 个 (+%dG)" % unit_p
			_style_button(b1, Color(0.99, 0.88, 0.55), Color(1.0, 0.94, 0.68))
			var iid := item_id
			b1.pressed.connect(func():
				var res := st.sell_item(iid, 1)
				_show_toast(String(res["msg"]))
				_world.notify_external_state_change()
			)
			h.add_child(b1)

			var ball := Button.new()
			ball.text = "全卖 (+%dG)" % (unit_p * cnt)
			_style_button(ball, Color(0.78, 0.94, 0.68), Color(0.86, 0.97, 0.78))
			ball.pressed.connect(func():
				var cur := st.get_item_count(iid)
				var res := st.sell_item(iid, cur)
				_show_toast(String(res["msg"]))
				_world.notify_external_state_change()
			)
			h.add_child(ball)

		if not has_any:
			var empty_lbl := Label.new()
			empty_lbl.text = "仓库暂无待售货物。快去收获作物、捡鸡蛋/挤牛奶或海边钓鱼吧！"
			empty_lbl.add_theme_color_override("font_color", Color(0.45, 0.30, 0.18))
			_modal_list.add_child(empty_lbl)


func _add_shop_row(title_txt: String, price_txt: String, on_buy: Callable) -> void:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _make_card_style(Color(0.97, 0.92, 0.82), Color(0.68, 0.46, 0.25), 10, 2))
	_modal_list.add_child(row)

	var h := HBoxContainer.new()
	row.add_child(h)

	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.text = title_txt
	lbl.add_theme_color_override("font_color", Color(0.28, 0.16, 0.08))
	h.add_child(lbl)

	var btn := Button.new()
	if price_txt == "免费制作":
		btn.text = "制作"
	elif price_txt.ends_with("G"):
		btn.text = "购买 (%s)" % price_txt
	else:
		btn.text = price_txt
	_style_button(btn, Color(0.78, 0.94, 0.68), Color(0.86, 0.97, 0.78))
	btn.pressed.connect(on_buy)
	h.add_child(btn)
